-- The Sprint 1 flow, end to end, as the app runs it: each person makes their
-- own profile, Sam starts a group and gets its invite, Jordan joins with that
-- code, and each then sees the other on the Crew tab.
-- Done when: "One test person starts a group. A second ... joins with the
-- typed code and shows in the first one's Crew list after a pull down."
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

set local role authenticated;

-- Your profile, then Join or start a group: Sam ------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select lives_ok(
  $$ insert into public.profiles (id, display_name, birth_month, birth_day, birth_year)
     values ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14, 1994) $$,
  'Sam makes his profile'
);
select lives_ok(
  $$ select set_config('test.usuals', public.start_group('The Usuals')::text, true) $$,
  'Sam starts The Usuals'
);
select lives_ok(
  $$ select set_config('test.code',
       (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true) $$,
  'Sam opens Invite to group and gets the code'
);
select results_eq(
  $$ select m.user_id from public.memberships m where m.left_at is null $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid) $$,
  'before anyone joins, Sam''s Crew list is just him'
);

-- Your profile, then the typed code: Jordan ---------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select lives_ok(
  $$ insert into public.profiles (id, display_name, birth_month, birth_day)
     values ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2) $$,
  'Jordan makes his profile, with no year'
);
select is(
  (select count(*)::int from public.groups), 0,
  'before joining, Jordan sees no group'
);
select is(
  public.join_group(lower(current_setting('test.code'))),
  current_setting('test.usuals')::uuid,
  'Jordan joins with the code Sam sent, typed in lower case'
);
select results_eq(
  $$ select name from public.groups $$,
  $$ values ('The Usuals') $$,
  'Jordan now reads The Usuals'
);
select results_eq(
  $$ select display_name, birth_month::int, birth_day::int from public.profiles
      where id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values ('Sam', 3, 14) $$,
  'Jordan reads Sam''s name and birthday'
);

-- Sam pulls down on Crew ---------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select results_eq(
  $$ select user_id, role from public.memberships
      where group_id = current_setting('test.usuals')::uuid and left_at is null
      order by user_id $$,
  $$ values
       ('00000000-0000-4000-8000-000000000001'::uuid, 'owner'),
       ('00000000-0000-4000-8000-000000000002'::uuid, 'member') $$,
  'Sam reads Jordan''s membership'
);
select results_eq(
  $$ select display_name, birth_month::int, birth_day::int from public.profiles
      where id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('Jordan', 7, 2) $$,
  'Sam reads Jordan''s profile: name and birthday'
);
select results_eq(
  $$ select p.display_name, m.role
       from public.memberships m
       join public.profiles p on p.id = m.user_id
      where m.group_id = current_setting('test.usuals')::uuid and m.left_at is null
      order by p.display_name $$,
  $$ values ('Jordan', 'member'), ('Sam', 'owner') $$,
  'the Crew list, memberships joined to profiles, shows both'
);
select is(
  (select count(*)::int from public.memberships
    where group_id = current_setting('test.usuals')::uuid
      and left_at is null
      and user_id <> '00000000-0000-4000-8000-000000000001'),
  1,
  'Home''s step 1 can tick: a friend has joined'
);

select * from finish();
rollback;
