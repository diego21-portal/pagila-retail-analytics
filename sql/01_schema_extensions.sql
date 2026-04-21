BEGIN;

-- ========================================
-- 1) Gastos operativos por sucursal
-- ========================================
CREATE TABLE store_expense (
    expense_id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    store_id              integer NOT NULL,
    expense_date          date NOT NULL,
    category              varchar(50) NOT NULL,
    amount                numeric(12,2) NOT NULL,
    description           text,
    created_at            timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE store_expense IS 'Gastos operativos registrados por sucursal.';
COMMENT ON COLUMN store_expense.category IS 'Categoría del gasto: rent, utilities, maintenance, marketing, etc.';

-- ========================================
-- 2) Costo de adquisición/licencia por película
-- ========================================
CREATE TABLE film_acquisition_cost (
    acquisition_cost_id   bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    film_id               integer NOT NULL,
    acquisition_date      date NOT NULL,
    cost_amount           numeric(12,2) NOT NULL,
    currency_code         char(3) NOT NULL DEFAULT 'USD',
    vendor_name           varchar(100),
    created_at            timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE film_acquisition_cost IS 'Costos de adquisición o licencia asociados a películas.';

-- ========================================
-- 3) Alcance operativo del staff
-- ========================================
CREATE TABLE staff_scope (
    staff_scope_id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    staff_id              integer NOT NULL,
    store_id              integer NOT NULL,
    scope_type            varchar(30) NOT NULL DEFAULT 'store',
    valid_from            date NOT NULL DEFAULT CURRENT_DATE,
    valid_to              date,
    created_at            timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE staff_scope IS 'Define qué sucursal puede administrar o consultar cada miembro del staff.';

-- ========================================
-- 4) Auditoría genérica
-- ========================================
CREATE TABLE audit_log (
    audit_id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    table_name            varchar(100) NOT NULL,
    operation_type        varchar(10) NOT NULL,
    record_pk             text,
    changed_by            varchar(100) NOT NULL,
    changed_at            timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
    old_data              text,
    new_data              text
);

COMMENT ON TABLE audit_log IS 'Registro genérico de auditoría para operaciones INSERT, UPDATE y DELETE.';

COMMIT;