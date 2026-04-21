BEGIN;

-- =========================================================
-- 1) ÍNDICES EN TABLAS NUEVAS
-- =========================================================

-- Consultas por sucursal y mes en gastos
CREATE INDEX IF NOT EXISTS idx_store_expense_store_date
ON store_expense (store_id, expense_date);

-- Consultas por fecha y categoría de gasto
CREATE INDEX IF NOT EXISTS idx_store_expense_date_category
ON store_expense (expense_date, category);

-- Consultas históricas de costos por película
CREATE INDEX IF NOT EXISTS idx_film_acquisition_cost_film_date
ON film_acquisition_cost (film_id, acquisition_date);

-- Consultas de alcance por staff y sucursal
CREATE INDEX IF NOT EXISTS idx_staff_scope_staff_store_dates
ON staff_scope (staff_id, store_id, valid_from, valid_to);

-- Búsquedas de auditoría por tabla y fecha
CREATE INDEX IF NOT EXISTS idx_audit_log_table_changed_at
ON audit_log (table_name, changed_at DESC);

-- Búsquedas cronológicas en auditoría
CREATE INDEX IF NOT EXISTS idx_audit_log_changed_at
ON audit_log (changed_at DESC);

-- =========================================================
-- 2) ÍNDICES EN MATERIALIZED VIEWS
-- =========================================================

-- UNIQUE necesarios si después querés REFRESH CONCURRENTLY
CREATE UNIQUE INDEX IF NOT EXISTS uq_mv_monthly_store_operating_result
ON mv_monthly_store_operating_result (store_id, month_ref);

CREATE UNIQUE INDEX IF NOT EXISTS uq_mv_top_customers_by_revenue
ON mv_top_customers_by_revenue (customer_id);

CREATE UNIQUE INDEX IF NOT EXISTS uq_mv_most_rented_films
ON mv_most_rented_films (film_id);

-- Índices para ORDER BY / ranking
CREATE INDEX IF NOT EXISTS idx_mv_monthly_store_operating_result_month
ON mv_monthly_store_operating_result (month_ref DESC, store_id);

CREATE INDEX IF NOT EXISTS idx_mv_monthly_store_operating_result_profit
ON mv_monthly_store_operating_result (operating_result DESC);

CREATE INDEX IF NOT EXISTS idx_mv_top_customers_by_revenue_total
ON mv_top_customers_by_revenue (total_revenue DESC);

CREATE INDEX IF NOT EXISTS idx_mv_most_rented_films_total
ON mv_most_rented_films (total_rentals DESC);

COMMIT;

ANALYZE;