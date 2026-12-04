CREATE SCHEMA audit_partitions AUTHORIZATION pagila_audit_maintainer;

CREATE TABLE public.audit_log (
    audit_id       bigint GENERATED ALWAYS AS IDENTITY,
    table_name     name NOT NULL,
    operation_type varchar(10) NOT NULL,
    record_pk      text NOT NULL,
    changed_by     name NOT NULL,
    changed_at     timestamptz NOT NULL DEFAULT clock_timestamp(),
    old_data       jsonb,
    new_data       jsonb,
    CONSTRAINT pk_audit_log PRIMARY KEY (audit_id, changed_at),
    CONSTRAINT chk_audit_log_row_images CHECK (
        CASE operation_type
            WHEN 'INSERT' THEN old_data IS NULL AND new_data IS NOT NULL
            WHEN 'UPDATE' THEN old_data IS NOT NULL AND new_data IS NOT NULL
            WHEN 'DELETE' THEN old_data IS NOT NULL AND new_data IS NULL
            ELSE false
        END
    )
) PARTITION BY RANGE (changed_at);

ALTER TABLE public.audit_log OWNER TO pagila_audit_maintainer;

CREATE TABLE audit_partitions.audit_log_default
PARTITION OF public.audit_log DEFAULT;

ALTER TABLE audit_partitions.audit_log_default OWNER TO pagila_audit_maintainer;

CREATE INDEX idx_audit_log_table_changed_at
ON public.audit_log (table_name, changed_at DESC);

CREATE INDEX idx_audit_log_changed_at
ON public.audit_log (changed_at DESC, audit_id DESC);

GRANT INSERT (table_name, operation_type, record_pk, changed_by, old_data, new_data)
ON TABLE public.audit_log TO pagila_audit_writer;

GRANT SELECT ON TABLE public.audit_log TO app_admin;

-- Crea un mes UTC y mueve registros de la reserva en la misma transacción.
CREATE FUNCTION public.ensure_audit_log_month(p_month date)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $function$
DECLARE
    month_start date;
    range_start timestamptz;
    range_end timestamptz;
    partition_name text;
BEGIN
    IF p_month IS NULL OR p_month NOT BETWEEN DATE '0001-01-01' AND DATE '9999-12-31' THEN
        RAISE EXCEPTION 'Se requiere una fecha entre 0001-01-01 y 9999-12-31'
            USING ERRCODE = '22007';
    END IF;

    month_start := date_trunc('month', p_month::timestamp)::date;
    range_start := month_start::timestamp AT TIME ZONE 'UTC';
    range_end := (month_start + INTERVAL '1 month') AT TIME ZONE 'UTC';
    partition_name := format('audit_log_%s', to_char(month_start, 'YYYY_MM'));

    LOCK TABLE ONLY public.audit_log IN ACCESS EXCLUSIVE MODE;

    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_inherits
        WHERE inhparent = 'public.audit_log'::regclass
          AND inhrelid = to_regclass(format('audit_partitions.%I', partition_name))
    ) THEN
        RETURN;
    END IF;

    EXECUTE format(
        'CREATE TABLE audit_partitions.%I (LIKE public.audit_log INCLUDING DEFAULTS INCLUDING CONSTRAINTS)',
        partition_name
    );

    EXECUTE format(
        'WITH moved AS (
             DELETE FROM audit_partitions.audit_log_default
             WHERE changed_at >= $1 AND changed_at < $2
             RETURNING audit_id, table_name, operation_type, record_pk, changed_by, changed_at, old_data, new_data
         )
         INSERT INTO audit_partitions.%I
             (audit_id, table_name, operation_type, record_pk, changed_by, changed_at, old_data, new_data)
         SELECT audit_id, table_name, operation_type, record_pk, changed_by, changed_at, old_data, new_data
         FROM moved',
        partition_name
    ) USING range_start, range_end;

    EXECUTE format(
        'ALTER TABLE public.audit_log ATTACH PARTITION audit_partitions.%I
         FOR VALUES FROM (%L) TO (%L)',
        partition_name, range_start, range_end
    );
END;
$function$;

ALTER FUNCTION public.ensure_audit_log_month(date) OWNER TO pagila_audit_maintainer;
REVOKE ALL ON FUNCTION public.ensure_audit_log_month(date) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.ensure_audit_log_month(date) TO app_admin;

-- Ventana inicial más la partición por defecto para las fechas fuera de rango.
DO $partitions$
BEGIN
    PERFORM public.ensure_audit_log_month(
        (date_trunc('month', CURRENT_TIMESTAMP AT TIME ZONE 'UTC') + offset_month * INTERVAL '1 month')::date
    )
    FROM generate_series(-12, 23) AS months(offset_month);
END;
$partitions$;
