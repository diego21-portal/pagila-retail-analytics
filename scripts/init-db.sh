#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
: "${PGDATABASE:?Definí PGDATABASE con el nombre de una base vacía}"
export PGUSER="${PGUSER:-postgres}"

exec psql -X -q -v ON_ERROR_STOP=1 -f "$project_root/sql/bootstrap.sql"
