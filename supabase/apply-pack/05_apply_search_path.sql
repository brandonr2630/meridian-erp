-- Advisor to-do (function_search_path_mutable): pin the search_path of two pure IMMUTABLE date helpers. Changes no data and no behaviour.
-- Rollback: 95_rollback_search_path.sql. Verify: 06_verify_search_path.sql (read-only).
ALTER FUNCTION job_sched_dfin(date) SET search_path = public, pg_temp;
ALTER FUNCTION job_sched_dadd(date, bigint) SET search_path = public, pg_temp;
