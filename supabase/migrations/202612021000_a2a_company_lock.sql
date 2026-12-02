-- Phase A2a follow-up: a job's company cannot change while a schedule write of that job is in flight.
-- Found while re-reading import_job_schedule (Session 78, 2026-12-02) and reproduced with two real sessions
-- (supabase/tests/a2a_company_lock/concurrency.sh): an admin moved a job without a schedule to another company while an import into it was still
-- open. jobs_company_change_guard (a2a_schema, L3) only sees COMMITTED rows and the import's inserts were not committed yet, so the move passed;
-- the import then committed rows of the OLD company into the job of the NEW company. Result: the new company's writers are refused for good
-- (A2C01 'schedule contains rows of another company') and the old company's users keep reading tasks of a job that is no longer theirs.
-- Fix: the guard takes the SAME transaction-level advisory lock that import_job_schedule and schedule_export_core take for the job
-- (pg_advisory_xact_lock(hashtext(job_id::text))) BEFORE it looks for schedule rows. A move that overlaps an import now waits for the import to
-- commit, then sees its rows and is refused (A2C02). If the move wins the lock first, the import's later insert is refused by
-- job_schedule_company_guard (A2C01) and the whole import rolls back, so the two never leave rows of two companies on one job.
-- Limit (unchanged, recorded as R3 in a2a_import/ATTACK_NOTES.md): UI row saves go straight to PostgREST and do not take this lock.
--
-- Scope: CREATE OR REPLACE of ONE function (body only; the trigger jobs_company_change_guard from a2a_schema stays as it is). No table, column,
-- policy or grant change. The lock is taken only when company_id really changes. Idempotent. Needs 202610271000_a2a_schema.sql.
-- Rollback: supabase/rollbacks/202612021000_a2a_company_lock_down.sql (puts the a2a_schema body back).
-- Built and tested on a throwaway Postgres 17 (bash supabase/tests/d0c_common/run.sh a2a_company_lock; bash supabase/tests/a2a_company_lock/concurrency.sh).
-- NOT applied to prod. Apply after the owner's yes, one step, then verify with the rolled-back check in supabase/tests/a2a_company_lock/.
CREATE OR REPLACE FUNCTION jobs_company_change_guard() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
  IF NEW.company_id IS DISTINCT FROM OLD.company_id THEN
    PERFORM pg_advisory_xact_lock(hashtext(OLD.id::text));   -- the key import_job_schedule and schedule_export_core use for this job
    IF EXISTS (SELECT 1 FROM job_phases WHERE job_id = OLD.id) OR EXISTS (SELECT 1 FROM job_tasks WHERE job_id = OLD.id)
       OR EXISTS (SELECT 1 FROM job_task_links WHERE job_id = OLD.id) THEN
      RAISE EXCEPTION 'cannot change the company of a job that has a schedule' USING ERRCODE = 'A2C02';
    END IF;
  END IF;
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION jobs_company_change_guard() FROM PUBLIC, anon, authenticated, service_role;
