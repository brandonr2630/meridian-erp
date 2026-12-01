-- Verifies prepare_schedule_export AFTER 10_apply_export.sql, as a simulated writer. Everything is rolled back: the DO block ends by
-- raising an exception whose message is the result, so NOTHING is saved (no uid, no audit row). Read the result in the error text:
--   "ROLLBACK_RESULT: PASS ..."  = all checks passed;  "ROLLBACK_RESULT: FAIL ..."  = something is wrong (do not go on);
--   any other error = the test itself could not run (copy the message back).
DO $$
DECLARE
  v_job uuid; v_user uuid; v_co uuid; v_nulls_before int; v_assigned int; v_again int; v_audit_before int; v_audit_after int;
  v_nulls_after int; v_client_err text := 'no error'; v_out text := ''; v_fail text := '';
BEGIN
  -- a job that still has un-numbered tasks, and an active user who can read AND write work orders in that job's company
  SELECT j.id, j.company_id, eu.auth_user_id INTO v_job, v_co, v_user
    FROM jobs j
    JOIN erp_user_company_roles ucr ON ucr.company_id = j.company_id
    JOIN erp_users eu ON eu.id = ucr.user_id AND eu.is_active = true
    JOIN erp_roles r ON r.id = ucr.role_id
   WHERE coalesce((r.permissions ->> 'ops:work-orders:read')::boolean, false)
     AND coalesce((r.permissions ->> 'ops:work-orders:write')::boolean, false)
     AND EXISTS (SELECT 1 FROM job_tasks t WHERE t.job_id = j.id AND t.company_id = j.company_id)
   ORDER BY (SELECT count(*) FROM job_tasks t WHERE t.job_id = j.id AND t.msp_uid IS NULL) DESC
   LIMIT 1;
  IF v_job IS NULL THEN RAISE EXCEPTION 'test setup: no job with tasks and a writer found'; END IF;

  SELECT count(*) INTO v_nulls_before FROM job_tasks WHERE job_id = v_job AND msp_uid IS NULL;
  SELECT count(*) INTO v_audit_before FROM job_audit_log WHERE job_id = v_job AND action_type = 'schedule_exported';

  -- privileges (as the owner)
  IF has_function_privilege('anon', 'prepare_schedule_export(uuid,text)', 'EXECUTE') THEN v_fail := v_fail || ' anon-can-export;'; END IF;
  IF NOT has_function_privilege('authenticated', 'prepare_schedule_export(uuid,text)', 'EXECUTE') THEN v_fail := v_fail || ' authenticated-cannot-export;'; END IF;
  IF has_function_privilege('authenticated', 'schedule_export_core(uuid,text)', 'EXECUTE') THEN v_fail := v_fail || ' authenticated-can-call-core;'; END IF;
  IF (SELECT pg_get_userbyid(proowner) FROM pg_proc WHERE oid = to_regprocedure('public.prepare_schedule_export(uuid,text)'))
     IS DISTINCT FROM (SELECT pg_get_userbyid(proowner) FROM pg_proc WHERE oid = to_regprocedure('public.lock_job_baseline(uuid,text)'))
    THEN v_fail := v_fail || ' owner-differs-from-lock_job_baseline;'; END IF;

  -- act as that user through the API role
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_user, 'role', 'authenticated')::text, true);
  PERFORM set_config('request.jwt.claim.sub', v_user::text, true);
  SET LOCAL ROLE authenticated;
  v_assigned := prepare_schedule_export(v_job, 'staff');
  v_again    := prepare_schedule_export(v_job, 'staff');
  BEGIN
    PERFORM prepare_schedule_export(v_job, 'client');
  EXCEPTION WHEN OTHERS THEN v_client_err := SQLERRM;
  END;
  RESET ROLE;

  SELECT count(*) INTO v_nulls_after FROM job_tasks WHERE job_id = v_job AND msp_uid IS NULL;
  SELECT count(*) INTO v_audit_after FROM job_audit_log WHERE job_id = v_job AND action_type = 'schedule_exported';

  IF v_nulls_after <> 0 THEN v_fail := v_fail || ' tasks-left-unnumbered;'; END IF;
  IF v_again <> 0 THEN v_fail := v_fail || ' second-export-assigned-again;'; END IF;
  IF v_audit_after <> v_audit_before + 2 THEN v_fail := v_fail || ' audit-rows-not-written(' || (v_audit_after - v_audit_before) || ');'; END IF;
  IF v_client_err NOT ILIKE 'permission denied%' THEN v_fail := v_fail || ' client-export-not-refused(' || v_client_err || ');'; END IF;

  v_out := format('job=%s tasks_without_uid_before=%s first_export_assigned=%s second_export_assigned=%s audit_rows_added=%s client_export="%s"',
                  v_job, v_nulls_before, v_assigned, v_again, v_audit_after - v_audit_before, v_client_err);
  RAISE EXCEPTION 'ROLLBACK_RESULT: % %', CASE WHEN v_fail = '' THEN 'PASS' ELSE 'FAIL' || v_fail END, v_out;
END $$;
