-- AFTER the rollback: the a2a_schema body is back (no advisory lock), the trigger is untouched and still refuses a company change with a schedule.
-- One transaction, rolled back.
BEGIN;
SELECT set_config('request.jwt.claim.sub', '', true);
INSERT INTO jobs (id, company_id, job_no, status) VALUES
 ('b7000000-0000-0000-0000-0000000000a1','c1000000-0000-0000-0000-000000000001','WO-R1','Open'),
 ('b7000000-0000-0000-0000-0000000000a2','c1000000-0000-0000-0000-000000000001','WO-R2','Open');
INSERT INTO job_tasks (company_id, job_id, sort_order, task_name) VALUES ('c1000000-0000-0000-0000-000000000001','b7000000-0000-0000-0000-0000000000a2', 10, 't');
DO $$
DECLARE src text; r text;
BEGIN
  SELECT prosrc INTO src FROM pg_proc WHERE proname = 'jobs_company_change_guard' AND pronamespace = 'public'::regnamespace;
  IF src IS NULL OR src ~ 'advisory' THEN RAISE EXCEPTION 'FAIL rollback: the guard body is not the a2a_schema one'; END IF;
  RAISE NOTICE 'PASS rollback: the guard is back to the a2a_schema body (no advisory lock)';
  IF (SELECT count(*) FROM pg_trigger WHERE tgname = 'jobs_company_change_guard' AND tgrelid = 'public.jobs'::regclass AND NOT tgisinternal) <> 1 THEN
    RAISE EXCEPTION 'FAIL rollback: the trigger is not installed once';
  END IF;
  RAISE NOTICE 'PASS rollback: the trigger is still installed once';
  UPDATE jobs SET company_id = 'c2000000-0000-0000-0000-000000000002' WHERE id = 'b7000000-0000-0000-0000-0000000000a1';
  RAISE NOTICE 'PASS rollback: a job without a schedule can still change company';
  BEGIN UPDATE jobs SET company_id = 'c2000000-0000-0000-0000-000000000002' WHERE id = 'b7000000-0000-0000-0000-0000000000a2'; r := 'changed';
  EXCEPTION WHEN SQLSTATE 'A2C02' THEN r := 'A2C02'; END;
  IF r <> 'A2C02' THEN RAISE EXCEPTION 'FAIL rollback: a job with a task changed company (%)', r; END IF;
  RAISE NOTICE 'PASS rollback: a job with a task still keeps its company';
END $$;
ROLLBACK;
