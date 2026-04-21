BEGIN;

-- =========================================================
-- 1) MIGRAR audit_log A TABLA PARTICIONADA POR changed_at
-- =========================================================
DO $$
DECLARE
    v_is_partitioned boolean;
BEGIN
    SELECT EXISTS (
        SELECT 1
        FROM pg_partitioned_table pt
        JOIN pg_class c
            ON c.oid = pt.partrelid
        JOIN pg_namespace n
            ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'audit_log'
    )
    INTO v_is_partitioned;

    IF NOT v_is_partitioned THEN
        IF EXISTS (
            SELECT 1
            FROM pg_class c
            JOIN pg_namespace n
                ON n.oid = c.relnamespace
            WHERE n.nspname = 'public'
              AND c.relname = 'audit_log'
        ) THEN
            IF EXISTS (
                SELECT 1
                FROM pg_class c
                JOIN pg_namespace n
                    ON n.oid = c.relnamespace
                WHERE n.nspname = 'public'
                  AND c.relname = 'audit_log_before_partitioning'
            ) THEN
                EXECUTE 'DROP TABLE public.audit_log_before_partitioning';
            END IF;

            EXECUTE 'ALTER TABLE public.audit_log RENAME TO audit_log_before_partitioning';
        END IF;

        EXECUTE $create_partitioned$
            CREATE TABLE public.audit_log (
                audit_id       bigint GENERATED ALWAYS AS IDENTITY,
                table_name     varchar(100) NOT NULL,
                operation_type varchar(10)  NOT NULL,
                record_pk      text,
                changed_by     varchar(100) NOT NULL,
                changed_at     timestamp    NOT NULL DEFAULT CURRENT_TIMESTAMP,
                old_data       text,
                new_data       text,

                CONSTRAINT pk_audit_log
                    PRIMARY KEY (audit_id, changed_at),

                CONSTRAINT chk_audit_log_operation_type
                    CHECK (operation_type IN ('INSERT', 'UPDATE', 'DELETE')),

                CONSTRAINT chk_audit_log_table_name_not_blank
                    CHECK (btrim(table_name) <> ''),

                CONSTRAINT chk_audit_log_changed_by_not_blank
                    CHECK (btrim(changed_by) <> '')
            )
            PARTITION BY RANGE (changed_at)
        $create_partitioned$;
    END IF;
END $$;

-- =========================================================
-- 2) CREAR PARTICIONES MENSUALES
--    Ventana: 12 meses hacia atrás + 24 hacia adelante
-- =========================================================
DO $$
DECLARE
    v_start_month date := date_trunc('month', CURRENT_DATE - interval '12 months')::date;
    v_end_month   date := date_trunc('month', CURRENT_DATE + interval '24 months')::date;
    v_part_start  date;
    v_part_end    date;
    v_part_name   text;
BEGIN
    v_part_start := v_start_month;

    WHILE v_part_start < v_end_month LOOP
        v_part_end := (v_part_start + interval '1 month')::date;
        v_part_name := format(
            'audit_log_y%s_m%s',
            to_char(v_part_start, 'YYYY'),
            to_char(v_part_start, 'MM')
        );

        EXECUTE format(
            'CREATE TABLE IF NOT EXISTS public.%I PARTITION OF public.audit_log
             FOR VALUES FROM (%L) TO (%L);',
            v_part_name,
            v_part_start::timestamp,
            v_part_end::timestamp
        );

        v_part_start := v_part_end;
    END LOOP;
END $$;

-- Partición por defecto para evitar errores si cae una fecha fuera de rango
CREATE TABLE IF NOT EXISTS public.audit_log_default
PARTITION OF public.audit_log DEFAULT;

-- =========================================================
-- 3) COPIAR DATOS DESDE LA TABLA ANTERIOR, SI EXISTE
-- =========================================================
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_class c
        JOIN pg_namespace n
            ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'audit_log_before_partitioning'
    )
    AND NOT EXISTS (
        SELECT 1 FROM public.audit_log
    ) THEN
        EXECUTE $copy$
            INSERT INTO public.audit_log (
                audit_id,
                table_name,
                operation_type,
                record_pk,
                changed_by,
                changed_at,
                old_data,
                new_data
            )
            OVERRIDING SYSTEM VALUE
            SELECT
                audit_id,
                table_name,
                operation_type,
                record_pk,
                changed_by,
                changed_at,
                old_data,
                new_data
            FROM public.audit_log_before_partitioning
        $copy$;
    END IF;
END $$;

-- =========================================================
-- 4) RECREAR ÍNDICES EN LA TABLA PARTICIONADA NUEVA
-- =========================================================
CREATE INDEX IF NOT EXISTS idx_audit_log_table_changed_at
ON public.audit_log (table_name, changed_at DESC);

CREATE INDEX IF NOT EXISTS idx_audit_log_changed_at
ON public.audit_log (changed_at DESC);

-- =========================================================
-- 5) REFORZAR FUNCIÓN DE AUDITORÍA
--    - SECURITY DEFINER
--    - search_path fijo
--    - inserta en public.audit_log
-- =========================================================
CREATE OR REPLACE FUNCTION public.fn_audit_generic()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_record_pk text;
BEGIN
    IF TG_OP = 'INSERT' THEN
        v_record_pk := COALESCE(
            NEW.expense_id::text,
            NEW.acquisition_cost_id::text,
            NEW.staff_scope_id::text
        );

        INSERT INTO public.audit_log (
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
            session_user,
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

        INSERT INTO public.audit_log (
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
            session_user,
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

        INSERT INTO public.audit_log (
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
            session_user,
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
-- 6) PRIVILEGIOS DE LA NUEVA TABLA / NUEVAS SECUENCIAS
-- =========================================================
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.audit_log TO app_admin;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_admin, app_manager;

COMMIT;

ANALYZE public.audit_log;