CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA public;

ALTER TABLE public.store_expense
    ADD CONSTRAINT fk_store_expense_store
        FOREIGN KEY (store_id) REFERENCES public.store(store_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT chk_store_expense_amount_positive
        CHECK (amount > 0 AND amount <> 'NaN'::numeric),
    ADD CONSTRAINT chk_store_expense_category_format
        CHECK (category COLLATE "C" ~ '^[a-z][a-z0-9_]*$');

ALTER TABLE public.film_acquisition_cost
    ADD CONSTRAINT fk_film_acquisition_cost_film
        FOREIGN KEY (film_id) REFERENCES public.film(film_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT chk_film_acquisition_cost_amount_positive
        CHECK (cost_amount > 0 AND cost_amount <> 'NaN'::numeric),
    ADD CONSTRAINT chk_film_acquisition_cost_currency_format
        CHECK (currency_code COLLATE "C" ~ '^[A-Z]{3}$'),
    ADD CONSTRAINT chk_film_acquisition_cost_vendor_format
        CHECK (vendor_name IS NULL OR vendor_name !~ '^[[:space:]]|[[:space:]]$'
               AND vendor_name <> ''),
    ADD CONSTRAINT uq_film_acquisition_cost_business_key
        UNIQUE NULLS NOT DISTINCT (film_id, acquisition_date, vendor_name);

ALTER TABLE public.staff_scope
    ADD CONSTRAINT fk_staff_scope_staff
        FOREIGN KEY (staff_id) REFERENCES public.staff(staff_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT fk_staff_scope_store
        FOREIGN KEY (store_id) REFERENCES public.store(store_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT chk_staff_scope_type
        CHECK (scope_type = 'store'),
    ADD CONSTRAINT chk_staff_scope_valid_dates
        CHECK (isfinite(valid_from)
               AND (valid_to IS NULL OR (isfinite(valid_to) AND valid_to >= valid_from))),
    ADD CONSTRAINT staff_scope_no_overlap
        EXCLUDE USING gist (
            staff_id WITH =,
            store_id WITH =,
            daterange(valid_from, valid_to, '[]') WITH &&
        );

ALTER TABLE public.staff_db_identity
    ADD CONSTRAINT fk_staff_db_identity_staff
        FOREIGN KEY (staff_id) REFERENCES public.staff(staff_id)
        ON UPDATE CASCADE ON DELETE RESTRICT;
