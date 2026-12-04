-- =========================================================
-- 1) INGRESOS MENSUALES POR SUCURSAL
-- =========================================================

-- Columnas de origen utilizadas por las vistas y las consultas de demo.
GRANT SELECT (customer_id, rental_id, amount, payment_date) ON public.payment TO app_analyst;
GRANT SELECT (rental_id, inventory_id, rental_date) ON public.rental TO app_analyst;
GRANT SELECT (inventory_id, film_id, store_id) ON public.inventory TO app_analyst;
GRANT SELECT (customer_id, first_name, last_name) ON public.customer TO app_analyst;
GRANT SELECT (film_id, title) ON public.film TO app_analyst;
GRANT SELECT (category_id, name) ON public.category TO app_analyst;
GRANT SELECT (film_id, category_id) ON public.film_category TO app_analyst;

CREATE OR REPLACE VIEW public.vw_monthly_store_revenue
WITH (security_invoker = true) AS
WITH attributed_payments AS (
    SELECT
        i.store_id,
        date_trunc('month', p.payment_date AT TIME ZONE 'America/Argentina/Mendoza')::date
            AS revenue_month,
        p.amount
    FROM public.payment p
    JOIN public.rental r USING (rental_id)
    JOIN public.inventory i USING (inventory_id)
)
SELECT
    store_id,
    revenue_month,
    COUNT(*) AS total_payments,
    SUM(amount) AS total_revenue
FROM attributed_payments
GROUP BY store_id, revenue_month;

COMMENT ON VIEW public.vw_monthly_store_revenue IS
    'Cobros por mes calendario de Mendoza y sucursal del inventario asociado al alquiler.';

-- =========================================================
-- 2) GASTOS MENSUALES POR SUCURSAL
-- =========================================================
CREATE OR REPLACE VIEW public.vw_monthly_store_expense
WITH (security_invoker = true) AS
SELECT
    store_id,
    date_trunc('month', expense_date::timestamp)::date AS expense_month,
    COUNT(*) AS total_expense_records,
    SUM(amount) AS total_expense
FROM public.store_expense
GROUP BY
    store_id,
    date_trunc('month', expense_date::timestamp)::date;

-- =========================================================
-- 3) RESULTADO OPERATIVO POR SUCURSAL Y MES
-- =========================================================
CREATE OR REPLACE VIEW public.vw_monthly_store_operating_result
WITH (security_invoker = true) AS
SELECT
    COALESCE(r.store_id, e.store_id) AS store_id,
    COALESCE(r.revenue_month, e.expense_month) AS month_ref,
    COALESCE(r.total_revenue, 0) AS total_revenue,
    COALESCE(e.total_expense, 0) AS total_expense,
    COALESCE(r.total_revenue, 0) - COALESCE(e.total_expense, 0) AS operating_result
FROM public.vw_monthly_store_revenue r
FULL OUTER JOIN public.vw_monthly_store_expense e
    ON r.store_id = e.store_id
   AND r.revenue_month = e.expense_month;

COMMENT ON VIEW public.vw_monthly_store_operating_result IS
    'Cobros menos gastos operativos registrados por sucursal y mes, en USD para esta demo.';

-- =========================================================
-- 4) TOP CLIENTES POR FACTURACIÓN
-- =========================================================
CREATE OR REPLACE VIEW public.vw_top_customers_by_revenue
WITH (security_invoker = true) AS
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    SUM(p.amount) AS total_revenue,
    COUNT(*) AS total_payments
FROM public.customer c
JOIN public.payment p
    ON c.customer_id = p.customer_id
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name;

-- =========================================================
-- 5) PELÍCULAS MÁS ALQUILADAS
-- =========================================================
CREATE OR REPLACE VIEW public.vw_most_rented_films
WITH (security_invoker = true) AS
SELECT
    f.film_id,
    f.title,
    COUNT(r.rental_id) AS total_rentals
FROM public.film f
JOIN public.inventory i
    ON f.film_id = i.film_id
JOIN public.rental r
    ON i.inventory_id = r.inventory_id
GROUP BY
    f.film_id,
    f.title;

GRANT SELECT ON
    public.vw_monthly_store_revenue,
    public.vw_monthly_store_expense,
    public.vw_monthly_store_operating_result,
    public.vw_top_customers_by_revenue,
    public.vw_most_rented_films
TO app_analyst;
