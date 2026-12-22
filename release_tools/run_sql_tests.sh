#!/usr/bin/env bash
# Runs supabase/tests/*.sql against a THROWAWAY local PostgreSQL 15+ only.
# Usage: PGHOST=/path/to/socket PGPORT=55432 PGUSER=postgres bash release_tools/run_sql_tests.sh
# Refuses remote hosts so it can never touch a Supabase database.
set -euo pipefail
cd "$(dirname "$0")/.."
case "${PGHOST:-}" in
  /*|localhost|127.0.0.1) ;;
  *) echo "Set PGHOST to a local socket directory or localhost (remote hosts refused)" >&2; exit 2 ;;
esac
[ -z "${DATABASE_URL:-}" ] || { echo "Unset DATABASE_URL; this runner only uses a local throwaway server" >&2; exit 2; }
db="wastealth_sql_test_$$"
createdb "$db"
trap 'dropdb --if-exists "$db"' EXIT
for f in supabase/tests/*.sql; do
  echo "== $f"
  psql -X -q -v ON_ERROR_STOP=1 -d "$db" -f "$f"
done
