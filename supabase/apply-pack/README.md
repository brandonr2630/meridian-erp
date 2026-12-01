# Apply pack: export (`202610271200_a2a_export`)

Paste-ready files for applying the export migration to prod by hand (SQL Editor). Not deployed. Run them in order; each step needs the owner's explicit yes.

1. Read-only pre-check (4 rows): live `job_audit_log` CHECK constraints and policies, owner of `lock_job_baseline`, existing action types. The export writes `schedule_exported`, so a CHECK that does not allow it must be widened first.
2. `10_apply_export.sql` is a copy of `supabase/migrations/202610271200_a2a_export.sql`. If the two ever differ, the migration file wins.
3. `20_verify_export_rolled_back.sql` acts as a writer, exports twice and checks the result, then rolls everything back by raising `ROLLBACK_RESULT: PASS ...` (or `FAIL ...`). Nothing is saved either way.
4. `90_rollback_export.sql` undoes step 2.

Proven on a throwaway Postgres 17 (stub schema + the migrations up to a2a_schema): PASS, nothing persisted, rollback ran.
