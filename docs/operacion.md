# Operación

## Secuencia de instalación

[El bootstrap](../sql/bootstrap.sql) carga el esquema y datos de Pagila, verifica su integridad, crea las extensiones de negocio y sus restricciones, y configura los roles y las políticas RLS. Después define las funciones, las vistas e índices y monta la auditoría particionada con sus triggers. El seed y el refresco inicial preceden al registro de la versión instalada. Los pasos se ejecutan en una transacción.

## Acceso por rol

| Rol de grupo | Acceso |
| --- | --- |
| `app_admin` | Administra gastos, costos, alcances y vínculos login–empleado. Consulta auditoría y mantiene sus particiones. |
| `app_manager` | Consulta, inserta, modifica y elimina gastos de sucursales asignadas. Puede escribir las columnas de negocio. Las políticas verifican el login autenticado, el empleado activo y la vigencia del alcance en UTC. |
| `app_analyst` | Consulta reportes globales, gastos y costos. Las vistas normales usan permisos del lector y el rol recibe acceso a las columnas de Pagila que necesitan los reportes. |

Los roles de grupo se asignan a cuentas con `LOGIN`. Sus privilegios se acumulan, por lo que el rol de análisis concede lectura global aunque el login también pertenezca al rol de gerencia. Para comprobar el alcance, abrí una conexión como la cuenta de gerencia. La cuenta `postgres` se usa para la instalación y las pruebas administrativas.

Para crear una cuenta de gerencia de ejemplo en una instalación nueva, entrá a `psql` con el rol de instalación.

```bash
docker compose exec db psql -X -v ON_ERROR_STOP=1 -U postgres -d pagila_retail_analytics
```

```sql
CREATE ROLE demo_manager_1 LOGIN;
GRANT app_manager TO demo_manager_1;
INSERT INTO public.staff_db_identity (login_role, staff_id)
VALUES ('demo_manager_1', 1);
\password demo_manager_1
```

Conectate como el gerente y consultá las tiendas visibles.

```bash
docker compose exec db psql -X -h 127.0.0.1 -U demo_manager_1 -d pagila_retail_analytics -W
```

```sql
SELECT DISTINCT store_id FROM public.store_expense ORDER BY store_id;
```

Con el seed de referencia, la consulta devuelve la tienda `1`. La suite automatizada confirma casos permitidos y denegados.

Para desvincular una cuenta, eliminá primero su fila en `staff_db_identity` y retirale la pertenencia al rol de grupo. La asignación identifica al rol de PostgreSQL y se conserva si la cuenta se renombra.

## Refresco de reporting

Ejecutá el refresco después de modificar los datos que alimentan los reportes. El script actualiza las tres vistas y sus estadísticas. PostgreSQL puede bloquear lecturas de dichas vistas durante el refresco normal.

```bash
docker compose exec -T db psql -X --single-transaction -v ON_ERROR_STOP=1 -U postgres -d pagila_retail_analytics -f /project/sql/refresh_reporting.sql
```

En PostgreSQL local usá los mismos argumentos con `-f sql/refresh_reporting.sql`. Los índices únicos de las vistas permiten evaluar `REFRESH MATERIALIZED VIEW CONCURRENTLY` si la disponibilidad de lectura lo requiere.

## Auditoría y particiones

`public.audit_log` registra cambios de gastos, costos, alcances y vínculos login–empleado. Conserva la tabla, la clave, la operación, el login autenticado, el instante y el estado anterior y posterior. Las particiones mensuales usan límites UTC y se crean en el esquema `audit_partitions`. La partición por defecto recibe eventos para los que todavía falta una partición mensual.

Como administrador, revisá periódicamente las filas de la partición por defecto a través de la tabla padre.

```sql
SELECT date_trunc('month', a.changed_at AT TIME ZONE 'UTC')::date AS month_utc,
       count(*) AS events
FROM public.audit_log AS a
JOIN pg_catalog.pg_class AS c ON c.oid = a.tableoid
JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
WHERE n.nspname = 'audit_partitions' AND c.relname = 'audit_log_default'
GROUP BY 1
ORDER BY 1;
```

Para aprovisionar un mes a futuro o regularizar un mes de la partición por defecto, pasá el primer día del mes a la función de mantenimiento.

```sql
SELECT public.ensure_audit_log_month(DATE '2027-01-01');
```

La función crea la partición y mueve las filas del mes desde la partición por defecto en una sola transacción. La operación toma un bloqueo exclusivo sobre la tabla padre. El bootstrap prepara 12 meses anteriores, el mes actual y 23 meses siguientes. Programá la revisión y el mantenimiento del horizonte como tarea operativa. Antes de archivar particiones, definí qué historial se debe conservar y verificá que puede restaurarse.

## Instalaciones anteriores

El proyecto de Compose nuevo se llama `pagila-retail-portfolio`. Para una instalación anterior, exportá el estado de la base original antes de mover datos. Si el contenedor conserva el nombre del primer Compose, podés usar estos comandos con la instalación anterior en ejecución.

```bash
docker exec pagila-retail-analytics-db pg_dump -U postgres -d pagila_retail_analytics -Fc > pagila-anterior.dump
docker exec -i pagila-retail-analytics-db pg_restore --list < pagila-anterior.dump
```

1. Conservá el respaldo y, para una recuperación completa, probalo en una base temporal compatible con el esquema anterior.
2. Levantá la instalación nueva en un puerto libre y verificá sus pruebas.
3. Si tenés datos propios, compará claves de sucursales, películas, empleados y fechas en una base temporal. Reconciliá allí gastos, costos, alcances e identidades antes de cargarlos en el esquema nuevo.
4. Verificá cantidades, saldos, permisos y auditoría de ambas instalaciones. Actualizá las vistas materializadas después de cargar y validar los datos.

La carga de la demo usa el perfil INSERT de Pagila. La instalación anterior usaba el perfil COPY con más sucursales y empleados, por lo que los identificadores deben verificarse antes de transferir datos.
