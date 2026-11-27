-- app_config: shared values the app reads, signed in or not.
--
-- The oldest supported app version per platform, so the update screen works
-- before sign-in, and poll_max_days, the cap on date poll options.
-- Everyone can read it. Nobody writes it from the app: values change in a
-- new migration or from the Supabase dashboard.

create table public.app_config (
  key text primary key,
  value jsonb not null
);

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform, and poll_max_days. Readable without signing in.';

alter table public.app_config enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them back, then give back reading only.
revoke all on table public.app_config from anon, authenticated;
grant select on table public.app_config to anon, authenticated;

create policy "Anyone can read app config"
  on public.app_config
  for select
  to anon, authenticated
  using (true);

insert into public.app_config (key, value) values
  ('min_app_version_ios', '"1.0.0"'),
  ('min_app_version_android', '"1.0.0"'),
  ('poll_max_days', '5');
