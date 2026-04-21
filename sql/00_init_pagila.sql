\set ON_ERROR_STOP on

\echo '========================================'
\echo 'Inicializando Pagila base...'
\echo '========================================'

-- 1) Cargar esquema oficial
\ir ./pagila_source/pagila-schema.sql

-- 2) Cargar datos oficiales
-- Elegí SOLO una de estas dos opciones:

\ir ./pagila_source/pagila-data.sql
-- \ir ./pagila_source/pagila-insert-data.sql

\echo '========================================'
\echo 'Verificando carga inicial...'
\echo '========================================'

SELECT 'actor' AS tabla, COUNT(*) AS total FROM actor
UNION ALL
SELECT 'film', COUNT(*) FROM film
UNION ALL
SELECT 'customer', COUNT(*) FROM customer
UNION ALL
SELECT 'inventory', COUNT(*) FROM inventory
UNION ALL
SELECT 'rental', COUNT(*) FROM rental
UNION ALL
SELECT 'payment', COUNT(*) FROM payment
ORDER BY tabla;

\echo '========================================'
\echo 'Pagila cargada correctamente.'
\echo '========================================'