\if :{?monthly_source}
\echo 'Resultado operativo mensual'
EXPLAIN (ANALYZE, BUFFERS, SETTINGS)
SELECT store_id, month_ref, total_revenue, total_expense, operating_result
FROM :"report_schema".:"monthly_source"
ORDER BY month_ref DESC, operating_result DESC, store_id;
\endif

\echo 'Top 20 clientes por facturación'
EXPLAIN (ANALYZE, BUFFERS, SETTINGS)
SELECT customer_id, first_name, last_name, total_revenue, total_payments
FROM :"report_schema".:"customer_source"
ORDER BY total_revenue DESC, customer_id
LIMIT 20;

\echo 'Top 20 películas por alquileres'
EXPLAIN (ANALYZE, BUFFERS, SETTINGS)
SELECT film_id, title, total_rentals
FROM :"report_schema".:"film_source"
ORDER BY total_rentals DESC, film_id
LIMIT 20;
