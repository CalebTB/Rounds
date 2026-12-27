-- Who can read and write Sprint 5's columns: events' status, cancelled_at,
-- ends_at, time_zone, repeat_unit, repeat_every and series_id, and rsvps'
-- plus_ones. And who can run Sprint 5's functions, what pg_cron runs, and
-- that rsvps is published to Realtime.
--
-- The people:
--   The Usuals: Sam (owner) and Jordan. Morgan joined, then left.
--   Book Club:  Riley (owner) and Casey.
--   Alex has a profile and no group. Taylor has neither.
-- The events:
--   Game night  Sam's, in The Usuals: Thursdays at 7 PM in Chicago, every
--               week. Jordan is going with 2 guests; Sam is a maybe.
--   Book swap   Riley's, in Book Club, a day in New York. Casey is going.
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
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.usuals_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.game_night', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_at => '2026-12-03 19:00:00 America/Chicago',
    event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week', event_repeat_every => 1)::text, true);
end $$;
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000001', 'maybe')
on conflict (event_id, user_id) do update set response = excluded.response;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.usuals_code')); end $$;
insert into public.rsvps (event_id, user_id, response, plus_ones)
values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000002', 'going', 2);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.usuals_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select i.code from public.group_invite(current_setting('test.book_club')::uuid) i), true);
  perform set_config('test.book_swap', public.create_event(
    current_setting('test.book_club')::uuid, 'Book swap',
    event_starts_on => '2026-12-08', event_time_zone => 'America/New_York')::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.book_club_code')); end $$;
insert into public.rsvps (event_id, user_id, response, plus_ones)
values (current_setting('test.book_swap')::uuid, '00000000-0000-4000-8000-000000000005', 'going', 1);

reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

-- The columns and their rules -----------------------------------------------------

select col_type_is('public', 'events', 'status', 'text', 'events.status is text');
select col_not_null('public', 'events', 'status', 'events.status is never null');
select col_default_is('public', 'events', 'status', 'scheduled', 'events.status starts scheduled');
select col_type_is('public', 'events', 'cancelled_at', 'timestamp with time zone',
  'events.cancelled_at is a moment');
select col_type_is('public', 'events', 'ends_at', 'timestamp with time zone',
  'events.ends_at is a moment');
select col_type_is('public', 'events', 'time_zone', 'text', 'events.time_zone is text');
select col_not_null('public', 'events', 'time_zone', 'events.time_zone is never null');
select col_type_is('public', 'events', 'repeat_unit', 'text', 'events.repeat_unit is text');
select col_type_is('public', 'events', 'repeat_every', 'integer', 'events.repeat_every is a whole number');
select col_type_is('public', 'events', 'series_id', 'uuid', 'events.series_id is an id');
select has_column('public', 'events', 'bring_list_on', 'events.bring_list_on came with Sprint 12');
select col_type_is('public', 'rsvps', 'plus_ones', 'integer', 'rsvps.plus_ones is a whole number');
select col_not_null('public', 'rsvps', 'plus_ones', 'rsvps.plus_ones is never null');
select col_default_is('public', 'rsvps', 'plus_ones', 0, 'rsvps.plus_ones starts at 0');

select trigger_is('public', 'events', 'events_set_ends_at', 'public', 'set_ends_at',
  'events: ends_at is set by set_ends_at');
select trigger_is('public', 'events', 'events_set_series_id', 'public', 'set_series_id',
  'events: series_id is set by set_series_id');
select trigger_is('public', 'events', 'events_repeat_every_max', 'public', 'enforce_max_value',
  'events: repeat_every is capped by enforce_max_value');
select trigger_is('public', 'events', 'events_cancelled_stays', 'public', 'refuse_change_after_cancel',
  'events: a cancelled event is held still by refuse_change_after_cancel');
select trigger_is('public', 'rsvps', 'rsvps_cancelled_event_closed', 'public', 'refuse_answer_after_cancel',
  'rsvps: a cancelled event''s replies are held still by refuse_answer_after_cancel');
select trigger_is('public', 'rsvps', 'rsvps_plus_ones_going_only', 'public', 'reset_plus_ones',
  'rsvps: plus_ones is reset by reset_plus_ones');
select trigger_is('public', 'rsvps', 'rsvps_plus_ones_max', 'public', 'enforce_max_value',
  'rsvps: plus_ones is capped by enforce_max_value');

-- Limits ----------------------------------------------------------------------------

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select results_eq(
  $$ select key, value #>> '{}' from public.app_config
      where key in ('repeat_every_max', 'plus_ones_max') order by key $$,
  $$ values ('plus_ones_max', '5'), ('repeat_every_max', '12') $$,
  'the two new limits are in app_config, readable signed out, as the app shows them'
);
reset role;

-- Privileges ------------------------------------------------------------------------

select column_privs_are('public', 'events', 'status', 'authenticated', array['SELECT'],
  'events.status: read, never written from the phone');
select column_privs_are('public', 'events', 'cancelled_at', 'authenticated', array['SELECT'],
  'events.cancelled_at: read, never written from the phone');
select column_privs_are('public', 'events', 'ends_at', 'authenticated', array['SELECT'],
  'events.ends_at: read, never written from the phone; the database sets it');
select column_privs_are('public', 'events', 'series_id', 'authenticated', array['SELECT'],
  'events.series_id: read, never written from the phone; the database sets it');
select column_privs_are('public', 'events', 'time_zone', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'events.time_zone: read and written, by create_event and update_event as the caller');
select column_privs_are('public', 'events', 'repeat_unit', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'events.repeat_unit: read and written');
select column_privs_are('public', 'events', 'repeat_every', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'events.repeat_every: read and written');
select column_privs_are('public', 'rsvps', 'plus_ones', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'rsvps.plus_ones: read and written');

select column_privs_are('public', 'events', 'status', 'anon', array[]::text[],
  'signed out: no privilege on events.status');
select column_privs_are('public', 'events', 'ends_at', 'anon', array[]::text[],
  'signed out: no privilege on events.ends_at');
select column_privs_are('public', 'events', 'time_zone', 'anon', array[]::text[],
  'signed out: no privilege on events.time_zone');
select column_privs_are('public', 'events', 'repeat_unit', 'anon', array[]::text[],
  'signed out: no privilege on events.repeat_unit');
select column_privs_are('public', 'rsvps', 'plus_ones', 'anon', array[]::text[],
  'signed out: no privilege on rsvps.plus_ones');
select table_privs_are('public', 'events', 'authenticated', array['SELECT'],
  'signed in: events is still read in full, written by column grants, never deleted');
select table_privs_are('public', 'rsvps', 'authenticated', array['SELECT'],
  'signed in: rsvps is still read in full, written by column grants, never deleted');

select function_privs_are('public', 'cancel_event', array['uuid'], 'anon', array[]::text[],
  'signed out: cannot run cancel_event');
select function_privs_are('public', 'cancel_event', array['uuid'], 'authenticated', array['EXECUTE'],
  'signed in: can run cancel_event');
select function_privs_are('public', 'make_next_repeats', array['timestamp with time zone'],
  'anon', array[]::text[], 'signed out: cannot run make_next_repeats');
select function_privs_are('public', 'make_next_repeats', array['timestamp with time zone'],
  'authenticated', array[]::text[], 'signed in: cannot run make_next_repeats');
select function_privs_are('public', 'make_next_repeats', array['timestamp with time zone'],
  'service_role', array[]::text[], 'the service role cannot run make_next_repeats');
select ok(
  not has_function_privilege('public', 'public.make_next_repeats(timestamptz)', 'execute'),
  'nobody through public can run make_next_repeats'
);
select ok(
  has_function_privilege('postgres', 'public.make_next_repeats(timestamptz)', 'execute'),
  'the database''s owner, which pg_cron runs as, can run make_next_repeats'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('set_ends_at', 'set_series_id', 'refuse_change_after_cancel',
                      'refuse_answer_after_cancel', 'reset_plus_ones', 'repeat_day',
                      'make_next_repeats')
      and (has_function_privilege('anon', oid, 'execute')
           or has_function_privilege('authenticated', oid, 'execute'))),
  0,
  'nobody signed in or out can run the five trigger functions, repeat_day or make_next_repeats'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('repeat_day', 'make_next_repeats')
      and has_function_privilege('service_role', oid, 'execute')),
  0,
  'the service role can''t run repeat_day or make_next_repeats either'
);
select is(
  (select array_agg(proname::text order by proname) from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('set_ends_at', 'set_series_id', 'refuse_change_after_cancel',
                      'refuse_answer_after_cancel', 'reset_plus_ones', 'repeat_day',
                      'make_next_repeats', 'cancel_event', 'create_event', 'update_event',
                      'lock_secret_santa')
      and prosecdef),
  array['cancel_event', 'set_ends_at'],
  'of Sprint 5''s new and replaced functions, only cancel_event and, for its time zone check (Dec 24), set_ends_at run as their owner'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('create_event', 'update_event')),
  2,
  'create_event and update_event each have one signature, so PostgREST never has to choose'
);

-- What pg_cron runs ------------------------------------------------------------------

select is(
  (select concat_ws(' | ', j.schedule, j.command, j.username, j.active)
     from cron.job j where j.jobname = 'make_next_repeats'),
  '*/15 * * * * | select public.make_next_repeats() | postgres | t',
  'pg_cron runs make_next_repeats every 15 minutes, as the database''s owner'
);

-- Realtime ---------------------------------------------------------------------------

select results_eq(
  $$ select tablename::text collate "default" from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' order by tablename $$,
  $$ values ('chat_poll_votes'), ('chat_polls'), ('date_poll_votes'), ('event_messages'), ('event_photos'), ('expense_shares'), ('expenses'),
            ('group_message_reactions'), ('group_messages'), ('group_passes'), ('group_themes'), ('headcount_answers'), ('headcounts'), ('memberships'), ('message_reactions'), ('rsvps') $$,
  'Done when: rsvps is published to Realtime, so counts update live; memberships joins it in Sprint 8, event_messages in Sprint 9, expenses and expense_shares in Sprint 10, message_reactions in chat-1, the crew chat''s, headcounts'' and chat polls'' six tables in chat-2, date_poll_votes in chat-5, group_passes in plus-1, event_photos in photos-1, group_themes in themes-1, and nothing else is'
);
select is(
  (select relreplident::text from pg_class where oid = 'public.rsvps'::regclass),
  'd',
  'rsvps keeps the default replica identity: replies are never deleted, and the phone reads new rows'
);

-- A member: Jordan, in The Usuals -----------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select results_eq(
  $$ select status, cancelled_at, ends_at, time_zone, repeat_unit, repeat_every,
            series_id = id
       from public.events where id = current_setting('test.game_night')::uuid $$,
  $$ values ('scheduled'::text, null::timestamptz, '2026-12-04 06:00:00+00'::timestamptz,
             'America/Chicago'::text, 'week'::text, 1, true) $$,
  'a member reads every new column of their group''s event'
);
select results_eq(
  $$ select user_id, response, plus_ones from public.rsvps
      where event_id = current_setting('test.game_night')::uuid order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'maybe'::text, 0),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'going'::text, 2) $$,
  'a member reads plus_ones on every reply to their group''s event'
);
select is(
  (select sum(1 + plus_ones)::int from public.rsvps
    where event_id = current_setting('test.game_night')::uuid and response = 'going'),
  3,
  'Done when: going with 2 guests counts as 3'
);
select is(
  (select count(*)::int from public.events where id = current_setting('test.book_swap')::uuid),
  0, 'a member reads no other group''s event'
);
select is(
  (select count(*)::int from public.rsvps where event_id = current_setting('test.book_swap')::uuid),
  0, 'a member reads no other group''s replies or their plus_ones'
);

-- Jordan writes his own plus_ones, and nobody else's.
select lives_ok(
  $$ update public.rsvps set plus_ones = 1
      where event_id = current_setting('test.game_night')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'a member changes their own plus_ones'
);
select lives_ok(
  $$ update public.rsvps set response = 'going', plus_ones = 4
      where event_id = current_setting('test.game_night')::uuid
        and user_id = '00000000-0000-4000-8000-000000000001' $$,
  'changing someone else''s reply runs, and touches no row'
);
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response, plus_ones)
     values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000003', 'going', 3) $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'a member can''t answer, with guests, for someone else'
);

-- The phone writes none of status, cancelled_at, ends_at or series_id.
select throws_ok(
  $$ update public.events set status = 'cancelled'
      where id = current_setting('test.game_night')::uuid $$,
  '42501', null, 'a member can''t cancel an event by writing its status'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ update public.events set status = 'cancelled', cancelled_at = now()
      where id = current_setting('test.game_night')::uuid $$,
  '42501', null, 'even the host can''t write status; only cancel_event does'
);
select throws_ok(
  $$ update public.events set cancelled_at = now()
      where id = current_setting('test.game_night')::uuid $$,
  '42501', null, 'the host can''t write cancelled_at'
);
select throws_ok(
  $$ update public.events set ends_at = '2030-01-01 00:00:00+00'
      where id = current_setting('test.game_night')::uuid $$,
  '42501', null, 'the host can''t write ends_at'
);
select throws_ok(
  $$ update public.events set series_id = gen_random_uuid()
      where id = current_setting('test.game_night')::uuid $$,
  '42501', null, 'the host can''t move an event to another series'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, status)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
             'Born cancelled', '2026-12-20', 'cancelled') $$,
  '42501', null, 'the host can''t make an event with a status'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, ends_at)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
             'Never ends', '2026-12-20', '2099-01-01 00:00:00+00') $$,
  '42501', null, 'the host can''t make an event with its own end'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, series_id)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
             'Joins a series', '2026-12-20', current_setting('test.game_night')::uuid) $$,
  '42501', null, 'the host can''t put a new event into a series'
);

-- Outside the group: Riley, in Book Club ----------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select results_eq(
  $$ select title, status, time_zone, ends_at from public.events $$,
  $$ values ('Book swap'::text, 'scheduled'::text, 'America/New_York'::text,
             '2026-12-09 05:00:00+00'::timestamptz) $$,
  'outside the group: Riley reads only her own group''s event, with its new columns'
);
select is(
  (select count(*)::int from public.rsvps where event_id = current_setting('test.game_night')::uuid),
  0, 'outside the group: no replies or plus_ones from another group'
);
select results_eq(
  $$ select plus_ones from public.rsvps order by plus_ones $$,
  $$ values (0), (1) $$,
  'outside the group: Riley reads her own group''s plus_ones only: her Going as host, and Casey''s'
);
select lives_ok(
  $$ update public.events set time_zone = 'UTC', repeat_unit = 'week', repeat_every = 1
      where id = current_setting('test.game_night')::uuid $$,
  'outside the group: changing another group''s zone and repeat runs, and touches no row'
);

-- A past member: Morgan -------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is((select count(*)::int from public.events), 0, 'a past member reads no event');
select is((select count(*)::int from public.rsvps), 0, 'a past member reads no reply or plus_ones');
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response, plus_ones)
     values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000006', 'going', 1) $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'a past member can''t answer, with guests'
);

-- No group: Alex. No profile: Taylor -----------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is((select count(*)::int from public.events), 0, 'someone in no group reads no event');
select is((select count(*)::int from public.rsvps), 0, 'someone in no group reads no reply');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is((select count(*)::int from public.events), 0, 'someone with no profile reads no event');
select is((select count(*)::int from public.rsvps), 0, 'someone with no profile reads no reply');
select throws_ok(
  $$ select public.cancel_event(current_setting('test.game_night')::uuid) $$,
  'RD007', 'event_not_found', 'someone with no profile can''t cancel an event'
);

-- Signed out --------------------------------------------------------------------------------

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select status, ends_at, time_zone from public.events $$, '42501', null,
  'signed out: cannot read the new event columns');
select throws_ok($$ select repeat_unit, repeat_every, series_id from public.events $$, '42501', null,
  'signed out: cannot read an event''s repeat');
select throws_ok($$ select plus_ones from public.rsvps $$, '42501', null,
  'signed out: cannot read plus_ones');
select throws_ok(
  $$ update public.rsvps set plus_ones = 5 $$, '42501', null,
  'signed out: cannot write plus_ones');
select throws_ok(
  $$ select public.cancel_event(current_setting('test.game_night')::uuid) $$, '42501', null,
  'signed out: cannot run cancel_event at all');
select throws_ok(
  $$ select public.make_next_repeats() $$, '42501', null,
  'signed out: cannot run make_next_repeats');

-- The service role, and a signed-in member, can't make repeats either.
reset role;
set local role service_role;
select throws_ok(
  $$ select public.make_next_repeats() $$, '42501', null,
  'the service role cannot run make_next_repeats');
select throws_ok(
  $$ select public.repeat_day('2026-12-03', 'week', 1, 1, false, false) $$, '42501', null,
  'the service role cannot run repeat_day');
reset role;
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.make_next_repeats('2030-01-01 00:00:00+00') $$, '42501', null,
  'signed in, even as a host: cannot run make_next_repeats');
select throws_ok(
  $$ select public.repeat_day('2026-12-03', 'week', 1, 1, false, false) $$, '42501', null,
  'signed in: cannot run repeat_day');

-- Nothing above changed a row -----------------------------------------------------------------

reset role;
select results_eq(
  $$ select title, status, time_zone, repeat_unit, repeat_every from public.events order by title $$,
  $$ values ('Book swap'::text, 'scheduled'::text, 'America/New_York'::text, null::text, null::int),
            ('Game night', 'scheduled', 'America/Chicago', 'week', 1) $$,
  'the refused and no-row writes changed no event'
);
select results_eq(
  $$ select user_id, response, plus_ones from public.rsvps order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'maybe'::text, 0),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'going'::text, 1),
            ('00000000-0000-4000-8000-000000000004'::uuid, 'going'::text, 0),
            ('00000000-0000-4000-8000-000000000005'::uuid, 'going'::text, 1) $$,
  'only Jordan''s own change to his guests landed'
);

select * from finish();
rollback;
