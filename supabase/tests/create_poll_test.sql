-- create_poll, and what a polling event refuses.
--
-- The Usuals: Sam (owner, host of every poll here), Jordan, Alex, Riley and
-- Casey; Morgan joined and left before any poll. Elsewhere: Taylor, alone.
-- Days are in 2030, so none is past; the past-day checks count from now() in
-- the poll's zone.
-- Done when:
--   "A poll can't be sent with 1 day, and the server refuses a sixth."
--   "A phone set to Eastern votes on 9 PM for a poll made at 8 PM Central."
--     (the option is stored as the exact moment, which is 21:00 in New York)
begin;
create extension if not exists pgtap with schema extensions;
select plan(65);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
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
  for i in 2 .. 6 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
do $$ begin perform public.start_group('Elsewhere'); end $$;
reset role;

update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';


-- How many days ---------------------------------------------------------------------------

reset role;
select results_eq(
  $$ select value from public.app_config where key in ('poll_min_days', 'poll_max_days') order by key $$,
  $$ values ('5'::jsonb), ('2'::jsonb) $$,
  'app_config holds the shared limits: poll_max_days 5 and poll_min_days 2'
);
set local role anon;
select is(
  (select value from public.app_config where key = 'poll_min_days'), '2'::jsonb,
  'poll_min_days is readable signed out, as every limit is'
);
reset role;
set local role authenticated;

select throws_ok(
  $$ select public.create_poll(null, 'Game night', array['2030-01-15']::date[],
       '20:00', 'America/Chicago') $$,
  '23514', 'a poll has fewer than 2 days',
  'Done when: a poll can''t be sent with 1 day'
);
select throws_ok(
  $$ select public.create_poll(null, 'Game night', array[]::date[], '20:00', 'America/Chicago') $$,
  '23514', 'a poll has fewer than 2 days', 'nor with no days'
);
select throws_ok(
  $$ select public.create_poll(null, 'Game night', null, '20:00', 'America/Chicago') $$,
  '23514', 'a poll has fewer than 2 days', 'nor with a null list of days'
);
select throws_ok(
  $$ select public.create_poll(null, 'Game night',
       array['2030-01-14', '2030-01-15', '2030-01-16', '2030-01-17', '2030-01-18', '2030-01-19']::date[],
       '20:00', 'America/Chicago') $$,
  '23514', 'a poll has more than 5 days',
  'Done when: the server refuses a sixth day'
);
select throws_ok(
  $$ select public.create_poll(null, 'Game night', array['2030-01-15', '2030-01-15']::date[],
       '20:00', 'America/Chicago') $$,
  '23514', 'a day is offered twice', 'the same day twice is refused'
);
select throws_ok(
  $$ select public.create_poll(null, 'Game night', array['2030-01-15', null]::date[],
       '20:00', 'America/Chicago') $$,
  '23514', 'a day is null', 'a null day is refused'
);
select is_empty(
  $$ select 1 from public.events where status = 'polling' $$,
  'none of the refused polls was made'
);

select lives_ok(
  $$ select set_config('test.five', public.create_poll(
       '00000000-0000-4000-8000-0000000000b5', 'Five days',
       array['2030-01-18', '2030-01-14', '2030-01-15', '2030-01-16', '2030-01-17']::date[],
       '20:00', 'America/Chicago')::text, true) $$,
  'five days is fine'
);
select is(
  (select count(*)::int from public.date_poll_options
    where event_id = current_setting('test.five')::uuid),
  5, 'the five-day poll has five options'
);


-- Days in the past, in the poll's zone ---------------------------------------------------

select throws_ok(
  $$ select public.create_poll(null, 'Too late',
       array[(now() at time zone 'America/Chicago')::date - 1, '2030-01-15']::date[],
       '20:00', 'America/Chicago') $$,
  'RD020', 'day_passed', 'yesterday in the poll''s zone is refused'
);
select lives_ok(
  $$ select set_config('test.today', public.create_poll(
       '00000000-0000-4000-8000-0000000000b6', 'Tonight or later',
       array[(now() at time zone 'America/Chicago')::date, '2030-01-15']::date[],
       '20:00', 'America/Chicago')::text, true) $$,
  'today in the poll''s zone is still to come'
);
-- Pago Pago (UTC-11) and Kiritimati (UTC+14) are 25 hours apart, so
-- Pago Pago's today is always before Kiritimati's.
select throws_ok(
  $$ select public.create_poll(null, 'Far east',
       array[(now() at time zone 'Pacific/Pago_Pago')::date, '2030-01-15']::date[],
       '20:00', 'Pacific/Kiritimati') $$,
  'RD020', 'day_passed', 'a day already over in Kiritimati is refused for a Kiritimati poll'
);
select lives_ok(
  $$ select public.create_poll('00000000-0000-4000-8000-0000000000b7', 'Far west',
       array[(now() at time zone 'Pacific/Pago_Pago')::date, '2030-01-15']::date[],
       '20:00', 'Pacific/Pago_Pago') $$,
  'the same day is fine for a Pago Pago poll, where it is today'
);


-- The zone, the time and daylight saving --------------------------------------------------

select throws_ok(
  $$ select public.create_poll(null, 'Game night', array['2030-01-15', '2030-01-16']::date[],
       '20:00', 'Central') $$,
  '23514', 'time_zone is not a known time zone name', 'a zone that isn''t an IANA name is refused'
);
select throws_ok(
  $$ select public.create_poll(null, 'Game night', array['2030-01-15', '2030-01-16']::date[],
       '20:00', 'CST') $$,
  '23514', 'time_zone is not a known time zone name', 'an abbreviation is refused'
);
select throws_ok(
  $$ select public.create_poll(null, 'Game night', array['2030-01-15', '2030-01-16']::date[],
       '20:00', null) $$,
  '23514', 'time_zone is not a known time zone name', 'a poll needs its zone'
);

select lives_ok(
  $$ select set_config('test.game', public.create_poll(
       '00000000-0000-4000-8000-0000000000a1', '  Game night  ',
       array['2030-01-16', '2030-01-15', '2030-01-18']::date[], '20:00', 'America/Chicago',
       '  Sam''s  ', ' 88 Orchard Lane, Springfield ', '  Bring snacks  ')::text, true) $$,
  'Sam sends Game night: three days at 8 PM Central'
);
select is(current_setting('test.game'), '00000000-0000-4000-8000-0000000000a1',
  'create_poll returns the id the phone picked');
select results_eq(
  $$ select (starts_at at time zone 'America/New_York')::text from public.date_poll_options
      where event_id = current_setting('test.game')::uuid order by starts_at $$,
  $$ values ('2030-01-15 21:00:00'), ('2030-01-16 21:00:00'), ('2030-01-18 21:00:00') $$,
  'Done when: a phone set to Eastern sees each day of an 8 PM Central poll at 9 PM'
);
select results_eq(
  $$ select starts_at, starts_on from public.date_poll_options
      where event_id = current_setting('test.game')::uuid order by starts_at $$,
  $$ values ('2030-01-16 02:00:00+00'::timestamptz, null::date),
            ('2030-01-17 02:00:00+00', null), ('2030-01-19 02:00:00+00', null) $$,
  'each day is stored as the exact moment, sorted, with no plain date'
);

-- US daylight saving starts on Sunday, March 10, 2030.
select lives_ok(
  $$ select set_config('test.dst', public.create_poll(
       null, 'Across the change', array['2030-03-09', '2030-03-11']::date[], '20:00',
       'America/Chicago')::text, true) $$,
  'a poll with a day either side of the spring change'
);
select results_eq(
  $$ select (starts_at at time zone 'America/Chicago')::time::text, starts_at
       from public.date_poll_options
      where event_id = current_setting('test.dst')::uuid order by starts_at $$,
  $$ values ('20:00:00', '2030-03-10 02:00:00+00'::timestamptz),
            ('20:00:00', '2030-03-12 01:00:00+00'::timestamptz) $$,
  'both days are 8 PM on the Chicago clock: CST before the change, CDT after'
);
select is(
  (select max(starts_at) - min(starts_at) from public.date_poll_options
    where event_id = current_setting('test.dst')::uuid),
  interval '47 hours',
  'so the two moments are 47 hours apart, not 48'
);
select results_eq(
  $$ select (starts_at at time zone 'Europe/London')::text from public.date_poll_options
      where event_id = current_setting('test.dst')::uuid order by starts_at $$,
  $$ values ('2030-03-10 02:00:00'), ('2030-03-12 01:00:00') $$,
  'a phone in London, whose change comes later, sees 2 AM then 1 AM'
);

select lives_ok(
  $$ select set_config('test.dates', public.create_poll(
       null, 'Brunch', array['2030-06-22', '2030-06-23']::date[], null, 'America/Chicago')::text, true) $$,
  'a poll with no time'
);
select results_eq(
  $$ select starts_at, starts_on from public.date_poll_options
      where event_id = current_setting('test.dates')::uuid order by starts_on $$,
  $$ values (null::timestamptz, '2030-06-22'::date), (null, '2030-06-23') $$,
  'with no time, each option is a plain date that reads the same everywhere'
);


-- The event row and the host's votes -------------------------------------------------------

select results_eq(
  $$ select group_id, creator_id, title, place_name, address, note, time_zone, status,
            starts_at, starts_on, ends_at, repeat_unit, repeat_every, series_id, cancelled_at
       from public.events where id = current_setting('test.game')::uuid $$,
  $$ values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001'::uuid,
             'Game night'::text, 'Sam''s'::text, '88 Orchard Lane, Springfield'::text,
             'Bring snacks'::text, 'America/Chicago'::text, 'polling'::text,
             null::timestamptz, null::date, null::timestamptz, null::text, null::integer,
             null::uuid, null::timestamptz) $$,
  'the poll is an event in Sam''s group, hosted by Sam, text trimmed, status polling, with no day, end or repeat'
);
select results_eq(
  $$ select v.user_id, count(*)::int, bool_and(v.available)
       from public.date_poll_votes v
       join public.date_poll_options o on o.id = v.option_id
      where o.event_id = current_setting('test.game')::uuid
      group by v.user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 3, true) $$,
  'decision 1: the host starts as Can on every day, and nobody else has answered'
);
select is_empty(
  $$ select 1 from public.reminders r
       join public.events e on e.id = r.event_id
      where e.status = 'polling' $$,
  'a polling event has no reminders'
);
select is_empty(
  $$ select 1 from public.secret_santa s
       join public.events e on e.id = s.event_id
      where e.status = 'polling' $$,
  'nor a Secret Santa'
);


-- Text rules, as create_event --------------------------------------------------------------

select throws_ok(
  $$ select public.create_poll(null, '   ', array['2030-01-15', '2030-01-16']::date[],
       '20:00', 'UTC') $$,
  '23514', null, 'a blank title is refused'
);
select throws_ok(
  $$ select public.create_poll(null, repeat('x', 61), array['2030-01-15', '2030-01-16']::date[],
       '20:00', 'UTC') $$,
  '23514', 'title is longer than 60 characters', 'a title over event_title_max_length is refused'
);
select throws_ok(
  $$ select public.create_poll(null, 'Game night', array['2030-01-15', '2030-01-16']::date[],
       '20:00', 'UTC', 'Line one' || chr(10) || 'line two') $$,
  '23514', null, 'a place name on two lines is refused'
);
select throws_ok(
  $$ select public.create_poll(null, 'Game night', array['2030-01-15', '2030-01-16']::date[],
       '20:00', 'UTC', null, repeat('x', 201)) $$,
  '23514', 'address is longer than 200 characters', 'an address over address_max_length is refused'
);
select throws_ok(
  $$ select public.create_poll(null, 'Game night', array['2030-01-15', '2030-01-16']::date[],
       '20:00', 'UTC', null, null, repeat('x', 501)) $$,
  '23514', 'note is longer than 500 characters', 'a note over event_note_max_length is refused'
);


-- Retries and ids --------------------------------------------------------------------------

select is(
  public.create_poll('00000000-0000-4000-8000-0000000000a1', 'Something else',
    array['2030-05-01', '2030-05-02']::date[], '09:00', 'UTC'),
  '00000000-0000-4000-8000-0000000000a1'::uuid,
  'sending the same id again is a retry: the same id comes back'
);
select results_eq(
  $$ select (select title from public.events where id = current_setting('test.game')::uuid),
            (select count(*)::int from public.date_poll_options
              where event_id = current_setting('test.game')::uuid) $$,
  $$ values ('Game night'::text, 3) $$,
  'and the retry changed nothing'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.create_poll('00000000-0000-4000-8000-0000000000a1', 'Mine now',
       array['2030-05-01', '2030-05-02']::date[], '09:00', 'UTC') $$,
  'RD008', 'event_id_taken', 'Jordan can''t take Sam''s poll''s id'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ select public.create_poll('00000000-0000-4000-8000-0000000000a1', 'Mine now',
       array['2030-05-01', '2030-05-02']::date[], '09:00', 'UTC') $$,
  'RD008', 'event_id_taken', 'nor can Taylor, in another group: the same error'
);
select lives_ok(
  $$ select set_config('test.taylors', public.create_poll(null, 'Taylor''s dinner',
       array['2030-05-01', '2030-05-02']::date[], '19:00', 'UTC')::text, true) $$,
  'Taylor, alone in Elsewhere, sends a poll of her own; the database picks its id'
);
select is(
  (select group_id from public.events where id = current_setting('test.taylors')::uuid),
  (select group_id from public.memberships
    where user_id = '00000000-0000-4000-8000-000000000007' and left_at is null),
  'it goes to Taylor''s own group'
);
reset role;


-- The max is also checked by a trigger ------------------------------------------------------

select throws_ok(
  $$ insert into public.date_poll_options (event_id, starts_on)
     values (current_setting('test.five')::uuid, '2030-01-20') $$,
  '23514', 'a poll has more than 5 days',
  'the trigger refuses a sixth option, even from the database''s owner'
);
insert into public.events (id, group_id, creator_id, title, status, time_zone)
values ('00000000-0000-4000-8000-0000000000c1', current_setting('test.usuals')::uuid,
        '00000000-0000-4000-8000-000000000001', 'Bulk', 'polling', 'UTC');
select throws_ok(
  $$ insert into public.date_poll_options (event_id, starts_on)
     select '00000000-0000-4000-8000-0000000000c1', d::date
       from generate_series('2030-01-01'::date, '2030-01-06'::date, interval '1 day') d $$,
  '23514', 'a poll has more than 5 days',
  'and six at once in one statement'
);
update public.app_config set value = '6' where key = 'poll_max_days';
select lives_ok(
  $$ insert into public.date_poll_options (event_id, starts_on)
     values (current_setting('test.five')::uuid, '2030-01-20') $$,
  'the trigger reads poll_max_days from app_config, so raising it lets a sixth in'
);
update public.app_config set value = '5' where key = 'poll_max_days';
select throws_ok(
  $$ insert into public.date_poll_options (event_id, starts_at, starts_on)
     values (current_setting('test.game')::uuid, '2030-01-20 02:00+00', '2030-01-19') $$,
  '23514', null, 'an option can''t have both a moment and a date'
);
select throws_ok(
  $$ insert into public.date_poll_options (event_id) values (current_setting('test.game')::uuid) $$,
  '23514', null, 'nor neither'
);


-- The events constraints, relaxed only for polling ------------------------------------------

select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, status, time_zone, starts_on)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
             'Has a day', 'polling', 'UTC', '2030-01-01') $$,
  '23514', null, 'a polling event can''t have a day'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, status, time_zone, repeat_unit, repeat_every)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
             'Repeats', 'polling', 'UTC', 'week', 1) $$,
  '23514', null, 'a polling event can''t repeat'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, time_zone)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
             'No day', 'UTC') $$,
  '23514', null, 'a scheduled event still needs a time or a day'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, status, time_zone)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
             'Unknown', 'maybe', 'UTC') $$,
  '23514', null, 'a status other than polling, scheduled or cancelled is refused'
);
select is(
  (select string_agg(conname::text, ' ' order by conname::text) from pg_constraint
    where conrelid = 'public.events'::regclass
      and conname in ('events_status_known', 'events_one_start', 'events_polling_no_repeat')),
  'events_one_start events_polling_no_repeat events_status_known',
  'the constraints keep their names, so the app reads them as before'
);


-- While polling, what needs a day is refused ------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.game')::uuid, auth.uid(), 'going') $$,
  'RD018', 'event_polling', 'a member can''t RSVP to a poll'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.game')::uuid, auth.uid(), 'going') $$,
  'RD018', 'event_polling', 'nor can the host'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.game')::uuid, 'Game night',
       event_starts_at => '2030-01-15 20:00 America/Chicago') $$,
  'RD018', 'event_polling', 'update_event is refused on a poll (decision 3)'
);
select throws_ok(
  $$ update public.events set title = 'Renamed' where id = current_setting('test.game')::uuid $$,
  'RD018', 'event_polling', 'a direct edit of a poll is refused too'
);
select throws_ok(
  $$ insert into public.secret_santa (event_id) values (current_setting('test.game')::uuid) $$,
  'RD018', 'event_polling', 'Secret Santa can''t be switched on for a poll'
);
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.game')::uuid, 2500) $$,
  'RD018', 'event_polling', 'Secret Santa setup is refused on a poll'
);
select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.game')::uuid) $$,
  'RD018', 'event_polling', 'and so is the draw'
);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000003', 'rsvp') $$,
  'RD018', 'event_polling', 'an RSVP nudge is refused on a poll'
);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000003', 'santa') $$,
  'RD018', 'event_polling', 'and a Secret Santa nudge'
);
reset role;


-- Who is told -------------------------------------------------------------------------------

select results_eq(
  $$ select user_id, kind, actor_id, data from public.notifications
      where event_id = current_setting('test.game')::uuid order by user_id $$,
  $$ values
       ('00000000-0000-4000-8000-000000000002'::uuid, 'poll_new'::text,
        '00000000-0000-4000-8000-000000000001'::uuid,
        '{"title": "Game night", "time_zone": "America/Chicago", "actor_name": "Sam"}'::jsonb),
       ('00000000-0000-4000-8000-000000000003', 'poll_new', '00000000-0000-4000-8000-000000000001',
        '{"title": "Game night", "time_zone": "America/Chicago", "actor_name": "Sam"}'),
       ('00000000-0000-4000-8000-000000000004', 'poll_new', '00000000-0000-4000-8000-000000000001',
        '{"title": "Game night", "time_zone": "America/Chicago", "actor_name": "Sam"}'),
       ('00000000-0000-4000-8000-000000000005', 'poll_new', '00000000-0000-4000-8000-000000000001',
        '{"title": "Game night", "time_zone": "America/Chicago", "actor_name": "Sam"}') $$,
  'a new poll tells Jordan, Alex, Riley and Casey (poll_new, no day in it); not Sam, who sent it, nor Morgan, who left'
);
select is_empty(
  $$ select 1 from public.notifications n
       join public.events e on e.id = n.event_id
      where e.status = 'polling' and n.kind <> 'poll_new' $$,
  'no polling event also sent event_new, or anything else'
);
select is_empty(
  $$ select 1 from public.notifications
      where event_id = current_setting('test.taylors')::uuid $$,
  'Taylor''s poll, in a group of one, tells nobody'
);

select * from finish();
rollback;
