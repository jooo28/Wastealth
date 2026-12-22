-- Local test for the item-photo quota migrations. Runs only against a
-- throwaway local PostgreSQL (release_tools/run_sql_tests.sh), never Supabase.
\set ON_ERROR_STOP on
do $$ begin
  if not exists (select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname='service_role') then create role service_role nologin bypassrls; end if;
end $$;
grant usage on schema public to anon, authenticated, service_role;
\i supabase/migrations/202612010001_public_upload_quota.sql
\i supabase/migrations/202612210001_public_upload_production_limits.sql
create function pg_temp.req(n int) returns text language sql as $$ select lpad(to_hex(n),32,'0') $$;
set role service_role;
do $$ declare r text; i int; begin
  -- invalid input is refused before any write
  assert public.wastealth_reserve_public_upload('bad uid!', pg_temp.req(1), 1000)='invalid';
  assert public.wastealth_reserve_public_upload('u1', 'not-hex', 1000)='invalid';
  assert public.wastealth_reserve_public_upload('u1', pg_temp.req(1), 9000000)='invalid';
  -- per-student limit: 20 per 24 h
  for i in 1..20 loop assert public.wastealth_reserve_public_upload('u1', pg_temp.req(i), 1000)='ok', 'per-user '||i; end loop;
  assert public.wastealth_reserve_public_upload('u1', pg_temp.req(21), 1000)='quota';
  assert public.wastealth_reserve_public_upload('u2', pg_temp.req(5), 1000)='duplicate';
  -- project count limit: 300 per 24 h
  for i in 100..379 loop r := public.wastealth_reserve_public_upload('s'||(i/20), pg_temp.req(i), 1000); assert r='ok', 'global '||i||' '||r; end loop;
  assert (select count(*) from public.wastealth_public_upload_reservations)=300;
  assert public.wastealth_reserve_public_upload('late', pg_temp.req(999), 1000)='quota';
  -- project byte limit: 100 MB per 24 h
  delete from public.wastealth_public_upload_reservations;
  for i in 1..11 loop assert public.wastealth_reserve_public_upload('b'||i, pg_temp.req(2000+i), 8388608)='ok'; end loop;
  assert public.wastealth_reserve_public_upload('b99', pg_temp.req(2999), 8388608)='quota';
end $$;
-- time travel needs UPDATE, which service_role deliberately does not have
reset role;
update public.wastealth_public_upload_reservations set created_at=now()-interval '2 days';
set role service_role;
do $$ begin
  -- rows older than 24 h no longer count against the limits
  assert public.wastealth_reserve_public_upload('b99', pg_temp.req(3000), 8388608)='ok';
end $$;
reset role;
update public.wastealth_public_upload_reservations set created_at=now()-interval '8 days';
set role service_role;
do $$ begin
  -- rows older than 7 days are pruned
  assert public.wastealth_reserve_public_upload('b99', pg_temp.req(3001), 1000)='ok';
  assert (select count(*) from public.wastealth_public_upload_reservations)=1;
end $$;
reset role;
-- clients cannot call the RPC or read the table
set role anon;
do $$ begin
  begin perform public.wastealth_reserve_public_upload('u9', pg_temp.req(77), 1000); raise exception 'anon executed RPC';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
set role authenticated;
do $$ begin
  begin perform count(*) from public.wastealth_public_upload_reservations; raise exception 'authenticated read table';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select 'PASS public upload quota migrations' as result;
