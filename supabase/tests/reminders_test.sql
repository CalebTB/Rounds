-- Reminders: who gets them, when, and what moves them; and
-- queue_due_reminders, which turns them into notifications.
--
-- The Usuals: Sam (owner, host of everything), Jordan, Alex, Riley and
-- Morgan; Casey joins partway. Events are in 2030, so every reminder is
-- still to come whenever this runs; one event is made a few hours from now
-- on purpose. The session's own zone is Tokyo, so nothing here leans on
-- it. queue_due_reminders runs as the database's owner, as pg_cron runs
-- it, with the time to count from given each time.
-- Times read in UTC, 'kind YYYY-MM-DD HH24:MI', unless a test says
-- otherwise.
-- Done when:
--   "A phone set to Eastern gets the reminder for an 8 PM Central event
--   reading 9 PM." Here: the 2-hour reminder lands at 6 PM Central, and the
--   moment it carries reads 9 PM in New York. The phone's own formatting is
--   checked on real phones.
--   "Someone who has left the group gets nothing." (reminders)
--   "Changing an event's time moves its reminders."
begin;
create extension if not exists pgtap with schema extensions;
select plan(37);

set local timezone to 'Asia/Tokyo';

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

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
  foreach i in array array[2, 3, 4, 6] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.game', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_at => '2030-01-15 20:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
end $$;
reset role;

-- A person's reminders for an event, in order.
create function pg_temp.times(event_id uuid, person uuid)
returns text[]
language sql
as $$
  select coalesce(array_agg(
           r.kind || ' ' || to_char(r.send_at at time zone 'UTC', 'YYYY-MM-DD HH24:MI')
           order by r.send_at), '{}')
    from public.reminders r
   where r.event_id = times.event_id and r.user_id = times.person
$$;

-- An event with a time ----------------------------------------------------------------

select is(
  pg_temp.times(current_setting('test.game')::uuid, '00000000-0000-4000-8000-000000000002'),
  array['week 2030-01-09 02:00', 'day 2030-01-15 02:00', 'hours 2030-01-16 00:00'],
  'an 8 PM Central event: reminders 7 days, 1 day and 2 hours before'
);
select is(
  (select send_at from public.reminders
    where event_id = current_setting('test.game')::uuid
      and user_id = '00000000-0000-4000-8000-000000000002' and kind = 'hours'),
  '2030-01-15 18:00 America/Chicago'::timestamptz,
  'Done when: the 2-hour reminder for an 8 PM Central event is 6 PM Central'
);
select is(
  (select array_agg(distinct user_id order by user_id) from public.reminders
    where event_id = current_setting('test.game')::uuid),
  array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
        '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000004',
        '00000000-0000-4000-8000-000000000006']::uuid[],
  'every active member gets them, the host included, before anyone replies'
);
select is(
  (select count(*)::int from public.reminders where event_id = current_setting('test.game')::uuid),
  15,
  'three each, five people'
);

-- Answers ---------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.game')::uuid, auth.uid(), 'no');
reset role;

select is(
  pg_temp.times(current_setting('test.game')::uuid, '00000000-0000-4000-8000-000000000002'),
  '{}'::text[],
  'answering no takes a person''s reminders away'
);

set local role authenticated;
update public.rsvps set response = 'maybe'
 where event_id = current_setting('test.game')::uuid and user_id = auth.uid();
reset role;

select is(
  cardinality(pg_temp.times(current_setting('test.game')::uuid, '00000000-0000-4000-8000-000000000002')),
  3,
  'changing no to maybe brings them back'
);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
insert into public.rsvps (event_id, user_id, response, plus_ones)
values (current_setting('test.game')::uuid, auth.uid(), 'going', 2);
reset role;

select is(
  cardinality(pg_temp.times(current_setting('test.game')::uuid, '00000000-0000-4000-8000-000000000003')),
  3,
  'going, with guests, keeps all three'
);

-- Lead times -------------------------------------------------------------------------------

update public.notification_prefs set lead_times = '{day,hours}'
 where user_id = '00000000-0000-4000-8000-000000000004';

select is(
  pg_temp.times(current_setting('test.game')::uuid, '00000000-0000-4000-8000-000000000004'),
  array['day 2030-01-15 02:00', 'hours 2030-01-16 00:00'],
  'changing a person''s lead times rebuilds their reminders: Riley keeps day and hours'
);
select throws_ok(
  $$ update public.notification_prefs set lead_times = '{week,month}'
      where user_id = '00000000-0000-4000-8000-000000000004' $$,
  '23514', null, 'a lead time that isn''t week, day or hours is refused');
select throws_ok(
  $$ update public.notification_prefs set lead_times = array['week', null]
      where user_id = '00000000-0000-4000-8000-000000000004' $$,
  '23514', null, 'a null lead time is refused');

-- Changing the time moves them -----------------------------------------------------------------

-- Sam's week reminder has gone out.
update public.reminders set sent_at = now()
 where event_id = current_setting('test.game')::uuid
   and user_id = '00000000-0000-4000-8000-000000000001' and kind = 'week';

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.update_event(current_setting('test.game')::uuid, 'Game night',
    event_starts_at => '2030-01-22 20:00 America/Chicago', event_time_zone => 'America/Chicago');
end $$;
reset role;

select is(
  pg_temp.times(current_setting('test.game')::uuid, '00000000-0000-4000-8000-000000000002'),
  array['week 2030-01-16 02:00', 'day 2030-01-22 02:00', 'hours 2030-01-23 00:00'],
  'Done when: changing an event''s time moves its reminders'
);
select is(
  (select count(*)::int from public.reminders
    where event_id = current_setting('test.game')::uuid and sent_at is not null),
  0,
  'a reminder already sent is remade, unsent, for the new time'
);
select is(
  (select count(*)::int from public.reminders where event_id = current_setting('test.game')::uuid),
  14,
  'everyone''s moved: three each for Sam, Jordan, Alex and Morgan, two for Riley'
);

select set_config('test.ids_before', (
  select array_agg(id order by id)::text from public.reminders
   where event_id = current_setting('test.game')::uuid), true);
set local role authenticated;
do $$ begin
  perform public.update_event(current_setting('test.game')::uuid, 'Game night at Sam''s',
    event_starts_at => '2030-01-22 20:00 America/Chicago', event_note => 'Bring a game');
end $$;
reset role;
select is(
  (select array_agg(id order by id)::text from public.reminders
    where event_id = current_setting('test.game')::uuid),
  current_setting('test.ids_before'),
  'a title or note edit leaves the reminders as they were'
);

-- Daylight saving ---------------------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform set_config('test.spring', public.create_event(
    current_setting('test.usuals')::uuid, 'Spring fling',
    event_starts_at => '2030-03-15 19:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.fall', public.create_event(
    current_setting('test.usuals')::uuid, 'Fall feast',
    event_starts_at => '2030-11-05 19:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
end $$;
reset role;

select is(
  pg_temp.times(current_setting('test.spring')::uuid, '00000000-0000-4000-8000-000000000002'),
  array['week 2030-03-09 01:00', 'day 2030-03-15 00:00', 'hours 2030-03-15 22:00'],
  'clocks go forward on Mar 10: the week reminder is still 7 PM in Chicago (1:00 UTC in standard time)'
);
select isnt(
  (select send_at from public.reminders
    where event_id = current_setting('test.spring')::uuid
      and user_id = '00000000-0000-4000-8000-000000000002' and kind = 'week'),
  (select starts_at - interval '168 hours' from public.events where id = current_setting('test.spring')::uuid),
  'which is not 168 hours before, so it doesn''t read 6 PM'
);
select is(
  pg_temp.times(current_setting('test.fall')::uuid, '00000000-0000-4000-8000-000000000002'),
  array['week 2030-10-30 00:00', 'day 2030-11-05 01:00', 'hours 2030-11-05 23:00'],
  'clocks go back on Nov 3: the week reminder is still 7 PM in Chicago (0:00 UTC in daylight time)'
);

-- A day with no time ----------------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform set_config('test.picnic', public.create_event(
    current_setting('test.usuals')::uuid, 'Picnic',
    event_starts_on => '2030-06-20', event_time_zone => 'America/Chicago')::text, true);
end $$;
reset role;

select is(
  pg_temp.times(current_setting('test.picnic')::uuid, '00000000-0000-4000-8000-000000000002'),
  array['week 2030-06-13 14:00', 'day 2030-06-19 14:00'],
  'a day with no time: week and day only, at 9 AM in the event''s zone'
);
select is(
  pg_temp.times(current_setting('test.picnic')::uuid, '00000000-0000-4000-8000-000000000004'),
  array['day 2030-06-19 14:00'],
  'and only the lead times the person has: Riley''s day'
);

-- Cancelled ---------------------------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform public.cancel_event(current_setting('test.spring')::uuid);
end $$;
reset role;

select is(
  (select count(*)::int from public.reminders where event_id = current_setting('test.spring')::uuid),
  0,
  'a cancelled event has no reminders'
);

-- Only what is still to come ----------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform set_config('test.soon', public.create_event(
    current_setting('test.usuals')::uuid, 'Last-minute drinks',
    event_starts_at => date_trunc('minute', now()) + interval '3 hours',
    event_time_zone => 'UTC')::text, true);
end $$;
reset role;

select is(
  (select array_agg(distinct kind) from public.reminders
    where event_id = current_setting('test.soon')::uuid),
  array['hours'],
  'an event three hours away gets only the 2-hour reminder: the others would already be past'
);
delete from public.events where id = current_setting('test.soon')::uuid;

-- Leaving and joining -------------------------------------------------------------------------

update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

select is(
  (select count(*)::int from public.reminders where user_id = '00000000-0000-4000-8000-000000000006'),
  0,
  'someone who leaves the group has no reminders left'
);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
reset role;

select is(
  (select array_agg(e.title || ' ' || r.kind order by r.send_at)
     from public.reminders r join public.events e on e.id = r.event_id
    where r.user_id = '00000000-0000-4000-8000-000000000005'),
  array['Game night at Sam''s week', 'Game night at Sam''s day', 'Game night at Sam''s hours',
        'Picnic week', 'Picnic day', 'Fall feast week', 'Fall feast day', 'Fall feast hours'],
  'someone who joins gets reminders for every scheduled event still to come'
);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
reset role;

select is(
  (select count(*)::int from public.reminders where user_id = '00000000-0000-4000-8000-000000000006'),
  8,
  'someone who comes back gets theirs back'
);

-- Morgan leaves again; Alex changes to no.
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
update public.rsvps set response = 'no'
 where event_id = current_setting('test.game')::uuid and user_id = auth.uid();
reset role;

-- queue_due_reminders -------------------------------------------------------------------------

-- Two rows the rules wouldn't make now, as if written just before Morgan
-- left and Alex said no: queue_due_reminders checks again as it sends.
insert into public.reminders (event_id, user_id, kind, send_at) values
  (current_setting('test.game')::uuid, '00000000-0000-4000-8000-000000000006', 'week',
   '2030-01-16 02:00+00'),
  (current_setting('test.game')::uuid, '00000000-0000-4000-8000-000000000003', 'week',
   '2030-01-16 02:00+00');

select is(public.queue_due_reminders(at => '2030-01-16 01:59+00'), 0,
  'nothing is due a minute before the first week reminder');
select is(public.queue_due_reminders(at => '2030-01-16 02:00+00'), 3,
  'at the week reminder, three people are told');
select results_eq(
  $$ select user_id, kind, event_id, actor_id from public.notifications
      where kind = 'reminder' order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'reminder'::text,
             current_setting('test.game')::uuid, null::uuid),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'reminder'::text,
             current_setting('test.game')::uuid, null::uuid),
            ('00000000-0000-4000-8000-000000000005'::uuid, 'reminder'::text,
             current_setting('test.game')::uuid, null::uuid) $$,
  'Sam, Jordan (maybe) and Casey: not Alex, who has said no, and not Morgan, who left'
);
select is(
  (select count(*)::int from public.notifications
    where user_id = '00000000-0000-4000-8000-000000000006' and kind = 'reminder'),
  0,
  'Done when: someone who has left the group gets nothing, even from a reminder written before they left'
);
select is(
  (select count(*)::int from public.reminders
    where send_at <= '2030-01-16 02:00+00' and sent_at is null),
  0,
  'every due reminder is marked sent, whether anyone was told or not'
);
select is(public.queue_due_reminders(at => '2030-01-16 02:00+00'), 0,
  'a second run at the same time sends nothing twice');
select is(
  (select data from public.notifications
    where kind = 'reminder' and user_id = '00000000-0000-4000-8000-000000000002'),
  '{"title": "Game night at Sam''s", "starts_at": "2030-01-23T02:00:00Z",
    "time_zone": "America/Chicago", "lead": "week"}'::jsonb,
  'a reminder''s data: the title, the exact moment in UTC, the zone and the lead time; no actor'
);

select is(public.queue_due_reminders(at => '2030-01-23 00:00+00'), 8,
  'by the 2-hour reminder, the day and hours reminders of Sam, Jordan, Riley and Casey are due: eight');
select is(
  (select to_char((data ->> 'starts_at')::timestamptz at time zone 'America/New_York', 'HH12:MI AM')
     from public.notifications
    where kind = 'reminder' and user_id = '00000000-0000-4000-8000-000000000002'
      and data ->> 'lead' = 'hours'),
  '09:00 PM',
  'Done when: the 2-hour reminder for the 8 PM Central event carries a moment that reads 9 PM on Eastern time'
);
select is(
  (select array_agg(data ->> 'lead' order by data ->> 'lead') from public.notifications
    where kind = 'reminder' and user_id = '00000000-0000-4000-8000-000000000004'),
  array['day', 'hours'],
  'Riley, with lead times day and hours, was told twice, never a week ahead'
);

-- A reminder that comes due late, after the event has started, is dropped:
-- an hour after the start, a week reminder nobody sent yet.
insert into public.reminders (event_id, user_id, kind, send_at) values
  (current_setting('test.game')::uuid, '00000000-0000-4000-8000-000000000004', 'week',
   '2030-01-16 02:00+00');
select is(public.queue_due_reminders(at => '2030-01-23 03:00+00'), 0,
  'a reminder handled after the event has started tells nobody'
);

-- A reminder for a cancelled event tells nobody.
insert into public.reminders (event_id, user_id, kind, send_at) values
  (current_setting('test.spring')::uuid, '00000000-0000-4000-8000-000000000002', 'week',
   '2030-03-09 01:00+00');
select is(public.queue_due_reminders(at => '2030-03-10 00:00+00'), 0,
  'a reminder for a cancelled event tells nobody');
select is(
  (select sent_at is not null from public.reminders
    where event_id = current_setting('test.spring')::uuid),
  true,
  'and is marked sent'
);

select * from finish();
rollback;
