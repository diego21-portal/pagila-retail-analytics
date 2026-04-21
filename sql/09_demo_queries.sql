\timing on

\echo '========================================================='
\echo '1) RESULTADO OPERATIVO MENSUAL POR SUCURSAL'
\echo '========================================================='
SELECT
    store_id,
    month_ref,
    total_revenue,
    total_expense,
    operating_result
FROM mv_monthly_store_operating_result
ORDER BY month_ref DESC, store_id;

\echo '========================================================='
\echo '2) RANKING MENSUAL DE SUCURSALES POR RESULTADO'
\echo '========================================================='
WITH ranked AS (
    SELECT
        month_ref,
        store_id,
        total_revenue,
        total_expense,
        operating_result,
        DENSE_RANK() OVER (
            PARTITION BY month_ref
            ORDER BY operating_result DESC
        ) AS rank_in_month
    FROM mv_monthly_store_operating_result
)
SELECT *
FROM ranked
ORDER BY month_ref DESC, rank_in_month, store_id;

\echo '========================================================='
\echo '3) TOP CLIENTES POR FACTURACION + PORCENTAJE ACUMULADO'
\echo '========================================================='
WITH ranked_customers AS (
    SELECT
        customer_id,
        first_name,
        last_name,
        total_revenue,
        total_payments,
        DENSE_RANK() OVER (
            ORDER BY total_revenue DESC
        ) AS revenue_rank,
        ROUND(
            100.0 * total_revenue / NULLIF(SUM(total_revenue) OVER (), 0),
            2
        ) AS pct_of_total_revenue,
        ROUND(
            100.0 * SUM(total_revenue) OVER (
                ORDER BY total_revenue DESC
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) / NULLIF(SUM(total_revenue) OVER (), 0),
            2
        ) AS cumulative_pct
    FROM mv_top_customers_by_revenue
)
SELECT *
FROM ranked_customers
ORDER BY revenue_rank
LIMIT 15;

\echo '========================================================='
\echo '4) TOP 5 PELICULAS POR CATEGORIA'
\echo '========================================================='
WITH ranked_films AS (
    SELECT
        c.name AS category_name,
        m.film_id,
        m.title,
        m.total_rentals,
        DENSE_RANK() OVER (
            PARTITION BY c.name
            ORDER BY m.total_rentals DESC, m.title
        ) AS rank_in_category
    FROM mv_most_rented_films m
    JOIN film_category fc
        ON m.film_id = fc.film_id
    JOIN category c
        ON fc.category_id = c.category_id
)
SELECT *
FROM ranked_films
WHERE rank_in_category <= 5
ORDER BY category_name, rank_in_category, title;

\echo '========================================================='
\echo '5) PELICULAS CON MEJOR RELACION INGRESO / COSTO'
\echo '   (se luce mas si cargaste seed/extra_business_data.sql)'
\echo '========================================================='
WITH film_revenue AS (
    SELECT
        f.film_id,
        f.title,
        COUNT(r.rental_id) AS total_rentals,
        SUM(p.amount) AS total_revenue
    FROM film f
    JOIN inventory i
        ON f.film_id = i.film_id
    JOIN rental r
        ON i.inventory_id = r.inventory_id
    JOIN payment p
        ON r.rental_id = p.rental_id
    GROUP BY
        f.film_id,
        f.title
),
film_cost AS (
    SELECT
        film_id,
        SUM(cost_amount) AS total_acquisition_cost
    FROM film_acquisition_cost
    GROUP BY film_id
)
SELECT
    fr.film_id,
    fr.title,
    fr.total_rentals,
    fr.total_revenue,
    COALESCE(fc.total_acquisition_cost, 0) AS acquisition_cost,
    CASE
        WHEN COALESCE(fc.total_acquisition_cost, 0) = 0 THEN NULL
        ELSE ROUND(fr.total_revenue / fc.total_acquisition_cost, 2)
    END AS revenue_to_cost_ratio
FROM film_revenue fr
LEFT JOIN film_cost fc
    ON fr.film_id = fc.film_id
ORDER BY revenue_to_cost_ratio DESC NULLS LAST, fr.total_revenue DESC
LIMIT 20;

\echo '========================================================='
\echo '6) COMPOSICION DEL GASTO POR SUCURSAL Y MES'
\echo '   (se luce mas si cargaste seed/extra_business_data.sql)'
\echo '========================================================='
WITH monthly_expense AS (
    SELECT
        store_id,
        date_trunc('month', expense_date)::date AS month_ref,
        category,
        SUM(amount) AS category_total
    FROM store_expense
    GROUP BY
        store_id,
        date_trunc('month', expense_date)::date,
        category
)
SELECT
    store_id,
    month_ref,
    category,
    category_total,
    ROUND(
        100.0 * category_total
        / NULLIF(SUM(category_total) OVER (PARTITION BY store_id, month_ref), 0),
        2
    ) AS pct_of_store_month
FROM monthly_expense
ORDER BY month_ref DESC, store_id, pct_of_store_month DESC, category;

\echo '========================================================='
\echo '7) RESUMEN DE AUDITORIA POR TABLA Y OPERACION'
\echo '========================================================='
SELECT
    table_name,
    operation_type,
    COUNT(*) AS total_events,
    MIN(changed_at) AS first_event,
    MAX(changed_at) AS last_event
FROM audit_log
GROUP BY
    table_name,
    operation_type
ORDER BY total_events DESC, table_name, operation_type;

\echo '========================================================='
\echo '8) ULTIMOS EVENTOS DE AUDITORIA + PARTICION FISICA'
\echo '========================================================='
SELECT
    audit_id,
    table_name,
    operation_type,
    changed_by,
    changed_at,
    tableoid::regclass AS physical_partition
FROM audit_log
ORDER BY changed_at DESC
LIMIT 20;

\echo '========================================================='
\echo '9) CHEQUEO RAPIDO DE VISTAS MATERIALIZADAS'
\echo '========================================================='
SELECT 'mv_monthly_store_operating_result' AS object_name, COUNT(*) AS total_rows
FROM mv_monthly_store_operating_result
UNION ALL
SELECT 'mv_top_customers_by_revenue', COUNT(*)
FROM mv_top_customers_by_revenue
UNION ALL
SELECT 'mv_most_rented_films', COUNT(*)
FROM mv_most_rented_films
ORDER BY object_name;

\echo '========================================================='
\echo '10) OPCIONAL: PRUEBA MANUAL DE RLS'
\echo '    descomentala solo si creaste demo_manager_1 / demo_manager_2'
\echo '========================================================='
-- SET ROLE demo_manager_1;
-- SELECT expense_id, store_id, expense_date, category, amount
-- FROM store_expense
-- ORDER BY expense_id DESC
-- LIMIT 20;
-- RESET ROLE;