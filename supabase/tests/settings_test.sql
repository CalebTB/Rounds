-- Settings (Sprint 11): my_notification_prefs and set_notification_prefs,
-- and the reminders a change of lead times rebuilds.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner) and Jordan. Sam hosts Dinner in 10 days, at a
--     time, so each of them has a week, a day and an hours reminder.
--   Casey has an account and no profile.
-- Done when: "Settings: each notification switch and the reminder lead
-- times save, and reminders follow the lead times."
begin;
create extension if not exists pgtap with schema extensions;
select plan(30);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.create_event(
    event_group_id => current_setting('test.usuals')::uuid,
    event_title => 'Dinner', event_starts_at => now() + interval '10 days');
end $$;
reset role;

-- A person's reminders still to send, by kind.
create function pg_temp.reminders(person uuid)
returns text[]
language sql
as $$
  select coalesce(array_agg(r.kind order by array_position(array['week', 'day', 'hours'], r.kind)), '{}')
    from public.reminders r
   where r.user_id = person and r.sent_at is null
$$;

select is(pg_temp.reminders('00000000-0000-4000-8000-000000000002'), array['week', 'day', 'hours'],
  'before: Jordan has all three reminders');


-- Reading -----------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select event_reminders, rsvp_nudges, chat_messages, balance_reminders, lead_times
       from public.my_notification_prefs() $$,
  $$ values (true, true, true, true, array['week', 'day', 'hours']) $$,
  'my_notification_prefs: all on by default, one row');


-- Saving --------------------------------------------------------------------------------

select lives_ok(
  $$ select public.set_notification_prefs(true, false, true, false, array['day']) $$,
  'Jordan turns RSVP nudges and balance reminders off and keeps only the day reminder');
select results_eq(
  $$ select event_reminders, rsvp_nudges, chat_messages, balance_reminders, lead_times
       from public.my_notification_prefs() $$,
  $$ values (true, false, true, false, array['day']) $$,
  'and reads it all back');
reset role;
select is(pg_temp.reminders('00000000-0000-4000-8000-000000000002'), array['day'],
  'his reminders are rebuilt: only the day one is left');
select is(pg_temp.reminders('00000000-0000-4000-8000-000000000001'), array['week', 'day', 'hours'],
  'Sam''s are untouched');
select results_eq(
  $$ select event_reminders, rsvp_nudges, chat_messages, balance_reminders, lead_times
       from public.notification_prefs where user_id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values (true, true, true, true, array['week', 'day', 'hours']) $$,
  'and so are Sam''s settings');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.set_notification_prefs(false, true, false, true, array['hours', 'week', 'week']) $$,
  'every switch flipped, and lead times out of order with one twice');
select results_eq(
  $$ select event_reminders, rsvp_nudges, chat_messages, balance_reminders, lead_times
       from public.my_notification_prefs() $$,
  $$ values (false, true, false, true, array['week', 'hours']) $$,
  'the lead times are kept once each, in order');
reset role;
select is(pg_temp.reminders('00000000-0000-4000-8000-000000000002'), array['week', 'hours'],
  'and his reminders follow');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.set_notification_prefs(true, true, true, true, array[]::text[]) $$,
  'no lead times at all is allowed');
select results_eq($$ select lead_times from public.my_notification_prefs() $$,
  $$ values (array[]::text[]) $$, 'and reads back empty');
reset role;
select is(pg_temp.reminders('00000000-0000-4000-8000-000000000002'), array[]::text[],
  'so he has no reminders');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.set_notification_prefs(true, true, false, true, array['week', 'day', 'hours']) $$,
  'every lead time back');
reset role;
select is(pg_temp.reminders('00000000-0000-4000-8000-000000000002'), array['week', 'day', 'hours'],
  'and all three reminders are made again');


-- With no row ----------------------------------------------------------------------------

delete from public.notification_prefs where user_id = '00000000-0000-4000-8000-000000000002';

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select event_reminders, rsvp_nudges, chat_messages, balance_reminders, lead_times
       from public.my_notification_prefs() $$,
  $$ values (true, true, true, true, array['week', 'day', 'hours']) $$,
  'with no row, my_notification_prefs reads the defaults');
select lives_ok(
  $$ select public.set_notification_prefs(true, true, true, true, array['hours']) $$,
  'and set_notification_prefs makes the row');
reset role;
select is(
  (select lead_times from public.notification_prefs where user_id = '00000000-0000-4000-8000-000000000002'),
  array['hours'], 'the row is there');
select is(pg_temp.reminders('00000000-0000-4000-8000-000000000002'), array['hours'],
  'and the reminders are rebuilt from it, as for a change');


-- Refusals --------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.set_notification_prefs(true, true, true, true, array['month']) $$,
  '23514', 'lead_times must be any of week, day and hours', 'an unknown lead time is refused');
select throws_ok(
  $$ select public.set_notification_prefs(true, true, true, true, array['day', null]) $$,
  '23514', 'lead_times must be any of week, day and hours', 'so is a null in the list');
select throws_ok(
  $$ select public.set_notification_prefs(true, true, true, true, null) $$,
  '23502', null, 'no list at all is refused');
select throws_ok(
  $$ select public.set_notification_prefs(null, true, true, true, array['day']) $$,
  '23502', null, 'a null switch is refused');
select results_eq($$ select lead_times from public.my_notification_prefs() $$,
  $$ values (array['hours']) $$, 'and nothing refused was saved');
select throws_ok(
  $$ update public.notification_prefs set lead_times = '{}' where user_id = auth.uid() $$,
  '42501', null, 'nobody writes notification_prefs directly');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select results_eq(
  $$ select event_reminders, rsvp_nudges, chat_messages, balance_reminders, lead_times
       from public.my_notification_prefs() $$,
  $$ values (true, true, true, true, array['week', 'day', 'hours']) $$,
  'no profile: my_notification_prefs reads the defaults');
select throws_ok(
  $$ select public.set_notification_prefs(true, true, true, true, array['day']) $$,
  'RD002', 'no_profile', 'no profile: set_notification_prefs is refused');
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.my_notification_prefs() $$, 'RD001', 'not_signed_in',
  'no user: my_notification_prefs is refused');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select public.my_notification_prefs() $$, '42501', null,
  'signed out: can''t read settings');
select throws_ok(
  $$ select public.set_notification_prefs(true, true, true, true, array['day']) $$,
  '42501', null, 'signed out: can''t save them');
reset role;

select * from finish();
rollback;
