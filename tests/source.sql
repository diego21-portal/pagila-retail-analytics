DO $test$
DECLARE
    fixture_counts bigint[];
    payment_partition regclass;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM public.portfolio_install WHERE version = 2) THEN
        RAISE EXCEPTION 'No se encontró el marcador de instalación versión 2';
    END IF;

    SELECT ARRAY[
        (SELECT count(*) FROM public.actor),
        (SELECT count(*) FROM public.film),
        (SELECT count(*) FROM public.customer),
        (SELECT count(*) FROM public.inventory),
        (SELECT count(*) FROM public.rental),
        (SELECT count(*) FROM public.payment),
        (SELECT count(*) FROM public.store),
        (SELECT count(*) FROM public.staff),
        (SELECT count(*) FROM public.film_category)
    ] INTO fixture_counts;

    IF fixture_counts IS DISTINCT FROM
        ARRAY[200, 1000, 599, 4581, 16044, 16049, 2, 2, 1000]::bigint[]
    THEN
        RAISE EXCEPTION 'Conteos de Pagila canónico inesperados: %', fixture_counts;
    END IF;

    IF (SELECT sum(total_sales) FROM public.rental_by_category)
       IS DISTINCT FROM (SELECT sum(amount) FROM public.payment)
    THEN
        RAISE EXCEPTION 'La vista heredada por categoría debe estar poblada y conciliar';
    END IF;

    BEGIN
        UPDATE public.store SET manager_staff_id = 32000 WHERE store_id = 1;
        RAISE EXCEPTION 'Se aceptó un gerente inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO public.payment (customer_id, staff_id, rental_id, amount, payment_date)
        SELECT p.customer_id, p.staff_id, p.rental_id, p.amount, TIMESTAMPTZ '2022-07-15 12:00:00+00'
        FROM public.payment p
        ORDER BY p.payment_date, p.payment_id
        LIMIT 1
        RETURNING tableoid::regclass INTO payment_partition;

        IF payment_partition IS DISTINCT FROM 'public.payment_p2022_07'::regclass THEN
            RAISE EXCEPTION 'El pago de julio se dirigió a %', payment_partition;
        END IF;

        INSERT INTO public.payment (customer_id, staff_id, rental_id, amount, payment_date)
        SELECT p.customer_id, p.staff_id, p.rental_id, p.amount, TIMESTAMPTZ '2022-08-01 00:00:00+00'
        FROM public.payment p
        ORDER BY p.payment_date, p.payment_id
        LIMIT 1;
        RAISE EXCEPTION 'La fixture histórica aceptó un pago fuera de enero–julio 2022';
    EXCEPTION WHEN check_violation THEN
        IF payment_partition IS DISTINCT FROM 'public.payment_p2022_07'::regclass THEN
            RAISE;
        END IF;
    END;

    BEGIN
        INSERT INTO public.payment (customer_id, staff_id, rental_id, amount, payment_date)
        SELECT 2147483647, p.staff_id, p.rental_id, p.amount, TIMESTAMPTZ '2022-07-15 12:00:00+00'
        FROM public.payment p
        ORDER BY p.payment_date, p.payment_id
        LIMIT 1;
        RAISE EXCEPTION 'La partición de julio aceptó un cliente inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO public.payment (customer_id, staff_id, rental_id, amount, payment_date)
        SELECT p.customer_id, 2147483647, p.rental_id, p.amount, TIMESTAMPTZ '2022-07-15 12:00:00+00'
        FROM public.payment p
        ORDER BY p.payment_date, p.payment_id
        LIMIT 1;
        RAISE EXCEPTION 'La partición de julio aceptó un empleado inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO public.payment (customer_id, staff_id, rental_id, amount, payment_date)
        SELECT p.customer_id, p.staff_id, 2147483647, p.amount, TIMESTAMPTZ '2022-07-15 12:00:00+00'
        FROM public.payment p
        ORDER BY p.payment_date, p.payment_id
        LIMIT 1;
        RAISE EXCEPTION 'La partición de julio aceptó un alquiler inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
END
$test$;
