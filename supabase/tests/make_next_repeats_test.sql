-- make_next_repeats: where the next event of a repeat lands. Each tile, a
-- fifth weekday, Feb 29, Custom, and the same clock time across daylight
-- saving.
--
-- Sam makes each first event, as himself, in The Usuals. make_next_repeats
-- runs as the database's owner, as pg_cron runs it, with the time to count
-- from given each time, so nothing here depends on today. Each case is
-- deleted once checked, so the next case's runs see only its own series.
-- Days read as the event's own zone shows them, 'YYYY-MM-DD HH24:MI Dy'.
-- Done when: "An event set to repeat every week has its next one a week
-- later, made after the first ends, at the same clock time across a
-- daylight-saving change."
begin;
create extension if not exists pgtap with schema extensions;
select plan(47);

set local timezone to 'Asia/Tokyo';

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
end $$;
reset role;

-- Every event of a series, in order, as its zone shows it.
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

-- Every week ------------------------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform set_config('test.weekly', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_at => '2026-12-03 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_place_name => 'Sam''s', event_address => '12 Elm St', event_note => 'Bring snacks',
    event_repeat_unit => 'week', event_repeat_every => 1)::text, true);
end $$;
reset role;

select is(
  public.make_next_repeats(at => '2026-12-04 05:59:59+00'), 0,
  'nothing is made while the first event''s day is still going in Chicago, hours after it started'
);
select is(
  public.make_next_repeats(at => '2026-12-04 06:00:00+00'), 1,
  'Done when: the next one is made once the first one''s day has ended'
);
select is(
  pg_temp.series_days(current_setting('test.weekly')::uuid),
  array['2026-12-03 19:00 Thu', '2026-12-10 19:00 Thu'],
  'Done when: Every week: the next one is a week later, at the same time'
);
select results_eq(
  $$ select n.group_id = f.group_id, n.creator_id = f.creator_id, n.title, n.note, n.place_name,
            n.address, n.time_zone, n.repeat_unit, n.repeat_every, n.series_id = f.id,
            n.status, n.cancelled_at, n.ends_at, n.starts_on, n.id <> f.id
       from public.events f
       join public.events n on n.series_id = f.id and n.id <> f.id
      where f.id = current_setting('test.weekly')::uuid $$,
  $$ values (true, true, 'Game night'::text, 'Bring snacks'::text, 'Sam''s'::text, '12 Elm St'::text,
             'America/Chicago'::text, 'week'::text, 1, true, 'scheduled'::text, null::timestamptz,
             '2026-12-11 06:00:00+00'::timestamptz, null::date, true) $$,
  'the next one copies the group, host, title, note, place, zone and repeat, in the same series, scheduled, with its own end'
);
select is(
  public.make_next_repeats(at => '2026-12-04 06:00:00+00'), 0,
  'run again at the same time, it makes nothing'
);
select is(
  public.make_next_repeats(at => '2026-12-11 05:59:59+00'), 0,
  'nor any time before the new one''s day ends'
);
delete from public.events where series_id = current_setting('test.weekly')::uuid;

-- Every 2 weeks, and Custom weeks -------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform set_config('test.fortnightly', public.create_event(
    current_setting('test.usuals')::uuid, 'Every other Thursday',
    event_starts_at => '2026-12-03 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week', event_repeat_every => 2)::text, true);
  perform set_config('test.three_weeks', public.create_event(
    current_setting('test.usuals')::uuid, 'Every 3 weeks',
    event_starts_at => '2026-12-03 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week', event_repeat_every => 3)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2026-12-04 06:00:00+00'), 2,
  'both series make their next one in one run');
select is(
  pg_temp.series_days(current_setting('test.fortnightly')::uuid),
  array['2026-12-03 19:00 Thu', '2026-12-17 19:00 Thu'],
  'Every 2 weeks: two weeks later'
);
select is(
  pg_temp.series_days(current_setting('test.three_weeks')::uuid),
  array['2026-12-03 19:00 Thu', '2026-12-24 19:00 Thu'],
  'Custom, every 3 weeks: three weeks later'
);
delete from public.events where series_id in (current_setting('test.fortnightly')::uuid,
                                               current_setting('test.three_weeks')::uuid);

-- Every month: the same nth weekday ------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform set_config('test.monthly', public.create_event(
    current_setting('test.usuals')::uuid, 'First Thursday',
    event_starts_at => '2026-12-03 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'month', event_repeat_every => 1)::text, true);
  perform set_config('test.third_tuesday', public.create_event(
    current_setting('test.usuals')::uuid, 'Third Tuesday',
    event_starts_on => '2026-12-15', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'month', event_repeat_every => 1)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2026-12-16 06:00:00+00'), 2,
  'both monthly series make their next one');
select is(
  pg_temp.series_days(current_setting('test.monthly')::uuid),
  array['2026-12-03 19:00 Thu', '2027-01-07 19:00 Thu'],
  'Every month, "First Thursday": the first Thursday of January, not Jan 3'
);
select is(
  pg_temp.series_days(current_setting('test.third_tuesday')::uuid),
  array['2026-12-15 Tue', '2027-01-19 Tue'],
  'a day-only "Third Tuesday": the third Tuesday of January'
);
select is(public.make_next_repeats(at => '2027-01-20 06:00:00+00'), 2,
  'and again in January');
select is(
  pg_temp.series_days(current_setting('test.third_tuesday')::uuid),
  array['2026-12-15 Tue', '2027-01-19 Tue', '2027-02-16 Tue'],
  'the third Tuesday of February'
);
delete from public.events where series_id in (current_setting('test.monthly')::uuid,
                                               current_setting('test.third_tuesday')::uuid);

-- A fifth weekday becomes the last, and stays the last ---------------------------------------------

set local role authenticated;
do $$ begin
  -- Dec 31, 2026 is December's fifth Thursday.
  perform set_config('test.fifth', public.create_event(
    current_setting('test.usuals')::uuid, 'Last Thursday',
    event_starts_at => '2026-12-31 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'month', event_repeat_every => 1)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2027-01-01 06:00:00+00'), 1, 'after Dec 31');
select is(public.make_next_repeats(at => '2027-01-29 06:00:00+00'), 1, 'after Jan 28');
select is(public.make_next_repeats(at => '2027-02-26 06:00:00+00'), 1, 'after Feb 25');
-- Chicago is on daylight time from Mar 14, 2027: Mar 25's day ends at 05:00 UTC.
select is(public.make_next_repeats(at => '2027-03-26 05:00:00+00'), 1, 'after Mar 25');
select is(
  pg_temp.series_days(current_setting('test.fifth')::uuid),
  array['2026-12-31 19:00 Thu', '2027-01-28 19:00 Thu', '2027-02-25 19:00 Thu',
        '2027-03-25 19:00 Thu', '2027-04-29 19:00 Thu'],
  'a fifth Thursday is the last Thursday of each later month: Apr 29, the fifth, not the fourth'
);
delete from public.events where series_id = current_setting('test.fifth')::uuid;

-- A fourth weekday that is also the last stays the fourth ----------------------------------------------

set local role authenticated;
do $$ begin
  -- Nov 26, 2026 is November's fourth Thursday, and its last.
  perform set_config('test.fourth', public.create_event(
    current_setting('test.usuals')::uuid, 'Fourth Thursday',
    event_starts_at => '2026-11-26 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'month', event_repeat_every => 1)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2026-11-27 06:00:00+00'), 1, 'after Nov 26');
select is(
  pg_temp.series_days(current_setting('test.fourth')::uuid),
  array['2026-11-26 19:00 Thu', '2026-12-24 19:00 Thu'],
  'a fourth Thursday is the fourth of the next month (Dec 24), not its last (Dec 31)'
);
delete from public.events where series_id = current_setting('test.fourth')::uuid;

-- Custom months ----------------------------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform set_config('test.quarterly', public.create_event(
    current_setting('test.usuals')::uuid, 'Every 3 months',
    event_starts_at => '2026-12-03 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'month', event_repeat_every => 3)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2026-12-04 06:00:00+00'), 1, 'after Dec 3');
select is(
  pg_temp.series_days(current_setting('test.quarterly')::uuid),
  array['2026-12-03 19:00 Thu', '2027-03-04 19:00 Thu'],
  'Custom, every 3 months: the first Thursday of March'
);
delete from public.events where series_id = current_setting('test.quarterly')::uuid;

-- Every year, and Feb 29 --------------------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform set_config('test.yearly', public.create_event(
    current_setting('test.usuals')::uuid, 'Friendsgiving',
    event_starts_at => '2026-12-05 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'year', event_repeat_every => 1)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2026-12-06 06:00:00+00'), 1, 'after Dec 5, 2026');
select is(
  pg_temp.series_days(current_setting('test.yearly')::uuid),
  array['2026-12-05 19:00 Sat', '2027-12-05 19:00 Sun'],
  'Every year: the same date the next year, at the same time'
);
delete from public.events where series_id = current_setting('test.yearly')::uuid;

set local role authenticated;
do $$ begin
  perform set_config('test.leap', public.create_event(
    current_setting('test.usuals')::uuid, 'Leap day',
    event_starts_on => '2028-02-29', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'year', event_repeat_every => 1)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2028-03-01 06:00:00+00'), 1, 'after Feb 29, 2028');
select is(public.make_next_repeats(at => '2029-03-01 06:00:00+00'), 1, 'after Feb 28, 2029');
select is(public.make_next_repeats(at => '2030-03-01 06:00:00+00'), 1, 'after Feb 28, 2030');
select is(public.make_next_repeats(at => '2031-03-01 06:00:00+00'), 1, 'after Feb 28, 2031');
select is(
  pg_temp.series_days(current_setting('test.leap')::uuid),
  array['2028-02-29 Tue', '2029-02-28 Wed', '2030-02-28 Thu', '2031-02-28 Fri', '2032-02-29 Sun'],
  'Feb 29 is Feb 28 in years that aren''t leap years, and Feb 29 again in 2032'
);
delete from public.events where series_id = current_setting('test.leap')::uuid;

-- Custom days ---------------------------------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform set_config('test.ten_days', public.create_event(
    current_setting('test.usuals')::uuid, 'Every 10 days',
    event_starts_on => '2026-12-05', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'day', event_repeat_every => 10)::text, true);
  perform set_config('test.daily', public.create_event(
    current_setting('test.usuals')::uuid, 'Every day',
    event_starts_at => '2026-12-05 08:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'day', event_repeat_every => 1)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2026-12-06 06:00:00+00'), 2, 'after Dec 5');
select is(
  pg_temp.series_days(current_setting('test.ten_days')::uuid),
  array['2026-12-05 Sat', '2026-12-15 Tue'],
  'Custom, every 10 days: ten days later, still a day with no time'
);
select is(
  pg_temp.series_days(current_setting('test.daily')::uuid),
  array['2026-12-05 08:00 Sat', '2026-12-06 08:00 Sun'],
  'Custom, every day: the next day'
);
delete from public.events where series_id in (current_setting('test.ten_days')::uuid,
                                               current_setting('test.daily')::uuid);

-- Daylight saving: the same clock time ---------------------------------------------------------------

-- Chicago springs forward on Mar 8, 2026.
set local role authenticated;
do $$ begin
  perform set_config('test.spring', public.create_event(
    current_setting('test.usuals')::uuid, 'Spring forward',
    event_starts_at => '2026-03-05 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week', event_repeat_every => 1)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2026-03-06 06:00:00+00'), 1, 'after Mar 5 in Chicago');
select results_eq(
  $$ select starts_at from public.events
      where series_id = current_setting('test.spring')::uuid order by starts_at $$,
  $$ values ('2026-03-06 01:00:00+00'::timestamptz), ('2026-03-13 00:00:00+00'::timestamptz) $$,
  'across spring forward, the next one is 6 days 23 hours later as a moment'
);
select is(
  pg_temp.series_days(current_setting('test.spring')::uuid),
  array['2026-03-05 19:00 Thu', '2026-03-12 19:00 Thu'],
  'Done when: and reads 7 PM in Chicago, a week later, across the daylight-saving change'
);
select results_eq(
  $$ select ends_at from public.events
      where series_id = current_setting('test.spring')::uuid order by starts_at $$,
  $$ values ('2026-03-06 06:00:00+00'::timestamptz), ('2026-03-13 05:00:00+00'::timestamptz) $$,
  'each ends at the midnight of its own day: CST, then CDT'
);
delete from public.events where series_id = current_setting('test.spring')::uuid;

-- London springs forward on Mar 29, 2026, three weeks after Chicago.
set local role authenticated;
do $$ begin
  perform set_config('test.london', public.create_event(
    current_setting('test.usuals')::uuid, 'Pub quiz',
    event_starts_at => '2026-03-26 19:00:00 Europe/London', event_time_zone => 'Europe/London',
    event_repeat_unit => 'week', event_repeat_every => 1)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2026-03-27 00:00:00+00'), 1, 'after Mar 26 in London');
select results_eq(
  $$ select starts_at from public.events
      where series_id = current_setting('test.london')::uuid order by starts_at $$,
  $$ values ('2026-03-26 19:00:00+00'::timestamptz), ('2026-04-02 18:00:00+00'::timestamptz) $$,
  'in London too: 7 PM GMT, then 7 PM BST'
);
delete from public.events where series_id = current_setting('test.london')::uuid;

-- Chicago falls back on Nov 1, 2026.
set local role authenticated;
do $$ begin
  perform set_config('test.fall', public.create_event(
    current_setting('test.usuals')::uuid, 'Fall back',
    event_starts_at => '2026-10-29 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week', event_repeat_every => 1)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2026-10-30 05:00:00+00'), 1, 'after Oct 29 in Chicago');
select results_eq(
  $$ select starts_at from public.events
      where series_id = current_setting('test.fall')::uuid order by starts_at $$,
  $$ values ('2026-10-30 00:00:00+00'::timestamptz), ('2026-11-06 01:00:00+00'::timestamptz) $$,
  'across fall back, the next one is 7 days 1 hour later as a moment'
);
select is(
  pg_temp.series_days(current_setting('test.fall')::uuid),
  array['2026-10-29 19:00 Thu', '2026-11-05 19:00 Thu'],
  'and still reads 7 PM in Chicago'
);
delete from public.events where series_id = current_setting('test.fall')::uuid;

-- repeat_day on its own --------------------------------------------------------------------------------

select is(public.repeat_day('2026-12-31', 'month', 1, 2, false, false), '2027-02-25'::date,
  'a fifth Thursday two months on is February''s last Thursday');
select is(public.repeat_day('2026-11-26', 'month', 1, 1, true, false), '2026-12-31'::date,
  'with last_weekday set, a fourth Thursday is the last one of the next month');
select is(public.repeat_day('2028-02-29', 'year', 1, 4, false, false), '2032-02-29'::date,
  'Feb 29 four years on is Feb 29');
select is(public.repeat_day('2029-02-28', 'year', 1, 3, false, true), '2032-02-29'::date,
  'with leap_day set, Feb 28 is Feb 29 in a leap year');

select is((select count(*)::int from public.events), 0, 'every case cleaned up after itself');

select * from finish();
rollback;
