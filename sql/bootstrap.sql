\set ON_ERROR_STOP on

BEGIN;

-- Serialize bootstrap attempts on the same database.
SELECT pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('pagila-retail-portfolio/bootstrap', 0)
);

DO $$
BEGIN
    IF current_user <> 'postgres' THEN
        RAISE EXCEPTION 'El dump de Pagila requiere el propietario postgres';
    END IF;
    IF pg_catalog.to_regclass('public.actor') IS NOT NULL
       OR pg_catalog.to_regclass('public.portfolio_install') IS NOT NULL THEN
        RAISE EXCEPTION 'Usá una base nueva para instalar Pagila; los datos existentes se conservan';
    END IF;
END
$$;

\ir 00_init_pagila.sql
\ir 01_schema_extensions.sql
\ir 02_constraints.sql
\ir 03_roles_and_security.sql
\ir 04_functions_and_triggers.sql
\ir 05_reporting_view.sql
\ir 06_materialized_view.sql
\ir 07_indexes.sql
\ir 08_partitioning.sql
\ir ../seed/extra_business_data.sql
ANALYZE;
\ir refresh_reporting.sql

CREATE TABLE public.portfolio_install (
    version      integer PRIMARY KEY,
    installed_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO public.portfolio_install (version) VALUES (2);

COMMIT;
\echo 'Instalación de Pagila Retail Analytics completa.'
