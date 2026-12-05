DO $roles$
DECLARE
    role_name text;
    existing_role record;
BEGIN
    FOREACH role_name IN ARRAY ARRAY[
        'app_admin', 'app_manager', 'app_analyst',
        'pagila_scope_reader', 'pagila_audit_writer', 'pagila_audit_maintainer'
    ] LOOP
        SELECT rolcanlogin, rolsuper, rolbypassrls
        INTO existing_role
        FROM pg_catalog.pg_roles
        WHERE rolname = role_name;

        IF NOT FOUND THEN
            EXECUTE format('CREATE ROLE %I NOLOGIN NOSUPERUSER NOBYPASSRLS', role_name);
        ELSIF existing_role.rolcanlogin OR existing_role.rolsuper OR existing_role.rolbypassrls THEN
            RAISE EXCEPTION 'El rol % debe ser NOLOGIN, NOSUPERUSER y NOBYPASSRLS', role_name
                USING ERRCODE = '28000';
        END IF;
    END LOOP;
END;
$roles$;

REVOKE CREATE ON SCHEMA public FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.rewards_report(integer, numeric) FROM PUBLIC;

GRANT USAGE ON SCHEMA public TO app_admin, app_manager, app_analyst,
    pagila_scope_reader, pagila_audit_writer, pagila_audit_maintainer;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
    public.store_expense, public.film_acquisition_cost, public.staff_scope, public.staff_db_identity
TO app_admin;

GRANT SELECT, DELETE ON TABLE public.store_expense TO app_manager;
GRANT INSERT (store_id, expense_date, category, amount, description),
      UPDATE (store_id, expense_date, category, amount, description)
ON TABLE public.store_expense TO app_manager;

GRANT SELECT ON TABLE public.store_expense, public.film_acquisition_cost TO app_analyst;

GRANT SELECT ON TABLE public.staff_scope, public.staff_db_identity TO pagila_scope_reader;
GRANT SELECT (staff_id, active) ON TABLE public.staff TO pagila_scope_reader;

-- Usa el rol de conexión, incluso cuando la sesión cambia de rol con SET ROLE.
CREATE FUNCTION public.can_manage_store(p_store_id integer)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
BEGIN ATOMIC
    SELECT EXISTS (
        SELECT 1
        FROM public.staff_db_identity AS mapping
        JOIN public.staff AS staff USING (staff_id)
        JOIN public.staff_scope AS scope USING (staff_id)
        WHERE mapping.login_role = to_regrole(quote_ident(SESSION_USER))
          AND staff.active
          AND scope.store_id = p_store_id
          AND daterange(scope.valid_from, scope.valid_to, '[]')
              @> ((CURRENT_TIMESTAMP AT TIME ZONE 'UTC')::date)
    );
END;

ALTER FUNCTION public.can_manage_store(integer) OWNER TO pagila_scope_reader;
REVOKE ALL ON FUNCTION public.can_manage_store(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.can_manage_store(integer) TO app_manager;

ALTER TABLE public.store_expense ENABLE ROW LEVEL SECURITY;

CREATE POLICY store_expense_admin_all
ON public.store_expense TO app_admin
USING (true) WITH CHECK (true);

CREATE POLICY store_expense_analyst_read
ON public.store_expense FOR SELECT TO app_analyst
USING (true);

CREATE POLICY store_expense_manager_scoped
ON public.store_expense TO app_manager
USING (public.can_manage_store(store_id))
WITH CHECK (public.can_manage_store(store_id));
