-- Cloud storage plan (v1.3.0): receipts sync across phones for paying users.
--   * Receipt records live in public.cloud_receipts (one row per receipt).
--   * Images live in R2, recorded in public.archived_images (shared with the
--     image archive), so one quota covers both.
--   * The plan is sold only through the App Store and Google Play. Edge
--     functions verify purchases with the stores and set the entitlement.

-- Plan tiers. quota_bytes is what the user may keep in R2.
create table public.cloud_plans (
  product_id text primary key,
  tier text not null,
  quota_bytes bigint not null check (quota_bytes > 0)
);
insert into public.cloud_plans (product_id, tier, quota_bytes) values
  ('cloud_5gb_monthly', 'cloud_5gb', 5::bigint * 1024 * 1024 * 1024),
  ('cloud_20gb_monthly', 'cloud_20gb', 20::bigint * 1024 * 1024 * 1024);
alter table public.cloud_plans enable row level security;
create policy "cloud plans: readable" on public.cloud_plans for select to authenticated using (true);

-- The entitlement row gains the tier, its quota and where it was bought.
alter table public.archive_entitlements
  add column if not exists tier text,
  add column if not exists quota_bytes bigint,
  add column if not exists store text check (store in ('app_store', 'play', 'manual')),
  add column if not exists product_id text,
  add column if not exists auto_renew boolean,
  -- Set when the plan stops; the cloud copy is deleted 30 days later.
  add column if not exists lapsed_at timestamptz,
  add column if not exists lapse_warned_at timestamptz;

-- Store purchases and the account they belong to. A purchase (Apple original
-- transaction id or Google purchase token) can only ever unlock one account.
create table public.store_purchases (
  store text not null check (store in ('app_store', 'play')),
  purchase_id text not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id text not null,
  expires_at timestamptz,
  status text not null,
  raw jsonb,
  updated_at timestamptz not null default now(),
  primary key (store, purchase_id)
);
create index on public.store_purchases (user_id);
alter table public.store_purchases enable row level security;
create policy "store purchases: read own" on public.store_purchases
  for select to authenticated using (user_id = (select auth.uid()));

create or replace function private.cloud_entitled(p_user uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.archive_entitlements e
     where e.user_id = p_user and e.active
       and (e.expires_at is null or e.expires_at > now())
  );
$$;
revoke all on function private.cloud_entitled(uuid) from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.cloud_entitled(uuid) to authenticated;

-- One row per receipt. data is the receipt with its items and taxes as the
-- app stores them; has_image says an image is in R2 (archived_images).
create table public.cloud_receipts (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null check (id ~ '^[A-Za-z0-9-]{1,64}$'),
  data jsonb not null,
  has_image boolean not null default false,
  deleted boolean not null default false,
  client_updated_at timestamptz not null,
  -- Server clock, for "what changed since I last pulled".
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);
create index on public.cloud_receipts (user_id, updated_at);
alter table public.cloud_receipts enable row level security;

-- Reading your own copy stays possible after a plan lapses (to get it back
-- onto a phone); writing needs an active plan.
create policy "cloud receipts: read own" on public.cloud_receipts
  for select to authenticated using (user_id = (select auth.uid()));
create policy "cloud receipts: insert own while entitled" on public.cloud_receipts
  for insert to authenticated
  with check (user_id = (select auth.uid()) and private.cloud_entitled((select auth.uid())));
create policy "cloud receipts: update own while entitled" on public.cloud_receipts
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()) and private.cloud_entitled((select auth.uid())));
create policy "cloud receipts: delete own" on public.cloud_receipts
  for delete to authenticated using (user_id = (select auth.uid()));

-- Server time decides ordering; a write never moves a row back in time.
create or replace function public.cloud_receipts_touch()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := clock_timestamp();
  if tg_op = 'UPDATE' and new.client_updated_at < old.client_updated_at then
    -- An older edit from another phone: keep the newer one.
    return null;
  end if;
  return new;
end;
$$;
create trigger cloud_receipts_touch before insert or update on public.cloud_receipts
  for each row execute function public.cloud_receipts_touch();

-- Bytes the user keeps in R2, and their limit.
create or replace function public.cloud_usage()
returns table (used_bytes bigint, quota_bytes bigint, tier text, active boolean, expires_at timestamptz, store text)
language sql stable security definer set search_path = '' as $$
  select
    coalesce((select sum(a.size_bytes) from public.archived_images a where a.user_id = auth.uid()), 0)::bigint,
    e.quota_bytes, e.tier,
    coalesce(e.active and (e.expires_at is null or e.expires_at > now()), false),
    e.expires_at, e.store
  from (select 1) one
  left join public.archive_entitlements e on e.user_id = auth.uid();
$$;
revoke all on function public.cloud_usage() from public, anon;
grant execute on function public.cloud_usage() to authenticated;
