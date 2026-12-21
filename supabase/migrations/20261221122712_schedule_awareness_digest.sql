-- Runs generate-awareness-digest for every user once a day, so notifications are created
-- even for people who have not opened the app (the client-side refreshDigestIfDue only
-- covers users who do).
--
-- The function's all-users run requires the service-role key. It is read from Vault at
-- run time, so it never appears in this migration. Before this job can succeed, store it
-- once in the SQL editor (not in a migration):
--
--   select vault.create_secret('<service-role key>', 'service_role_key');
--
-- pg_cron and pg_net are already enabled by the remote_schema migration.

select cron.schedule(
  'daily-awareness-digest',
  '30 3 * * *', -- 03:30 UTC = 09:00 IST
  $$
  select net.http_post(
    url := 'https://hnkcxtsnqfapnulkhsao.supabase.co/functions/v1/generate-awareness-digest',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || (
        select decrypted_secret from vault.decrypted_secrets where name = 'service_role_key'
      )
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 300000
  );
  $$
);
