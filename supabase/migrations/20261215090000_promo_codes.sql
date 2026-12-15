-- Promo codes for the Cloud plan. Created only from the admin's own machine
-- (scripts/promo-codes.mjs with the service-role key, or the SQL below); each grants a tier for a fixed time (default 1 year).
-- Redeeming one adds a 'promo' row to store_purchases, so the entitlement
-- logic treats it like any other plan (the biggest live plan wins).

alter table public.store_purchases drop constraint if exists store_purchases_store_check;
alter table public.store_purchases
  add constraint store_purchases_store_check check (store in ('app_store', 'play', 'promo'));
alter table public.archive_entitlements drop constraint if exists archive_entitlements_store_check;
alter table public.archive_entitlements
  add constraint archive_entitlements_store_check check (store in ('app_store', 'play', 'manual', 'promo'));

create table public.promo_codes (
  code text primary key check (code ~ '^[A-Z0-9-]{6,40}$'),
  product_id text not null references public.cloud_plans(product_id),
  duration_days integer not null default 365 check (duration_days between 1 and 1830),
  max_redemptions integer not null default 1 check (max_redemptions >= 1),
  redeemed_count integer not null default 0,
  -- Last day the code can be redeemed (not how long the plan lasts).
  valid_until timestamptz,
  disabled boolean not null default false,
  note text,
  created_at timestamptz not null default now()
);
-- Admin only: no policies, so only the service role reads or writes.
alter table public.promo_codes enable row level security;

create table public.promo_redemptions (
  code text not null references public.promo_codes(code) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  redeemed_at timestamptz not null default now(),
  expires_at timestamptz not null,
  primary key (code, user_id)
);
alter table public.promo_redemptions enable row level security;
create policy "promo redemptions: read own" on public.promo_redemptions
  for select to authenticated using (user_id = (select auth.uid()));

-- Redeems [p_code] for [p_user] atomically. Returns the plan's end date.
-- Raises a readable error for an unknown, used-up, expired or repeat code.
-- A second code for the same tier extends from the current end date.
create or replace function private.redeem_promo(p_code text, p_user uuid)
returns timestamptz language plpgsql security definer set search_path = '' as $$
declare
  c public.promo_codes%rowtype;
  v_start timestamptz;
  v_end timestamptz;
begin
  select * into c from public.promo_codes where code = upper(trim(p_code)) for update;
  if not found or c.disabled then
    raise exception 'promo:invalid' using hint = 'That code isn''t valid.';
  end if;
  if c.valid_until is not null and c.valid_until < now() then
    raise exception 'promo:expired' using hint = 'That code has expired.';
  end if;
  if c.redeemed_count >= c.max_redemptions then
    raise exception 'promo:used' using hint = 'That code has already been used.';
  end if;
  if exists (select 1 from public.promo_redemptions r where r.code = c.code and r.user_id = p_user) then
    raise exception 'promo:repeat' using hint = 'You''ve already used this code.';
  end if;

  select greatest(now(), coalesce(max(s.expires_at), now())) into v_start
    from public.store_purchases s
   where s.user_id = p_user and s.store = 'promo' and s.product_id = c.product_id;
  v_end := v_start + make_interval(days => c.duration_days);

  insert into public.promo_redemptions (code, user_id, expires_at) values (c.code, p_user, v_end);
  update public.promo_codes set redeemed_count = redeemed_count + 1 where code = c.code;
  insert into public.store_purchases (store, purchase_id, user_id, product_id, expires_at, status, raw)
  values ('promo', c.code || ':' || p_user, p_user, c.product_id, v_end, 'active',
          jsonb_build_object('code', c.code, 'days', c.duration_days));
  return v_end;
end;
$$;
revoke all on function private.redeem_promo(text, uuid) from public, anon, authenticated;

-- Wrapper the edge function calls with the service role.
create or replace function public.redeem_promo_admin(p_code text, p_user uuid)
returns timestamptz language sql security definer set search_path = '' as $$
  select private.redeem_promo(p_code, p_user);
$$;
revoke all on function public.redeem_promo_admin(text, uuid) from public, anon, authenticated;
grant execute on function public.redeem_promo_admin(text, uuid) to service_role;

-- Creating codes by hand in the SQL editor, if ever needed:
--   insert into public.promo_codes (code, product_id, note)
--   values ('NALI-20GB-LAUNCH', 'cloud_20gb_monthly', 'launch partners');
