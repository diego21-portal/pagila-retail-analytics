CREATE ROLE portfolio_test_manager_1 NOLOGIN;
CREATE ROLE portfolio_test_manager_2 NOLOGIN;
CREATE ROLE portfolio_test_manager_no_identity NOLOGIN;
CREATE ROLE portfolio_test_analyst NOLOGIN;
CREATE ROLE portfolio_test_admin NOLOGIN;

GRANT app_manager TO portfolio_test_manager_1, portfolio_test_manager_2, portfolio_test_manager_no_identity;
GRANT app_analyst TO portfolio_test_analyst;
GRANT app_admin TO portfolio_test_admin;

INSERT INTO public.staff_db_identity (login_role, staff_id) VALUES
    ('portfolio_test_manager_1', 1),
    ('portfolio_test_manager_2', 2);

INSERT INTO public.staff_scope (staff_id, store_id, valid_from, valid_to) VALUES
    (1, 2, CURRENT_DATE - 60, CURRENT_DATE - 30),
    (1, 2, CURRENT_DATE + 30, CURRENT_DATE + 60);

SET SESSION AUTHORIZATION portfolio_test_manager_1;

DO $test$
DECLARE
    fixture_expense_id bigint;
    affected_rows integer;
BEGIN
    IF (SELECT array_agg(DISTINCT store_id ORDER BY store_id) FROM public.store_expense)
       IS DISTINCT FROM ARRAY[1]
    THEN
        RAISE EXCEPTION 'Gerencia de tienda 1 debe ver solo sus gastos vigentes';
    END IF;

    INSERT INTO public.store_expense (store_id, expense_date, category, amount)
    VALUES (1, DATE '2022-01-01', 'test', 20) RETURNING expense_id INTO fixture_expense_id;

    UPDATE public.store_expense SET amount = 21 WHERE expense_id = fixture_expense_id;
    GET DIAGNOSTICS affected_rows = ROW_COUNT;
    IF affected_rows <> 1 THEN
        RAISE EXCEPTION 'Gerencia no pudo editar sus propios gastos';
    END IF;

    BEGIN
        INSERT INTO public.store_expense (store_id, expense_date, category, amount)
        VALUES (2, DATE '2022-01-01', 'test', 20);
        RAISE EXCEPTION 'Gerencia pudo cargar gastos de otra tienda';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    BEGIN
        UPDATE public.store_expense SET store_id = 2 WHERE expense_id = fixture_expense_id;
        RAISE EXCEPTION 'Gerencia pudo trasladar su gasto a una tienda ajena';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    UPDATE public.store_expense SET amount = 999 WHERE store_id = 2;
    GET DIAGNOSTICS affected_rows = ROW_COUNT;
    IF affected_rows <> 0 THEN
        RAISE EXCEPTION 'Gerencia pudo editar un gasto ajeno';
    END IF;

    DELETE FROM public.store_expense WHERE store_id = 2;
    GET DIAGNOSTICS affected_rows = ROW_COUNT;
    IF affected_rows <> 0 THEN
        RAISE EXCEPTION 'Gerencia pudo borrar un gasto ajeno';
    END IF;

    DELETE FROM public.store_expense WHERE expense_id = fixture_expense_id;
    GET DIAGNOSTICS affected_rows = ROW_COUNT;
    IF affected_rows <> 1 THEN
        RAISE EXCEPTION 'Gerencia no pudo borrar su propio gasto';
    END IF;

    BEGIN
        PERFORM 1 FROM public.vw_monthly_store_operating_result;
        RAISE EXCEPTION 'Gerencia pudo leer el reporte global';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    BEGIN
        PERFORM 1 FROM public.mv_monthly_store_operating_result;
        RAISE EXCEPTION 'Gerencia pudo leer la vista materializada global';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    BEGIN
        PERFORM 1 FROM public.staff;
        RAISE EXCEPTION 'Gerencia pudo leer registros base de personal';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$test$;

SET ROLE app_manager;

DO $test$
BEGIN
    IF (SELECT array_agg(DISTINCT store_id ORDER BY store_id) FROM public.store_expense)
       IS DISTINCT FROM ARRAY[1]
    THEN
        RAISE EXCEPTION 'Cambiar al rol funcional perdió la identidad de la sesión';
    END IF;
END
$test$;

RESET ROLE;
RESET SESSION AUTHORIZATION;

SET SESSION AUTHORIZATION portfolio_test_manager_2;

DO $test$
BEGIN
    IF (SELECT array_agg(DISTINCT store_id ORDER BY store_id) FROM public.store_expense)
       IS DISTINCT FROM ARRAY[2]
    THEN
        RAISE EXCEPTION 'Gerencia de tienda 2 debe ver exclusivamente sus gastos';
    END IF;
END
$test$;

RESET SESSION AUTHORIZATION;

SET SESSION AUTHORIZATION portfolio_test_manager_no_identity;

DO $test$
BEGIN
    IF EXISTS (SELECT FROM public.store_expense) THEN
        RAISE EXCEPTION 'Gerencia sin vínculo a personal obtuvo acceso';
    END IF;
END
$test$;

RESET SESSION AUTHORIZATION;

UPDATE public.staff SET active = false WHERE staff_id = 1;
SET SESSION AUTHORIZATION portfolio_test_manager_1;

DO $test$
BEGIN
    IF EXISTS (SELECT FROM public.store_expense) THEN
        RAISE EXCEPTION 'Un miembro de personal inactivo mantuvo acceso de gerencia';
    END IF;
END
$test$;

RESET SESSION AUTHORIZATION;
UPDATE public.staff SET active = true WHERE staff_id = 1;

SET SESSION AUTHORIZATION portfolio_test_analyst;

DO $test$
BEGIN
    IF (SELECT array_agg(DISTINCT store_id ORDER BY store_id) FROM public.store_expense)
       IS DISTINCT FROM ARRAY[1, 2]
       OR (SELECT count(*) FROM public.vw_monthly_store_operating_result) <> 16
       OR (SELECT count(*) FROM public.mv_monthly_store_operating_result) <> 16
    THEN
        RAISE EXCEPTION 'Análisis debe ver ambas tiendas y el reporte global';
    END IF;

    BEGIN
        INSERT INTO public.store_expense (store_id, expense_date, category, amount)
        VALUES (1, DATE '2022-01-01', 'test', 20);
        RAISE EXCEPTION 'Análisis obtuvo permiso de escritura';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    BEGIN
        PERFORM 1 FROM public.staff;
        RAISE EXCEPTION 'Análisis pudo leer registros base de personal';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    BEGIN
        PERFORM 1 FROM public.audit_log;
        RAISE EXCEPTION 'Análisis obtuvo acceso al registro de auditoría';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$test$;

RESET SESSION AUTHORIZATION;

SET SESSION AUTHORIZATION portfolio_test_admin;

DO $test$
DECLARE
    expense_id_fixture bigint;
    cost_id_fixture bigint;
    scope_id_fixture bigint;
BEGIN
    INSERT INTO public.store_expense (store_id, expense_date, category, amount)
    VALUES (2, DATE '2022-01-01', 'test', 10) RETURNING expense_id INTO expense_id_fixture;
    UPDATE public.store_expense SET amount = 11 WHERE expense_id = expense_id_fixture;
    DELETE FROM public.store_expense WHERE expense_id = expense_id_fixture;

    INSERT INTO public.film_acquisition_cost (film_id, acquisition_date, cost_amount, currency_code, vendor_name)
    VALUES (1, DATE '2080-02-01', 12, 'USD', 'Proveedor de prueba')
    RETURNING acquisition_cost_id INTO cost_id_fixture;
    UPDATE public.film_acquisition_cost SET cost_amount = 13 WHERE acquisition_cost_id = cost_id_fixture;
    DELETE FROM public.film_acquisition_cost WHERE acquisition_cost_id = cost_id_fixture;

    INSERT INTO public.staff_scope (staff_id, store_id, valid_from, valid_to)
    VALUES (2, 1, DATE '2080-02-01', DATE '2080-02-10') RETURNING staff_scope_id INTO scope_id_fixture;
    UPDATE public.staff_scope SET valid_to = DATE '2080-02-11' WHERE staff_scope_id = scope_id_fixture;
    DELETE FROM public.staff_scope WHERE staff_scope_id = scope_id_fixture;

    BEGIN
        INSERT INTO public.audit_log (table_name, operation_type, changed_by)
        VALUES ('test', 'INSERT', session_user);
        RAISE EXCEPTION 'Administración pudo escribir directamente en auditoría';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    BEGIN
        UPDATE public.audit_log SET record_pk = '123' WHERE false;
        RAISE EXCEPTION 'Administración obtuvo permiso para editar auditoría';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    BEGIN
        DELETE FROM public.audit_log WHERE false;
        RAISE EXCEPTION 'Administración obtuvo permiso para borrar auditoría';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$test$;

DO $test$
BEGIN
    IF (SELECT count(*) FROM public.audit_log WHERE changed_by = session_user) <> 9 THEN
        RAISE EXCEPTION 'Las tres operaciones por tabla deben generar exactamente nueve eventos con el login';
    END IF;

    IF EXISTS (
        WITH expected_tables (table_name, pk_field, updated_field, first_value, second_value) AS (
            VALUES
                ('store_expense', 'expense_id', 'amount', '10.00', '11.00'),
                ('film_acquisition_cost', 'acquisition_cost_id', 'cost_amount', '12.00', '13.00'),
                ('staff_scope', 'staff_scope_id', 'valid_to', '2080-02-10', '2080-02-11')
        ),
        expected_operations (operation_type) AS (VALUES ('INSERT'), ('UPDATE'), ('DELETE'))
        SELECT
        FROM expected_tables t
        CROSS JOIN expected_operations o
        LEFT JOIN public.audit_log a
          ON a.table_name = t.table_name AND a.operation_type = o.operation_type AND a.changed_by = session_user
        WHERE a.record_pk IS NULL
           OR (a.operation_type = 'INSERT' AND (
               a.old_data IS NOT NULL OR a.new_data ->> t.pk_field IS DISTINCT FROM a.record_pk
               OR a.new_data ->> t.updated_field IS DISTINCT FROM t.first_value))
           OR (a.operation_type = 'UPDATE' AND (
               a.old_data ->> t.pk_field IS DISTINCT FROM a.record_pk
               OR a.new_data ->> t.pk_field IS DISTINCT FROM a.record_pk
               OR a.old_data ->> t.updated_field IS DISTINCT FROM t.first_value
               OR a.new_data ->> t.updated_field IS DISTINCT FROM t.second_value))
           OR (a.operation_type = 'DELETE' AND (
               a.new_data IS NOT NULL OR a.old_data ->> t.pk_field IS DISTINCT FROM a.record_pk
               OR a.old_data ->> t.updated_field IS DISTINCT FROM t.second_value))
    ) THEN
        RAISE EXCEPTION 'La auditoría no conservó la PK, el actor o las imágenes JSONB correctas';
    END IF;
END
$test$;

SAVEPOINT audit_rollback;

INSERT INTO public.store_expense (store_id, expense_date, category, amount)
VALUES (2, DATE '2022-01-01', 'test', 42);

DO $test$
BEGIN
    IF (SELECT count(*) FROM public.audit_log WHERE changed_by = session_user) <> 10 THEN
        RAISE EXCEPTION 'La escritura válida no generó auditoría antes del rollback';
    END IF;
END
$test$;

ROLLBACK TO SAVEPOINT audit_rollback;
RELEASE SAVEPOINT audit_rollback;

DO $test$
BEGIN
    IF (SELECT count(*) FROM public.audit_log WHERE changed_by = session_user) <> 9
       OR EXISTS (SELECT FROM public.store_expense WHERE category = 'test' AND amount = 42)
    THEN
        RAISE EXCEPTION 'El rollback debe revertir tanto el cambio de negocio como el evento';
    END IF;
END
$test$;

RESET SESSION AUTHORIZATION;
