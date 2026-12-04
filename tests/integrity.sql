DO $test$
BEGIN
    BEGIN
        INSERT INTO public.store_expense (store_id, expense_date, category, amount)
        VALUES (1, DATE '2022-01-01', 'test', 0);
        RAISE EXCEPTION 'Se aceptó un gasto de importe cero';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO public.store_expense (store_id, expense_date, category, amount)
        VALUES (1, DATE '2022-01-01', 'test', 'NaN'::numeric);
        RAISE EXCEPTION 'Se aceptó un gasto cuyo importe no es un número';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO public.store_expense (store_id, expense_date, category, amount)
        VALUES (1, DATE '2022-01-01', '   ', 10);
        RAISE EXCEPTION 'Se aceptó una categoría vacía';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO public.store_expense (store_id, expense_date, category, amount)
        VALUES (2147483647, DATE '2022-01-01', 'test', 10);
        RAISE EXCEPTION 'Se aceptó un gasto para una tienda inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO public.film_acquisition_cost (film_id, acquisition_date, cost_amount, currency_code, vendor_name)
        VALUES (1, DATE '2090-01-01', 10, 'uSd', 'Proveedor de prueba');
        RAISE EXCEPTION 'Se aceptó una moneda con formato inválido';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO public.film_acquisition_cost (film_id, acquisition_date, cost_amount, currency_code, vendor_name)
        SELECT film_id, acquisition_date, cost_amount, currency_code, vendor_name
        FROM public.film_acquisition_cost
        ORDER BY acquisition_cost_id
        LIMIT 1;
        RAISE EXCEPTION 'Se aceptó la misma adquisición dos veces';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    INSERT INTO public.film_acquisition_cost (film_id, acquisition_date, cost_amount, currency_code, vendor_name)
    VALUES (1, DATE '2090-02-01', 10, 'USD', NULL);

    BEGIN
        INSERT INTO public.film_acquisition_cost (film_id, acquisition_date, cost_amount, currency_code, vendor_name)
        VALUES (1, DATE '2090-02-01', 10, 'USD', NULL);
        RAISE EXCEPTION 'Se aceptó la misma adquisición dos veces con proveedor nulo';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    DELETE FROM public.film_acquisition_cost WHERE film_id = 1 AND acquisition_date = DATE '2090-02-01';

    BEGIN
        INSERT INTO public.staff_scope (staff_id, store_id, valid_from, valid_to)
        VALUES (1, 2, DATE '2070-02-01', DATE '2070-01-01');
        RAISE EXCEPTION 'Se aceptó un alcance temporal invertido';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO public.staff_scope (staff_id, store_id, scope_type, valid_from, valid_to)
        VALUES (1, 2, 'global', DATE '2070-01-01', DATE '2070-02-01');
        RAISE EXCEPTION 'Se aceptó un tipo de alcance sin política de acceso';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    INSERT INTO public.staff_scope (staff_id, store_id, valid_from, valid_to) VALUES
        (1, 2, DATE '2070-01-01', DATE '2070-01-15'),
        (1, 2, DATE '2070-01-16', DATE '2070-01-31');

    BEGIN
        INSERT INTO public.staff_scope (staff_id, store_id, valid_from, valid_to)
        VALUES (1, 2, DATE '2070-01-31', DATE '2070-02-01');
        RAISE EXCEPTION 'Se aceptó un día compartido entre alcances inclusivos';
    EXCEPTION WHEN exclusion_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO public.staff_scope (staff_id, store_id, valid_from, valid_to)
        VALUES (1, 1, DATE '2090-01-01', NULL);
        RAISE EXCEPTION 'Se aceptó un alcance sobre otro con extremo abierto';
    EXCEPTION WHEN exclusion_violation THEN NULL;
    END;

    DELETE FROM public.staff_scope
    WHERE staff_id = 1 AND store_id = 2 AND valid_from IN (DATE '2070-01-01', DATE '2070-01-16');
END
$test$;
