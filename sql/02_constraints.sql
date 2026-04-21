BEGIN;

-- ========================================
-- STORE_EXPENSE
-- ========================================
ALTER TABLE store_expense
    ADD CONSTRAINT fk_store_expense_store
        FOREIGN KEY (store_id)
        REFERENCES store(store_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    ADD CONSTRAINT chk_store_expense_amount_positive
        CHECK (amount > 0),

    ADD CONSTRAINT chk_store_expense_category_not_blank
        CHECK (btrim(category) <> '');

-- ========================================
-- FILM_ACQUISITION_COST
-- ========================================
ALTER TABLE film_acquisition_cost
    ADD CONSTRAINT fk_film_acquisition_cost_film
        FOREIGN KEY (film_id)
        REFERENCES film(film_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    ADD CONSTRAINT chk_film_acquisition_cost_amount_positive
        CHECK (cost_amount > 0),

    ADD CONSTRAINT chk_film_acquisition_cost_currency_format
        CHECK (currency_code ~ '^[A-Z]{3}$');

-- Evita duplicar el mismo costo cargado para la misma película,
-- fecha y proveedor.
ALTER TABLE film_acquisition_cost
    ADD CONSTRAINT uq_film_acquisition_cost_business_key
        UNIQUE (film_id, acquisition_date, vendor_name);

-- ========================================
-- STAFF_SCOPE
-- ========================================
ALTER TABLE staff_scope
    ADD CONSTRAINT fk_staff_scope_staff
        FOREIGN KEY (staff_id)
        REFERENCES staff(staff_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    ADD CONSTRAINT fk_staff_scope_store
        FOREIGN KEY (store_id)
        REFERENCES store(store_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    ADD CONSTRAINT chk_staff_scope_type_valid
        CHECK (scope_type IN ('store', 'regional', 'global')),

    ADD CONSTRAINT chk_staff_scope_valid_dates
        CHECK (valid_to IS NULL OR valid_to >= valid_from),

    ADD CONSTRAINT uq_staff_scope_assignment
        UNIQUE (staff_id, store_id, valid_from);

-- ========================================
-- AUDIT_LOG
-- ========================================
ALTER TABLE audit_log
    ADD CONSTRAINT chk_audit_log_operation_type
        CHECK (operation_type IN ('INSERT', 'UPDATE', 'DELETE')),

    ADD CONSTRAINT chk_audit_log_table_name_not_blank
        CHECK (btrim(table_name) <> ''),

    ADD CONSTRAINT chk_audit_log_changed_by_not_blank
        CHECK (btrim(changed_by) <> '');

COMMIT;