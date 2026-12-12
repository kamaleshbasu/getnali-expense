-- Receipts from people whose "accept automatically" is off now wait for the
-- owner's approval ('pending') instead of being silently rejected.
-- default_action keeps its values: 'reject' now means "ask me first".

alter table public.submissions drop constraint if exists submissions_status_check;
alter table public.submissions
  add constraint submissions_status_check check (status in ('pending', 'accepted', 'rejected'));

-- Who decided, and when (audit trail). Only the owner can decide.
alter table public.submissions add column if not exists decided_by uuid references auth.users(id) on delete set null;

create or replace function public.submissions_guard()
returns trigger language plpgsql set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    -- Apply the owner's per-invitee default.
    select case m.default_action when 'reject' then 'pending' else 'accepted' end
      into new.status
      from public.ledger_members m
     where m.ledger_id = new.ledger_id and m.user_id = new.uploaded_by and m.status = 'active';
    new.status := coalesce(new.status, 'pending');
    new.uploader_email := coalesce(auth.jwt() ->> 'email', new.uploader_email);
    new.imported_at := null;
    new.decided_at := null;
    new.decided_by := null;
    new.created_at := now();
  else
    new.ledger_id := old.ledger_id;
    new.uploaded_by := old.uploaded_by;
    new.uploader_email := old.uploader_email;
    new.storage_path := old.storage_path;
    new.mime_type := old.mime_type;
    new.created_at := old.created_at;
    if new.status is distinct from old.status then
      new.decided_at := now();
      new.decided_by := auth.uid();
    else
      new.decided_at := old.decided_at;
      new.decided_by := old.decided_by;
    end if;
  end if;
  return new;
end;
$$;

-- Only primary users invite. Anyone who has been invited into someone else's
-- account (invited or joined) is a secondary user and can't invite others.
create or replace function private.is_secondary(p_user uuid, p_email text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
      from public.ledger_members m
      join public.ledgers l on l.id = m.ledger_id
     where (m.user_id = p_user or m.email = lower(p_email))
       and m.status in ('invited', 'active')
       and l.owner_id <> p_user
  );
$$;
revoke all on function private.is_secondary(uuid, text) from public, anon, authenticated;

-- Invites sent by people who are themselves secondary users are withdrawn,
-- and they can no longer be claimed.
update public.ledger_members m
   set status = 'revoked'
  from public.ledgers l
 where l.id = m.ledger_id
   and m.status in ('invited', 'active')
   and private.is_secondary(l.owner_id, l.owner_email);

create or replace function public.claim_invites()
returns integer language plpgsql security definer set search_path = '' as $$
declare
  n integer;
  v_email text := auth.jwt() ->> 'email';
begin
  if auth.uid() is null or v_email is null then
    return 0;
  end if;
  update public.ledger_members m
     set user_id = auth.uid(), status = 'active', joined_at = now()
    from public.ledgers l
   where l.id = m.ledger_id
     and m.email = lower(v_email)
     and m.status = 'invited'
     and l.owner_id <> auth.uid()
     and not private.is_secondary(l.owner_id, l.owner_email);
  get diagnostics n = row_count;
  return n;
end;
$$;
revoke all on function public.claim_invites() from public, anon;
grant execute on function public.claim_invites() to authenticated;
