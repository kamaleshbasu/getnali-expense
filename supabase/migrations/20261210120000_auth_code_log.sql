-- Throttle for the send-login-code edge function (keyed by email/IP; no user yet).
create table public.auth_code_log (
  id bigint generated always as identity primary key,
  email text not null,
  ip text not null,
  sent_at timestamptz not null default now()
);
create index on public.auth_code_log (email, sent_at desc);
create index on public.auth_code_log (ip, sent_at desc);
alter table public.auth_code_log enable row level security;
-- No policies: only the service role (edge functions) touches it.
