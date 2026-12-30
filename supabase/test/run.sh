#!/usr/bin/env bash
# Runs schema.sql twice and its checks in a database of its own. Needs a local PostgreSQL
# and the PG* variables that reach it as a superuser.
set -euo pipefail
cd "$(dirname "$0")"
db="disciline_schema_test_$$"
createdb "$db"
trap 'dropdb --if-exists --force "$db"' EXIT
run() { PGOPTIONS='-c client_min_messages=warning' psql -X -q -v ON_ERROR_STOP=1 -d "$db" "$@"; }
run -f stand_in.sql
run -f ../schema.sql
run -f ../schema.sql
run -f schema_test.sql -o /dev/null
# Two devices of one account sending at once: every place is given once, none is lost.
for device in 1 2 3 4; do
  (for i in $(seq 25); do
    echo "set role authenticated; set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';"
    echo "select public.sync_push('[{\"kind\":\"k\",\"id\":\"$device-$i\",\"version\":\"v\",\"schema\":4,\"body\":\"{}\"}]');"
  done | run -o /dev/null) &
done
wait
test "$(run -At -c "select count(*) = 101 and count(distinct place) = 101 and max(place) = 101 from public.sync_records")" = t
echo "schema.sql: sending at once passed"
