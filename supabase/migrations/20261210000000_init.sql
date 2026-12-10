-- nali expenses: only what sharing needs lives in the cloud.
-- Receipts themselves stay in each owner's on-device SQLite.

-- Profiles ------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
create policy "profiles: read own" on public.profiles
  for select to authenticated using (id = (select auth.uid()));

-- One ledger per owner. Invitees submit receipts into it.
create table public.ledgers (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references auth.users(id) on delete cascade,
  owner_email text not null,
  name text not null default 'Receipts',
  created_at timestamptz not null default now()
);
alter table public.ledgers enable row level security;

create table public.ledger_members (
  id uuid primary key default gen_random_uuid(),
  ledger_id uuid not null references public.ledgers(id) on delete cascade,
  email text not null check (email = lower(email)),
  user_id uuid references auth.users(id) on delete cascade,
  default_action text not null default 'accept' check (default_action in ('accept', 'reject')),
  status text not null default 'invited' check (status in ('invited', 'active', 'revoked')),
  invited_at timestamptz not null default now(),
  joined_at timestamptz,
  unique (ledger_id, email)
);
create index on public.ledger_members (user_id);
create index on public.ledger_members (email);
create index on public.profiles (lower(email));
alter table public.ledger_members enable row level security;

create table public.submissions (
  id uuid primary key default gen_random_uuid(),
  ledger_id uuid not null references public.ledgers(id) on delete cascade,
  uploaded_by uuid not null references auth.users(id) on delete cascade,
  uploader_email text not null,
  storage_path text not null unique,
  mime_type text not null default 'image/jpeg'
    check (mime_type in ('image/jpeg', 'image/png', 'image/webp', 'application/pdf')),
  status text not null default 'accepted' check (status in ('accepted', 'rejected')),
  imported_at timestamptz,
  decided_at timestamptz,
  created_at timestamptz not null default now()
);
create index on public.submissions (ledger_id, created_at desc);
create index on public.submissions (uploaded_by);
alter table public.submissions enable row level security;

-- Rate limit log for outgoing email.
create table public.email_log (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null,
  sent_at timestamptz not null default now()
);
create index on public.email_log (user_id, sent_at desc);
alter table public.email_log enable row level security;
-- No policies: only the service role (edge functions) touches it.

-- Helpers (security definer avoids RLS recursion) ---------------------------
create or replace function public.is_ledger_owner(p_ledger uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.ledgers l where l.id = p_ledger and l.owner_id = auth.uid());
$$;

create or replace function public.is_ledger_member(p_ledger uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.ledger_members m
    where m.ledger_id = p_ledger and m.user_id = auth.uid() and m.status = 'active'
  );
$$;

revoke all on function public.is_ledger_owner(uuid) from public, anon;
revoke all on function public.is_ledger_member(uuid) from public, anon;
grant execute on function public.is_ledger_owner(uuid) to authenticated;
grant execute on function public.is_ledger_member(uuid) to authenticated;

-- Policies ------------------------------------------------------------------
create policy "ledgers: owner reads" on public.ledgers
  for select to authenticated using (owner_id = (select auth.uid()));
create policy "ledgers: members read" on public.ledgers
  for select to authenticated using (public.is_ledger_member(id));
create policy "ledgers: owner creates own" on public.ledgers
  for insert to authenticated
  with check (owner_id = (select auth.uid()) and owner_email = (select auth.jwt() ->> 'email'));
create policy "ledgers: owner renames" on public.ledgers
  for update to authenticated using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy "members: owner reads" on public.ledger_members
  for select to authenticated using (public.is_ledger_owner(ledger_id));
create policy "members: member reads own row" on public.ledger_members
  for select to authenticated using (user_id = (select auth.uid()));
create policy "members: owner updates" on public.ledger_members
  for update to authenticated using (public.is_ledger_owner(ledger_id))
  with check (public.is_ledger_owner(ledger_id));
create policy "members: owner deletes" on public.ledger_members
  for delete to authenticated using (public.is_ledger_owner(ledger_id));
-- Inserts go through the send-invite edge function (service role).

create policy "submissions: owner reads" on public.submissions
  for select to authenticated using (public.is_ledger_owner(ledger_id));
create policy "submissions: uploader reads own" on public.submissions
  for select to authenticated using (uploaded_by = (select auth.uid()));
create policy "submissions: member inserts" on public.submissions
  for insert to authenticated
  with check (
    uploaded_by = (select auth.uid())
    and public.is_ledger_member(ledger_id)
    and storage_path like ledger_id::text || '/%'
  );
create policy "submissions: owner updates" on public.submissions
  for update to authenticated using (public.is_ledger_owner(ledger_id))
  with check (public.is_ledger_owner(ledger_id));
create policy "submissions: owner deletes" on public.submissions
  for delete to authenticated using (public.is_ledger_owner(ledger_id));

-- Owner may only change status / imported_at / decided_at, never who uploaded what.
create or replace function public.submissions_guard()
returns trigger language plpgsql set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    -- Apply the owner's per-invitee default.
    select case m.default_action when 'reject' then 'rejected' else 'accepted' end
      into new.status
      from public.ledger_members m
     where m.ledger_id = new.ledger_id and m.user_id = new.uploaded_by and m.status = 'active';
    new.status := coalesce(new.status, 'accepted');
    new.uploader_email := coalesce(auth.jwt() ->> 'email', new.uploader_email);
    new.imported_at := null;
    new.decided_at := null;
    new.created_at := now();
  else
    new.ledger_id := old.ledger_id;
    new.uploaded_by := old.uploaded_by;
    new.uploader_email := old.uploader_email;
    new.storage_path := old.storage_path;
    new.mime_type := old.mime_type;
    new.created_at := old.created_at;
  end if;
  return new;
end;
$$;
create trigger submissions_guard before insert or update on public.submissions
  for each row execute function public.submissions_guard();

-- Members can't change their own default_action / ledger.
create or replace function public.members_guard()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.ledger_id := old.ledger_id;
  new.email := old.email;
  new.invited_at := old.invited_at;
  return new;
end;
$$;
create trigger members_guard before update on public.ledger_members
  for each row execute function public.members_guard();

-- New user: profile + ledger -------------------------------------------------
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, email) values (new.id, lower(new.email))
    on conflict (id) do nothing;
  insert into public.ledgers (owner_id, owner_email) values (new.id, lower(new.email))
    on conflict (owner_id) do nothing;
  return new;
end;
$$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Link pending invites to the signed-in user's email.
create or replace function public.claim_invites()
returns integer language plpgsql security definer set search_path = '' as $$
declare
  n integer;
  v_email text := auth.jwt() ->> 'email';
begin
  if auth.uid() is null or v_email is null then
    return 0;
  end if;
  update public.ledger_members
     set user_id = auth.uid(), status = 'active', joined_at = now()
   where email = lower(v_email)
     and status = 'invited'
     and ledger_id not in (select id from public.ledgers where owner_id = auth.uid());
  get diagnostics n = row_count;
  return n;
end;
$$;
revoke all on function public.claim_invites() from public, anon;
grant execute on function public.claim_invites() to authenticated;

-- Storage: private bucket, path = <ledger_id>/<uuid>.<ext> ------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('submissions', 'submissions', false, 20971520,
        array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do nothing;

create policy "submissions bucket: members upload" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'submissions'
    and public.is_ledger_member(((storage.foldername(name))[1])::uuid)
  );
create policy "submissions bucket: owner or uploader reads" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'submissions'
    and (public.is_ledger_owner(((storage.foldername(name))[1])::uuid)
         or owner_id = (select auth.uid())::text)
  );
create policy "submissions bucket: owner deletes" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'submissions'
    and public.is_ledger_owner(((storage.foldername(name))[1])::uuid)
  );
