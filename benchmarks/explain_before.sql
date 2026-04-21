\timing on

ANALYZE;

\echo '========================================================='
\echo 'BENCHMARK BEFORE #1 - OPERATING RESULT DESDE VIEWS BASE'
\echo '========================================================='
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    r.store_id,
    r.revenue_month AS month_ref,
    r.total_revenue,
    COALESCE(e.total_expense, 0) AS total_expense,
    r.total_revenue - COALESCE(e.total_expense, 0) AS operating_result
FROM vw_monthly_store_revenue r
LEFT JOIN vw_monthly_store_expense e
    ON r.store_id = e.store_id
   AND r.revenue_month = e.expense_month
ORDER BY month_ref DESC, operating_result DESC;

\echo '========================================================='
\echo 'BENCHMARK BEFORE #2 - TOP CLIENTES DESDE TABLAS BASE'
\echo '========================================================='
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    SUM(p.amount) AS total_revenue,
    COUNT(p.payment_id) AS total_payments
FROM customer c
JOIN payment p
    ON c.customer_id = p.customer_id
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name
ORDER BY total_revenue DESC
LIMIT 20;

\echo '========================================================='
\echo 'BENCHMARK BEFORE #3 - FILMS MAS ALQUILADAS DESDE TABLAS BASE'
\echo '========================================================='
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    f.film_id,
    f.title,
    COUNT(r.rental_id) AS total_rentals
FROM film f
JOIN inventory i
    ON f.film_id = i.film_id
JOIN rental r
    ON i.inventory_id = r.inventory_id
GROUP BY
    f.film_id,
    f.title
ORDER BY total_rentals DESC
LIMIT 20;