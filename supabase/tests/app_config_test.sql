-- Who can read and write app_config.
--
-- It belongs to no group, so there is no member or non-member case: the
-- callers are someone signed out and a signed-in test person (Sam).
begin;
create extension if not exists pgtap with schema extensions;
select plan(11);

select ok(
  (select relrowsecurity from pg_class where oid = 'public.app_config'::regclass),
  'row-level security is on'
);

select results_eq(
  $$ select value from public.app_config where key = 'poll_max_days' $$,
  $$ values ('5'::jsonb) $$,
  'the migration sets poll_max_days to 5'
);

-- Signed out
set local role anon;

select results_eq(
  $$ select count(*)::int from public.app_config
     where key in ('min_app_version_ios', 'min_app_version_android', 'poll_max_days') $$,
  array[3],
  'signed out: can read every value, so the update screen works'
);
select throws_ok(
  $$ insert into public.app_config (key, value) values ('x', '1') $$,
  '42501', null, 'signed out: cannot add a value'
);
select throws_ok(
  $$ update public.app_config set value = '9' where key = 'poll_max_days' $$,
  '42501', null, 'signed out: cannot change a value'
);
select throws_ok(
  $$ delete from public.app_config $$,
  '42501', null, 'signed out: cannot delete a value'
);

reset role;

-- Signed in as Sam
set local role authenticated;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-4000-8000-000000000001', 'role', 'authenticated')::text,
  true
);

select results_eq(
  $$ select count(*)::int from public.app_config
     where key in ('min_app_version_ios', 'min_app_version_android', 'poll_max_days') $$,
  array[3],
  'signed in: can read every value'
);
select throws_ok(
  $$ insert into public.app_config (key, value) values ('x', '1') $$,
  '42501', null, 'signed in: cannot add a value'
);
select throws_ok(
  $$ update public.app_config set value = '9' where key = 'poll_max_days' $$,
  '42501', null, 'signed in: cannot change a value'
);
select throws_ok(
  $$ delete from public.app_config $$,
  '42501', null, 'signed in: cannot delete a value'
);

reset role;

select results_eq(
  $$ select value from public.app_config where key = 'poll_max_days' $$,
  $$ values ('5'::jsonb) $$,
  'nothing the callers tried changed a value'
);

select * from finish();
rollback;
