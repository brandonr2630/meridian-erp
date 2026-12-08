-- Verifies jobs_company_change_guard AFTER 50_apply_company_lock.sql. Rolled back like 31_...: the result is the error text.
--   "ROLLBACK_RESULT: PASS ..." / "ROLLBACK_RESULT: FAIL ..." / any other error = the test could not run.
-- Needs one job that already has a schedule row and a second company; if there is no such job the move check is skipped (reported as skipped).
DO $$
DECLARE
  v_job uuid; v_co uuid; v_other uuid; v_err text := 'no error'; v_moved text := 'skipped (no job with a schedule or no second company)'; v_fail text := '';
BEGIN
  IF NOT (SELECT prosrc FROM pg_proc WHERE oid = to_regprocedure('public.jobs_company_change_guard()')) LIKE '%pg_advisory_xact_lock(hashtext(OLD.id::text))%'
    THEN v_fail := v_fail || ' guard-does-not-take-the-lock;'; END IF;
  IF (SELECT pg_get_userbyid(proowner) FROM pg_proc WHERE oid = to_regprocedure('public.jobs_company_change_guard()'))
     IS DISTINCT FROM (SELECT pg_get_userbyid(proowner) FROM pg_proc WHERE oid = to_regprocedure('public.lock_job_baseline(uuid,text)'))
    THEN v_fail := v_fail || ' owner-differs-from-lock_job_baseline;'; END IF;
  IF has_function_privilege('authenticated', 'public.jobs_company_change_guard()', 'EXECUTE') OR has_function_privilege('anon', 'public.jobs_company_change_guard()', 'EXECUTE')
    THEN v_fail := v_fail || ' guard-callable-by-api-roles;'; END IF;

  SELECT j.id, j.company_id INTO v_job, v_co FROM jobs j
   WHERE EXISTS (SELECT 1 FROM job_tasks t WHERE t.job_id = j.id) OR EXISTS (SELECT 1 FROM job_phases p WHERE p.job_id = j.id) LIMIT 1;
  SELECT c.id INTO v_other FROM companies c WHERE c.id <> v_co LIMIT 1;
  IF v_job IS NOT NULL AND v_other IS NOT NULL THEN
    BEGIN
      UPDATE jobs SET company_id = v_other WHERE id = v_job;
      v_moved := 'MOVED (this must not happen)'; v_fail := v_fail || ' job-with-schedule-was-moved;';
    EXCEPTION WHEN SQLSTATE 'A2C02' THEN v_moved := 'refused with A2C02';
    END;
  END IF;
  RAISE EXCEPTION 'ROLLBACK_RESULT: % move_of_a_job_with_a_schedule=%', CASE WHEN v_fail = '' THEN 'PASS' ELSE 'FAIL' || v_fail END, v_moved;
END $$;
