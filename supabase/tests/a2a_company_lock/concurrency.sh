#!/usr/bin/env bash
# Two real sessions on a throwaway Postgres 17 (Docker): an import into an empty job against an admin moving that job to another company.
# Scenario 1: the import holds its transaction open 4 s; the company change starts 1 s later and must WAIT for it (>= 2 s), then be refused (A2C02).
# Scenario 2: the company change holds its transaction open 4 s; the import starts 1 s later; it must end without schedule rows in another company.
# Exit 0 = no job/schedule company mismatch in both, and (when the migration is applied) scenario 1 waited. Exit 1 = RACE (mismatch or no wait).
# Usage: bash supabase/tests/a2a_company_lock/concurrency.sh [migration.sql|none]   (default: the real migration; "none" = guard as in a2a_schema)
set -uo pipefail
ARG="${1:-}"
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
T="$ROOT/supabase/tests/a2a_company_lock"; I="$ROOT/supabase/tests/a2a_import"
MIG="${ARG:-$(ls "$ROOT"/supabase/migrations/*_a2a_company_lock.sql | head -1)}"
C="a2a-lock-$$"
docker rm -f "$C" >/dev/null 2>&1 || true
docker run -d --name "$C" -e POSTGRES_PASSWORD=x postgres:17-alpine >/dev/null
trap 'docker rm -f "$C" >/dev/null 2>&1 || true' EXIT
for i in $(seq 1 90); do n=$(docker logs "$C" 2>&1 | grep -c "ready to accept connections" || true); [ "$n" -ge 2 ] && break; sleep 1; done
psqlx() { docker exec -i "$C" psql -U postgres -v ON_ERROR_STOP=1 -qAt "$@"; }
apply() { psqlx < "$1" >/dev/null || { echo "FAILED applying $1"; exit 2; }; }
apply "$ROOT/supabase/tests/d0a/00_stub_schema.sql"
apply "$ROOT/supabase/migrations/202610200900_d0a_staff_only_storage.sql"
while IFS= read -r f || [ -n "$f" ]; do f="${f%$'\r'}"; case "$f" in ""|"#"*) continue;; esac; apply "$ROOT/$f"; done < "$T/requires.txt"
apply "$I/10_stub_extra.sql"
[ "$ARG" = "none" ] || apply "$MIG"
J='b2000000-0000-0000-0000-0000000000e1'
bad() { psqlx -c "SELECT (SELECT count(*) FROM job_tasks t JOIN jobs j ON j.id=t.job_id WHERE t.job_id='$J' AND t.company_id <> j.company_id) + (SELECT count(*) FROM job_phases t JOIN jobs j ON j.id=t.job_id WHERE t.job_id='$J' AND t.company_id <> j.company_id)"; }
rc=0
echo "=== scenario 1: import holds, company change arrives 1 s later"
apply "$T/concurrency_seed.sql"
OA="$(mktemp)"; OB="$(mktemp)"
psqlx < "$T/import_holds.sql" > "$OA" 2>&1 & PA=$!
sleep 1
psqlx < "$T/move_waits.sql" > "$OB" 2>&1 & PB=$!
wait "$PA"; wait "$PB"
echo "--- A"; cat "$OA"; echo "--- B"; cat "$OB"
B1="$(bad)"; echo "mismatching rows: $B1"
W="$(grep -o 'B waited_ms [0-9]*' "$OB" | awk '{print $3}')"
if [ "$B1" -gt 0 ]; then echo "RACE (scenario 1): $B1 schedule row(s) in another company than their job"; rc=1; fi
if [ "$ARG" != "none" ]; then
  if [ -z "$W" ] && ! grep -q 'A2C02\|cannot change the company' "$OB"; then echo "FAIL (scenario 1): B neither waited nor was refused"; rc=1; fi
  grep -q 'cannot change the company' "$OB" || { echo "FAIL (scenario 1): B was not refused after A committed"; rc=1; }
fi
echo "=== scenario 2: company change holds, import arrives 1 s later"
psqlx -c "DELETE FROM job_tasks WHERE job_id='$J'; DELETE FROM job_phases WHERE job_id='$J'; UPDATE jobs SET company_id='c1000000-0000-0000-0000-000000000001' WHERE id='$J'" >/dev/null
OA="$(mktemp)"; OB="$(mktemp)"
psqlx < "$T/move_holds.sql" > "$OB" 2>&1 & PB=$!
sleep 1
psqlx < "$T/import_waits.sql" > "$OA" 2>&1 & PA=$!
wait "$PA"; wait "$PB"
echo "--- B"; cat "$OB"; echo "--- A"; cat "$OA"
B2="$(bad)"; echo "mismatching rows: $B2"
if [ "$B2" -gt 0 ]; then echo "RACE (scenario 2): $B2 schedule row(s) in another company than their job"; rc=1; fi
[ "$rc" -eq 0 ] && echo "NO RACE: both orders keep job and schedule in one company"
exit "$rc"
