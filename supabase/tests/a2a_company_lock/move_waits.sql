-- Session B of race_company.sh: an admin moves the same job to company 2 while A's transaction is still open.
SELECT clock_timestamp() AS t0 \gset
UPDATE jobs SET company_id = 'c2000000-0000-0000-0000-000000000002' WHERE id = 'b2000000-0000-0000-0000-0000000000e1';
SELECT 'B update done';
SELECT 'B waited_ms ' || (extract(epoch FROM clock_timestamp() - :'t0'::timestamptz) * 1000)::int;
