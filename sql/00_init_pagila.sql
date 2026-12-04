-- Restore the canonical two-store Pagila fixture without editing upstream files.
\ir pagila_source/pagila-schema.sql
\ir pagila_source/pagila-insert-data.sql

-- The dumps change session settings for the restore.
SET LOCAL search_path = public, pg_catalog;
SET LOCAL check_function_bodies = on;
SET LOCAL row_security = on;
SET LOCAL client_min_messages = notice;
SET LOCAL TIME ZONE 'America/Argentina/Mendoza';

-- The vendor grants CREATE in public. Remove it and keep the inherited
-- routines outside the application interface.
REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;
ALTER FUNCTION public.rewards_report(integer, numeric) SECURITY INVOKER;
ALTER FUNCTION public.rewards_report(integer, numeric)
    SET search_path = pg_catalog, public, pg_temp;
ALTER FUNCTION public.last_day(timestamptz) STABLE;
COMMENT ON FUNCTION public.get_customer_balance(integer, timestamptz) IS
    'Rutina heredada de Pagila conservada como referencia. Fuera de la interfaz del proyecto.';

-- Jan–Jun originally enforce these FK locally. Define them once on the
-- partitioned table so July and any future partitions enforce them too.
DO $$
DECLARE
    child_fk record;
BEGIN
    FOR child_fk IN
        SELECT c.conrelid::regclass AS relation_name, c.conname
        FROM pg_catalog.pg_constraint AS c
        JOIN pg_catalog.pg_inherits AS i ON i.inhrelid = c.conrelid
        WHERE i.inhparent = 'public.payment'::regclass
          AND c.contype = 'f'
          AND c.conparentid = 0
    LOOP
        EXECUTE format('ALTER TABLE %s DROP CONSTRAINT %I',
                       child_fk.relation_name, child_fk.conname);
    END LOOP;
END
$$;

ALTER TABLE public.payment
    ADD CONSTRAINT payment_customer_fk
        FOREIGN KEY (customer_id) REFERENCES public.customer(customer_id),
    ADD CONSTRAINT payment_rental_fk
        FOREIGN KEY (rental_id) REFERENCES public.rental(rental_id),
    ADD CONSTRAINT payment_staff_fk
        FOREIGN KEY (staff_id) REFERENCES public.staff(staff_id);

ALTER TABLE public.store
    ADD CONSTRAINT store_manager_staff_fk
        FOREIGN KEY (manager_staff_id) REFERENCES public.staff(staff_id);

REFRESH MATERIALIZED VIEW public.rental_by_category;

DO $$
BEGIN
    IF (SELECT count(*) FROM public.actor) <> 200
       OR (SELECT count(*) FROM public.film) <> 1000
       OR (SELECT count(*) FROM public.customer) <> 599
       OR (SELECT count(*) FROM public.inventory) <> 4581
       OR (SELECT count(*) FROM public.rental) <> 16044
       OR (SELECT count(*) FROM public.payment) <> 16049
       OR (SELECT count(*) FROM public.store) <> 2
       OR (SELECT count(*) FROM public.staff) <> 2 THEN
        RAISE EXCEPTION 'La carga de Pagila no coincide con el conjunto canónico';
    END IF;
END
$$;
