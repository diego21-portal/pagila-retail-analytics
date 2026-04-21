BEGIN;

-- =========================================================
-- 1) INGRESOS MENSUALES POR SUCURSAL
-- =========================================================
CREATE OR REPLACE VIEW vw_monthly_store_revenue AS
SELECT
    i.store_id,
    date_trunc('month', p.payment_date)::date AS revenue_month,
    COUNT(p.payment_id) AS total_payments,
    SUM(p.amount) AS total_revenue
FROM payment p
JOIN rental r
    ON p.rental_id = r.rental_id
JOIN inventory i
    ON r.inventory_id = i.inventory_id
GROUP BY
    i.store_id,
    date_trunc('month', p.payment_date)::date;

-- =========================================================
-- 2) GASTOS MENSUALES POR SUCURSAL
-- =========================================================
CREATE OR REPLACE VIEW vw_monthly_store_expense AS
SELECT
    store_id,
    date_trunc('month', expense_date)::date AS expense_month,
    COUNT(expense_id) AS total_expense_records,
    SUM(amount) AS total_expense
FROM store_expense
GROUP BY
    store_id,
    date_trunc('month', expense_date)::date;

-- =========================================================
-- 3) RESULTADO OPERATIVO POR SUCURSAL Y MES
-- =========================================================
CREATE OR REPLACE VIEW vw_monthly_store_operating_result AS
SELECT
    r.store_id,
    r.revenue_month AS month_ref,
    r.total_revenue,
    COALESCE(e.total_expense, 0) AS total_expense,
    r.total_revenue - COALESCE(e.total_expense, 0) AS operating_result
FROM vw_monthly_store_revenue r
LEFT JOIN vw_monthly_store_expense e
    ON r.store_id = e.store_id
   AND r.revenue_month = e.expense_month;

-- =========================================================
-- 4) TOP CLIENTES POR FACTURACIÓN
-- =========================================================
CREATE OR REPLACE VIEW vw_top_customers_by_revenue AS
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
    c.last_name;

-- =========================================================
-- 5) PELÍCULAS MÁS ALQUILADAS
-- =========================================================
CREATE OR REPLACE VIEW vw_most_rented_films AS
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
    f.title;

COMMIT;