-- How a series goes on (Sprint 5 note, decisions 1 and 2): missed steps are
-- skipped, a run twice makes nothing new, the next event is a copy without
-- Secret Santa or replies, an edit carries forward, a cancelled event still
-- makes its next one, Never ends the series, and a host who left stops it.
--
-- The Usuals: Sam (owner) and Jordan. Morgan joined, made Morgan's walk,
-- then left.
-- make_next_repeats runs as the database's owner, as pg_cron runs it, with
-- the time to count from given each time.
begin;
create extension if not exists pgtap with schema extensions;
select plan(36);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  -- Never: no repeat.
  perform set_config('test.one_off', public.create_event(
    current_setting('test.usuals')::uuid, 'One-off',
    event_starts_at => '2026-12-01 19:00:00 America/Chicago', event_time_zone => 'America/Chicago')::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  perform public.join_group(current_setting('test.code'));
  perform set_config('test.walk', public.create_event(
    current_setting('test.usuals')::uuid, 'Morgan''s walk',
    event_starts_on => '2026-12-01', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week', event_repeat_every => 1)::text, true);
end $$;
reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

create function pg_temp.series_days(first_id uuid)
returns text[]
language sql
as $$
  select array_agg(
           coalesce(to_char(e.starts_at at time zone e.time_zone, 'YYYY-MM-DD HH24:MI Dy'),
                    to_char(e.starts_on, 'YYYY-MM-DD Dy'))
           order by e.ends_at, e.id)
    from public.events e
   where e.series_id = first_id
$$;

-- Never makes nothing -------------------------------------------------------------------------

select is(public.make_next_repeats(at => '2027-06-01 00:00:00+00'), 0,
  'an event set to Never, long over, makes nothing; nor does a series whose host left');
select is((select count(*)::int from public.events), 2, 'still just the two events');

-- Missed steps are skipped ------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.missed', public.create_event(
    current_setting('test.usuals')::uuid, 'Missed',
    event_starts_at => '2026-12-03 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week', event_repeat_every => 1)::text, true);
end $$;
reset role;

-- Noon UTC on Dec 25 is 6 AM in Chicago: Dec 10, 17 and 24 are all over.
select is(public.make_next_repeats(at => '2026-12-25 12:00:00+00'), 1,
  'three weeks missed: one event is made, not three');
select is(
  pg_temp.series_days(current_setting('test.missed')::uuid),
  array['2026-12-03 19:00 Thu', '2026-12-31 19:00 Thu'],
  'it is the first step whose day hasn''t ended: Dec 31'
);
select is(public.make_next_repeats(at => '2026-12-25 12:00:00+00'), 0,
  'run twice, it makes nothing new');
select is(public.make_next_repeats(at => '2026-12-31 23:00:00+00'), 0,
  'nor later the same day, while Dec 31 is still going in Chicago');
delete from public.events where series_id = current_setting('test.missed')::uuid;

set local role authenticated;
do $$ begin
  perform set_config('test.started', public.create_event(
    current_setting('test.usuals')::uuid, 'Started',
    event_starts_at => '2026-12-03 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week', event_repeat_every => 1)::text, true);
end $$;
reset role;

-- 3 AM UTC on Dec 25 is 9 PM on Dec 24 in Chicago: Dec 24's event has
-- started, but its day hasn't ended.
select is(public.make_next_repeats(at => '2026-12-25 03:00:00+00'), 1,
  'missed steps, run on the evening of a step');
select is(
  pg_temp.series_days(current_setting('test.started')::uuid),
  array['2026-12-03 19:00 Thu', '2026-12-24 19:00 Thu'],
  'a step whose day is still going is made, though its time has passed'
);
delete from public.events where series_id = current_setting('test.started')::uuid;

-- A series, start to end ------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.game_night', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_at => '2026-12-03 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_place_name => 'Sam''s', event_address => '12 Elm St', event_note => 'Bring snacks',
    secret_santa_on => true,
    event_repeat_unit => 'week', event_repeat_every => 1)::text, true);
end $$;
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000001', 'going')
on conflict (event_id, user_id) do update set response = excluded.response;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
insert into public.rsvps (event_id, user_id, response, plus_ones)
values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000002', 'going', 2);
insert into public.ss_participants (event_id, user_id, joined)
values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000002', true);
reset role;

select is(public.make_next_repeats(at => '2026-12-04 06:00:00+00'), 1, 'after Dec 3');
do $$ begin
  perform set_config('test.n1',
    (select id::text from public.events
      where series_id = current_setting('test.game_night')::uuid
        and id <> current_setting('test.game_night')::uuid), true);
end $$;

-- What isn't copied.
select is(
  (select count(*)::int from public.secret_santa where event_id = current_setting('test.n1')::uuid), 0,
  'the next event has no Secret Santa, though the first has it on'
);
select results_eq(
  $$ select user_id, response from public.rsvps where event_id = current_setting('test.n1')::uuid $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'going'::text) $$,
  'the next event has only its host''s Going: everyone else answers afresh'
);
select results_eq(
  $$ select (select count(*)::int from public.secret_santa s where s.event_id = e.id),
            (select count(*)::int from public.ss_participants p where p.event_id = e.id),
            (select count(*)::int from public.rsvps r where r.event_id = e.id),
            (select sum(1 + r.plus_ones)::int from public.rsvps r where r.event_id = e.id and r.response = 'going')
       from public.events e where e.id = current_setting('test.game_night')::uuid $$,
  $$ values (1, 1, 2, 4) $$,
  'the first keeps its Secret Santa, its answer to it, and its replies'
);

-- Every member reads the next one.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select title, status, series_id from public.events where id = current_setting('test.n1')::uuid $$,
  $$ values ('Game night'::text, 'scheduled'::text, current_setting('test.game_night')::uuid) $$,
  'a member reads the next event'
);
select lives_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.n1')::uuid, '00000000-0000-4000-8000-000000000002', 'maybe') $$,
  'and answers it'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.n1')::uuid, 'Jordan''s now',
       event_starts_on => '2026-12-10') $$,
  'RD007', 'event_not_found',
  'the next event''s host is still Sam: Jordan can''t edit it'
);

-- An edit carries forward (decision 1).
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.update_event(current_setting('test.n1')::uuid, 'Game night at Jordan''s',
       event_starts_at => '2026-12-10 20:00:00 America/Chicago',
       event_place_name => 'Jordan''s', event_address => '4 Oak Ave', event_note => 'Bring snacks',
       event_time_zone => 'America/Chicago',
       event_repeat_unit => 'week', event_repeat_every => 1) $$,
  'Sam edits the next one: a new title, place and time'
);
reset role;
select is(public.make_next_repeats(at => '2026-12-11 06:00:00+00'), 1, 'after Dec 10');
select results_eq(
  $$ select title, place_name, address, to_char(starts_at at time zone time_zone, 'YYYY-MM-DD HH24:MI')
       from public.events
      where series_id = current_setting('test.game_night')::uuid
      order by ends_at desc limit 1 $$,
  $$ values ('Game night at Jordan''s'::text, 'Jordan''s'::text, '4 Oak Ave'::text, '2026-12-17 20:00'::text) $$,
  'decision 1: the edit carries forward to the next one'
);
do $$ begin
  perform set_config('test.n2',
    (select id::text from public.events
    where series_id = current_setting('test.game_night')::uuid order by ends_at desc limit 1)::text, true);
end $$;

-- A cancelled event still makes its next one (decision 2).
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.cancel_event(current_setting('test.n2')::uuid) $$,
  'Sam cancels Dec 17'
);
reset role;
select is(public.make_next_repeats(at => '2026-12-18 05:59:59+00'), 0,
  'a cancelled event waits for its day to end, like any other');
select is(public.make_next_repeats(at => '2026-12-18 06:00:00+00'), 1,
  'decision 2: a cancelled event still makes its next one');
select results_eq(
  $$ select status, cancelled_at, to_char(starts_at at time zone time_zone, 'YYYY-MM-DD HH24:MI')
       from public.events
      where series_id = current_setting('test.game_night')::uuid
      order by ends_at desc limit 1 $$,
  $$ values ('scheduled'::text, null::timestamptz, '2026-12-24 20:00'::text) $$,
  'the one after a cancelled event is scheduled, not cancelled: the series goes on'
);
select is(
  (select status from public.events where id = current_setting('test.n2')::uuid), 'cancelled',
  'and the cancelled one stays cancelled'
);
do $$ begin
  perform set_config('test.n3',
    (select id::text from public.events
    where series_id = current_setting('test.game_night')::uuid order by ends_at desc limit 1)::text, true);
end $$;

-- Never ends the series (decision 1).
set local role authenticated;
select lives_ok(
  $$ select public.update_event(current_setting('test.n3')::uuid, 'Last game night',
       event_starts_at => '2026-12-24 20:00:00 America/Chicago', event_time_zone => 'America/Chicago') $$,
  'Sam sets Dec 24 to Never'
);
reset role;
select is(public.make_next_repeats(at => '2026-12-25 06:00:00+00'), 0,
  'decision 1: setting Repeats to Never ends the series');
select is(public.make_next_repeats(at => '2028-01-01 00:00:00+00'), 0,
  'and it stays ended: the older events in it never make another');
select is(
  pg_temp.series_days(current_setting('test.game_night')::uuid),
  array['2026-12-03 19:00 Thu', '2026-12-10 20:00 Thu', '2026-12-17 20:00 Thu', '2026-12-24 20:00 Thu'],
  'the whole series, in order'
);
select results_eq(
  $$ select repeat_unit, repeat_every, series_id from public.events where id = current_setting('test.n3')::uuid $$,
  $$ values (null::text, null::int, current_setting('test.game_night')::uuid) $$,
  'the last one keeps its place in the series, with no repeat'
);

-- Turning the repeat back on, on the last one, picks the series up again.
set local role authenticated;
select lives_ok(
  $$ select public.update_event(current_setting('test.n3')::uuid, 'Game night is back',
       event_starts_at => '2026-12-24 20:00:00 America/Chicago', event_time_zone => 'America/Chicago',
       event_repeat_unit => 'week', event_repeat_every => 2) $$,
  'Sam turns Dec 24''s repeat back on, every 2 weeks'
);
reset role;
select is(public.make_next_repeats(at => '2028-01-01 00:00:00+00'), 1,
  'the series picks up again, from its last event');
select is(
  (select to_char(starts_at at time zone time_zone, 'YYYY-MM-DD HH24:MI Dy') from public.events
    where series_id = current_setting('test.game_night')::uuid order by ends_at desc limit 1),
  '2028-01-06 20:00 Thu',
  'skipping every missed step to the first that hasn''t ended'
);

-- A host who left ----------------------------------------------------------------------------------

select is(
  pg_temp.series_days(current_setting('test.walk')::uuid),
  array['2026-12-01 Tue'],
  'Morgan''s walk made nothing through all the runs above: its host left the group'
);
update public.memberships set left_at = null
 where user_id = '00000000-0000-4000-8000-000000000006';
select is(public.make_next_repeats(at => '2028-01-01 00:00:00+00'), 1,
  'once Morgan is back in the group, her series picks up');
select is(
  (select to_char(starts_on, 'YYYY-MM-DD Dy') from public.events
    where series_id = current_setting('test.walk')::uuid order by ends_at desc limit 1),
  '2028-01-04 Tue',
  'on the first Tuesday whose day hasn''t ended'
);

-- Only the owner runs it ---------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.make_next_repeats('2030-01-01 00:00:00+00') $$, '42501', null,
  'the host of every series here can''t run it'
);
reset role;
select is(
  (select count(*)::int from public.events), 8,
  'the refused run made nothing: One-off, the four of Game night and its fifth, and Morgan''s two'
);

select * from finish();
rollback;
