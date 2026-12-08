# Apply pack (A2a migrations not yet in prod)

Paste-ready files for applying the A2a migrations to prod by hand (Supabase SQL Editor). Not deployed. **Every step needs the owner's explicit yes, one step at a time.** Files named `*_apply_*` are exact copies of the migrations (`node scripts/verify-apply-pack.mjs` fails when one drifts; the migration file wins). `*_verify_*_rolled_back.sql` act as a simulated writer and end by raising `ROLLBACK_RESULT: PASS ...` (or `FAIL ...`), so nothing is saved either way; any other error means the test could not run (copy the message back). `9x_rollback_*` undo a step.

| Step | Apply | Verify | Rollback |
|------|-------|--------|----------|
| 0. Read-only pre-check (4 rows) | `00_precheck_readonly.sql` | read the 4 rows (below) | none |
| 1. Advisor: pin `search_path` on two date helpers | `05_apply_search_path.sql` | `06_verify_search_path.sql` (2 rows) | `95_rollback_search_path.sql` |
| 2. Export | `10_apply_export.sql` | `20_verify_export_rolled_back.sql` | `90_rollback_export.sql` |
| 3. Import | `30_apply_import.sql` | `31_verify_import_rolled_back.sql` | `91_rollback_import.sql` |
| 4. Audit reserved types | `40_apply_audit_reserved.sql` | `41_verify_audit_reserved_rolled_back.sql` | `92_rollback_audit_reserved.sql` |
| 5. Company lock | `50_apply_company_lock.sql` | `51_verify_company_lock_rolled_back.sql` | `93_rollback_company_lock.sql` |

After each step also run the Supabase security advisor (`get_advisors`) and look for new warnings. Run the steps in this order.

**Read the pre-check first.**
- Row 1 (`job_audit_log` CHECKs): if a CHECK exists and does not allow `schedule_exported` / `schedule_imported`, widen it BEFORE step 2. Otherwise every web export fails (the audit write fails and there is no fallback).
- Row 2 (policies): expect only the D0c ones. Another permissive INSERT/ALL policy (for example "authenticated users full access") makes step 4 refuse on purpose.
- Row 3: owner of `lock_job_baseline`. Each new function must end up with the same owner; the verify scripts check this.
- Row 4: action types already present.

`31` needs one job in a company where a user has `ops:work-orders:read` and `write`; `41` needs the same; `51` needs a job that has a schedule row and a second company (otherwise its move check is reported as skipped, not failed).

**Proof (not prod):** `bash supabase/apply-pack/prove.sh` replays prod's current state (D0a, D0c audit, Phase A, a2a schema and status) on a throwaway Postgres 17, then every step above in order. It also checks that each verify script does NOT pass before its migration (negative control), runs every rollback, and re-applies. Success token: `APPLY PACK PROVED`. Needs Docker Desktop.

Last updated 2026-12-08. Steps 2 to 5 are proven on the throwaway database; none is applied to prod.
