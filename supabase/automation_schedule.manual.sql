-- MANUAL ACTIVATION ONLY, AFTER STAGING AND EXPLICIT APPROVAL.
-- First enable Supabase Cron (pg_cron), pg_net and Vault in the dashboard.
-- In Vault UI create: wastealth_project_url (https://YOUR-REF.supabase.co),
-- wastealth_automation_secret, wastealth_smart_alert_secret.
-- Secrets must match the respective Edge Function secrets. Never paste them into this SQL.
-- Disable/unschedule older overlapping smart alert cron jobs first.
select cron.schedule('wastealth-events-v1','*/10 * * * *',$job$
 select net.http_post(
   url := (select decrypted_secret from vault.decrypted_secrets where name='wastealth_project_url') || '/functions/v1/campus-automation',
   headers := jsonb_build_object('Content-Type','application/json','x-worker-mode','events','x-cron-secret',(select decrypted_secret from vault.decrypted_secrets where name='wastealth_automation_secret')),
   body := '{}'::jsonb, timeout_milliseconds := 60000);
$job$);
select cron.schedule('wastealth-sos-v1','*/5 * * * *',$job$
 select net.http_post(
   url := (select decrypted_secret from vault.decrypted_secrets where name='wastealth_project_url') || '/functions/v1/campus-automation',
   headers := jsonb_build_object('Content-Type','application/json','x-worker-mode','sos','x-cron-secret',(select decrypted_secret from vault.decrypted_secrets where name='wastealth_automation_secret')),
   body := '{}'::jsonb, timeout_milliseconds := 60000);
$job$);
select cron.schedule('wastealth-smart-v1','17 * * * *',$job$
 select net.http_post(
   url := (select decrypted_secret from vault.decrypted_secrets where name='wastealth_project_url') || '/functions/v1/smart-campus-alerts',
   headers := jsonb_build_object('Content-Type','application/json','x-cron-secret',(select decrypted_secret from vault.decrypted_secrets where name='wastealth_smart_alert_secret')),
   body := '{}'::jsonb, timeout_milliseconds := 60000);
$job$);
-- Inspect cron.job_run_details and HTTP response status in net._http_response;
-- a successful Cron SQL invocation alone does NOT prove successful Edge execution.
-- Emergency stop (execute individually when needed):
-- select cron.unschedule('wastealth-events-v1');
-- select cron.unschedule('wastealth-sos-v1');
-- select cron.unschedule('wastealth-smart-v1');
