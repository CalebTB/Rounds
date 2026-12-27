-- The write limits (Sprint 14.5): rate_counts and check_rate.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner), Jordan, Alex and Casey.
--   Book Club:  Riley (owner).
-- Each limit is lowered in app_config inside the test, so a few writes
-- reach it. Inside one test every now() is the same moment; the window is
-- tested by moving counted_at into the past, never by waiting.
-- Done when: "Database tests prove each kind of write is refused past its
-- limit."
begin;
create extension if not exists pgtap with schema extensions;
select plan(50);

set local timezone to 'UTC';

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.party', public.create_event(
    current_setting('test.usuals')::uuid, 'Party', '2030-06-01 20:00+00')::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;
reset role;

select results_eq(
  $$ select key, value from public.app_config
      where key like 'rate\_%' order by key $$,
  $$ values ('rate_answers_max_count', '300'::jsonb),
            ('rate_devices_max_count', '10'::jsonb),
            ('rate_event_edits_max_count', '30'::jsonb),
            ('rate_events_max_count', '20'::jsonb),
            ('rate_expenses_max_count', '30'::jsonb),
            ('rate_groups_max_count', '10'::jsonb),
            ('rate_links_max_count', '20'::jsonb),
            ('rate_messages_max_count', '300'::jsonb),
            ('rate_photos_max_count', '300'::jsonb),
            ('rate_place_searches_max_count', '100'::jsonb),
            ('rate_reactions_max_count', '300'::jsonb),
            ('rate_reports_max_count', '10'::jsonb),
            ('rate_window_minutes', '60'::jsonb) $$,
  'the limits per person per hour are in app_config'
);

-- Start every count from nothing: the setup's own event was counted.
delete from public.rate_counts;

update public.app_config set value = '2' where key = 'rate_messages_max_count';
update public.app_config set value = '2' where key = 'rate_events_max_count';
update public.app_config set value = '1' where key = 'rate_expenses_max_count';
update public.app_config set value = '2' where key = 'rate_devices_max_count';
update public.app_config set value = '2' where key = 'rate_reports_max_count';


-- Nobody reads or writes rate_counts or runs check_rate from the app ------------

insert into public.rate_counts (kind, user_id)
values ('messages', '00000000-0000-4000-8000-000000000001');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok($$ select count(*) from public.rate_counts $$, '42501', null,
  'a member can''t read rate_counts, their own rows included');
select throws_ok(
  $$ insert into public.rate_counts (kind, user_id)
     values ('messages', '00000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'a member can''t add to rate_counts');
select throws_ok($$ delete from public.rate_counts $$, '42501', null,
  'a member can''t delete their counts');
select throws_ok($$ select public.check_rate('messages') $$, '42501', null,
  'a member can''t run check_rate');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok($$ select count(*) from public.rate_counts $$, '42501', null,
  'someone in another group can''t read rate_counts');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select count(*) from public.rate_counts $$, '42501', null,
  'signed out: can''t read rate_counts');
select throws_ok($$ select public.check_rate('messages') $$, '42501', null,
  'signed out: can''t run check_rate');
reset role;

select is(
  (select relrowsecurity from pg_class where oid = 'public.rate_counts'::regclass),
  true, 'row-level security is on for rate_counts');

delete from public.rate_counts;


-- Messages: send_message --------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'c0000000-0000-4000-8000-000000000001', 'One') $$,
  'messages: Sam''s first message lands');
select lives_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'c0000000-0000-4000-8000-000000000002', 'Two') $$,
  'messages: and his second, at the limit of 2');
select is(
  (select body from public.send_message(current_setting('test.party')::uuid,
     'c0000000-0000-4000-8000-000000000001', 'One again')),
  'One', 'messages: a retry of the first still returns its row: retries aren''t counted');
select throws_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'c0000000-0000-4000-8000-000000000003', 'Three') $$,
  'RD047', 'too_many_writes', 'messages: a third new message is refused');

-- The refusal names the kind in its detail.
do $$
declare
  got_detail text;
begin
  perform public.send_message(current_setting('test.party')::uuid,
    'c0000000-0000-4000-8000-000000000004', 'Four');
exception when sqlstate 'RD047' then
  get stacked diagnostics got_detail = pg_exception_detail;
  perform set_config('test.detail', got_detail, true);
end $$;
select is(current_setting('test.detail'), 'messages',
  'messages: the refusal''s detail is the kind');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'c0000000-0000-4000-8000-000000000005', 'Jordan here') $$,
  'messages: Jordan has his own count');
reset role;

select is(
  (select count(*)::int from public.event_messages
    where event_id = current_setting('test.party')::uuid),
  3, 'messages: only the 3 allowed messages were written');
select is(
  (select count(*)::int from public.rate_counts
    where user_id = '00000000-0000-4000-8000-000000000001' and kind = 'messages'),
  2, 'messages: Sam has 2 counts, the refusals and the retry adding none');

-- An hour later the first count has left the window.
update public.rate_counts set counted_at = now() - interval '61 minutes'
 where user_id = '00000000-0000-4000-8000-000000000001' and kind = 'messages';
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'c0000000-0000-4000-8000-000000000006', 'Later') $$,
  'messages: once the counts are over an hour old, Sam sends again');
reset role;
select is(
  (select count(*)::int from public.rate_counts
    where user_id = '00000000-0000-4000-8000-000000000001' and kind = 'messages'),
  1, 'messages: and his old counts were pruned as the new one was written');


-- Events: create_event and a direct insert share one count ------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Brunch', '2030-06-02 11:00+00') $$,
  'events: Alex makes an event with create_event');
reset role;
select is(
  (select count(*)::int from public.rate_counts
    where user_id = '00000000-0000-4000-8000-000000000003' and kind = 'events'),
  1, 'events: create_event is counted once');
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_at)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000003',
             'Lunch', '2030-06-03 12:00+00') $$,
  'events: and one by a direct insert, at the limit of 2');
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Dinner', '2030-06-04 19:00+00') $$,
  'RD047', 'too_many_writes', 'events: a third through create_event is refused');
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_at)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000003',
             'Supper', '2030-06-05 19:00+00') $$,
  'RD047', 'too_many_writes', 'events: a third by a direct insert is refused');
select is(
  (select count(*)::int from public.events where creator_id = '00000000-0000-4000-8000-000000000003'),
  2, 'events: Alex sees only his 2 events');
reset role;

-- Jordan, on the direct path only.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_at)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000002',
             'A', '2030-07-01 12:00+00'),
            (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000002',
             'B', '2030-07-02 12:00+00') $$,
  'events: Jordan inserts 2 events directly');
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_at)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000002',
             'C', '2030-07-03 12:00+00') $$,
  'RD047', 'too_many_writes', 'events: Jordan''s third direct insert is refused');
reset role;

-- Rows the database writes itself, with no signed-in caller, aren't counted.
select lives_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_at)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000003',
             'From the dashboard', '2030-06-06 19:00+00') $$,
  'events: the database''s owner still inserts an event for Alex');
select is(
  (select count(*)::int from public.rate_counts
    where user_id = '00000000-0000-4000-8000-000000000003' and kind = 'events'),
  2, 'events: and it isn''t counted against him');


-- Expenses: add_expense --------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.add_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.party')::uuid, 1000, 'Pizza',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'expenses: Sam adds a cost, at the limit of 1');
select is(
  (select amount_cents from public.add_expense('e0000000-0000-4000-8000-000000000001',
     current_setting('test.party')::uuid, 1000, 'Pizza',
     array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[])),
  1000, 'expenses: a retry with the same id still returns it: retries aren''t counted');
select throws_ok(
  $$ select public.add_expense('e0000000-0000-4000-8000-000000000002',
       current_setting('test.party')::uuid, 500, 'Drinks',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD047', 'too_many_writes', 'expenses: a second cost is refused');
reset role;
select is(
  (select count(*)::int from public.expenses where event_id = current_setting('test.party')::uuid),
  1, 'expenses: only the one cost was written');


-- Devices: register_device --------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok($$ select public.register_device('token-a', 'ios', 'UTC') $$,
  'devices: Jordan registers a phone');
select lives_ok($$ select public.register_device('token-b', 'android', 'UTC') $$,
  'devices: and a second, at the limit of 2');
select lives_ok($$ select public.register_device('token-a', 'ios', 'America/Chicago') $$,
  'devices: re-registering a phone he has, as every app open does, isn''t counted');
select throws_ok($$ select public.register_device('token-c', 'ios', 'UTC') $$,
  'RD047', 'too_many_writes', 'devices: a third new phone is refused');
reset role;
select results_eq(
  $$ select token, time_zone from public.device_tokens
      where user_id = '00000000-0000-4000-8000-000000000002' order by token $$,
  $$ values ('token-a'::text, 'America/Chicago'::text), ('token-b', 'UTC') $$,
  'devices: Jordan has his 2 phones, the zone updated');

-- A token moving from someone else is counted.
update public.app_config set value = '1' where key = 'rate_devices_max_count';
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok($$ select public.register_device('token-a', 'ios', 'UTC') $$,
  'devices: Jordan''s phone moves to Alex, at Alex''s limit of 1');
select throws_ok($$ select public.register_device('token-b', 'ios', 'UTC') $$,
  'RD047', 'too_many_writes', 'devices: a second moved phone is refused for Alex');
reset role;


-- Reports: a direct insert and report_message share one count ---------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001') $$,
  'reports: Jordan reports Sam');
select lives_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003') $$,
  'reports: and Alex, at the limit of 2');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000005') $$,
  'RD047', 'too_many_writes', 'reports: a third report by insert is refused');
select throws_ok(
  $$ select public.report_message(
       (select id from public.event_messages where body = 'One')) $$,
  'RD047', 'too_many_writes', 'reports: and so is one through report_message: the count is shared');
reset role;

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select lives_ok(
  $$ select public.report_message((select id from public.event_messages where body = 'One')) $$,
  'reports: Casey reports Sam''s first message');
select is(
  public.report_message((select id from public.event_messages where body = 'One')),
  (select id from public.reports where reporter_id = '00000000-0000-4000-8000-000000000005'
      and message_id = (select id from public.event_messages where body = 'One')),
  'reports: reporting it again returns the first report: not counted');
select lives_ok(
  $$ select public.report_message((select id from public.event_messages where body = 'Two')) $$,
  'reports: Casey reports Sam''s second message, at the limit of 2');
select throws_ok(
  $$ select public.report_message((select id from public.event_messages where body = 'Jordan here')) $$,
  'RD047', 'too_many_writes', 'reports: a third through report_message is refused');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000005', '00000000-0000-4000-8000-000000000002') $$,
  'RD047', 'too_many_writes', 'reports: and so is one by insert');
reset role;
select is(
  (select count(*)::int from public.rate_counts
    where user_id = '00000000-0000-4000-8000-000000000005' and kind = 'reports'),
  2, 'reports: report_message is counted once per report, not twice by the trigger');

select * from finish();
rollback;
