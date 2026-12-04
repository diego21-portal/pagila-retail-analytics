\set ON_ERROR_STOP on
\pset pager off
\if :{?compare_ranking_indexes}
\else
\set compare_ranking_indexes off
\endif

BEGIN ISOLATION LEVEL REPEATABLE READ;

SELECT version();
SHOW TIME ZONE;
SELECT name, setting, unit
FROM pg_settings
WHERE name IN ('jit', 'shared_buffers', 'work_mem')
ORDER BY name;

\echo 'Costo de actualización de las vistas materializadas'
\timing on
REFRESH MATERIALIZED VIEW public.mv_monthly_store_operating_result;
REFRESH MATERIALIZED VIEW public.mv_top_customers_by_revenue;
REFRESH MATERIALIZED VIEW public.mv_most_rented_films;
\timing off

ANALYZE public.customer, public.film, public.inventory, public.payment,
        public.rental, public.store_expense, public.audit_log,
        public.mv_monthly_store_operating_result,
        public.mv_top_customers_by_revenue,
        public.mv_most_rented_films;

\echo 'Verificación de igualdad entre vistas originales y materializadas'
DO $$
BEGIN
    IF EXISTS (
        TABLE public.vw_monthly_store_operating_result
        EXCEPT ALL TABLE public.mv_monthly_store_operating_result
    ) OR EXISTS (
        TABLE public.mv_monthly_store_operating_result
        EXCEPT ALL TABLE public.vw_monthly_store_operating_result
    ) THEN
        RAISE EXCEPTION 'Diferencias en el resultado operativo mensual';
    END IF;

    IF EXISTS (
        TABLE public.vw_top_customers_by_revenue
        EXCEPT ALL TABLE public.mv_top_customers_by_revenue
    ) OR EXISTS (
        TABLE public.mv_top_customers_by_revenue
        EXCEPT ALL TABLE public.vw_top_customers_by_revenue
    ) THEN
        RAISE EXCEPTION 'Diferencias en la facturación por cliente';
    END IF;

    IF EXISTS (
        TABLE public.vw_most_rented_films
        EXCEPT ALL TABLE public.mv_most_rented_films
    ) OR EXISTS (
        TABLE public.mv_most_rented_films
        EXCEPT ALL TABLE public.vw_most_rented_films
    ) THEN
        RAISE EXCEPTION 'Diferencias en los alquileres por película';
    END IF;
END;
$$;

\ir explain_before.sql
\ir explain_after.sql

SELECT date_trunc('month', statement_timestamp() AT TIME ZONE 'UTC')::date AS audit_month
\gset

\echo 'Poda de particiones de auditoría en mes UTC' :audit_month
EXPLAIN (ANALYZE, BUFFERS, SETTINGS)
SELECT audit_id, changed_at
FROM public.audit_log
WHERE changed_at >= (:'audit_month'::timestamp AT TIME ZONE 'UTC')
  AND changed_at < ((:'audit_month'::date + interval '1 month') AT TIME ZONE 'UTC')
ORDER BY changed_at DESC, audit_id DESC
LIMIT 20;

\if :compare_ranking_indexes
\ir explain_index_effect.sql
\endif

SELECT 'payment' AS fuente, count(*) AS filas FROM public.payment
UNION ALL
SELECT 'rental', count(*) FROM public.rental
UNION ALL
SELECT 'store_expense', count(*) FROM public.store_expense
UNION ALL
SELECT 'audit_log', count(*) FROM public.audit_log
UNION ALL
SELECT 'mv_monthly_store_operating_result', count(*) FROM public.mv_monthly_store_operating_result
UNION ALL
SELECT 'mv_top_customers_by_revenue', count(*) FROM public.mv_top_customers_by_revenue
UNION ALL
SELECT 'mv_most_rented_films', count(*) FROM public.mv_most_rented_films;

ROLLBACK;
