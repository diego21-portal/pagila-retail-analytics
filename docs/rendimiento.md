# Rendimiento

Los reportes principales consultan vistas normales o vistas materializadas con el mismo grano. Para medir las dos rutas, ejecutá el benchmark y revisá filas, buffers, operadores y tiempos. [Metodología y resultados](../benchmarks/notes.md)

## Índices del proyecto

| Índice | Uso |
| --- | --- |
| `store_expense (store_id, expense_date)` | Búsqueda por sucursal y rango de fechas. La misma estructura cubre la columna de la FK a `store`. |
| `mv_monthly_store_operating_result (store_id, month_ref)`, único | Una fila por sucursal y mes. |
| `mv_top_customers_by_revenue (customer_id)`, único | Una fila por cliente. |
| `mv_most_rented_films (film_id)`, único | Una fila por película. |
| `mv_top_customers_by_revenue (total_revenue DESC, customer_id)` | Ranking global de clientes con un desempate estable. |
| `mv_most_rented_films (total_rentals DESC, film_id)` | Ranking global de películas con un desempate estable. |
| `audit_log (changed_at DESC, audit_id DESC)` y `audit_log (table_name, changed_at DESC)` | Eventos recientes ordenados de forma estable y filtros por tabla y fecha en las particiones de auditoría. |

Pagila ya aporta la clave de `payment` con `payment_date` como primer campo y el índice de `inventory` por `(store_id, film_id)`. Los reportes de todo el historial agregan una proporción alta de las filas. PostgreSQL puede preferir escanear las tablas y ordenar o agrupar el resultado, especialmente para vistas materializadas pequeñas.

Los tres índices únicos de las vistas materializadas cubren todas sus filas y permiten `REFRESH MATERIALIZED VIEW CONCURRENTLY` una vez pobladas. El bootstrap las actualiza con refresh normal. Para operar estas vistas de forma periódica, definí responsable, frecuencia, retraso permitido y métricas de mantenimiento para cada vista.

## Auditoría por mes UTC

La tabla `audit_log` usa particiones mensuales por `changed_at`. Para un intervalo mensual, filtrá con las condiciones `changed_at >= inicio` y `changed_at < fin`, usando límites UTC explícitos. PostgreSQL puede podar el resto de las particiones al planificar. La consulta del benchmark muestra la partición que visita el plan. [Benchmark de auditoría](../benchmarks/run.sql)
