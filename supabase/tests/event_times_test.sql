-- An event with a time is an exact moment, which each phone shows in its own
-- time zone. An event with a day and no time is a date, which reads the same
-- in every zone.
--
-- Sam makes the events; Jordan, in the same group, reads them. The session's
-- time zone stands in for the reading phone's, and is set in every step.
-- Done when: "A phone set to Eastern shows 9 PM for an event made at 8 PM
-- Central."
begin;
create extension if not exists pgtap with schema extensions;
select plan(16);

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

-- Sam makes them. His session is set to Tokyo, to show that a moment sent
-- with its offset doesn't depend on the session's zone.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
set local timezone to 'Asia/Tokyo';

select lives_ok(
  $$ select set_config('test.swap', public.create_event(
       current_setting('test.usuals')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-05 20:00:00-06')::text, true) $$,
  'an event is made at 8 PM Central (UTC-6 in December)'
);
select lives_ok(
  $$ select set_config('test.named_zone', public.create_event(
       current_setting('test.usuals')::uuid, 'Named zone',
       event_starts_at => '2026-12-05 20:00:00 America/Chicago')::text, true) $$,
  'an event is made at 8 PM in America/Chicago, by the zone''s name'
);
select lives_ok(
  $$ select set_config('test.july', public.create_event(
       current_setting('test.usuals')::uuid, 'Fourth of July',
       event_starts_at => '2026-07-04 20:00:00 America/Chicago')::text, true) $$,
  'an event is made at 8 PM Central in July, on daylight time'
);
select lives_ok(
  $$ select set_config('test.game_night', public.create_event(
       current_setting('test.usuals')::uuid, 'Game night',
       event_starts_on => '2026-12-12')::text, true) $$,
  'an event is made with a day and no time'
);

-- Jordan reads them --------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

set local timezone to 'UTC';
select is(
  (select starts_at from public.events where id = current_setting('test.swap')::uuid),
  '2026-12-06 02:00:00+00'::timestamptz,
  'it is stored as the exact moment: 02:00 UTC the next day'
);
select is(
  (select to_json(starts_at)::text from public.events where id = current_setting('test.swap')::uuid),
  '"2026-12-06T02:00:00+00:00"',
  'the API sends it as a moment with its offset, for the phone to show in its own zone'
);
select is(
  (select starts_at from public.events where id = current_setting('test.named_zone')::uuid),
  (select starts_at from public.events where id = current_setting('test.swap')::uuid),
  'made with the zone''s name or with its offset, it is the same moment'
);

set local timezone to 'America/New_York';
select is(
  (select to_char(starts_at, 'Dy Mon DD HH12 AM') from public.events
    where id = current_setting('test.swap')::uuid),
  'Sat Dec 05 09 PM',
  'Done when: a phone set to Eastern shows 9 PM for the event made at 8 PM Central'
);
select is(
  (select (starts_at at time zone 'America/New_York')::text from public.events
    where id = current_setting('test.swap')::uuid),
  '2026-12-05 21:00:00',
  'read at time zone America/New_York, it is 21:00 on Dec 5'
);
select is(
  (select to_char(starts_at, 'HH24:MI') from public.events
    where id = current_setting('test.july')::uuid),
  '21:00',
  'on daylight time too, Eastern reads 9 PM for 8 PM Central'
);

set local timezone to 'America/Chicago';
select is(
  (select to_char(starts_at, 'HH24:MI') from public.events where id = current_setting('test.swap')::uuid),
  '20:00',
  'a phone set to Central shows 8 PM'
);

set local timezone to 'America/Los_Angeles';
select is(
  (select to_char(starts_at, 'HH24:MI') from public.events where id = current_setting('test.swap')::uuid),
  '18:00',
  'a phone set to Pacific shows 6 PM'
);

-- The day-only event reads the same date in every zone, from the farthest
-- ahead (UTC+14) to the farthest behind (UTC-11).
do $$
declare
  zone text;
  seen text[] := '{}';
begin
  foreach zone in array array['Pacific/Kiritimati', 'Asia/Tokyo', 'Europe/London', 'UTC',
                              'America/New_York', 'America/Chicago', 'America/Los_Angeles',
                              'Pacific/Pago_Pago'] loop
    perform set_config('timezone', zone, true);
    seen := seen || (select e.starts_on::text || ' ' || to_json(e.starts_on)::text
                       from public.events e where e.id = current_setting('test.game_night')::uuid);
  end loop;
  perform set_config('test.days_seen',
    array_to_string(array(select distinct d from unnest(seen) d), ', '), true);
end $$;
select is(
  current_setting('test.days_seen'),
  '2026-12-12 "2026-12-12"',
  'a day with no time reads 2026-12-12 in every zone, in the table and in the API'
);
set local timezone to 'UTC';

-- Moving the time keeps it an exact moment ---------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
set local timezone to 'America/Chicago';
select lives_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-05 19:00:00-06') $$,
  'the host moves the event to 7 PM Central'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
set local timezone to 'America/New_York';
select is(
  (select to_char(starts_at, 'HH24:MI') from public.events where id = current_setting('test.swap')::uuid),
  '20:00',
  'and a phone set to Eastern shows 8 PM'
);
select is(
  (select to_char(starts_at, 'HH24:MI') from public.events
    where id = current_setting('test.swap')::uuid) || ' ' ||
  (select starts_on is null from public.events where id = current_setting('test.swap')::uuid)::text,
  '20:00 true',
  'it still has a time and no day'
);

select * from finish();
rollback;
