-- Verifies the D0c insert policy AFTER 40_apply_audit_reserved.sql, as a simulated writer. Rolled back like 31_...: the result is the error text.
--   "ROLLBACK_RESULT: PASS ..." / "ROLLBACK_RESULT: FAIL ..." / any other error = the test could not run.
DO $$
DECLARE
  v_job uuid; v_user uuid; v_no text; t text; v_err text; v_fail text := ''; v_out text := ''; v_ok_err text := 'no error';
BEGIN
  SELECT j.id, j.job_no, eu.auth_user_id INTO v_job, v_no, v_user
    FROM jobs j
    JOIN erp_user_company_roles ucr ON ucr.company_id = j.company_id
    JOIN erp_users eu ON eu.id = ucr.user_id AND eu.is_active = true
    JOIN erp_roles r ON r.id = ucr.role_id
   WHERE coalesce((r.permissions ->> 'ops:work-orders:write')::boolean, false)
   LIMIT 1;
  IF v_job IS NULL THEN RAISE EXCEPTION 'test setup: no job and writer found'; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'job_audit_log' AND policyname = 'd0c_job_audit_log_insert'
                  AND with_check LIKE '%schedule_imported%') THEN v_fail := v_fail || ' policy-does-not-list-reserved-types;'; END IF;

  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_user, 'role', 'authenticated')::text, true);
  PERFORM set_config('request.jwt.claim.sub', v_user::text, true);
  SET LOCAL ROLE authenticated;
  -- every reserved type is refused for a browser session
  FOREACH t IN ARRAY ARRAY['baseline_locked', 'baseline_reset', 'visibility_changed', 'schedule_exported', 'schedule_imported'] LOOP
    v_err := 'no error';
    BEGIN
      INSERT INTO job_audit_log (job_id, job_no, user_id, username, action_type, description) VALUES (v_job, v_no, v_user, 'apply-pack-check', t, 'check');
    EXCEPTION WHEN OTHERS THEN v_err := SQLERRM;
    END;
    IF v_err NOT ILIKE '%row-level security%' THEN v_fail := v_fail || ' ' || t || '-not-refused(' || v_err || ');'; END IF;
  END LOOP;
  -- the types the app writes itself still work
  BEGIN
    INSERT INTO job_audit_log (job_id, job_no, user_id, username, action_type, description) VALUES (v_job, v_no, v_user, 'apply-pack-check', 'job_saved', 'check');
  EXCEPTION WHEN OTHERS THEN v_ok_err := SQLERRM;
  END;
  RESET ROLE;
  IF v_ok_err <> 'no error' THEN v_fail := v_fail || ' job_saved-refused(' || v_ok_err || ');'; END IF;

  v_out := format('job=%s job_saved="%s"', v_job, v_ok_err);
  RAISE EXCEPTION 'ROLLBACK_RESULT: % %', CASE WHEN v_fail = '' THEN 'PASS' ELSE 'FAIL' || v_fail END, v_out;
END $$;
