-- Verifies import_job_schedule AFTER 30_apply_import.sql, as a simulated writer. Everything is rolled back: the DO block ends by raising an
-- exception whose message is the result, so NOTHING is saved (no phase, task or audit row). Read the result in the error text:
--   "ROLLBACK_RESULT: PASS ..." = all checks passed;  "ROLLBACK_RESULT: FAIL ..." = something is wrong (do not go on);
--   any other error = the test itself could not run (copy the message back).
DO $$
DECLARE
  v_job uuid; v_user uuid; v_based text; v_res jsonb; v_audit_before int; v_audit_after int; v_tasks_before int; v_tasks_after int;
  v_anon_err text := 'no error'; v_viewer_err text := 'no error'; v_out text := ''; v_fail text := '';
BEGIN
  -- a job and an active user who can read AND write work orders in that job's company
  SELECT j.id, eu.auth_user_id INTO v_job, v_user
    FROM jobs j
    JOIN erp_user_company_roles ucr ON ucr.company_id = j.company_id
    JOIN erp_users eu ON eu.id = ucr.user_id AND eu.is_active = true
    JOIN erp_roles r ON r.id = ucr.role_id
   WHERE coalesce((r.permissions ->> 'ops:work-orders:read')::boolean, false)
     AND coalesce((r.permissions ->> 'ops:work-orders:write')::boolean, false)
   ORDER BY (SELECT count(*) FROM job_tasks t WHERE t.job_id = j.id) DESC
   LIMIT 1;
  IF v_job IS NULL THEN RAISE EXCEPTION 'test setup: no job and writer found'; END IF;

  SELECT max(u)::text INTO v_based FROM (SELECT max(updated_at) u FROM job_tasks WHERE job_id = v_job UNION ALL SELECT max(updated_at) FROM job_phases WHERE job_id = v_job
                                         UNION ALL SELECT max(updated_at) FROM job_task_links WHERE job_id = v_job) s;
  SELECT count(*) INTO v_audit_before FROM job_audit_log WHERE job_id = v_job AND action_type = 'schedule_imported';
  SELECT count(*) INTO v_tasks_before FROM job_tasks WHERE job_id = v_job;

  -- privileges and owner (as the owner)
  IF has_function_privilege('anon', 'import_job_schedule(uuid,text,jsonb,text)', 'EXECUTE') THEN v_fail := v_fail || ' anon-can-import;'; END IF;
  IF NOT has_function_privilege('authenticated', 'import_job_schedule(uuid,text,jsonb,text)', 'EXECUTE') THEN v_fail := v_fail || ' authenticated-cannot-import;'; END IF;
  IF has_function_privilege('authenticated', 'import_sched_has_atom(uuid,text)', 'EXECUTE') THEN v_fail := v_fail || ' authenticated-can-call-helper;'; END IF;
  IF (SELECT pg_get_userbyid(proowner) FROM pg_proc WHERE oid = to_regprocedure('public.import_job_schedule(uuid,text,jsonb,text)'))
     IS DISTINCT FROM (SELECT pg_get_userbyid(proowner) FROM pg_proc WHERE oid = to_regprocedure('public.lock_job_baseline(uuid,text)'))
    THEN v_fail := v_fail || ' owner-differs-from-lock_job_baseline;'; END IF;

  -- anon is refused
  BEGIN
    SET LOCAL ROLE anon;
    PERFORM import_job_schedule(v_job, 'append', '{}'::jsonb);
  EXCEPTION WHEN OTHERS THEN v_anon_err := SQLERRM;
  END;
  RESET ROLE;
  IF v_anon_err = 'no error' THEN v_fail := v_fail || ' anon-not-refused;'; END IF;

  -- a writer appends one phase and one task (rolled back below)
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_user, 'role', 'authenticated')::text, true);
  PERFORM set_config('request.jwt.claim.sub', v_user::text, true);
  SET LOCAL ROLE authenticated;
  v_res := import_job_schedule(v_job, 'append', jsonb_build_object('file_name', 'apply-pack-check.xml', 'based_on', v_based,
             'phases', jsonb_build_array(jsonb_build_object('uid', 99999901, 'name', 'Apply pack check phase')),
             'tasks',  jsonb_build_array(jsonb_build_object('uid', 99999902, 'name', 'Apply pack check task', 'phase_uid', 99999901,
                         'start_date', '2026-01-05', 'end_date', '2026-01-06', 'progress', 0, 'is_milestone', false, 'links', '[]'::jsonb))));
  -- the same writer must not be able to REPLACE without a reason
  BEGIN
    PERFORM import_job_schedule(v_job, 'replace', jsonb_build_object('file_name', 'x.xml', 'based_on', v_based, 'phases', '[]'::jsonb, 'tasks', '[]'::jsonb));
  EXCEPTION WHEN OTHERS THEN v_viewer_err := SQLERRM;
  END;
  RESET ROLE;

  SELECT count(*) INTO v_audit_after FROM job_audit_log WHERE job_id = v_job AND action_type = 'schedule_imported';
  SELECT count(*) INTO v_tasks_after FROM job_tasks WHERE job_id = v_job;
  IF (v_res ->> 'created')::int < 2 THEN v_fail := v_fail || ' created<2(' || coalesce(v_res ->> 'created', 'null') || ');'; END IF;
  IF v_tasks_after <> v_tasks_before + 1 THEN v_fail := v_fail || ' task-not-added(' || (v_tasks_after - v_tasks_before) || ');'; END IF;
  IF v_audit_after <> v_audit_before + 1 THEN v_fail := v_fail || ' audit-row-not-written(' || (v_audit_after - v_audit_before) || ');'; END IF;
  IF v_viewer_err = 'no error' THEN v_fail := v_fail || ' replace-without-reason-not-refused;'; END IF;

  v_out := format('job=%s result=%s audit_rows_added=%s anon="%s" replace_without_reason="%s"', v_job, v_res::text, v_audit_after - v_audit_before, v_anon_err, v_viewer_err);
  RAISE EXCEPTION 'ROLLBACK_RESULT: % %', CASE WHEN v_fail = '' THEN 'PASS' ELSE 'FAIL' || v_fail END, v_out;
END $$;
