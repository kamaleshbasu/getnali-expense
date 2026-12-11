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
