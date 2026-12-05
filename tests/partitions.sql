DO $test$
BEGIN
    IF to_regclass('public.idx_audit_log_table_changed_at') IS NULL
       OR to_regclass('public.idx_audit_log_changed_at') IS NULL
    THEN
        RAISE EXCEPTION 'Faltan los índices de auditoría en la tabla particionada';
    END IF;
END
$test$;

INSERT INTO public.audit_log (table_name, operation_type, record_pk, changed_by, changed_at, new_data)
VALUES
    ('partition_test', 'INSERT', 'previous', session_user, TIMESTAMPTZ '2050-03-31 23:59:59+00', '{"fixture":true}'),
    ('partition_test', 'INSERT', 'start', session_user, TIMESTAMPTZ '2050-04-01 00:00:00+00', '{"fixture":true}'),
    ('partition_test', 'INSERT', 'next', session_user, TIMESTAMPTZ '2050-05-01 00:00:00+00', '{"fixture":true}');

DO $test$
BEGIN
    IF (SELECT count(*) FROM public.audit_log
        WHERE table_name = 'partition_test' AND tableoid = 'audit_partitions.audit_log_default'::regclass) <> 3
    THEN
        RAISE EXCEPTION 'Los eventos fuera de la ventana instalada deben entrar en la partición por defecto';
    END IF;
END
$test$;

SET SESSION AUTHORIZATION portfolio_test_admin;
SET LOCAL TIME ZONE 'America/Argentina/Mendoza';
SELECT public.ensure_audit_log_month(DATE '2050-04-01');
SELECT public.ensure_audit_log_month(DATE '2050-04-01');
RESET SESSION AUTHORIZATION;
SET LOCAL TIME ZONE 'UTC';

DO $test$
DECLARE
    query_plan jsonb;
    partition_relations text[];
BEGIN
    IF (SELECT array_agg(tableoid::regclass::text ORDER BY changed_at)
        FROM public.audit_log WHERE table_name = 'partition_test')
       IS DISTINCT FROM ARRAY[
           'audit_partitions.audit_log_default',
           'audit_partitions.audit_log_2050_04',
           'audit_partitions.audit_log_default'
       ]
    THEN
        RAISE EXCEPTION 'El mantenimiento no conservó los tres eventos con límites mensuales UTC';
    END IF;

    EXECUTE $sql$
        EXPLAIN (FORMAT JSON, COSTS OFF)
        SELECT count(*) FROM public.audit_log
        WHERE changed_at >= TIMESTAMPTZ '2050-04-01 00:00:00+00'
          AND changed_at < TIMESTAMPTZ '2050-05-01 00:00:00+00'
    $sql$ INTO query_plan;

    SELECT array_agg(DISTINCT relation #>> '{}' ORDER BY relation #>> '{}')
    INTO partition_relations
    FROM jsonb_path_query(query_plan, '$.**."Relation Name"') AS relations(relation);

    IF partition_relations IS DISTINCT FROM ARRAY['audit_log_2050_04'] THEN
        RAISE EXCEPTION 'La consulta del mes recorrió particiones inesperadas %', partition_relations;
    END IF;
END
$test$;
