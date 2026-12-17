-- The calendar feed (Sprint 11): profiles.ics_token and ics_birthdays,
-- my_calendar_feed, set_calendar_birthdays, replace_calendar_link and
-- calendar_feed, which only the service role (the ics edge function) runs.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner) hosts everything, Jordan and Alex are in.
--     Morgan joined, then left.
--   Book Club:  Riley (owner) and Taylor.
--   Casey has an account and no profile.
-- The Usuals' events, as Jordan sees them:
--   Dinner       in 5 days, no answer from Jordan            in
--   Picnic       a day with no time in 10 days, going        in
--   Maybe night  in 7 days, maybe                            in
--   Skip night   in 6 days, Jordan said no                   out
--   Called off   in 8 days, cancelled                        out
--   Game night   a date poll, still open                     out
--   Last month   ended 30 days ago                           in
--   Long ago     ended about 99 days ago                     out
-- And Book Club's Chapter one, which isn't Jordan's group: out.
-- Done when: "Subscribe to the calendar: events you're going to show in your
-- phone's calendar, and replacing the link stops the old one."
begin;
create extension if not exists pgtap with schema extensions;
select plan(39);

insert into public.profiles (id, display_name, birth_month, birth_day, birth_year) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14, 1994),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2, 1995),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30, 1990),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9, 1993),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25, 1992),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17, 1991);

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
  foreach i in array array[2, 3, 6] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.leave_group(current_setting('test.usuals')::uuid); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select i.code from public.group_invite(current_setting('test.book_club')::uuid) i), true);
  perform public.create_event(
    event_group_id => current_setting('test.book_club')::uuid,
    event_title => 'Chapter one', event_starts_at => now() + interval '3 days');
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.book_club_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$
declare
  usuals constant uuid := current_setting('test.usuals')::uuid;
begin
  perform set_config('test.dinner', public.create_event(
    event_group_id => usuals, event_title => 'Dinner', event_starts_at => now() + interval '5 days',
    event_place_name => 'Luigi''s', event_address => '1 Main St', event_note => 'Bring cash',
    event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.picnic', public.create_event(
    event_group_id => usuals, event_title => 'Picnic', event_starts_on => current_date + 10)::text, true);
  perform set_config('test.maybe', public.create_event(
    event_group_id => usuals, event_title => 'Maybe night', event_starts_at => now() + interval '7 days')::text, true);
  perform set_config('test.skip', public.create_event(
    event_group_id => usuals, event_title => 'Skip night', event_starts_at => now() + interval '6 days')::text, true);
  perform set_config('test.off', public.create_event(
    event_group_id => usuals, event_title => 'Called off', event_starts_at => now() + interval '8 days')::text, true);
  perform public.cancel_event(current_setting('test.off')::uuid);
  perform public.create_poll(gen_random_uuid(), 'Game night',
    array[current_date + 20, current_date + 21], poll_time_zone => 'UTC');
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
insert into public.rsvps (event_id, user_id, response) values
  (current_setting('test.picnic')::uuid, '00000000-0000-4000-8000-000000000002', 'going'),
  (current_setting('test.maybe')::uuid, '00000000-0000-4000-8000-000000000002', 'maybe'),
  (current_setting('test.skip')::uuid, '00000000-0000-4000-8000-000000000002', 'no');
reset role;

-- Past events can't be made from the phone; written as the owner.
insert into public.events (group_id, creator_id, title, starts_at) values
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
   'Last month', now() - interval '30 days'),
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
   'Long ago', now() - interval '100 days');

select set_config('test.jordan_token',
  (select ics_token from public.profiles where id = '00000000-0000-4000-8000-000000000002'), true);
select set_config('test.sam_token',
  (select ics_token from public.profiles where id = '00000000-0000-4000-8000-000000000001'), true);

-- The feed as the ics function gets it.
create function pg_temp.feed(t text)
returns jsonb
language plpgsql
as $$
declare
  result jsonb;
begin
  set local role service_role;
  result := public.calendar_feed(t);
  reset role;
  return result;
end;
$$;
create function pg_temp.titles(f jsonb)
returns text[]
language sql
as $$
  select coalesce(array_agg(e ->> 'title' order by n), '{}')
    from jsonb_array_elements(f -> 'events') with ordinality as x(e, n)
$$;


-- The token ---------------------------------------------------------------------------

select is(
  (select count(distinct ics_token)::int from public.profiles where ics_token ~ '^[0-9a-f]{48}$'),
  (select count(*)::int from public.profiles),
  'every profile gets its own token by default: 48 hex characters, 192 random bits, url-safe');
select is(
  (select count(*)::int from public.profiles where ics_birthdays),
  0, 'calendar birthdays are off by default');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok($$ select ics_token from public.profiles $$, '42501', null,
  'nobody reads ics_token directly, their own included');
select throws_ok($$ select ics_birthdays from public.profiles $$, '42501', null,
  'nor ics_birthdays');
select throws_ok($$ select deleted_at from public.profiles $$, '42501', null,
  'nor deleted_at');
select throws_ok($$ update public.profiles set ics_token = 'x' where id = auth.uid() $$, '42501', null,
  'nobody writes ics_token directly');
select throws_ok($$ update public.profiles set ics_birthdays = true where id = auth.uid() $$, '42501', null,
  'nor ics_birthdays');
select results_eq($$ select token, birthdays from public.my_calendar_feed() $$,
  $$ values (current_setting('test.jordan_token'), false) $$,
  'my_calendar_feed: Jordan reads his own token and switch, one row');
reset role;


-- calendar_feed: who may run it -----------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok($$ select public.calendar_feed(current_setting('test.jordan_token')) $$, '42501', null,
  'signed in, even with their own token: can''t run calendar_feed');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select public.calendar_feed(current_setting('test.jordan_token')) $$, '42501', null,
  'signed out: can''t run it');
reset role;
set local role service_role;
select lives_ok($$ select public.calendar_feed(current_setting('test.jordan_token')) $$,
  'the service role runs it');
reset role;


-- calendar_feed: what it holds ---------------------------------------------------------------

select is(pg_temp.feed(current_setting('test.jordan_token')) ->> 'display_name', 'Jordan',
  'the feed is named for its person');
select is(pg_temp.titles(pg_temp.feed(current_setting('test.jordan_token'))),
  array['Last month', 'Dinner', 'Maybe night', 'Picnic'],
  'Jordan''s events: scheduled, in his group, not answered no, ended under 90 days ago or to come, by end');
select is(
  (select array_agg(k order by k)
     from jsonb_object_keys(pg_temp.feed(current_setting('test.jordan_token')) -> 'events' -> 0) k),
  array['address', 'ends_at', 'id', 'note', 'place_name', 'starts_at', 'starts_on', 'time_zone',
        'title', 'updated_at'],
  'each event carries exactly id, title, note, place_name, address, starts_at, starts_on, ends_at, time_zone and updated_at');
select results_eq(
  $$ select (e ->> 'id')::uuid, e ->> 'note', e ->> 'place_name', e ->> 'address',
            (e ->> 'starts_at')::timestamptz, e -> 'starts_on', (e ->> 'ends_at')::timestamptz,
            e ->> 'time_zone', (e ->> 'updated_at')::timestamptz
       from jsonb_array_elements(pg_temp.feed(current_setting('test.jordan_token')) -> 'events') e
      where e ->> 'title' = 'Dinner' $$,
  $$ select id, note, place_name, address, starts_at, 'null'::jsonb, ends_at, time_zone, created_at
       from public.events where id = current_setting('test.dinner')::uuid $$,
  'an event with a time: its fields as stored, starts_on null, updated_at its created_at');
select results_eq(
  $$ select e -> 'starts_at', (e ->> 'starts_on')::date
       from jsonb_array_elements(pg_temp.feed(current_setting('test.jordan_token')) -> 'events') e
      where e ->> 'title' = 'Picnic' $$,
  $$ values ('null'::jsonb, current_date + 10) $$,
  'a day with no time: starts_at null, starts_on the day');
select is(pg_temp.feed(current_setting('test.jordan_token')) -> 'birthdays', '[]'::jsonb,
  'with calendar birthdays off, no birthdays');
select is(pg_temp.titles(pg_temp.feed(current_setting('test.sam_token'))),
  array['Last month', 'Dinner', 'Skip night', 'Maybe night', 'Picnic'],
  'Sam''s feed has Skip night, which only Jordan said no to');

select is(pg_temp.feed('0123456789abcdef0123456789abcdef0123456789abcdef'), null::jsonb,
  'an unknown token reads null');
select is(pg_temp.feed(null), null::jsonb, 'and so does none');
select is(pg_temp.feed(upper(current_setting('test.jordan_token'))), null::jsonb,
  'the token matches exactly, case included');


-- set_calendar_birthdays -----------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok($$ select public.set_calendar_birthdays(true) $$, 'Jordan turns calendar birthdays on');
select results_eq($$ select birthdays from public.my_calendar_feed() $$, $$ values (true) $$,
  'and reads it back on');
select throws_ok($$ select public.set_calendar_birthdays(null) $$, '23502', null,
  'null is refused');
reset role;

select is(pg_temp.feed(current_setting('test.jordan_token')) -> 'birthdays',
  '[{"person_id": "00000000-0000-4000-8000-000000000001", "display_name": "Sam", "birth_month": 3, "birth_day": 14},
    {"person_id": "00000000-0000-4000-8000-000000000003", "display_name": "Alex", "birth_month": 11, "birth_day": 30}]'::jsonb,
  'birthdays: his active crewmates by date, not himself, not Morgan who left, not Book Club; never a birth year');
select is(pg_temp.feed(current_setting('test.sam_token')) -> 'birthdays', '[]'::jsonb,
  'Sam''s switch is his own: still off');

-- Sprint 18: a profile may have no birthday yet. Alex's is taken away for one check.
update public.profiles set birth_month = null, birth_day = null where id = '00000000-0000-4000-8000-000000000003';
select is(pg_temp.feed(current_setting('test.jordan_token')) -> 'birthdays',
  '[{"person_id": "00000000-0000-4000-8000-000000000001", "display_name": "Sam", "birth_month": 3, "birth_day": 14}]'::jsonb,
  'a crewmate with no birthday yet is left out of the birthdays');
update public.profiles set birth_month = 11, birth_day = 30 where id = '00000000-0000-4000-8000-000000000003';

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq($$ select token, birthdays from public.my_calendar_feed() $$,
  $$ values (current_setting('test.sam_token'), false) $$,
  'my_calendar_feed: Sam reads his own, not Jordan''s');
reset role;


-- replace_calendar_link -----------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select set_config('test.new_token', public.replace_calendar_link(), true);
select ok(current_setting('test.new_token') ~ '^[0-9a-f]{48}$'
          and current_setting('test.new_token') <> current_setting('test.jordan_token'),
  'replace_calendar_link returns a new token');
select results_eq($$ select token from public.my_calendar_feed() $$,
  $$ values (current_setting('test.new_token')) $$,
  'and my_calendar_feed reads it');
reset role;
select is(pg_temp.feed(current_setting('test.jordan_token')), null::jsonb,
  'the old link reads nothing at once');
select is(pg_temp.feed(current_setting('test.new_token')) ->> 'display_name', 'Jordan',
  'the new one reads Jordan''s feed');
select is(pg_temp.feed(current_setting('test.sam_token')) ->> 'display_name', 'Sam',
  'and Sam''s link is untouched');


-- Refusals ------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select throws_ok($$ select public.my_calendar_feed() $$, 'RD002', 'no_profile',
  'no profile: my_calendar_feed is refused');
select throws_ok($$ select public.set_calendar_birthdays(true) $$, 'RD002', 'no_profile',
  'no profile: set_calendar_birthdays is refused');
select throws_ok($$ select public.replace_calendar_link() $$, 'RD002', 'no_profile',
  'no profile: replace_calendar_link is refused');
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.replace_calendar_link() $$, 'RD001', 'not_signed_in',
  'no user is refused');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select public.my_calendar_feed() $$, '42501', null,
  'signed out: can''t read a calendar link');
select throws_ok($$ select public.replace_calendar_link() $$, '42501', null,
  'signed out: can''t replace one');
reset role;

select * from finish();
rollback;
