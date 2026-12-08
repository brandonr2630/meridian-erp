-- Undoes 05_apply_search_path.sql.
ALTER FUNCTION job_sched_dfin(date) RESET search_path;
ALTER FUNCTION job_sched_dadd(date, bigint) RESET search_path;
