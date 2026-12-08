#!/usr/bin/env bash
# Proves the apply pack end to end on ONE throwaway Postgres 17 (Docker): the state prod is in today (D0a, D0c audit, Phase A, a2a schema + status),
# then every pack step in the order you would run it by hand, each verify script must end with "ROLLBACK_RESULT: PASS", and each rollback must run.
# Usage: bash supabase/apply-pack/prove.sh        Success token: "APPLY PACK PROVED"
# Needs Docker Desktop running and its resources/bin on PATH.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; P="$ROOT/supabase/apply-pack"
C="apply-pack-$$"
docker rm -f "$C" >/dev/null 2>&1 || true
docker run -d --name "$C" -e POSTGRES_PASSWORD=x postgres:17-alpine >/dev/null
trap 'docker rm -f "$C" >/dev/null 2>&1 || true' EXIT
for i in $(seq 1 90); do n=$(docker logs "$C" 2>&1 | grep -c "ready to accept connections" || true); [ "$n" -ge 2 ] && break; sleep 1; done
sql() { docker exec -i "$C" psql -U postgres -v ON_ERROR_STOP=1 -q "$@"; }
apply() { local out; out=$(sql < "$1" 2>&1) || { echo "$out" | grep -E "ERROR|DETAIL" | head -5; echo "FAILED applying $1"; exit 1; }; }
# a verify script must raise ROLLBACK_RESULT: PASS (that is how it rolls back)
verify() { local out; out=$(sql < "$1" 2>&1 || true); if echo "$out" | grep -q "ROLLBACK_RESULT: PASS"; then echo "   $(basename "$1"): $(echo "$out" | grep -o 'ROLLBACK_RESULT: PASS.*' | cut -c1-200)"; else echo "$out" | head -8; echo "VERIFY FAILED: $1"; exit 1; fi; }
# negative control: a verify script run BEFORE its migration must not pass, or it proves nothing
refuses() { local out; out=$(sql < "$1" 2>&1 || true); if echo "$out" | grep -q "ROLLBACK_RESULT: PASS"; then echo "NEGATIVE CONTROL FAILED (passed without the migration): $1"; exit 1; else echo "   $(basename "$1") correctly does not pass before its migration"; fi; }
echo "== state prod is in today"
apply "$ROOT/supabase/tests/d0a/00_stub_schema.sql"; apply "$ROOT/supabase/migrations/202610200900_d0a_staff_only_storage.sql"
apply "$ROOT/supabase/tests/phase_a_sql/10_stub_extra.sql"
apply "$ROOT/supabase/tests/d0c_audit/10_stub_extra.sql"; apply "$ROOT/supabase/migrations/202610210100_d0c_audit.sql"
apply "$ROOT/supabase/migrations/202610210600_phase_a_sql.sql"
apply "$ROOT/supabase/migrations/202610271000_a2a_schema.sql"; apply "$ROOT/supabase/migrations/202610271100_a2a_status.sql"
# a job with a one-task schedule, so the verify scripts have something to work on (test data only, not part of the pack)
sql -c "INSERT INTO jobs (id, company_id, job_no, status) VALUES ('b1000000-0000-0000-0000-0000000fffff','c1000000-0000-0000-0000-000000000001','PACK-1','Open');
        INSERT INTO job_tasks (job_id, company_id, task_name, start_date, end_date) VALUES ('b1000000-0000-0000-0000-0000000fffff','c1000000-0000-0000-0000-000000000001','seed','2026-05-01','2026-05-05');" >/dev/null
echo "== 05 search_path";  apply "$P/05_apply_search_path.sql"; sql -At -c "select count(*) from pg_proc where proname in ('job_sched_dfin','job_sched_dadd') and proconfig::text like '%search_path%'" | grep -qx 2 && echo "   2 functions pinned"
echo "== 10 export";       apply "$P/10_apply_export.sql"; verify "$P/20_verify_export_rolled_back.sql"
echo "== 30 import";       refuses "$P/31_verify_import_rolled_back.sql"; apply "$P/30_apply_import.sql"; apply "$P/30_apply_import.sql"; verify "$P/31_verify_import_rolled_back.sql"
echo "== 40 audit reserved"; refuses "$P/41_verify_audit_reserved_rolled_back.sql"; apply "$P/40_apply_audit_reserved.sql"; verify "$P/41_verify_audit_reserved_rolled_back.sql"
echo "== 50 company lock"; refuses "$P/51_verify_company_lock_rolled_back.sql"; apply "$P/50_apply_company_lock.sql"; verify "$P/51_verify_company_lock_rolled_back.sql"
echo "== read-only scripts run"; sql -q < "$P/00_precheck_readonly.sql" >/dev/null; sql -q < "$P/06_verify_search_path.sql" >/dev/null; echo "   ok"
echo "== rollbacks, newest first"
for f in 93_rollback_company_lock 92_rollback_audit_reserved 91_rollback_import 90_rollback_export 95_rollback_search_path; do apply "$P/$f.sql"; echo "   $f ok"; done
echo "== re-apply after rollback (idempotent paths)"
for f in 05_apply_search_path 10_apply_export 30_apply_import 40_apply_audit_reserved 50_apply_company_lock; do apply "$P/$f.sql"; done
echo "APPLY PACK PROVED"
