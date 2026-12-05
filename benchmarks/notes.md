# Benchmarks

El ensayo compara tres consultas sobre vistas normales y sus equivalentes materializadas. El resultado mensual conserva los mismos campos. Los rankings usan un desempate por ID para que ambas consultas elijan las mismas filas cuando hay empates. El script verifica con `EXCEPT ALL` en ambas direcciones que las tres vistas coincidan fila por fila antes de medirlas.

## Ejecutar

Desde la raíz del repositorio, con el entorno de demostración inicializado:

~~~bash
docker compose exec -T db sh -c '
  exec psql -X -U "$POSTGRES_USER" -d "$POSTGRES_DB" \
    -v compare_ranking_indexes=on -f /project/benchmarks/run.sql
'
~~~

En una instalación manual, ejecutá:

~~~bash
psql -X -U postgres -d pagila_retail_analytics \
  -v compare_ranking_indexes=on -f benchmarks/run.sql
~~~

Omití `compare_ranking_indexes` para correr solo la comparación principal. Para consultar planes individuales sobre un estado ya actualizado y analizado, ejecutá `benchmarks/explain_before.sql` o `benchmarks/explain_after.sql`.

## Metodología

1. Usá una base de demostración sin tráfico concurrente. El ensayo corre en una sola transacción `REPEATABLE READ`. El refresh normal mantiene locks exclusivos sobre las vistas materializadas hasta el `ROLLBACK` final.
2. Medí el refresh de cada vista con el cronómetro de `psql`. El script ejecuta después `ANALYZE` y comprueba la igualdad de resultados en esa misma instantánea.
3. Compará los planes de lectura con `EXPLAIN (ANALYZE, BUFFERS, SETTINGS)`. Para reproducir los tiempos orientativos, descartá una pasada inicial y repetí cinco veces. Registrá la versión de PostgreSQL, las cardinalidades, la mediana, el rango y los buffers.
4. Si activaste el ensayo de índices, compará los dos rankings sobre las mismas copias temporales. Primero conservan la clave única y luego reciben el índice que incluye la métrica y el desempate. Los buffers locales de esta parte corresponden a las tablas temporales.
5. Revisá el plan de auditoría para el intervalo semiabierto del mes UTC actual. En una instalación recién sembrada, el plan debe acceder a la partición mensual correspondiente.

La comprobación de equivalencia y el refresh previo calientan datos en memoria. Las cifras describen esta carga pequeña y el tiempo del refresh medido dentro de una transacción que se revierte. Para estudiar el costo de mantener las vistas con tráfico real, medí por separado la duración, el almacenamiento, la frecuencia de actualización y el efecto sobre lectores concurrentes.

## Resultados de referencia

Medición del 4 de diciembre de 2026 en PostgreSQL 18.7 sobre Debian x86_64, con `shared_buffers` de 128 MiB, `work_mem` de 4 MiB, JIT habilitado y zona horaria `America/Argentina/Mendoza`. La demo contenía 16 049 pagos, 16 044 alquileres, 80 gastos y 142 eventos de auditoría. Las vistas materializadas devolvieron 16 filas mensuales, 599 clientes y 958 películas. Las cinco corridas superaron la comprobación de equivalencia.

Los valores son la mediana de cinco corridas y el mínimo y máximo observados entre corchetes, en milisegundos. Las columnas de lectura usan `Execution Time` de `EXPLAIN`. El refresh usa el cronómetro de `psql`.

| Consulta | Vista normal | Vista materializada | Refresh |
| --- | ---: | ---: | ---: |
| Resultado mensual | 19,507 [18,597–21,561] | 0,024 [0,016–0,024] | 19,783 [18,940–23,718] |
| Top 20 clientes | 7,186 [7,126–10,368] | 0,073 [0,053–0,101] | 7,933 [7,566–8,398] |
| Top 20 películas | 8,451 [8,150–8,725] | 0,049 [0,034–0,110] | 9,620 [8,997–12,289] |

Para el resultado mensual materializado, el plan hizo `Seq Scan` y `Sort` sobre 16 filas. En la quinta corrida, la vista normal registró 303 accesos a buffers compartidos en caché durante la ejecución, y la materializada registró uno. Los dos rankings materializados usaron `Index Scan` y se detuvieron al leer las primeras 20 filas.

| Ranking sobre la copia temporal | Clave única | Clave única e índice de ranking |
| --- | ---: | ---: |
| Clientes | 0,101 [0,095–0,129] | 0,018 [0,016–0,024] |
| Películas | 0,138 [0,108–0,181] | 0,021 [0,015–0,026] |

En las copias temporales, agregar el índice sustituyó el escaneo y ordenamiento de la tabla por un `Index Scan` en ambos rankings. En el plan de auditoría, el intervalo UTC de diciembre visitó únicamente `audit_log_2026_12` mediante `Index Only Scan`. Su tiempo mediano fue 0,018 ms [0,017–0,021].
