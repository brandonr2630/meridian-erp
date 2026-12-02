-- Scenario 2, session B: an admin moves the empty job to company 2 and keeps the transaction open for 4 s.
BEGIN;
UPDATE jobs SET company_id = 'c2000000-0000-0000-0000-000000000002' WHERE id = 'b2000000-0000-0000-0000-0000000000e1';
SELECT pg_sleep(4);
COMMIT;
SELECT 'B committed';
