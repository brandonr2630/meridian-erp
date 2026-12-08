-- Read-only pre-check (4 rows) to run in the Supabase SQL Editor BEFORE applying anything below. Changes nothing.
-- Row 1: the live CHECK constraints of job_audit_log (must allow 'schedule_exported' and 'schedule_imported', or be absent).
-- Row 2: the live policies of job_audit_log (expect only the D0c ones; any other permissive INSERT/ALL policy makes 40_apply_audit_reserved refuse).
-- Row 3: owner and SECURITY DEFINER flag of lock_job_baseline (the functions applied below must end up with the same owner).
-- Row 4: the action types already in the table.
select 1 as n, 'job_audit_log CHECKs' as what,
       coalesce(string_agg(conname || ': ' || pg_get_constraintdef(oid), E'\n'), '(none)') as result
  from pg_constraint where conrelid = 'public.job_audit_log'::regclass and contype = 'c'
union all
select 2, 'job_audit_log policies',
       coalesce(string_agg(policyname || ' | ' || cmd || ' | ' || permissive || ' | roles=' || roles::text || ' | check=' || coalesce(with_check, '-'), E'\n'), '(none)')
  from pg_policies where schemaname = 'public' and tablename = 'job_audit_log'
union all
select 3, 'owner of lock_job_baseline',
       coalesce(string_agg(pg_get_userbyid(proowner) || ' secdef=' || prosecdef::text, E'\n'), '(not found)')
  from pg_proc where pronamespace = 'public'::regnamespace and proname = 'lock_job_baseline'
union all
select 4, 'existing action_types',
       coalesce(string_agg(action_type || ' x' || n, E'\n' order by action_type), '(empty)')
  from (select action_type, count(*) n from public.job_audit_log group by 1) s
order by n;
