-- Paid cloud archive for receipt images (Cloudflare R2, Infrequent Access).
-- Objects live in R2 under <user_id>/<yyyy-mm>/<receipt_id>.<ext>; this table
-- records what each user has archived. Only edge functions (service role) write.

create table public.archive_entitlements (
  user_id uuid primary key references auth.users(id) on delete cascade,
  active boolean not null default false,
  plan text,
  expires_at timestamptz,
  updated_at timestamptz not null default now()
);
alter table public.archive_entitlements enable row level security;
create policy "archive entitlement: read own" on public.archive_entitlements
  for select to authenticated using (user_id = (select auth.uid()));
-- No write policies. Grant access by hand until payments exist:
--   insert into public.archive_entitlements (user_id, active, plan) values ('<uuid>', true, 'beta')
--   on conflict (user_id) do update set active = true, updated_at = now();

create table public.archived_images (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  receipt_id text not null,
  object_key text not null unique,
  mime_type text not null,
  size_bytes bigint not null check (size_bytes >= 0),
  created_at timestamptz not null default now(),
  unique (user_id, receipt_id)
);
create index on public.archived_images (user_id, created_at desc);
alter table public.archived_images enable row level security;
create policy "archived images: read own" on public.archived_images
  for select to authenticated using (user_id = (select auth.uid()));
