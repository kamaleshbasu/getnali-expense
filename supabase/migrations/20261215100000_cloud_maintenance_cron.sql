-- Daily Cloud housekeeping with pg_cron (see functions/cloud-maintenance).
-- The shared secret is generated here and kept in Vault: nobody has to copy
-- it anywhere. The function checks it with private.cron_secret_ok().
create extension if not exists pg_cron;
create extension if not exists pg_net;

-- Project URL and secret, stored once.
do $$
begin
  if not exists (select 1 from vault.secrets where name = 'project_url') then
    perform vault.create_secret('https://fxzwymndjqngnohsskqp.supabase.co', 'project_url');
  end if;
  if not exists (select 1 from vault.secrets where name = 'cloud_maintenance_secret') then
    perform vault.create_secret(encode(extensions.gen_random_bytes(32), 'hex'), 'cloud_maintenance_secret');
  end if;
end $$;

-- True if [p_secret] matches the Vault secret. Only the service role (the
-- edge function) may call it.
create or replace function public.cron_secret_ok(p_secret text)
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(p_secret, '') <> '' and exists (
    select 1 from vault.decrypted_secrets
     where name = 'cloud_maintenance_secret' and decrypted_secret = p_secret
  );
$$;
revoke all on function public.cron_secret_ok(text) from public, anon, authenticated;
grant execute on function public.cron_secret_ok(text) to service_role;

-- Every day at 03:15 UTC.
select cron.unschedule('cloud-maintenance') where exists (select 1 from cron.job where jobname = 'cloud-maintenance');
select cron.schedule(
  'cloud-maintenance',
  '15 3 * * *',
  $job$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url') || '/functions/v1/cloud-maintenance',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cloud_maintenance_secret')
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 60000
  );
  $job$
);
