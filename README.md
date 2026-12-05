# Pagila Retail Analytics

Proyecto de PostgreSQL para analizar alquileres de una cadena multisucursal. Calcula cobros y gastos por sucursal y mes, compara películas y clientes, y demuestra control de acceso por fila, auditoría y lecturas desde vistas materializadas.

La base histórica es [Pagila](https://github.com/devrimgunduz/pagila). El aporte de este proyecto vive en `sql/`, `seed/`, `tests/` y `benchmarks/`. Los dumps originales y su atribución están en [NOTICE.md](NOTICE.md).

## Ejecutar con Docker

Requisitos: Docker con Compose v2 que admita `up --wait`. La imagen fija PostgreSQL 18.7.

```bash
git clone https://github.com/diego21-portal/pagila-retail-analytics.git
cd pagila-retail-analytics
if [ ! -f .env ]; then cp .env.example .env; fi
```

En `.env`, configurá `POSTGRES_PASSWORD`. Los ejemplos usan el usuario `postgres`, la base `pagila_retail_analytics` y el puerto local `55432`. Si cambiás `POSTGRES_DB`, usá ese valor en los comandos de `psql`. Si el puerto está ocupado, elegí otro en `POSTGRES_PORT`.

```bash
docker compose up -d --build --wait
docker compose exec -T db psql -X -v ON_ERROR_STOP=1 -U postgres -d pagila_retail_analytics -f /project/sql/09_demo_queries.sql
docker compose exec -T db psql -X -v ON_ERROR_STOP=1 -U postgres -d pagila_retail_analytics -f /project/tests/run.sql
```

El servicio queda listo cuando PostgreSQL acepta conexiones y termina el bootstrap. Para ver las etapas de la carga, ejecutá `docker compose logs db`. El comando de pruebas usa el usuario de instalación para preparar casos transitorios y verificar permisos con los roles funcionales.

La prueba opcional de concurrencia usa Python 3 y dos conexiones de PostgreSQL para verificar el rechazo de asignaciones superpuestas.

```bash
python3 tests/scope_concurrency.py docker compose exec -T db psql -U postgres -d pagila_retail_analytics
```

Podés levantar Adminer con `docker compose --profile adminer up -d --wait`. Elegí PostgreSQL, servidor `db` y las credenciales de `.env`. El enlace usa el puerto predeterminado de `ADMINER_PORT`. [Adminer local](http://localhost:8080)

## Ejecutar sin Docker

Requisitos: servidor y cliente PostgreSQL 18 con `psql`, `createdb` y la extensión `btree_gist` disponible, Bash y acceso al usuario PostgreSQL `postgres`. El dump original asigna objetos a ese rol. Con autenticación por socket podés ejecutar los comandos desde la cuenta del sistema habilitada para `postgres`. Para una conexión TCP, configurá `PGHOST`, `PGPORT` y la autenticación de libpq según tu instalación.

```bash
createdb -U postgres pagila_retail_analytics
PGUSER=postgres PGDATABASE=pagila_retail_analytics ./scripts/init-db.sh
psql -X -v ON_ERROR_STOP=1 -U postgres -d pagila_retail_analytics -f sql/09_demo_queries.sql
psql -X -v ON_ERROR_STOP=1 -U postgres -d pagila_retail_analytics -f tests/run.sql
```

El instalador y Docker llaman a [sql/bootstrap.sql](sql/bootstrap.sql) sobre una base vacía. Carga Pagila, aplica las extensiones y los permisos, incorpora el seed y actualiza las vistas materializadas. Los roles de grupo de PostgreSQL pertenecen al clúster.

## Qué muestra la demo

| Consulta | Pregunta que responde |
| --- | --- |
| Resultado mensual | ¿Cuánto cobró cada sucursal y cuánto gastó por mes? |
| Ranking de sucursales | ¿Cómo se ordenan las sucursales por saldo mensual, incluidos los empates? |
| Clientes | ¿Quiénes más pagaron y qué proporción acumulan? |
| Películas por categoría | ¿Cuáles se alquilaron más dentro de cada categoría? |
| Cobros frente a licencias | ¿Cómo se comparan los cobros y los costos de adquisición registrados en 2022? |
| Gastos y auditoría | ¿Cómo se distribuyen los gastos y en qué partición se registraron los cambios? |

El resultado operativo de la demo es **cobros de alquiler menos gastos registrados**. En agosto de 2022, la sucursal 1 tiene USD 0,00 de cobros y USD 5.230,00 de gastos. En total, la demo genera 16 filas mensuales a partir de 16.049 pagos y 80 gastos. Los costos de adquisición por película se consultan por separado. [Definiciones de métricas](docs/negocio.md#definiciones)

## Medir rendimiento

```bash
docker compose exec -T db psql -X -v ON_ERROR_STOP=1 -U postgres -d pagila_retail_analytics -f /project/benchmarks/run.sql
```

El script verifica la igualdad de las salidas y mide las consultas de origen y materializadas, el tiempo de refresco y la poda de particiones de auditoría. [Metodología](benchmarks/notes.md)

## Arquitectura y operación

- [Modelo de datos y diagrama entidad–relación](docs/modelo.md)
- [Caso de negocio, datos y definiciones de métricas](docs/negocio.md)
- [Claves y normalización](docs/normalizacion.md)
- [Decisiones de diseño](docs/decisiones-diseno.md)
- [Administración de roles, refrescos y particiones](docs/operacion.md)
- [Rendimiento y metodología reproducible](docs/rendimiento.md)

`sql/pagila_source/` contiene los dumps de Pagila. `sql/bootstrap.sql` fija el orden de los scripts `00` a `08`. `seed/` contiene los datos de negocio reproducibles, `sql/09_demo_queries.sql` los ejemplos, y `tests/` las verificaciones automatizadas.

## Actualizar desde una instalación anterior

El proyecto de Compose se llama `pagila-retail-portfolio` y usa un volumen nuevo. Para conservar una instalación anterior, exportá su base y verificá el respaldo antes de reconciliar datos. Podés correr ambas instalaciones a la vez con puertos distintos. [Pasos de respaldo y validación](docs/operacion.md#instalaciones-anteriores)
