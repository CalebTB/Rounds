-- Event chat (Sprint 9): the grey system lines for plan changes, and the
-- clear 7 days after the event (clear_old_chats, on pg_cron).
--
-- The Usuals: Sam (owner, host of every event here), Jordan and Alex.
-- Book Club:  Riley (owner).
-- The events, all Sam's:
--   Friendsgiving  Nov 28, 2030, 4 PM Chicago, at Sam's
--   Brunch         Dec 10, 2030, a day with no time
--   Game night     a date poll: Jan 15 or 16, 2030, at 8 PM Chicago. Picked
--   Movie night    a date poll. Cancelled
--   Trivia         a date poll, still picking its day
-- Every line holds exact moments and the zone, never a written-out time.
-- Done when: "Seven days after the event ends the messages are gone from the
-- server. Cancelling removes them at once."
begin;
create extension if not exists pgtap with schema extensions;
select plan(31);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.party', public.create_event(
    current_setting('test.usuals')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 16:00 America/Chicago', event_place_name => 'Sam''s',
    event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.brunch', public.create_event(
    current_setting('test.usuals')::uuid, 'Brunch',
    event_starts_on => '2030-12-10', event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.game', public.create_poll(null, 'Game night',
    array['2030-01-15', '2030-01-16']::date[], '20:00', 'America/Chicago')::text, true);
  perform set_config('test.movie', public.create_poll(null, 'Movie night',
    array['2030-02-08', '2030-02-09']::date[], '19:00', 'America/Chicago')::text, true);
  perform set_config('test.trivia', public.create_poll(null, 'Trivia',
    array['2030-03-01', '2030-03-02']::date[], null, 'America/Chicago')::text, true);
end $$;
do $$
declare
  i integer;
begin
  foreach i in array array[2, 3] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;

-- Jordan says something in every chat.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$
declare
  chat text;
begin
  foreach chat in array array['party', 'brunch', 'game', 'movie', 'trivia'] loop
    perform public.send_message(current_setting('test.' || chat)::uuid, gen_random_uuid(), 'Hi from ' || chat);
  end loop;
end $$;

-- Alex reports Jordan's Friendsgiving message.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin
  perform set_config('test.report', public.report_message(
    (select m.id from public.event_messages m
      where m.event_id = current_setting('test.party')::uuid))::text, true);
end $$;
reset role;

-- The grey lines. Each edit below first deletes the lines before it, so it
-- reads only the line it wrote.
create temp view chat_lines as
  select m.event_id, m.user_id, m.body, m.data
    from public.event_messages m
   where m.kind = 'system';
grant select on chat_lines to authenticated;


-- Edits ---------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

do $$ begin
  perform public.update_event(current_setting('test.party')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 17:00 America/Chicago', event_place_name => 'Sam''s',
    event_time_zone => 'America/Chicago');
end $$;
select results_eq(
  $$ select user_id, body, data from chat_lines where event_id = current_setting('test.party')::uuid $$,
  $$ values (null::uuid, ''::text, '{"change": "edited", "changed": ["time"],
       "starts_at": "2030-11-28T23:00:00Z", "time_zone": "America/Chicago",
       "place_name": "Sam''s", "address": null,
       "actor_id": "00000000-0000-4000-8000-000000000001", "actor_name": "Sam"}'::jsonb) $$,
  'Sam moves the time to 5 PM: one line with the new moment in UTC, the zone and Sam; no user, no body');

reset role;
delete from public.event_messages where kind = 'system';
set local role authenticated;
do $$ begin
  perform public.update_event(current_setting('test.party')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 17:00 America/Chicago', event_place_name => 'Jordan''s',
    event_address => '12 Elm St', event_time_zone => 'America/Chicago');
end $$;
select results_eq(
  $$ select data ->> 'change', data -> 'changed', data ->> 'place_name', data ->> 'address',
            data ->> 'starts_at'
       from chat_lines where event_id = current_setting('test.party')::uuid $$,
  $$ values ('edited'::text, '["place"]'::jsonb, 'Jordan''s'::text, '12 Elm St'::text,
             '2030-11-28T23:00:00Z'::text) $$,
  'Sam changes the place: one line, changed place, with the new place and address');

reset role;
delete from public.event_messages where kind = 'system';
set local role authenticated;
do $$ begin
  perform public.update_event(current_setting('test.party')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 18:00 America/Chicago',
    event_time_zone => 'America/Chicago');
end $$;
select results_eq(
  $$ select data -> 'changed', data -> 'place_name', data -> 'address', data ->> 'starts_at'
       from chat_lines where event_id = current_setting('test.party')::uuid $$,
  $$ values ('["time", "place"]'::jsonb, 'null'::jsonb, 'null'::jsonb, '2030-11-29T00:00:00Z'::text) $$,
  'time and place in one edit: one line naming both; a cleared place reads as null');

reset role;
delete from public.event_messages where kind = 'system';
set local role authenticated;
do $$ begin
  perform public.update_event(current_setting('test.party')::uuid, 'Friendsgiving 2030',
    event_starts_at => '2030-11-28 18:00 America/Chicago', event_note => 'Bring a dish',
    event_time_zone => 'America/Chicago');
  perform public.update_event(current_setting('test.party')::uuid, 'Friendsgiving 2030',
    event_starts_at => '2030-11-28 18:00 America/Chicago', event_note => 'Bring a dish',
    event_time_zone => 'America/New_York');
end $$;
select is((select count(*)::int from chat_lines), 0,
  'a title, a note or a time zone alone writes no line');

do $$ begin
  perform public.update_event(current_setting('test.brunch')::uuid, 'Brunch',
    event_starts_on => '2030-12-11', event_time_zone => 'America/Chicago');
end $$;
select results_eq(
  $$ select data from chat_lines where event_id = current_setting('test.brunch')::uuid $$,
  $$ values ('{"change": "edited", "changed": ["time"], "starts_on": "2030-12-11",
       "time_zone": "America/Chicago", "place_name": null, "address": null,
       "actor_id": "00000000-0000-4000-8000-000000000001", "actor_name": "Sam"}'::jsonb) $$,
  'a day with no time moves: its line has the day, and no moment');

reset role;
delete from public.event_messages where kind = 'system';
set local role authenticated;
do $$ begin
  update public.events set place_name = 'The park' where id = current_setting('test.brunch')::uuid;
end $$;
select results_eq(
  $$ select data -> 'changed', data ->> 'place_name', data ->> 'actor_name'
       from chat_lines where event_id = current_setting('test.brunch')::uuid $$,
  $$ values ('["place"]'::jsonb, 'The park'::text, 'Sam'::text) $$,
  'Sam''s direct write of the place writes the line too');
reset role;

-- No signed-in caller (the database's owner): the actor is the host.
delete from public.event_messages where kind = 'system';
do $$ begin
  perform set_config('request.jwt.claims', '', true);
  update public.events set address = '1 Park Rd' where id = current_setting('test.brunch')::uuid;
end $$;
select results_eq(
  $$ select data ->> 'actor_id', data ->> 'actor_name' from chat_lines $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::text, 'Sam'::text) $$,
  'with no signed-in caller, the line names the host');


-- A poll's day picked -------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
reset role;
delete from public.event_messages where kind = 'system';
set local role authenticated;
do $$ begin
  perform public.pick_poll_day(current_setting('test.game')::uuid,
    (select o.id from public.date_poll_options o
      where o.event_id = current_setting('test.game')::uuid order by o.starts_at limit 1));
end $$;
select results_eq(
  $$ select data from chat_lines where event_id = current_setting('test.game')::uuid $$,
  $$ values ('{"change": "picked", "starts_at": "2030-01-16T02:00:00Z", "time_zone": "America/Chicago",
       "actor_id": "00000000-0000-4000-8000-000000000001", "actor_name": "Sam"}'::jsonb) $$,
  'Sam picks Jan 15 at 8 PM Chicago: one picked line with the moment in UTC, and no edited line');
select is(
  (select count(*)::int from public.event_messages
    where event_id = current_setting('test.game')::uuid and kind = 'text'),
  1, 'the poll''s chat carries on after the pick');


-- A poll cancelled ----------------------------------------------------------------------

do $$ begin perform public.cancel_event(current_setting('test.movie')::uuid); end $$;
select results_eq(
  $$ select kind, data ->> 'change' from public.event_messages
      where event_id = current_setting('test.movie')::uuid $$,
  $$ values ('system'::text, 'cancelled'::text) $$,
  'cancelling a poll deletes its chat and leaves one cancelled line');


-- Who reads the lines -------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is((select count(*)::int from public.event_messages where kind = 'system'), 2,
  'Jordan reads the picked and the cancelled lines');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is((select count(*)::int from public.event_messages), 0,
  'Riley, in Book Club, reads none of them');
reset role;


-- The clear, 7 days after ---------------------------------------------------------------

select is(
  (select ends_at from public.events where id = current_setting('test.party')::uuid),
  '2030-11-29 00:00 America/New_York'::timestamptz,
  'Friendsgiving, moved to New York''s zone, ends at midnight there');

-- The cancelled poll has no day, so it clears 7 days after it was cancelled.
select is(public.clear_old_chats(now() + interval '7 days' - interval '1 second'), 0,
  'a second before the cancelled poll''s 7 days: nothing is cleared');
select is(public.clear_old_chats(now() + interval '7 days'), 1,
  'at 7 days the cancelled poll''s line is cleared');
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.movie')::uuid),
  0, 'and its chat is empty');

-- Game night was picked for Jan 15, 2030, so it ends at midnight in Chicago:
-- 06:00 UTC on Jan 16.
select is(public.clear_old_chats('2030-01-23 05:59:59 UTC'), 0,
  'a second before 7 days after Game night ends, nothing is cleared');
select is(public.clear_old_chats('2030-01-23 06:00 UTC'), 2,
  'at 7 days, Game night''s message and its picked line go');

select is(public.clear_old_chats('2030-12-06 04:59:59 UTC'), 0,
  'a second before 7 days after Friendsgiving ends, nothing is cleared');
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.party')::uuid),
  1, 'Friendsgiving''s chat is still there, 6 days 23:59:59 after');
select is(public.clear_old_chats('2030-12-06 05:00 UTC'), 1,
  'Done when: at 7 days after the end, Friendsgiving''s message is cleared');
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.party')::uuid),
  0, 'Friendsgiving''s chat is empty');
select results_eq(
  $$ select message_id, message_body from public.reports where id = current_setting('test.report')::uuid $$,
  $$ values (null::uuid, 'Hi from party'::text) $$,
  'the report of it keeps its copy');
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.brunch')::uuid),
  1, 'Brunch, a younger event, keeps its message');

-- Brunch moved to Dec 11: it ends at 06:00 UTC on Dec 12.
select is(public.clear_old_chats('2030-12-19 05:59:59 UTC'), 0,
  'a second before 7 days after Brunch ends, nothing');
select is(public.clear_old_chats('2030-12-19 06:00 UTC'), 1,
  'at 7 days, Brunch''s message goes');
select is(public.clear_old_chats('2099-01-01 00:00 UTC'), 0,
  'decades on, nothing more is cleared');
select results_eq(
  $$ select body from public.event_messages where event_id = current_setting('test.trivia')::uuid $$,
  $$ values ('Hi from trivia'::text) $$,
  'a poll still picking its day keeps its chat: it has no end to count from');


-- Who runs it, and when ------------------------------------------------------------------

select results_eq(
  $$ select schedule, command from cron.job where jobname = 'clear_old_chats' $$,
  $$ values ('*/15 * * * *'::text, 'select public.clear_old_chats()'::text) $$,
  'pg_cron clears old chats every 15 minutes');
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok($$ select public.clear_old_chats() $$, '42501', null,
  'Sam, the owner of the group, can''t run the clear');
set local role service_role;
select throws_ok($$ select public.clear_old_chats() $$, '42501', null,
  'nor can the service role');
reset role;

select * from finish();
rollback;
