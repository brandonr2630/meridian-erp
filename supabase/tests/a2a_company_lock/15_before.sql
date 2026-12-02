-- BEFORE the migration (positive control): the a2a_schema guard exists and has NO advisory lock, which is the hole the migration closes.
-- One transaction, rolled back. Every check prints NOTICE 'PASS ...'.
BEGIN;
DO $$
DECLARE src text;
BEGIN
  SELECT prosrc INTO src FROM pg_proc WHERE proname = 'jobs_company_change_guard' AND pronamespace = 'public'::regnamespace;
  IF src IS NULL THEN RAISE EXCEPTION 'FAIL before: jobs_company_change_guard is missing (apply a2a_schema first)'; END IF;
  IF src ~ 'advisory' THEN RAISE EXCEPTION 'FAIL before: the guard already takes an advisory lock'; END IF;
  RAISE NOTICE 'PASS before: the guard exists and takes no advisory lock';
  IF (SELECT count(*) FROM pg_trigger WHERE tgname = 'jobs_company_change_guard' AND tgrelid = 'public.jobs'::regclass AND NOT tgisinternal) <> 1 THEN
    RAISE EXCEPTION 'FAIL before: the trigger is not there exactly once';
  END IF;
  RAISE NOTICE 'PASS before: the trigger is installed once';
END $$;
ROLLBACK;
