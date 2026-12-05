\set ON_ERROR_STOP on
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
FROM public.mv_monthly_store_operating_result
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
    FROM public.mv_monthly_store_operating_result
)
SELECT month_ref, store_id, total_revenue, total_expense, operating_result, rank_in_month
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
                ORDER BY total_revenue DESC, customer_id
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) / NULLIF(SUM(total_revenue) OVER (), 0),
            2
        ) AS cumulative_pct
    FROM public.mv_top_customers_by_revenue
)
SELECT customer_id, first_name, last_name, total_revenue, total_payments,
       revenue_rank, pct_of_total_revenue, cumulative_pct
FROM ranked_customers
ORDER BY revenue_rank, customer_id
LIMIT 15;

\echo '========================================================='
\echo '4) TOP 5 PELICULAS POR CATEGORIA'
\echo '========================================================='
WITH ranked_films AS (
    SELECT
        c.category_id,
        c.name AS category_name,
        m.film_id,
        m.title,
        m.total_rentals,
        ROW_NUMBER() OVER (
            PARTITION BY c.category_id
            ORDER BY m.total_rentals DESC, m.film_id
        ) AS rank_in_category
    FROM public.mv_most_rented_films m
    JOIN public.film_category fc
        ON m.film_id = fc.film_id
    JOIN public.category c
        ON fc.category_id = c.category_id
)
SELECT category_name, film_id, title, total_rentals, rank_in_category
FROM ranked_films
WHERE rank_in_category <= 5
ORDER BY category_name, category_id, rank_in_category;

\echo '========================================================='
\echo '5) PELICULAS CON MEJOR RELACION ENTRE COBROS Y COSTOS DE ADQUISICION EN USD (2022)'
\echo '========================================================='
WITH reporting_period AS (
    SELECT
        DATE '2022-01-01' AS start_date,
        DATE '2023-01-01' AS end_date,
        TIMESTAMPTZ '2022-01-01 00:00 America/Argentina/Mendoza' AS start_at,
        TIMESTAMPTZ '2023-01-01 00:00 America/Argentina/Mendoza' AS end_at
),
rentals_by_film AS (
    SELECT r.rental_id, r.rental_date, i.film_id
    FROM public.rental r
    JOIN public.inventory i USING (inventory_id)
),
film_rentals AS (
    SELECT r.film_id, COUNT(*) AS total_rentals
    FROM rentals_by_film r
    CROSS JOIN reporting_period period
    WHERE r.rental_date >= period.start_at
      AND r.rental_date < period.end_at
    GROUP BY r.film_id
),
film_revenue AS (
    SELECT
        r.film_id,
        SUM(p.amount) AS total_revenue
    FROM public.payment p
    JOIN rentals_by_film r USING (rental_id)
    CROSS JOIN reporting_period period
    WHERE p.payment_date >= period.start_at
      AND p.payment_date < period.end_at
    GROUP BY r.film_id
),
film_cost AS (
    SELECT
        c.film_id,
        SUM(c.cost_amount) AS acquisition_cost
    FROM public.film_acquisition_cost c
    CROSS JOIN reporting_period period
    WHERE c.currency_code = 'USD'
      AND c.acquisition_date >= period.start_date
      AND c.acquisition_date < period.end_date
    GROUP BY c.film_id
)
SELECT
    f.film_id,
    f.title,
    COALESCE(r.total_rentals, 0) AS total_rentals,
    COALESCE(p.total_revenue, 0) AS total_revenue,
    c.acquisition_cost,
    ROUND(COALESCE(p.total_revenue, 0) / NULLIF(c.acquisition_cost, 0), 2) AS revenue_to_cost_ratio
FROM public.film f
LEFT JOIN film_rentals r USING (film_id)
LEFT JOIN film_revenue p USING (film_id)
LEFT JOIN film_cost c USING (film_id)
WHERE r.film_id IS NOT NULL OR p.film_id IS NOT NULL OR c.film_id IS NOT NULL
ORDER BY revenue_to_cost_ratio DESC NULLS LAST, total_revenue DESC, f.film_id
LIMIT 20;

\echo '========================================================='
\echo '6) COMPOSICION DEL GASTO POR SUCURSAL Y MES'
\echo '========================================================='
WITH monthly_expense AS (
    SELECT
        store_id,
        date_trunc('month', expense_date::timestamp)::date AS month_ref,
        category,
        SUM(amount) AS category_total
    FROM public.store_expense
    GROUP BY
        store_id,
        date_trunc('month', expense_date::timestamp)::date,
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

SELECT has_table_privilege('public.audit_log', 'SELECT') AS can_read_audit \gset
\if :can_read_audit
\echo '========================================================='
\echo '7) RESUMEN DE AUDITORIA POR TABLA Y OPERACION'
\echo '========================================================='
SELECT
    table_name,
    operation_type,
    COUNT(*) AS total_events,
    MIN(changed_at) AS first_event,
    MAX(changed_at) AS last_event
FROM public.audit_log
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
FROM public.audit_log
ORDER BY changed_at DESC, audit_id DESC
LIMIT 20;
\endif

\echo '========================================================='
\echo '9) CHEQUEO RAPIDO DE VISTAS MATERIALIZADAS'
\echo '========================================================='
SELECT 'mv_monthly_store_operating_result' AS object_name, COUNT(*) AS total_rows
FROM public.mv_monthly_store_operating_result
UNION ALL
SELECT 'mv_top_customers_by_revenue', COUNT(*)
FROM public.mv_top_customers_by_revenue
UNION ALL
SELECT 'mv_most_rented_films', COUNT(*)
FROM public.mv_most_rented_films
ORDER BY object_name;
