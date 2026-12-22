-- Local test for the private student-ID bucket migration. A minimal stub of
-- Supabase's storage schema stands in for the real one. Throwaway DB only.
\set ON_ERROR_STOP on
do $$ begin
  if not exists (select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname='service_role') then create role service_role nologin bypassrls; end if;
end $$;
create schema storage;
create table storage.buckets (id text primary key, name text, public boolean, file_size_limit bigint, allowed_mime_types text[]);
create table storage.objects (id bigserial primary key, bucket_id text, name text);
alter table storage.objects enable row level security;
-- A permissive policy someone might add later; the restrictive one must still win.
create policy careless_allow_all on storage.objects for all to anon, authenticated using (true) with check (true);
grant usage on schema storage, public to anon, authenticated, service_role;
grant select, insert, update, delete on storage.objects to anon, authenticated, service_role;
grant usage on sequence storage.objects_id_seq to anon, authenticated, service_role;
insert into storage.objects(bucket_id,name) values ('student-id-proofs','student_id_proofs/u1/abcdefghijklmnopqrst.jpg'),('avatars','a.jpg');
-- pre-existing public bucket must be forced private by the migration
insert into storage.buckets values ('student-id-proofs','student-id-proofs',true,99999999,array['image/png']);
\i supabase/migrations/202611260001_student_proofs.sql
do $$ begin
  assert (select public=false and file_size_limit=5242880 and allowed_mime_types=array['image/jpeg'] from storage.buckets where id='student-id-proofs');
end $$;
create function pg_temp.sub(n int) returns text language sql as $$ select 'sub'||lpad(n::text,17,'0') $$;
set role anon;
do $$ begin
  assert (select count(*) from storage.objects where bucket_id='student-id-proofs')=0, 'anon can see proofs';
  assert (select count(*) from storage.objects where bucket_id='avatars')=1, 'other buckets unaffected';
  begin insert into storage.objects(bucket_id,name) values ('student-id-proofs','x.jpg'); raise exception 'anon wrote a proof';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
set role authenticated;
do $$ begin
  assert (select count(*) from storage.objects where bucket_id='student-id-proofs')=0, 'authenticated can see proofs';
  begin perform public.wastealth_reserve_proof('u1', pg_temp.sub(1), 1000); raise exception 'authenticated executed RPC';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
set role service_role;
do $$ declare i int; begin
  assert public.wastealth_reserve_proof('u1', 'short', 1000)='invalid';
  assert public.wastealth_reserve_proof('u1', pg_temp.sub(1), 6000000)='invalid';
  for i in 1..3 loop assert public.wastealth_reserve_proof('u1', pg_temp.sub(i), 1000)='ok'; end loop;
  assert public.wastealth_reserve_proof('u1', pg_temp.sub(1), 1000)='duplicate';
  assert public.wastealth_reserve_proof('u1', pg_temp.sub(4), 1000)='quota', 'per-student 3/day';
  for i in 1..97 loop assert public.wastealth_reserve_proof('g'||i, pg_temp.sub(100+i), 1000)='ok'; end loop;
  assert public.wastealth_reserve_proof('late', pg_temp.sub(999), 1000)='quota', 'project 100/day';
end $$;
reset role;
select 'PASS student proof migration' as result;
