-- Nudges piece 1 (nudges-1), Part A: who can read and write what.
--
-- Done when 7: "The access tests prove only the host reads Who hasn't and
-- sets automatic nudges, nobody reads anyone else's nudges_off, and nobody
-- writes any of it from the table."
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner, host of Friendsgiving) and Jordan.
--   Book Club:  Riley (owner), outside The Usuals.
-- Callers: the host (Sam), a member (Jordan), a non-member (Riley) and
-- someone signed out.
begin;
create extension if not exists pgtap with schema extensions;
select plan(42);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.party', public.create_event(
    current_setting('test.usuals')::uuid, 'Friendsgiving',
    event_starts_at => '2027-03-20 18:00:00-05', event_time_zone => 'America/Chicago')::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;
reset role;

-- Grants ---------------------------------------------------------------------------

select function_privs_are('public', 'event_waiting', array['uuid'], 'authenticated', array['EXECUTE'],
  'signed in: can run event_waiting, which checks for the host itself');
select function_privs_are('public', 'nudge_all', array['uuid', 'text[]'], 'authenticated', array['EXECUTE'],
  'signed in: can run nudge_all');
select function_privs_are('public', 'set_auto_nudges', array['uuid', 'boolean', 'boolean', 'boolean', 'integer'],
  'authenticated', array['EXECUTE'], 'signed in: can run set_auto_nudges');
select function_privs_are('public', 'set_group_nudges_off', array['uuid', 'boolean'], 'authenticated', array['EXECUTE'],
  'signed in: can run set_group_nudges_off');
select function_privs_are('public', 'my_groups', array[]::text[], 'authenticated', array['EXECUTE'],
  'signed in: can still run my_groups, made again');
select function_privs_are('public', 'send_auto_nudges', array['timestamp with time zone'], 'authenticated',
  array[]::text[], 'signed in: cannot run send_auto_nudges; only pg_cron does');
select function_privs_are('public', 'send_auto_nudges', array['timestamp with time zone'], 'service_role',
  array[]::text[], 'the service role cannot run send_auto_nudges either');
select function_privs_are('public', 'event_waiting_people', array['uuid', 'timestamp with time zone'],
  'authenticated', array[]::text[], 'signed in: cannot run the internal event_waiting_people');
select function_privs_are('public', 'nudges_off_for', array['uuid', 'uuid'], 'authenticated', array[]::text[],
  'signed in: cannot run the internal nudges_off_for, which would read someone''s nudges_off');
select function_privs_are('public', 'event_nudge_data', array['uuid', 'uuid', 'text[]', 'boolean', 'timestamp with time zone'],
  'authenticated', array[]::text[], 'signed in: cannot run the internal event_nudge_data');
select function_privs_are('public', 'event_waiting', array['uuid'], 'anon', array[]::text[],
  'signed out: cannot run event_waiting');
select function_privs_are('public', 'nudge_all', array['uuid', 'text[]'], 'anon', array[]::text[],
  'signed out: cannot run nudge_all');
select function_privs_are('public', 'set_auto_nudges', array['uuid', 'boolean', 'boolean', 'boolean', 'integer'],
  'anon', array[]::text[], 'signed out: cannot run set_auto_nudges');
select function_privs_are('public', 'set_group_nudges_off', array['uuid', 'boolean'], 'anon', array[]::text[],
  'signed out: cannot run set_group_nudges_off');
select column_privs_are('public', 'memberships', 'nudges_off', 'authenticated', array[]::text[],
  'signed in: no grant at all on memberships.nudges_off');
select column_privs_are('public', 'memberships', 'nudges_off', 'anon', array[]::text[],
  'signed out: none either');
select column_privs_are('public', 'events', 'auto_nudge_answers', 'authenticated', array['SELECT'],
  'signed in: the automatic nudge choices are read as the event is, and never written from the table');
select column_privs_are('public', 'events', 'auto_nudge_every_days', 'authenticated', array['SELECT'],
  'the pace too');
select column_privs_are('public', 'nudges', 'via', 'authenticated', array['SELECT'],
  'signed in: nudges.via is read with the nudges its sender reads, and never written');
select is(
  (select count(*)::int from cron.job where jobname = 'send_auto_nudges' and schedule = '0 * * * *'),
  1, 'pg_cron runs send_auto_nudges hourly, on the hour');
select results_eq(
  $$ select key, value from public.app_config where key like 'auto_nudge%' order by key $$,
  $$ values ('auto_nudge_hour', '9'::jsonb), ('auto_nudge_max_count', '3'::jsonb) $$,
  'app_config: 9 AM, three times at most');

-- The host -----------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(format('select public.event_waiting(%L)', current_setting('test.party')),
  'host: reads Who hasn''t');
select lives_ok(format('select public.set_auto_nudges(%L, true, false, false, 7)', current_setting('test.party')),
  'host: sets automatic nudges');
select throws_ok(
  format('update public.events set auto_nudge_answers = false where id = %L', current_setting('test.party')),
  '42501', null, 'host: cannot change them from the table');
select throws_ok(
  format($$ insert into public.nudges (from_user, to_user, kind, event_id, via)
           values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
                   'bring', %L, 'all') $$, current_setting('test.party')),
  '42501', null, 'host: cannot write a nudge from the table');
select throws_ok(
  $$ select m.nudges_off from public.memberships m $$,
  '42501', null, 'host: cannot read anyone''s nudges_off, their own included, from the table');

-- A member -----------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(format('select public.set_group_nudges_off(%L, true)', current_setting('test.usuals')),
  'member: turns nudges down for their own group');
select results_eq(
  $$ select g.nudges_off from public.my_groups() g $$,
  $$ values (true) $$, 'member: reads their own nudges_off through my_groups()');
select throws_ok(
  $$ select m.nudges_off from public.memberships m $$,
  '42501', null, 'member: cannot read nudges_off from the table');
select throws_ok(
  $$ update public.memberships set nudges_off = false
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'member: cannot write their own nudges_off from the table');
select throws_ok(format('select public.event_waiting(%L)', current_setting('test.party')),
  'RD007', 'event_not_found', 'member: cannot read Who hasn''t on someone else''s event');
select throws_ok(format('select public.set_auto_nudges(%L, true, true, true, 1)', current_setting('test.party')),
  'RD007', 'event_not_found', 'member: cannot set automatic nudges on it');
select throws_ok(format('select public.nudge_all(%L)', current_setting('test.party')),
  'RD007', 'event_not_found', 'member: cannot Nudge all on it');
select results_eq(
  format('select auto_nudge_answers, auto_nudge_every_days from public.events where id = %L',
         current_setting('test.party')),
  $$ values (true, 7) $$,
  'member: reads the event''s automatic nudge choices with the event');

-- Sam's own nudges_off stays his: Jordan's switch didn't touch it.
reset role;
select results_eq(
  $$ select user_id::text, nudges_off from public.memberships order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001', false),
            ('00000000-0000-4000-8000-000000000002', true),
            ('00000000-0000-4000-8000-000000000004', false) $$,
  'set_group_nudges_off changed only the caller''s own row');

-- A non-member ------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(format('select public.event_waiting(%L)', current_setting('test.party')),
  'RD007', 'event_not_found', 'non-member: cannot read Who hasn''t');
select throws_ok(format('select public.set_group_nudges_off(%L, true)', current_setting('test.usuals')),
  'RD006', 'not_a_member', 'non-member: cannot turn nudges down for a group they aren''t in');
select is(
  (select count(*)::int from public.events where id = current_setting('test.party')::uuid),
  0, 'non-member: doesn''t see the event, or its choices');

-- Signed out ---------------------------------------------------------------------------------

reset role;
set local role anon;
select throws_ok(format('select public.event_waiting(%L)', current_setting('test.party')),
  '42501', null, 'signed out: cannot run event_waiting');
select throws_ok(format('select public.nudge_all(%L)', current_setting('test.party')),
  '42501', null, 'signed out: cannot run nudge_all');
select throws_ok(format('select public.set_group_nudges_off(%L, true)', current_setting('test.usuals')),
  '42501', null, 'signed out: cannot run set_group_nudges_off');
select throws_ok($$ select public.send_auto_nudges() $$,
  '42501', null, 'signed out: cannot run send_auto_nudges');

select * from finish();
rollback;
