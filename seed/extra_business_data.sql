BEGIN;

-- =========================================================
-- 1) GASTOS OPERATIVOS PARA 2 SUCURSALES - ULTIMOS 6 MESES
-- =========================================================
WITH month_series AS (
    SELECT generate_series(
        date_trunc('month', CURRENT_DATE) - interval '5 months',
        date_trunc('month', CURRENT_DATE),
        interval '1 month'
    )::date AS month_ref
),
expense_templates AS (
    SELECT *
    FROM (VALUES
        ('rent',        1800.00::numeric,  2),
        ('utilities',    420.00::numeric, 10),
        ('maintenance',  260.00::numeric, 18),
        ('marketing',    350.00::numeric, 22),
        ('payroll',     2400.00::numeric, 26)
    ) AS t(category, base_amount, day_offset)
),
candidate_rows AS (
    SELECT
        s.store_id,
        (m.month_ref + make_interval(days => e.day_offset))::date AS expense_date,
        e.category,
        ROUND(
            (
                e.base_amount
                * (1 + ((s.store_id - 1) * 0.08))
                * (1 + ((EXTRACT(MONTH FROM m.month_ref)::numeric % 4) / 20.0))
            )::numeric,
            2
        ) AS amount,
        format(
            'Seeded %s expense for store %s - %s',
            e.category,
            s.store_id,
            to_char(m.month_ref, 'YYYY-MM')
        ) AS description
    FROM (VALUES (1), (2)) AS s(store_id)
    CROSS JOIN month_series m
    CROSS JOIN expense_templates e
)
INSERT INTO store_expense (
    store_id,
    expense_date,
    category,
    amount,
    description
)
SELECT
    c.store_id,
    c.expense_date,
    c.category,
    c.amount,
    c.description
FROM candidate_rows c
WHERE NOT EXISTS (
    SELECT 1
    FROM store_expense se
    WHERE se.store_id = c.store_id
      AND se.expense_date = c.expense_date
      AND se.category = c.category
      AND se.description = c.description
);

-- =========================================================
-- 2) COSTOS DE ADQUISICION / LICENCIA PARA LAS PRIMERAS 60 FILMS
-- =========================================================
INSERT INTO film_acquisition_cost (
    film_id,
    acquisition_date,
    cost_amount,
    currency_code,
    vendor_name
)
SELECT
    f.film_id,
    (DATE '2025-01-15' + ((f.film_id % 6) * interval '10 days'))::date AS acquisition_date,
    ROUND((25 + (f.film_id % 20) * 3.5)::numeric, 2) AS cost_amount,
    'USD' AS currency_code,
    CASE
        WHEN f.film_id % 3 = 0 THEN 'Warner Seed Distribution'
        WHEN f.film_id % 3 = 1 THEN 'Universal Seed Licensing'
        ELSE 'Independent Seed Studio'
    END AS vendor_name
FROM film f
WHERE f.film_id <= 60
ON CONFLICT ON CONSTRAINT uq_film_acquisition_cost_business_key
DO NOTHING;

-- =========================================================
-- 3) STAFF_SCOPE BASICO PARA DEMO
-- =========================================================
INSERT INTO staff_scope (
    staff_id,
    store_id,
    scope_type,
    valid_from,
    valid_to
)
SELECT
    s.staff_id,
    s.store_id,
    'store',
    DATE '2025-01-01',
    NULL
FROM staff s
ON CONFLICT ON CONSTRAINT uq_staff_scope_assignment
DO NOTHING;

COMMIT;