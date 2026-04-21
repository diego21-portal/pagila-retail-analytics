BEGIN;

-- =========================================================
-- 1) RESULTADO OPERATIVO MENSUAL POR SUCURSAL
-- =========================================================
DROP MATERIALIZED VIEW IF EXISTS mv_monthly_store_operating_result;

CREATE MATERIALIZED VIEW mv_monthly_store_operating_result AS
SELECT
    store_id,
    month_ref,
    total_revenue,
    total_expense,
    operating_result
FROM vw_monthly_store_operating_result
WITH DATA;

-- =========================================================
-- 2) TOP CLIENTES POR FACTURACIÓN
-- =========================================================
DROP MATERIALIZED VIEW IF EXISTS mv_top_customers_by_revenue;

CREATE MATERIALIZED VIEW mv_top_customers_by_revenue AS
SELECT
    customer_id,
    first_name,
    last_name,
    total_revenue,
    total_payments
FROM vw_top_customers_by_revenue
WITH DATA;

-- =========================================================
-- 3) PELÍCULAS MÁS ALQUILADAS
-- =========================================================
DROP MATERIALIZED VIEW IF EXISTS mv_most_rented_films;

CREATE MATERIALIZED VIEW mv_most_rented_films AS
SELECT
    film_id,
    title,
    total_rentals
FROM vw_most_rented_films
WITH DATA;

COMMIT;