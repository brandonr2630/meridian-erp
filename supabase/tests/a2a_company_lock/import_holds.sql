-- Session A of race_company.sh: a company 1 writer appends a schedule to the empty job and keeps the transaction open for 4 s.
SELECT clock_timestamp() AS t0 \gset
BEGIN;
SELECT public.t_imp('authenticated', public.t_u('ops'), 'b2000000-0000-0000-0000-0000000000e1', 'append',
  public.t_pl(jsonb_build_array(public.t_ph(1, 'P')), jsonb_build_array(public.t_tk(2, 'B1', 1), public.t_tk(3, 'B2', 1)), NULL)) AS res \gset
SELECT pg_sleep(4);
COMMIT;
SELECT 'A result ' || left(:'res', 60);
SELECT 'A total_ms ' || (extract(epoch FROM clock_timestamp() - :'t0'::timestamptz) * 1000)::int;
