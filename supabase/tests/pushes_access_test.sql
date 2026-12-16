-- Who can read and write device_tokens, notifications, notification_prefs,
-- reminders and nudges, and profiles.inbox_seen_at, and who can run
-- Sprint 6's functions.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner), Jordan, Alex, Riley and Casey. Sam makes Game
--               night; everyone but Sam is told and everyone gets three
--               reminders. Jordan, Alex and Casey register phones. Sam
--               nudges Alex to reply. Then Casey leaves.
--   Book Club:  Morgan alone, with Book night and a phone.
--   Taylor has a profile and no group.
-- Each then reads as the owner of a row, another member, someone in
-- another group, a past member, someone in no group, and signed out, and
-- tries the writes the phone could send without the server functions.
begin;
create extension if not exists pgtap with schema extensions;
select plan(91);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 6, 6);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;

do $$
declare
  i integer;
begin
  for i in 2 .. 5 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.game_night', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_at => '2030-01-15 20:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  perform public.send_nudge(current_setting('test.game_night')::uuid,
    '00000000-0000-4000-8000-000000000003', 'rsvp');
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.register_device('jordan-iphone', 'ios', 'America/Chicago'); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.register_device('alex-pixel', 'android', 'America/New_York'); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.register_device('casey-phone', 'ios', 'America/Denver'); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_night', public.create_event(
    current_setting('test.book_club')::uuid, 'Book night',
    event_starts_on => '2030-02-01', event_time_zone => 'Europe/London')::text, true);
  perform public.register_device('morgan-phone', 'android', 'Europe/London');
end $$;
reset role;

-- Casey leaves The Usuals.
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000005';

select results_eq(
  $$ select (select count(*)::int from public.notifications),
            (select count(*)::int from public.reminders),
            (select count(*)::int from public.nudges),
            (select count(*)::int from public.device_tokens),
            (select count(*)::int from public.notification_prefs) $$,
  $$ values (5, 14, 1, 4, 7) $$,
  'setup: four event_new rows and Alex''s nudge; three reminders each for Sam, Jordan, Alex, Riley and two for Morgan (Casey''s went when she left); one nudge; four phones; seven settings rows'
);
select is(
  (select count(*)::int from public.notifications
    where user_id = '00000000-0000-4000-8000-000000000005'),
  1,
  'setup: Casey''s event_new row is still there after she left, so hiding it is the policy''s work'
);

-- The rules are on ---------------------------------------------------------------------

select ok((select relrowsecurity from pg_class where oid = 'public.device_tokens'::regclass),
  'device_tokens has row-level security on');
select ok((select relrowsecurity from pg_class where oid = 'public.notifications'::regclass),
  'notifications has row-level security on');
select ok((select relrowsecurity from pg_class where oid = 'public.notification_prefs'::regclass),
  'notification_prefs has row-level security on');
select ok((select relrowsecurity from pg_class where oid = 'public.reminders'::regclass),
  'reminders has row-level security on');
select ok((select relrowsecurity from pg_class where oid = 'public.nudges'::regclass),
  'nudges has row-level security on');

select table_privs_are('public', 'device_tokens', 'anon', array[]::text[],
  'signed out: no privilege on device_tokens');
select table_privs_are('public', 'notifications', 'anon', array[]::text[],
  'signed out: no privilege on notifications');
select table_privs_are('public', 'notification_prefs', 'anon', array[]::text[],
  'signed out: no privilege on notification_prefs');
select table_privs_are('public', 'reminders', 'anon', array[]::text[],
  'signed out: no privilege on reminders');
select table_privs_are('public', 'nudges', 'anon', array[]::text[],
  'signed out: no privilege on nudges');
select table_privs_are('public', 'device_tokens', 'authenticated', array['SELECT'],
  'signed in: device_tokens is read only');
select table_privs_are('public', 'notifications', 'authenticated', array['SELECT'],
  'signed in: notifications is read only');
select table_privs_are('public', 'notification_prefs', 'authenticated', array['SELECT'],
  'signed in: notification_prefs is read only, until Settings');
select table_privs_are('public', 'reminders', 'authenticated', array['SELECT'],
  'signed in: reminders is read only');
select table_privs_are('public', 'nudges', 'authenticated', array['SELECT'],
  'signed in: nudges is read only');
select column_privs_are('public', 'profiles', 'inbox_seen_at', 'authenticated', array[]::text[],
  'signed in: no privilege on profiles.inbox_seen_at; it goes through inbox_seen_at and mark_inbox_seen');
select column_privs_are('public', 'profiles', 'inbox_seen_at', 'anon', array[]::text[],
  'signed out: no privilege on profiles.inbox_seen_at');

-- Functions ----------------------------------------------------------------------------

select function_privs_are('public', 'register_device', array['text', 'text', 'text', 'text'],
  'authenticated', array['EXECUTE'], 'signed in: can run register_device (chat-2: with the app version)');
select function_privs_are('public', 'forget_device', array['text'],
  'authenticated', array['EXECUTE'], 'signed in: can run forget_device');
select function_privs_are('public', 'inbox_seen_at', array[]::text[],
  'authenticated', array['EXECUTE'], 'signed in: can run inbox_seen_at');
select function_privs_are('public', 'mark_inbox_seen', array[]::text[],
  'authenticated', array['EXECUTE'], 'signed in: can run mark_inbox_seen');
select function_privs_are('public', 'send_nudge', array['uuid', 'uuid', 'text'],
  'authenticated', array['EXECUTE'], 'signed in: can run send_nudge');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('register_device', 'forget_device', 'inbox_seen_at', 'mark_inbox_seen',
                      'send_nudge')
      and has_function_privilege('anon', oid, 'execute')),
  0,
  'signed out: can run none of the five server functions'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('notify_people', 'rebuild_reminders', 'queue_due_reminders', 'kick_send_push')
      and (has_function_privilege('anon', oid, 'execute')
           or has_function_privilege('authenticated', oid, 'execute')
           or has_function_privilege('service_role', oid, 'execute')
           or has_function_privilege('public', oid, 'execute'))),
  0,
  'nobody signed in or out, nor the service role, can run notify_people, rebuild_reminders, queue_due_reminders or kick_send_push'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('notify_people', 'rebuild_reminders', 'queue_due_reminders', 'kick_send_push')
      and has_function_privilege('postgres', oid, 'execute')),
  4,
  'the database''s owner, which pg_cron and the triggers run as, can run all four'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('make_notification_prefs', 'reminders_follow_event', 'reminders_follow_rsvp',
                      'reminders_follow_person', 'tell_about_event', 'tell_names_drawn',
                      'wake_send_push')
      and (has_function_privilege('anon', oid, 'execute')
           or has_function_privilege('authenticated', oid, 'execute'))),
  0,
  'nobody signed in or out can run the seven trigger functions'
);
select is(
  (select array_agg(proname::text order by proname) from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('register_device', 'forget_device', 'inbox_seen_at', 'mark_inbox_seen',
                      'send_nudge', 'notify_people', 'rebuild_reminders', 'queue_due_reminders',
                      'kick_send_push', 'make_notification_prefs', 'reminders_follow_event',
                      'reminders_follow_rsvp', 'reminders_follow_person', 'tell_about_event',
                      'tell_names_drawn', 'wake_send_push')
      and not prosecdef),
  array['kick_send_push', 'queue_due_reminders', 'rebuild_reminders'],
  'of Sprint 6''s functions, only the three the owner alone runs run as their caller'
);

-- What pg_cron runs ------------------------------------------------------------------

select is(
  (select concat_ws(' | ', j.schedule, j.command, j.username, j.active)
     from cron.job j where j.jobname = 'queue_due_reminders'),
  '* * * * * | select public.queue_due_reminders(); select public.kick_send_push() where exists (select 1 from public.notifications n where n.pushed_at is null) | postgres | t',
  'pg_cron runs queue_due_reminders every minute, then wakes send-push while rows are unpushed, as the database''s owner'
);
select ok(exists (select 1 from pg_extension where extname = 'pg_net'),
  'pg_net is on, for waking send-push');

-- A member: Jordan --------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select results_eq($$ select token, platform, time_zone from public.device_tokens $$,
  $$ values ('jordan-iphone'::text, 'ios'::text, 'America/Chicago'::text) $$,
  'member: reads their own phone, and nobody else''s');
select results_eq($$ select user_id from public.notification_prefs $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid) $$,
  'member: reads their own settings, and nobody else''s');
select results_eq($$ select user_id, kind from public.notifications $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'event_new'::text) $$,
  'member: reads their own notification, and not Alex''s nudge or anyone else''s');
select results_eq($$ select user_id, kind from public.reminders order by send_at $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'week'::text),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'day'::text),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'hours'::text) $$,
  'member: reads their own three reminders, and nobody else''s');
select is((select count(*)::int from public.nudges), 0,
  'member: reads no nudge they didn''t send');
select is((select count(*)::int from public.reminders
            where user_id <> '00000000-0000-4000-8000-000000000002'), 0,
  'member: another member''s reminders don''t show, even asked for');
select throws_ok($$ select inbox_seen_at from public.profiles $$, '42501', null,
  'member: cannot read inbox_seen_at directly');

-- The host who nudged: Sam ------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select results_eq($$ select from_user, to_user, kind, event_id from public.nudges $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, '00000000-0000-4000-8000-000000000003'::uuid,
             'rsvp'::text, current_setting('test.game_night')::uuid) $$,
  'sender: reads the nudge they sent, so the guest list can show Nudged');
select is((select count(*)::int from public.notifications), 0,
  'host: was told nothing of their own event or their own nudge');
select is((select count(*)::int from public.device_tokens), 0,
  'host: registered no phone, and reads nobody else''s');

-- The one nudged: Alex ------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';

select results_eq($$ select kind from public.notifications order by kind $$,
  $$ values ('event_new'::text), ('rsvp_nudge'::text) $$,
  'nudged: reads the nudge''s notification and their event_new');
select is((select count(*)::int from public.nudges), 0,
  'nudged: does not read the nudges row, which is the sender''s');

-- Someone in another group: Morgan -------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';

select results_eq($$ select token from public.device_tokens $$,
  $$ values ('morgan-phone'::text) $$,
  'another group: reads only their own phone');
select is((select count(*)::int from public.notifications), 0,
  'another group: reads no notification of The Usuals''');
select is((select count(*)::int from public.reminders
            where event_id = current_setting('test.game_night')::uuid), 0,
  'another group: reads no reminder of Game night');
select results_eq($$ select event_id, kind from public.reminders order by send_at $$,
  $$ values (current_setting('test.book_night')::uuid, 'week'::text),
            (current_setting('test.book_night')::uuid, 'day'::text) $$,
  'another group: reads their own reminders for Book night');
select is((select count(*)::int from public.nudges), 0,
  'another group: reads no nudge');
select results_eq($$ select user_id from public.notification_prefs $$,
  $$ values ('00000000-0000-4000-8000-000000000006'::uuid) $$,
  'another group: reads only their own settings');

-- A past member: Casey ------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';

select is((select count(*)::int from public.notifications), 0,
  'past member: no longer reads their notification about The Usuals'' event');
select is((select count(*)::int from public.reminders), 0,
  'past member: has no reminders, and reads none');
select is((select count(*)::int from public.nudges), 0,
  'past member: reads no nudge');
select results_eq($$ select token from public.device_tokens $$,
  $$ values ('casey-phone'::text) $$,
  'past member: still reads their own phone, which belongs to them, not the group');
select results_eq($$ select user_id from public.notification_prefs $$,
  $$ values ('00000000-0000-4000-8000-000000000005'::uuid) $$,
  'past member: still reads their own settings');

-- Someone in no group: Taylor ------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';

select is((select count(*)::int from public.device_tokens), 0, 'no group: reads no phone');
select is((select count(*)::int from public.notifications), 0, 'no group: reads no notification');
select is((select count(*)::int from public.reminders), 0, 'no group: reads no reminder');
select is((select count(*)::int from public.nudges), 0, 'no group: reads no nudge');
select results_eq($$ select user_id from public.notification_prefs $$,
  $$ values ('00000000-0000-4000-8000-000000000007'::uuid) $$,
  'no group: reads only their own settings');

-- Signed out ------------------------------------------------------------------------

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select throws_ok($$ select token from public.device_tokens $$, '42501', null,
  'signed out: cannot read device_tokens');
select throws_ok($$ select id from public.notifications $$, '42501', null,
  'signed out: cannot read notifications');
select throws_ok($$ select user_id from public.notification_prefs $$, '42501', null,
  'signed out: cannot read notification_prefs');
select throws_ok($$ select id from public.reminders $$, '42501', null,
  'signed out: cannot read reminders');
select throws_ok($$ select id from public.nudges $$, '42501', null,
  'signed out: cannot read nudges');
select throws_ok($$ select public.register_device('anon-phone', 'ios', 'UTC') $$, '42501', null,
  'signed out: cannot run register_device');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game_night')::uuid,
       '00000000-0000-4000-8000-000000000004', 'rsvp') $$, '42501', null,
  'signed out: cannot run send_nudge');
select throws_ok($$ select public.mark_inbox_seen() $$, '42501', null,
  'signed out: cannot run mark_inbox_seen');
reset role;

-- Direct writes as a member: Jordan ------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select throws_ok(
  $$ insert into public.device_tokens (token, user_id, platform, time_zone)
     values ('sneaky', auth.uid(), 'ios', 'UTC') $$,
  '42501', null, 'member: cannot add a phone directly');
select throws_ok($$ update public.device_tokens set time_zone = 'UTC' $$,
  '42501', null, 'member: cannot change a phone directly');
select throws_ok($$ delete from public.device_tokens $$,
  '42501', null, 'member: cannot delete a phone directly');

select throws_ok(
  $$ insert into public.notifications (user_id, kind, event_id)
     values ('00000000-0000-4000-8000-000000000003', 'event_new',
             current_setting('test.game_night')::uuid) $$,
  '42501', null, 'member: cannot write a notification for someone');
select throws_ok($$ update public.notifications set pushed_at = now() $$,
  '42501', null, 'member: cannot mark a notification pushed');
select throws_ok($$ delete from public.notifications $$,
  '42501', null, 'member: cannot delete a notification');

select throws_ok(
  $$ insert into public.notification_prefs (user_id) values ('00000000-0000-4000-8000-000000000007') $$,
  '42501', null, 'member: cannot add a settings row');
select throws_ok($$ update public.notification_prefs set lead_times = '{week}' $$,
  '42501', null, 'member: cannot change settings yet (Settings is Sprint 11)');
select throws_ok($$ delete from public.notification_prefs $$,
  '42501', null, 'member: cannot delete settings');

select throws_ok(
  $$ insert into public.reminders (event_id, user_id, send_at, kind)
     values (current_setting('test.game_night')::uuid, auth.uid(), now(), 'week') $$,
  '42501', null, 'member: cannot add a reminder');
select throws_ok($$ update public.reminders set sent_at = now() $$,
  '42501', null, 'member: cannot mark a reminder sent');
select throws_ok($$ delete from public.reminders $$,
  '42501', null, 'member: cannot delete a reminder');

select throws_ok(
  $$ insert into public.nudges (from_user, to_user, kind, event_id)
     values (auth.uid(), '00000000-0000-4000-8000-000000000004', 'rsvp',
             current_setting('test.game_night')::uuid) $$,
  '42501', null, 'member: cannot write a nudge directly, around the 24-hour rule');
select throws_ok($$ update public.nudges set sent_at = now() - interval '2 days' $$,
  '42501', null, 'member: cannot back-date a nudge');
select throws_ok($$ delete from public.nudges $$,
  '42501', null, 'member: cannot delete a nudge');

select throws_ok($$ update public.profiles set inbox_seen_at = now() where id = auth.uid() $$,
  '42501', null, 'member: cannot write inbox_seen_at directly');

select throws_ok($$ select public.notify_people(array[auth.uid()], 'event_new',
                      current_setting('test.game_night')::uuid, null, '{}'::jsonb) $$,
  '42501', null, 'member: cannot run notify_people');
select throws_ok($$ select public.rebuild_reminders(current_setting('test.game_night')::uuid) $$,
  '42501', null, 'member: cannot run rebuild_reminders');
select throws_ok($$ select public.queue_due_reminders() $$,
  '42501', null, 'member: cannot run queue_due_reminders');
select throws_ok($$ select public.kick_send_push() $$,
  '42501', null, 'member: cannot run kick_send_push');
reset role;

-- The service role, which send-push runs as --------------------------------------------

set local role service_role;

select throws_ok($$ select public.queue_due_reminders() $$,
  '42501', null, 'service role: cannot run queue_due_reminders');
select throws_ok($$ select public.notify_people(array['00000000-0000-4000-8000-000000000002'::uuid],
                      'event_new', current_setting('test.game_night')::uuid, null, '{}'::jsonb) $$,
  '42501', null, 'service role: cannot run notify_people');
select is((select count(*)::int from public.notifications where pushed_at is null), 5,
  'service role: reads the unpushed rows, as send-push does');
select lives_ok($$ update public.notifications set pushed_at = now() where pushed_at is null $$,
  'service role: marks them pushed, as send-push does');
reset role;

select * from finish();
rollback;
