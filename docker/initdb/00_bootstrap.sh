#!/usr/bin/env bash
set -euo pipefail

echo "===> Bootstrapping pagila_retail_analytics"

run_sql() {
  local file="$1"
  echo "===> Running ${file}"
  psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -f "$file"
}

run_sql /project/sql/00_init_pagila.sql
run_sql /project/sql/01_schema_extensions.sql
run_sql /project/sql/02_constraints.sql
run_sql /project/sql/03_roles_and_security.sql
run_sql /project/sql/04_functions_and_triggers.sql
run_sql /project/sql/05_reporting_views.sql
run_sql /project/sql/06_materialized_views.sql
run_sql /project/sql/07_indexes.sql
run_sql /project/sql/08_partitioning.sql
run_sql /project/seed/extra_business_data.sql

echo "===> Refreshing materialized views after seed"
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<'SQL'
REFRESH MATERIALIZED VIEW mv_monthly_store_operating_result;
REFRESH MATERIALIZED VIEW mv_top_customers_by_revenue;
REFRESH MATERIALIZED VIEW mv_most_rented_films;
ANALYZE;
SQL

echo "===> Bootstrap complete"