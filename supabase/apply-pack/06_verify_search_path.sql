-- Read-only. Expect 2 rows, each with proconfig containing search_path=public, pg_temp.
select proname, pg_get_function_identity_arguments(oid) as args, proconfig from pg_proc
 where pronamespace = 'public'::regnamespace and proname in ('job_sched_dfin', 'job_sched_dadd') order by proname;
