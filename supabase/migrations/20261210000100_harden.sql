-- Security/performance advisor fixes after init.

-- Trigger-only functions: nobody should call them over the API.
revoke execute on function public.handle_new_user() from public, anon, authenticated;
-- rls_auto_enable is a platform event-trigger function; only present on hosted projects.
do $$ begin
  if to_regprocedure('public.rls_auto_enable()') is not null then
    revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
  end if;
end $$;

-- RLS helpers move out of the exposed API schema (policies keep working by OID).
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;
alter function public.is_ledger_owner(uuid) set schema private;
alter function public.is_ledger_member(uuid) set schema private;

-- One permissive SELECT policy per table, auth calls wrapped in (select ...).
drop policy "ledgers: owner reads" on public.ledgers;
drop policy "ledgers: members read" on public.ledgers;
create policy "ledgers: owner or member reads" on public.ledgers
  for select to authenticated
  using (owner_id = (select auth.uid()) or private.is_ledger_member(id));

drop policy "ledgers: owner creates own" on public.ledgers;
create policy "ledgers: owner creates own" on public.ledgers
  for insert to authenticated
  with check (owner_id = (select auth.uid()) and owner_email = ((select auth.jwt()) ->> 'email'));

drop policy "members: owner reads" on public.ledger_members;
drop policy "members: member reads own row" on public.ledger_members;
create policy "members: owner or self reads" on public.ledger_members
  for select to authenticated
  using (user_id = (select auth.uid()) or private.is_ledger_owner(ledger_id));

drop policy "submissions: owner reads" on public.submissions;
drop policy "submissions: uploader reads own" on public.submissions;
create policy "submissions: owner or uploader reads" on public.submissions
  for select to authenticated
  using (uploaded_by = (select auth.uid()) or private.is_ledger_owner(ledger_id));
