-- AFTER the migration: jobs_company_change_guard takes the job's advisory lock (the one import and export use) before it looks for schedule rows.
-- One transaction, rolled back. Every check prints NOTICE 'PASS ...'; any failure raises an exception.
-- What this file proves in ONE session: the shape of the function and trigger, which lock (key, mode) a company change takes, when it takes it, the
-- refusals (A2C02) and the cases that must stay allowed. What it cannot prove is that a second session WAITS: that is concurrency.sh (two real sessions).
-- MUTATION HARNESS: supabase/tests/a2a_company_lock/mutations.json
--   node supabase/tests/d0c_common/mutate.mjs a2a_company_lock   -> "mutation check passed: N/N mutants caught"
BEGIN;
SELECT set_config('request.jwt.claim.sub', '', true);

CREATE FUNCTION pg_temp.expect(p_label text, p_got text, p_want text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_got IS DISTINCT FROM p_want THEN RAISE EXCEPTION 'FAIL %: got [%] want [%]', p_label, p_got, p_want; END IF;
  RAISE NOTICE 'PASS %', p_label;
END $$;
-- number of advisory locks THIS backend holds for the job's key, in the given mode (pg_locks splits the bigint key into classid / objid)
CREATE FUNCTION pg_temp.held(p_job uuid, p_mode text) RETURNS text LANGUAGE sql AS $$
  SELECT count(*)::text FROM pg_locks l, (SELECT hashtext(p_job::text)::bigint AS k) x
   WHERE l.locktype = 'advisory' AND l.pid = pg_backend_pid() AND l.granted AND l.objsubid = 1 AND l.mode = p_mode
     AND l.classid = ((x.k >> 32) & 4294967295)::oid AND l.objid = (x.k & 4294967295)::oid $$;
CREATE FUNCTION pg_temp.mv(p_job uuid) RETURNS text LANGUAGE plpgsql AS $$
DECLARE r text;
BEGIN
  BEGIN
    UPDATE jobs SET company_id = 'c2000000-0000-0000-0000-000000000002' WHERE id = p_job; r := 'changed';
  EXCEPTION WHEN SQLSTATE 'A2C02' THEN r := 'A2C02'; END;
  RETURN r;
END $$;

INSERT INTO jobs (id, company_id, job_no, status) VALUES
 ('b7000000-0000-0000-0000-000000000001','c1000000-0000-0000-0000-000000000001','WO-L1','Open'),   -- no schedule
 ('b7000000-0000-0000-0000-000000000002','c1000000-0000-0000-0000-000000000001','WO-L2','Open'),   -- one task
 ('b7000000-0000-0000-0000-000000000003','c1000000-0000-0000-0000-000000000001','WO-L3','Open'),   -- one phase only
 ('b7000000-0000-0000-0000-000000000004','c1000000-0000-0000-0000-000000000001','WO-L4','Open'),   -- no schedule, no-op updates
 ('b7000000-0000-0000-0000-000000000005','c1000000-0000-0000-0000-000000000001','WO-L5','Open');   -- one task, no-op update
INSERT INTO job_tasks (company_id, job_id, sort_order, task_name) VALUES
 ('c1000000-0000-0000-0000-000000000001','b7000000-0000-0000-0000-000000000002', 10, 't'),
 ('c1000000-0000-0000-0000-000000000001','b7000000-0000-0000-0000-000000000005', 10, 't');
INSERT INTO job_phases (company_id, job_id, sort_order, name) VALUES
 ('c1000000-0000-0000-0000-000000000001','b7000000-0000-0000-0000-000000000003', 10, 'p');

DO $$
DECLARE
  g oid := 'public.jobs_company_change_guard()'::regprocedure;
  src text; imp text; exp text; r text; rl text;
  j1 uuid := 'b7000000-0000-0000-0000-000000000001'; j2 uuid := 'b7000000-0000-0000-0000-000000000002';
  j3 uuid := 'b7000000-0000-0000-0000-000000000003'; j4 uuid := 'b7000000-0000-0000-0000-000000000004';
  j5 uuid := 'b7000000-0000-0000-0000-000000000005';
BEGIN
  -- ===== shape =====
  PERFORM pg_temp.expect('struct: SECURITY DEFINER with a pinned search_path',
    (SELECT prosecdef::text || coalesce(array_to_string(proconfig, ';'), '') FROM pg_proc WHERE oid = g), 'truesearch_path=public, pg_temp');
  FOREACH rl IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = rl) THEN
      PERFORM pg_temp.expect('struct: no EXECUTE for ' || rl, has_function_privilege(rl, g, 'EXECUTE')::text, 'false');
    END IF;
  END LOOP;
  PERFORM pg_temp.expect('struct: no EXECUTE for PUBLIC',
    (SELECT (aclcontains_public)::text FROM (SELECT coalesce(bool_or(a.grantee = 0), false) AS aclcontains_public FROM pg_proc p, aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) a WHERE p.oid = g) s), 'false');
  PERFORM pg_temp.expect('struct: one enabled BEFORE UPDATE OF company_id row trigger on jobs',
    (SELECT count(*)::text FROM pg_trigger t WHERE t.tgname = 'jobs_company_change_guard' AND t.tgrelid = 'public.jobs'::regclass AND NOT t.tgisinternal
        AND t.tgenabled = 'O' AND (t.tgtype & 1) = 1 AND (t.tgtype & 2) = 2 AND (t.tgtype & 16) = 16 AND t.tgfoid = g
        AND (SELECT array_agg(a.attname::text) FROM pg_attribute a WHERE a.attrelid = 'public.jobs'::regclass AND a.attnum = ANY (t.tgattr)) = ARRAY['company_id']), '1');

  -- ===== the lock: same key as import and export, taken before the existence check =====
  SELECT prosrc INTO src FROM pg_proc WHERE oid = g;
  SELECT prosrc INTO imp FROM pg_proc WHERE proname = 'import_job_schedule' AND pronamespace = 'public'::regnamespace;
  SELECT prosrc INTO exp FROM pg_proc WHERE proname = 'schedule_export_core' AND pronamespace = 'public'::regnamespace;
  PERFORM pg_temp.expect('key: import_job_schedule locks hashtext(job id text)', (position('pg_advisory_xact_lock(hashtext(p_job_id::text))' IN imp) > 0)::text, 'true');
  PERFORM pg_temp.expect('key: schedule_export_core locks hashtext(job id text)', (position('pg_advisory_xact_lock(hashtext(p_job_id::text))' IN exp) > 0)::text, 'true');
  PERFORM pg_temp.expect('key: the guard locks hashtext(job id text) too', (position('PERFORM pg_advisory_xact_lock(hashtext(OLD.id::text))' IN src) > 0)::text, 'true');
  PERFORM pg_temp.expect('order: the lock comes BEFORE the look at schedule rows',
    (position('pg_advisory_xact_lock' IN src) > 0 AND position('pg_advisory_xact_lock' IN src) < position('EXISTS (SELECT 1 FROM job_phases' IN src))::text, 'true');

  -- ===== behaviour =====
  PERFORM pg_temp.expect('lock: no lock held before any company change', pg_temp.held(j1, 'ExclusiveLock'), '0');
  PERFORM pg_temp.expect('move: a job without a schedule can change company', pg_temp.mv(j1), 'changed');
  PERFORM pg_temp.expect('lock: the change took an EXCLUSIVE advisory lock on exactly the key import and export use', pg_temp.held(j1, 'ExclusiveLock'), '1');
  PERFORM pg_temp.expect('lock: and no shared one', pg_temp.held(j1, 'ShareLock'), '0');
  PERFORM pg_temp.expect('move: the job really is in the new company',
    (SELECT company_id::text FROM jobs WHERE id = j1), 'c2000000-0000-0000-0000-000000000002');
  PERFORM pg_temp.expect('refused: a job with a task keeps its company (A2C02)', pg_temp.mv(j2), 'A2C02');
  PERFORM pg_temp.expect('refused: a job with only a phase keeps its company (A2C02)', pg_temp.mv(j3), 'A2C02');
  PERFORM pg_temp.expect('refused: and its company is unchanged',
    (SELECT string_agg(company_id::text, ',' ORDER BY id) FROM jobs WHERE id IN (j2, j3)),
    'c1000000-0000-0000-0000-000000000001,c1000000-0000-0000-0000-000000000001');
  -- updates that do not change the company take no lock and are never refused
  UPDATE jobs SET company_id = company_id WHERE id = j4;
  PERFORM pg_temp.expect('no-op: setting the same company on a job without a schedule takes no lock', pg_temp.held(j4, 'ExclusiveLock'), '0');
  UPDATE jobs SET company_id = company_id, job_no = 'WO-L5b' WHERE id = j5;
  PERFORM pg_temp.expect('no-op: the same company on a job WITH a schedule is allowed', (SELECT job_no FROM jobs WHERE id = j5), 'WO-L5b');
  PERFORM pg_temp.expect('no-op: ... and takes no lock', pg_temp.held(j5, 'ExclusiveLock'), '0');
  UPDATE jobs SET job_no = 'WO-L2b' WHERE id = j2;
  PERFORM pg_temp.expect('no-op: another column on a job with a schedule is allowed', (SELECT job_no FROM jobs WHERE id = j2), 'WO-L2b');
  PERFORM pg_temp.expect('no-op: ... and takes no lock', pg_temp.held(j2, 'ExclusiveLock'), '0');
  RAISE NOTICE 'DONE a2a_company_lock single-session checks';
END $$;
ROLLBACK;
