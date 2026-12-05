#!/usr/bin/env bash
set -euo pipefail

export PGUSER="$POSTGRES_USER"
export PGDATABASE="$POSTGRES_DB"
exec /project/scripts/init-db.sh
