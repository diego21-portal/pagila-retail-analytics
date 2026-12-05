DO $test$
BEGIN
    IF (SELECT count(*) FROM public.store_expense) <> 80
       OR (SELECT count(*) FROM public.film_acquisition_cost) <> 60
       OR (SELECT count(*) FROM public.staff_scope) <> 2
    THEN
        RAISE EXCEPTION 'La carga de negocio requiere 80 gastos, 60 adquisiciones y 2 alcances';
    END IF;
END
$test$;

CREATE TEMP TABLE seed_expenses_before ON COMMIT DROP AS TABLE public.store_expense;
CREATE TEMP TABLE seed_costs_before ON COMMIT DROP AS TABLE public.film_acquisition_cost;
CREATE TEMP TABLE seed_scopes_before ON COMMIT DROP AS TABLE public.staff_scope;
CREATE TEMP TABLE seed_audit_before ON COMMIT DROP AS TABLE public.audit_log;

\ir ../seed/extra_business_data.sql

DO $test$
BEGIN
    IF EXISTS ((TABLE public.store_expense EXCEPT ALL TABLE seed_expenses_before)
               UNION ALL (TABLE seed_expenses_before EXCEPT ALL TABLE public.store_expense))
       OR EXISTS ((TABLE public.film_acquisition_cost EXCEPT ALL TABLE seed_costs_before)
                  UNION ALL (TABLE seed_costs_before EXCEPT ALL TABLE public.film_acquisition_cost))
       OR EXISTS ((TABLE public.staff_scope EXCEPT ALL TABLE seed_scopes_before)
                  UNION ALL (TABLE seed_scopes_before EXCEPT ALL TABLE public.staff_scope))
       OR EXISTS ((TABLE public.audit_log EXCEPT ALL TABLE seed_audit_before)
                  UNION ALL (TABLE seed_audit_before EXCEPT ALL TABLE public.audit_log))
    THEN
        RAISE EXCEPTION 'Repetir la carga alteró el contenido de negocio o generó auditoría adicional';
    END IF;
END
$test$;
