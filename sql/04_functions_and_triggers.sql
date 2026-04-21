BEGIN;

-- =========================================================
-- 1) FUNCIÓN GENÉRICA DE AUDITORÍA
-- =========================================================
CREATE OR REPLACE FUNCTION fn_audit_generic()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_record_pk text;
BEGIN
    -- Intento simple de guardar el PK lógico como texto
    IF TG_OP = 'INSERT' THEN
        v_record_pk := COALESCE(
            NEW.expense_id::text,
            NEW.acquisition_cost_id::text,
            NEW.staff_scope_id::text
        );

        INSERT INTO audit_log (
            table_name,
            operation_type,
            record_pk,
            changed_by,
            changed_at,
            old_data,
            new_data
        )
        VALUES (
            TG_TABLE_NAME,
            TG_OP,
            v_record_pk,
            current_user,
            CURRENT_TIMESTAMP,
            NULL,
            row_to_json(NEW)::text
        );

        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        v_record_pk := COALESCE(
            NEW.expense_id::text,
            NEW.acquisition_cost_id::text,
            NEW.staff_scope_id::text
        );

        INSERT INTO audit_log (
            table_name,
            operation_type,
            record_pk,
            changed_by,
            changed_at,
            old_data,
            new_data
        )
        VALUES (
            TG_TABLE_NAME,
            TG_OP,
            v_record_pk,
            current_user,
            CURRENT_TIMESTAMP,
            row_to_json(OLD)::text,
            row_to_json(NEW)::text
        );

        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        v_record_pk := COALESCE(
            OLD.expense_id::text,
            OLD.acquisition_cost_id::text,
            OLD.staff_scope_id::text
        );

        INSERT INTO audit_log (
            table_name,
            operation_type,
            record_pk,
            changed_by,
            changed_at,
            old_data,
            new_data
        )
        VALUES (
            TG_TABLE_NAME,
            TG_OP,
            v_record_pk,
            current_user,
            CURRENT_TIMESTAMP,
            row_to_json(OLD)::text,
            NULL
        );

        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;

-- =========================================================
-- 2) VALIDACIÓN DE SOLAPAMIENTO EN STAFF_SCOPE
-- =========================================================
CREATE OR REPLACE FUNCTION fn_validate_staff_scope_overlap()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM staff_scope s
        WHERE s.staff_id = NEW.staff_id
          AND s.store_id = NEW.store_id
          AND s.staff_scope_id <> COALESCE(NEW.staff_scope_id, -1)
          AND daterange(s.valid_from, COALESCE(s.valid_to, DATE '9999-12-31'), '[]')
              && daterange(NEW.valid_from, COALESCE(NEW.valid_to, DATE '9999-12-31'), '[]')
    ) THEN
        RAISE EXCEPTION 'Ya existe un staff_scope superpuesto para staff_id %, store_id %',
            NEW.staff_id, NEW.store_id;
    END IF;

    RETURN NEW;
END;
$$;

-- =========================================================
-- 3) TRIGGERS DE AUDITORÍA
-- =========================================================
DROP TRIGGER IF EXISTS trg_audit_store_expense ON store_expense;
CREATE TRIGGER trg_audit_store_expense
AFTER INSERT OR UPDATE OR DELETE ON store_expense
FOR EACH ROW
EXECUTE FUNCTION fn_audit_generic();

DROP TRIGGER IF EXISTS trg_audit_film_acquisition_cost ON film_acquisition_cost;
CREATE TRIGGER trg_audit_film_acquisition_cost
AFTER INSERT OR UPDATE OR DELETE ON film_acquisition_cost
FOR EACH ROW
EXECUTE FUNCTION fn_audit_generic();

DROP TRIGGER IF EXISTS trg_audit_staff_scope ON staff_scope;
CREATE TRIGGER trg_audit_staff_scope
AFTER INSERT OR UPDATE OR DELETE ON staff_scope
FOR EACH ROW
EXECUTE FUNCTION fn_audit_generic();

-- =========================================================
-- 4) TRIGGER DE VALIDACIÓN DE NEGOCIO
-- =========================================================
DROP TRIGGER IF EXISTS trg_validate_staff_scope_overlap ON staff_scope;
CREATE TRIGGER trg_validate_staff_scope_overlap
BEFORE INSERT OR UPDATE ON staff_scope
FOR EACH ROW
EXECUTE FUNCTION fn_validate_staff_scope_overlap();

COMMIT;