-- ends_at: the server ends an event's day in the event's own time zone, and
-- the phone never sets it. Also the rules for time_zone and the repeat
-- fields, and how series_id starts.
--
-- Sam makes every event in The Usuals; Jordan, in the same group, reads them.
-- The session's time zone is set to Tokyo throughout, to show that nothing
-- here depends on it.
-- Done when: "An event that has ended moves to Past" (decision 8: past is
-- ends_at <= now(), once its day is over, not when it starts).
begin;
create extension if not exists pgtap with schema extensions;
select plan(41);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2);

set local timezone to 'Asia/Tokyo';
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

-- Timed events ---------------------------------------------------------------------------

do $$ begin
  -- 8 PM Central on Dec 5 is 02:00 UTC on Dec 6: the day is still Dec 5 in
  -- Chicago, which ends at 06:00 UTC on Dec 6.
  perform set_config('test.chicago_8pm', public.create_event(
    current_setting('test.usuals')::uuid, 'Holiday swap',
    event_starts_at => '2026-12-05 20:00:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  -- The same moment, made by a phone in Tokyo: it is 11 AM on Dec 6 there.
  perform set_config('test.tokyo_same_moment', public.create_event(
    current_setting('test.usuals')::uuid, 'Same moment, Tokyo',
    event_starts_at => '2026-12-05 20:00:00 America/Chicago',
    event_time_zone => 'Asia/Tokyo')::text, true);
  -- 11:30 PM Central: after midnight in UTC, still Dec 5 in Chicago.
  perform set_config('test.chicago_late', public.create_event(
    current_setting('test.usuals')::uuid, 'Late one',
    event_starts_at => '2026-12-05 23:30:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  -- 12:30 AM Central on Dec 6 belongs to Dec 6.
  perform set_config('test.chicago_after_midnight', public.create_event(
    current_setting('test.usuals')::uuid, 'After midnight',
    event_starts_at => '2026-12-06 00:30:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  -- Mar 7, 2026, the evening before Chicago springs forward: its day ends
  -- at midnight CST, 06:00 UTC.
  perform set_config('test.before_spring', public.create_event(
    current_setting('test.usuals')::uuid, 'Before the clocks change',
    event_starts_at => '2026-03-07 19:00:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  -- Mar 8, 2026, the day Chicago springs forward: it is 23 hours long and
  -- ends at midnight CDT, 05:00 UTC.
  perform set_config('test.spring_day', public.create_event(
    current_setting('test.usuals')::uuid, 'Clocks change',
    event_starts_at => '2026-03-08 19:00:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  -- No zone sent, as a phone built before Sprint 5 sends: UTC.
  perform set_config('test.no_zone', public.create_event(
    current_setting('test.usuals')::uuid, 'Old phone',
    event_starts_at => '2026-12-05 20:00:00+00')::text, true);
end $$;

select results_eq(
  $$ select title, time_zone, ends_at from public.events
      where id in (current_setting('test.chicago_8pm')::uuid,
                   current_setting('test.tokyo_same_moment')::uuid,
                   current_setting('test.chicago_late')::uuid,
                   current_setting('test.chicago_after_midnight')::uuid,
                   current_setting('test.before_spring')::uuid,
                   current_setting('test.spring_day')::uuid,
                   current_setting('test.no_zone')::uuid)
      order by ends_at, title $$,
  $$ values
       ('Before the clocks change'::text, 'America/Chicago'::text, '2026-03-08 06:00:00+00'::timestamptz),
       ('Clocks change', 'America/Chicago', '2026-03-09 05:00:00+00'),
       ('Old phone', 'UTC', '2026-12-06 00:00:00+00'),
       ('Holiday swap', 'America/Chicago', '2026-12-06 06:00:00+00'),
       ('Late one', 'America/Chicago', '2026-12-06 06:00:00+00'),
       ('Same moment, Tokyo', 'Asia/Tokyo', '2026-12-06 15:00:00+00'),
       ('After midnight', 'America/Chicago', '2026-12-07 06:00:00+00') $$,
  'a timed event ends at the midnight after the day it starts on, in its own zone, across daylight saving'
);

-- Day-only events ------------------------------------------------------------------------

do $$ begin
  perform set_config('test.day_chicago', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_on => '2026-12-12', event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.day_auckland', public.create_event(
    current_setting('test.usuals')::uuid, 'Kiwi game night',
    event_starts_on => '2026-12-12', event_time_zone => 'Pacific/Auckland')::text, true);
  perform set_config('test.day_fall_back', public.create_event(
    current_setting('test.usuals')::uuid, 'Fall back',
    event_starts_on => '2026-11-01', event_time_zone => 'America/Chicago')::text, true);
end $$;

select results_eq(
  $$ select title, starts_on, ends_at from public.events
      where id in (current_setting('test.day_chicago')::uuid,
                   current_setting('test.day_auckland')::uuid,
                   current_setting('test.day_fall_back')::uuid)
      order by ends_at $$,
  $$ values
       ('Fall back'::text, '2026-11-01'::date, '2026-11-02 06:00:00+00'::timestamptz),
       ('Kiwi game night', '2026-12-12', '2026-12-12 11:00:00+00'),
       ('Game night', '2026-12-12', '2026-12-13 06:00:00+00') $$,
  'a day-only event ends at the midnight after its date, in its own zone; the fall-back day is 25 hours'
);

-- Past ------------------------------------------------------------------------------------

select ok(
  (select ends_at > '2026-12-06 05:59:59+00' from public.events
    where id = current_setting('test.chicago_8pm')::uuid),
  'Holiday swap isn''t past a second before its day ends in Chicago, hours after it started'
);
select ok(
  (select ends_at <= '2026-12-06 06:00:00+00' from public.events
    where id = current_setting('test.chicago_8pm')::uuid),
  'and is past once its day has ended'
);

-- A member reads the same end ---------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select ends_at from public.events where id = current_setting('test.chicago_8pm')::uuid $$,
  $$ values ('2026-12-06 06:00:00+00'::timestamptz) $$,
  'a member reads the event''s end, whatever their own zone'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

-- Recomputed on every change of start or zone -------------------------------------------------

select lives_ok(
  $$ select public.update_event(current_setting('test.chicago_8pm')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-19 20:00:00 America/Chicago') $$,
  'the host moves Holiday swap two weeks on, sending no zone'
);
select results_eq(
  $$ select time_zone, ends_at from public.events where id = current_setting('test.chicago_8pm')::uuid $$,
  $$ values ('America/Chicago'::text, '2026-12-20 06:00:00+00'::timestamptz) $$,
  'the end moves with the start, and a null zone keeps the event''s zone'
);
select lives_ok(
  $$ select public.update_event(current_setting('test.chicago_8pm')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-19 20:00:00 America/Chicago',
       event_time_zone => 'America/New_York') $$,
  'the host edits it from a phone in New York'
);
select results_eq(
  $$ select time_zone, ends_at from public.events where id = current_setting('test.chicago_8pm')::uuid $$,
  $$ values ('America/New_York'::text, '2026-12-20 05:00:00+00'::timestamptz) $$,
  'the end follows the new zone: 9 PM in New York, whose day ends an hour earlier'
);
select lives_ok(
  $$ select public.update_event(current_setting('test.chicago_8pm')::uuid, 'Holiday swap',
       event_starts_on => '2026-12-19', event_time_zone => 'America/New_York') $$,
  'the host makes it a day with no time'
);
select results_eq(
  $$ select starts_at, starts_on, ends_at from public.events
      where id = current_setting('test.chicago_8pm')::uuid $$,
  $$ values (null::timestamptz, '2026-12-19'::date, '2026-12-20 05:00:00+00'::timestamptz) $$,
  'a time turned into a day ends at the end of that day'
);
select lives_ok(
  $$ update public.events set time_zone = 'Europe/London'
      where id = current_setting('test.chicago_8pm')::uuid $$,
  'the host changes the zone by a direct write'
);
select results_eq(
  $$ select ends_at from public.events where id = current_setting('test.chicago_8pm')::uuid $$,
  $$ values ('2026-12-20 00:00:00+00'::timestamptz) $$,
  'a direct write of the zone recomputes the end too'
);
select lives_ok(
  $$ update public.events set title = 'Holiday swap!'
      where id = current_setting('test.chicago_8pm')::uuid $$,
  'the host changes only the title'
);
select results_eq(
  $$ select ends_at from public.events where id = current_setting('test.chicago_8pm')::uuid $$,
  $$ values ('2026-12-20 00:00:00+00'::timestamptz) $$,
  'a change that isn''t the start or the zone leaves the end as it was'
);

-- The owner can't set an end either: the trigger works it out again.
reset role;
update public.events set ends_at = '2099-01-01 00:00:00+00'
 where id = current_setting('test.chicago_8pm')::uuid;
select results_eq(
  $$ select ends_at from public.events where id = current_setting('test.chicago_8pm')::uuid $$,
  $$ values ('2026-12-20 00:00:00+00'::timestamptz) $$,
  'even a write as the owner can''t set ends_at; it is always worked out'
);
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

-- time_zone must be a zone name ---------------------------------------------------------

select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Mars',
       event_starts_on => '2026-12-12', event_time_zone => 'Mars/Olympus_Mons') $$,
  '23514', 'time_zone is not a known time zone name',
  'a zone that doesn''t exist is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Abbreviation',
       event_starts_on => '2026-12-12', event_time_zone => 'CST') $$,
  '23514', 'time_zone is not a known time zone name',
  'an abbreviation is refused: CST means different places'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Offset',
       event_starts_on => '2026-12-12', event_time_zone => '-06:00') $$,
  '23514', 'time_zone is not a known time zone name',
  'a bare offset is refused: it has no daylight saving'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Lower case',
       event_starts_on => '2026-12-12', event_time_zone => 'america/chicago') $$,
  '23514', 'time_zone is not a known time zone name',
  'a name in the wrong case is refused; the phone sends the exact name'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Empty',
       event_starts_on => '2026-12-12', event_time_zone => '') $$,
  '23514', 'time_zone is not a known time zone name',
  'an empty zone is refused'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.day_chicago')::uuid, 'Game night',
       event_starts_on => '2026-12-12', event_time_zone => 'Nowhere/Special') $$,
  '23514', 'time_zone is not a known time zone name',
  'update_event refuses an unknown zone too'
);
select throws_ok(
  $$ update public.events set time_zone = null where id = current_setting('test.day_chicago')::uuid $$,
  '23502', null,
  'a direct write can''t clear the zone'
);
select results_eq(
  $$ select time_zone, ends_at from public.events where id = current_setting('test.day_chicago')::uuid $$,
  $$ values ('America/Chicago'::text, '2026-12-13 06:00:00+00'::timestamptz) $$,
  'the refused changes left Game night''s zone and end as they were'
);

-- The repeat fields ------------------------------------------------------------------------

select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Half a repeat',
       event_starts_on => '2026-12-12', event_time_zone => 'America/Chicago',
       event_repeat_unit => 'week') $$,
  '23514', 'new row for relation "events" violates check constraint "events_repeat_together"',
  'a unit with no number is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Half a repeat',
       event_starts_on => '2026-12-12', event_time_zone => 'America/Chicago',
       event_repeat_every => 2) $$,
  '23514', 'new row for relation "events" violates check constraint "events_repeat_together"',
  'a number with no unit is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Fortnightly',
       event_starts_on => '2026-12-12', event_time_zone => 'America/Chicago',
       event_repeat_unit => 'fortnight', event_repeat_every => 1) $$,
  '23514', 'new row for relation "events" violates check constraint "events_repeat_unit_known"',
  'a unit other than day, week, month or year is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Every 0 weeks',
       event_starts_on => '2026-12-12', event_time_zone => 'America/Chicago',
       event_repeat_unit => 'week', event_repeat_every => 0) $$,
  '23514', 'new row for relation "events" violates check constraint "events_repeat_every_positive"',
  'every 0 is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Every -1 days',
       event_starts_on => '2026-12-12', event_time_zone => 'America/Chicago',
       event_repeat_unit => 'day', event_repeat_every => -1) $$,
  '23514', 'new row for relation "events" violates check constraint "events_repeat_every_positive"',
  'a negative repeat is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Every 13 months',
       event_starts_on => '2026-12-12', event_time_zone => 'America/Chicago',
       event_repeat_unit => 'month', event_repeat_every => 13) $$,
  '23514', 'repeat_every is more than 12',
  'more than repeat_every_max (12) is refused'
);
select lives_ok(
  $$ select set_config('test.every_12', public.create_event(current_setting('test.usuals')::uuid,
       'Every 12 months', event_starts_on => '2026-12-12', event_time_zone => 'America/Chicago',
       event_repeat_unit => 'month', event_repeat_every => 12)::text, true) $$,
  'repeat_every_max itself is allowed'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.every_12')::uuid, 'Every 13 months',
       event_starts_on => '2026-12-12', event_repeat_unit => 'month', event_repeat_every => 13) $$,
  '23514', 'repeat_every is more than 12',
  'update_event refuses more than repeat_every_max too'
);

-- series_id ------------------------------------------------------------------------------------

select results_eq(
  $$ select series_id = id, repeat_unit, repeat_every from public.events
      where id = current_setting('test.every_12')::uuid $$,
  $$ values (true, 'month'::text, 12) $$,
  'an event made with a repeat starts a series of its own'
);
select is(
  (select count(*)::int from public.events
    where repeat_unit is null and series_id is not null),
  0,
  'an event made with no repeat (Never) has no series'
);
select lives_ok(
  $$ select public.update_event(current_setting('test.day_chicago')::uuid, 'Game night',
       event_starts_on => '2026-12-12', event_repeat_unit => 'week', event_repeat_every => 2) $$,
  'the host gives Game night a repeat: every 2 weeks'
);
select results_eq(
  $$ select series_id = id, repeat_unit, repeat_every from public.events
      where id = current_setting('test.day_chicago')::uuid $$,
  $$ values (true, 'week'::text, 2) $$,
  'the first time an event gets a repeat, its series is its own id'
);
select lives_ok(
  $$ select public.update_event(current_setting('test.day_chicago')::uuid, 'Game night',
       event_starts_on => '2026-12-12') $$,
  'the host sets Repeats back to Never, by sending no repeat'
);
select results_eq(
  $$ select series_id = id, repeat_unit, repeat_every from public.events
      where id = current_setting('test.day_chicago')::uuid $$,
  $$ values (true, null::text, null::int) $$,
  'Never clears the repeat and keeps the series id, so the history stays together'
);
select lives_ok(
  $$ select public.update_event(current_setting('test.day_chicago')::uuid, 'Game night',
       event_starts_on => '2026-12-12', event_repeat_unit => 'month', event_repeat_every => 1) $$,
  'the host turns the repeat back on'
);
select results_eq(
  $$ select series_id = id from public.events where id = current_setting('test.day_chicago')::uuid $$,
  $$ values (true) $$,
  'and it carries on in the same series'
);
select throws_ok(
  $$ update public.events set series_id = null where id = current_setting('test.day_chicago')::uuid $$,
  '42501', null,
  'the host can''t take an event out of its series'
);

select * from finish();
rollback;
