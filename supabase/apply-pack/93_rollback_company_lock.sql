-- Rollback of 202612021000_a2a_company_lock.sql: puts back the a2a_schema (L3) body of jobs_company_change_guard, without the advisory lock.
-- Safe when run after the a2a_schema rollback too (the function is then gone and nothing is recreated). Idempotent.
DO $rb$
BEGIN
  IF to_regprocedure('public.jobs_company_change_guard()') IS NOT NULL THEN
    CREATE OR REPLACE FUNCTION jobs_company_change_guard() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $f$
    BEGIN
      IF NEW.company_id IS DISTINCT FROM OLD.company_id AND (
           EXISTS (SELECT 1 FROM job_phases WHERE job_id = OLD.id) OR EXISTS (SELECT 1 FROM job_tasks WHERE job_id = OLD.id)
           OR EXISTS (SELECT 1 FROM job_task_links WHERE job_id = OLD.id)) THEN
        RAISE EXCEPTION 'cannot change the company of a job that has a schedule' USING ERRCODE = 'A2C02';
      END IF;
      RETURN NEW;
    END $f$;
    REVOKE ALL ON FUNCTION jobs_company_change_guard() FROM PUBLIC, anon, authenticated, service_role;
  END IF;
END $rb$;
