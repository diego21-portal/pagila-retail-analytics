\set ON_ERROR_STOP on
\echo 'Vistas materializadas con índices'
\set report_schema public
\set monthly_source mv_monthly_store_operating_result
\set customer_source mv_top_customers_by_revenue
\set film_source mv_most_rented_films
\ir explain_reports.sql
