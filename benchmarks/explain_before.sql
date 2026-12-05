\set ON_ERROR_STOP on
\echo 'Vistas calculadas al consultar'
\set report_schema public
\set monthly_source vw_monthly_store_operating_result
\set customer_source vw_top_customers_by_revenue
\set film_source vw_most_rented_films
\ir explain_reports.sql
