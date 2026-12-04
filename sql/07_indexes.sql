-- Soporta consultas de gastos por sucursal y rango de fechas, y la FK store_id.
CREATE INDEX idx_store_expense_store_date
ON public.store_expense (store_id, expense_date);

-- Una clave única por grano satisface el requisito de REFRESH CONCURRENTLY.
CREATE UNIQUE INDEX uq_mv_monthly_store_operating_result
ON public.mv_monthly_store_operating_result (store_id, month_ref);

CREATE UNIQUE INDEX uq_mv_top_customers_by_revenue
ON public.mv_top_customers_by_revenue (customer_id);

CREATE UNIQUE INDEX uq_mv_most_rented_films
ON public.mv_most_rented_films (film_id);

-- Orden completo de los rankings globales, incluido el desempate.
CREATE INDEX idx_mv_top_customers_by_revenue_total
ON public.mv_top_customers_by_revenue (total_revenue DESC, customer_id);

CREATE INDEX idx_mv_most_rented_films_total
ON public.mv_most_rented_films (total_rentals DESC, film_id);
