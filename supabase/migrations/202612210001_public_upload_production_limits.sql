-- Production limits for the protected item-photo upload (public-item-upload).
-- Non-destructive: replaces only the reservation function body. The table,
-- its RLS lock-down and the grants from 202612010001 are unchanged.
-- Apply after 202612010001_public_upload_quota.sql (supabase db push does).
--
-- Limits (per rolling 24 hours):
--   per student ............ 20 photos   (four listings with five photos)
--   whole project ........... 300 photos  (was 100 for staging)
--   whole project bytes ..... 100 MB      (unchanged; protects Cloudinary credits)
-- Tune the three numbers below if campus usage needs it, and keep an eye on
-- Cloudinary usage. Raising them never weakens authentication or approval
-- checks, which happen in the Edge Function before a reservation.
begin;
create or replace function public.wastealth_reserve_public_upload(p_uid text,p_request text,p_bytes integer)
returns text language plpgsql security invoker set search_path='' as $$
begin
  if p_uid is null or p_request is null or p_bytes is null or p_uid !~ '^[A-Za-z0-9_-]{1,128}$' or p_request !~ '^[a-f0-9]{32}$' or p_bytes not between 12 and 8388608 then return 'invalid'; end if;
  -- A global lock covers both account and project limits, even concurrent uploads.
  perform pg_catalog.pg_advisory_xact_lock(193613,20261201);
  delete from public.wastealth_public_upload_reservations where created_at < now()-interval '7 days';
  if exists(select 1 from public.wastealth_public_upload_reservations where request_id=p_request) then return 'duplicate'; end if;
  if (select count(*) from public.wastealth_public_upload_reservations where uid=p_uid and created_at > now()-interval '24 hours') >= 20 then return 'quota'; end if;
  if (select count(*) from public.wastealth_public_upload_reservations where created_at > now()-interval '24 hours') >= 300 then return 'quota'; end if;
  if (select coalesce(sum(bytes),0) from public.wastealth_public_upload_reservations where created_at > now()-interval '24 hours')+p_bytes > 100000000 then return 'quota'; end if;
  insert into public.wastealth_public_upload_reservations(uid,request_id,bytes) values(p_uid,p_request,p_bytes);
  return 'ok';
end; $$;
revoke all on function public.wastealth_reserve_public_upload(text,text,integer) from public,anon,authenticated;
grant execute on function public.wastealth_reserve_public_upload(text,text,integer) to service_role;
commit;
