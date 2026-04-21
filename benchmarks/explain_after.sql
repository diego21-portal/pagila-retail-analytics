\timing on

ANALYZE;
REFRESH MATERIALIZED VIEW mv_monthly_store_operating_result;
REFRESH MATERIALIZED VIEW mv_top_customers_by_revenue;
REFRESH MATERIALIZED VIEW mv_most_rented_films;

\echo '========================================================='
\echo 'BENCHMARK AFTER #1 - OPERATING RESULT DESDE MATERIALIZED VIEW'
\echo '========================================================='
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    store_id,
    month_ref,
    total_revenue,
    total_expense,
    operating_result
FROM mv_monthly_store_operating_result
ORDER BY month_ref DESC, operating_result DESC;

\echo '========================================================='
\echo 'BENCHMARK AFTER #2 - TOP CLIENTES DESDE MATERIALIZED VIEW'
\echo '========================================================='
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    customer_id,
    first_name,
    last_name,
    total_revenue,
    total_payments
FROM mv_top_customers_by_revenue
ORDER BY total_revenue DESC
LIMIT 20;

\echo '========================================================='
\echo 'BENCHMARK AFTER #3 - FILMS MAS ALQUILADAS DESDE MATERIALIZED VIEW'
\echo '========================================================='
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    film_id,
    title,
    total_rentals
FROM mv_most_rented_films
ORDER BY total_rentals DESC
LIMIT 20;