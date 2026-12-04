DO $test$
DECLARE
    payment_total numeric;
    expense_total numeric;
    rental_total bigint;
BEGIN
    SELECT sum(amount) INTO payment_total FROM public.payment;
    SELECT sum(amount) INTO expense_total FROM public.store_expense;
    SELECT count(*) INTO rental_total FROM public.rental;

    IF payment_total IS DISTINCT FROM 67416.51
       OR expense_total IS DISTINCT FROM 93554.24
       OR (SELECT count(*) FROM public.vw_monthly_store_operating_result) <> 16
       OR (SELECT sum(total_revenue) FROM public.vw_monthly_store_operating_result) IS DISTINCT FROM payment_total
       OR (SELECT sum(total_expense) FROM public.vw_monthly_store_operating_result) IS DISTINCT FROM expense_total
       OR (SELECT sum(operating_result) FROM public.vw_monthly_store_operating_result)
          IS DISTINCT FROM payment_total - expense_total
    THEN
        RAISE EXCEPTION 'El resultado mensual no concilia con los pagos y gastos de origen';
    END IF;

    IF (SELECT count(*) FROM public.vw_monthly_store_operating_result
        WHERE month_ref = DATE '2022-08-01' AND total_revenue = 0 AND total_expense > 0) <> 2
    THEN
        RAISE EXCEPTION 'El resultado mensual dejó afuera gastos de agosto sin ingresos';
    END IF;

    IF (SELECT count(*) FROM public.vw_top_customers_by_revenue) <> 599
       OR (SELECT count(*) FROM public.vw_most_rented_films) <> 958
       OR (SELECT sum(total_revenue) FROM public.vw_top_customers_by_revenue) IS DISTINCT FROM payment_total
       OR (SELECT sum(total_payments) FROM public.vw_top_customers_by_revenue) <>
          (SELECT count(*) FROM public.payment)
       OR (SELECT sum(total_rentals) FROM public.vw_most_rented_films) IS DISTINCT FROM rental_total::numeric
    THEN
        RAISE EXCEPTION 'Los rankings no concilian con los totales de su base';
    END IF;

    IF EXISTS ((TABLE public.vw_monthly_store_operating_result EXCEPT ALL TABLE public.mv_monthly_store_operating_result)
               UNION ALL (TABLE public.mv_monthly_store_operating_result EXCEPT ALL TABLE public.vw_monthly_store_operating_result))
       OR EXISTS ((TABLE public.vw_top_customers_by_revenue EXCEPT ALL TABLE public.mv_top_customers_by_revenue)
                  UNION ALL (TABLE public.mv_top_customers_by_revenue EXCEPT ALL TABLE public.vw_top_customers_by_revenue))
       OR EXISTS ((TABLE public.vw_most_rented_films EXCEPT ALL TABLE public.mv_most_rented_films)
                  UNION ALL (TABLE public.mv_most_rented_films EXCEPT ALL TABLE public.vw_most_rented_films))
    THEN
        RAISE EXCEPTION 'Las tres vistas materializadas deben coincidir con las vistas al instalar';
    END IF;
END
$test$;

DO $test$
DECLARE
    fixture record;
    april_revenue numeric;
    may_revenue numeric;
BEGIN
    SELECT p.customer_id, p.staff_id, p.rental_id, i.store_id
    INTO STRICT fixture
    FROM public.payment p
    JOIN public.rental r ON r.rental_id = p.rental_id
    JOIN public.inventory i ON i.inventory_id = r.inventory_id
    ORDER BY p.payment_date, p.payment_id
    LIMIT 1;

    SELECT total_revenue INTO STRICT april_revenue
    FROM public.vw_monthly_store_operating_result
    WHERE store_id = fixture.store_id AND month_ref = DATE '2022-04-01';

    SELECT total_revenue INTO STRICT may_revenue
    FROM public.vw_monthly_store_operating_result
    WHERE store_id = fixture.store_id AND month_ref = DATE '2022-05-01';

    INSERT INTO public.payment (customer_id, staff_id, rental_id, amount, payment_date)
    VALUES (fixture.customer_id, fixture.staff_id, fixture.rental_id, 1.35, TIMESTAMPTZ '2022-05-01 01:00:00+00');

    IF (SELECT total_revenue FROM public.vw_monthly_store_operating_result
        WHERE store_id = fixture.store_id AND month_ref = DATE '2022-04-01')
        IS DISTINCT FROM april_revenue + 1.35
       OR (SELECT total_revenue FROM public.vw_monthly_store_operating_result
           WHERE store_id = fixture.store_id AND month_ref = DATE '2022-05-01')
           IS DISTINCT FROM may_revenue
       OR (SELECT total_revenue FROM public.mv_monthly_store_operating_result
           WHERE store_id = fixture.store_id AND month_ref = DATE '2022-04-01')
           IS DISTINCT FROM april_revenue
    THEN
        RAISE EXCEPTION 'La fecha de negocio de Mendoza o el estado previo al refresh son incorrectos';
    END IF;
END
$test$;

\ir ../sql/refresh_reporting.sql

DO $test$
BEGIN
    IF EXISTS ((TABLE public.vw_monthly_store_operating_result EXCEPT ALL TABLE public.mv_monthly_store_operating_result)
               UNION ALL (TABLE public.mv_monthly_store_operating_result EXCEPT ALL TABLE public.vw_monthly_store_operating_result))
       OR EXISTS ((TABLE public.vw_top_customers_by_revenue EXCEPT ALL TABLE public.mv_top_customers_by_revenue)
                  UNION ALL (TABLE public.mv_top_customers_by_revenue EXCEPT ALL TABLE public.vw_top_customers_by_revenue))
       OR EXISTS ((TABLE public.vw_most_rented_films EXCEPT ALL TABLE public.mv_most_rented_films)
                  UNION ALL (TABLE public.mv_most_rented_films EXCEPT ALL TABLE public.vw_most_rented_films))
    THEN
        RAISE EXCEPTION 'El refresh no volvió a conciliar las tres vistas materializadas';
    END IF;
END
$test$;
