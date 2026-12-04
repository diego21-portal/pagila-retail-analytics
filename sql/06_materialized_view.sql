-- =========================================================
-- 1) RESULTADO OPERATIVO MENSUAL POR SUCURSAL
-- =========================================================
CREATE MATERIALIZED VIEW public.mv_monthly_store_operating_result AS
SELECT
    store_id,
    month_ref,
    total_revenue,
    total_expense,
    operating_result
FROM public.vw_monthly_store_operating_result
WITH NO DATA;

-- =========================================================
-- 2) TOP CLIENTES POR FACTURACIÓN
-- =========================================================
CREATE MATERIALIZED VIEW public.mv_top_customers_by_revenue AS
SELECT
    customer_id,
    first_name,
    last_name,
    total_revenue,
    total_payments
FROM public.vw_top_customers_by_revenue
WITH NO DATA;

-- =========================================================
-- 3) PELÍCULAS MÁS ALQUILADAS
-- =========================================================
CREATE MATERIALIZED VIEW public.mv_most_rented_films AS
SELECT
    film_id,
    title,
    total_rentals
FROM public.vw_most_rented_films
WITH NO DATA;

GRANT SELECT ON
    public.mv_monthly_store_operating_result,
    public.mv_top_customers_by_revenue,
    public.mv_most_rented_films
TO app_analyst;
