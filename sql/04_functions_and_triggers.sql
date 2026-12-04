-- El argumento del trigger identifica la columna primaria de su tabla.
CREATE FUNCTION public.fn_audit_generic()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $function$
DECLARE
    previous_row jsonb;
    next_row jsonb;
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        previous_row := to_jsonb(OLD);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        next_row := to_jsonb(NEW);
    END IF;

    INSERT INTO public.audit_log (
        table_name, operation_type, record_pk, changed_by, old_data, new_data
    )
    VALUES (
        TG_TABLE_NAME,
        TG_OP,
        COALESCE(next_row, previous_row) ->> TG_ARGV[0],
        SESSION_USER,
        previous_row,
        next_row
    );

    RETURN NULL;
END;
$function$;

ALTER FUNCTION public.fn_audit_generic() OWNER TO pagila_audit_writer;
REVOKE ALL ON FUNCTION public.fn_audit_generic() FROM PUBLIC;

CREATE TRIGGER trg_audit_store_expense
AFTER INSERT OR UPDATE OR DELETE ON public.store_expense
FOR EACH ROW EXECUTE FUNCTION public.fn_audit_generic('expense_id');

CREATE TRIGGER trg_audit_film_acquisition_cost
AFTER INSERT OR UPDATE OR DELETE ON public.film_acquisition_cost
FOR EACH ROW EXECUTE FUNCTION public.fn_audit_generic('acquisition_cost_id');

CREATE TRIGGER trg_audit_staff_scope
AFTER INSERT OR UPDATE OR DELETE ON public.staff_scope
FOR EACH ROW EXECUTE FUNCTION public.fn_audit_generic('staff_scope_id');

CREATE TRIGGER trg_audit_staff_db_identity
AFTER INSERT OR UPDATE OR DELETE ON public.staff_db_identity
FOR EACH ROW EXECUTE FUNCTION public.fn_audit_generic('login_role');
