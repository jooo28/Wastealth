-- Run in a dedicated Supabase Free project. No client can access evidence directly.
begin;
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('student-id-proofs','student-id-proofs',false,5242880,array['image/jpeg'])
on conflict (id) do update set public=false,file_size_limit=5242880,allowed_mime_types=array['image/jpeg'];
-- Restrictive policies also block access if another permissive policy is added later.
drop policy if exists wastealth_block_direct_proofs on storage.objects;
create policy wastealth_block_direct_proofs on storage.objects as restrictive
for all to anon, authenticated
using (bucket_id <> 'student-id-proofs')
with check (bucket_id <> 'student-id-proofs');

-- Service-only quota reservation; deliberately fail closed for aborted uploads.
create table if not exists public.wastealth_proof_reservations (
  uid text not null, submission_id text not null, bytes integer not null check(bytes between 1 and 5242880),
  created_at timestamptz not null default now(), primary key(uid,submission_id)
);
alter table public.wastealth_proof_reservations enable row level security;
revoke all on public.wastealth_proof_reservations from public,anon,authenticated;
grant select,insert,delete on public.wastealth_proof_reservations to service_role;
create or replace function public.wastealth_reserve_proof(p_uid text,p_submission text,p_bytes integer)
returns text language plpgsql security invoker set search_path='' as $$
begin
  if p_uid is null or p_submission is null or p_bytes is null or p_uid !~ '^[A-Za-z0-9_-]{1,128}$' or p_submission !~ '^[A-Za-z0-9]{20}$' or p_bytes not between 1 and 5242880 then return 'invalid'; end if;
  perform pg_catalog.pg_advisory_xact_lock(193613, 20261126);
  if exists(select 1 from public.wastealth_proof_reservations where uid=p_uid and submission_id=p_submission) then return 'duplicate'; end if;
  if (select count(*) from public.wastealth_proof_reservations where uid=p_uid and created_at > now()-interval '24 hours') >= 3 then return 'quota'; end if;
  if (select count(*) from public.wastealth_proof_reservations where created_at > now()-interval '24 hours') >= 100 then return 'quota'; end if;
  if (select coalesce(sum(bytes),0) from public.wastealth_proof_reservations)+p_bytes > 750000000 then return 'quota'; end if;
  insert into public.wastealth_proof_reservations(uid,submission_id,bytes) values(p_uid,p_submission,p_bytes);
  return 'ok';
end; $$;
revoke all on function public.wastealth_reserve_proof(text,text,integer) from public,anon,authenticated;
grant execute on function public.wastealth_reserve_proof(text,text,integer) to service_role;
commit;
