\set ON_ERROR_STOP on
\pset pager off

BEGIN;
SET LOCAL statement_timeout = '60s';
SET LOCAL TIME ZONE 'UTC';

\echo 'Carga de origen e integridad referencial'
\ir source.sql
\echo 'Restricciones y repeticion de la carga de negocio'
\ir integrity.sql
\ir seed.sql
\echo 'Conciliacion y actualizacion de reportes'
SAVEPOINT reporting_fixtures;
\ir reporting.sql
ROLLBACK TO SAVEPOINT reporting_fixtures;
RELEASE SAVEPOINT reporting_fixtures;
\echo 'Roles, RLS y auditoria'
\ir security.sql
\echo 'Mantenimiento y poda de particiones de auditoria'
\ir partitions.sql

ROLLBACK;
\echo 'Todas las pruebas SQL pasaron.'
