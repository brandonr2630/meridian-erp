-- Scenario 2, session A: a company 1 writer appends a schedule while B's company change is still open.
SELECT clock_timestamp() AS t0 \gset
SELECT public.t_imp('authenticated', public.t_u('ops'), 'b2000000-0000-0000-0000-0000000000e1', 'append',
  public.t_pl(jsonb_build_array(public.t_ph(1, 'P')), jsonb_build_array(public.t_tk(2, 'B1', 1), public.t_tk(3, 'B2', 1)), NULL)) AS res \gset
SELECT 'A result ' || left(:'res', 80);
SELECT 'A waited_ms ' || (extract(epoch FROM clock_timestamp() - :'t0'::timestamptz) * 1000)::int;
