-- Chat piece 4 (chat-4), Part A: making a plan from a message
-- (migration 20261215051500_chat_made_from_message).
--
-- The Usuals: Sam (1, owner), Jordan (2), Alex (3), Morgan (6).
--   Jordan and Alex are a circle, "Planners".
--   Alex blocks Morgan.
-- Book Club:  Riley (4, owner); Sam joins it too.
-- Casey (5):  in no group.
-- Taylor (7): hosts a one-off, "Taylor's birthday".
-- Signed out: person 0.
--
--   1. bring_from_message: an item from your own message, claimed, swapping
--      your claim; an open item from a friend's; the line, ids only
--   2. bring_from_message refusals
--   3. mark_made_from_message: an event from the crew chat, a date poll and
--      a cost from an event chat, an event from a one-off's chat
--   4. mark_made_from_message refusals
--   5. Who reads the lines: a circle's event leaves only ids in the crew
--      chat; a blocked maker's line is hidden; signed out reads nothing;
--      nobody writes a line or calls the helpers from the phone
--   6. The line follows its chat, and the calls of 1.5 phones write none
begin;
create extension if not exists pgtap with schema extensions;
select plan(84);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 5, 5),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 8, 8);

-- Test person n's id.
create function pg_temp.person(n integer)
returns uuid
language sql
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

-- The id kept as test.<name>.
create function pg_temp.t(name text)
returns uuid
language sql
as $$ select current_setting('test.' || name)::uuid $$;

-- Signs in as test person n for what follows; 0 is signed out.
create function pg_temp.become(n integer)
returns void
language plpgsql
as $$
begin
  if n = 0 then
    perform set_config('request.jwt.claims', '{"role": "anon"}', true);
    set local role anon;
  else
    perform set_config('request.jwt.claims', format(
      '{"sub": "%s", "role": "authenticated"}', pg_temp.person(n)), true);
    set local role authenticated;
  end if;
end;
$$;

-- How many rows query returns, read as test person n.
create function pg_temp.seen(n integer, query text)
returns integer
language plpgsql
as $$
declare
  rows_seen integer;
begin
  perform pg_temp.become(n);
  execute format('select count(*)::int from (%s) q', query) into rows_seen;
  reset role;
  return rows_seen;
end;
$$;

-- Runs query as test person n and returns its first value as text.
create function pg_temp.run(n integer, query text)
returns text
language plpgsql
as $$
declare
  answer text;
begin
  perform pg_temp.become(n);
  execute query into answer;
  reset role;
  return answer;
end;
$$;

-- Runs query as test person n and keeps its first value as test.<name>.
create function pg_temp.keep(n integer, name text, query text)
returns void
language plpgsql
as $$
begin
  perform set_config('test.' || name, pg_temp.run(n, query), true);
end;
$$;

-- The SQLSTATE query raises when test person n runs it, or 'none'.
create function pg_temp.fails(n integer, query text)
returns text
language plpgsql
as $$
declare
  state text := 'none';
begin
  perform pg_temp.become(n);
  begin
    execute query;
  exception when others then
    get stacked diagnostics state = returned_sqlstate;
  end;
  reset role;
  return state;
end;
$$;

-- A text message by test person n in an event chat, kept as test.<name>.
create function pg_temp.say(n integer, name text, chat text, words text)
returns void
language plpgsql
as $$
begin
  perform pg_temp.keep(n, name, format(
    $q$ select (public.send_message(%L, gen_random_uuid(), %L)).id $q$, pg_temp.t(chat), words));
end;
$$;

-- A text message by test person n in a crew chat, kept as test.<name>.
create function pg_temp.say_crew(n integer, name text, crew text, words text)
returns void
language plpgsql
as $$
begin
  perform pg_temp.keep(n, name, format(
    $q$ select (public.send_group_message(%L, gen_random_uuid(), %L)).id $q$, pg_temp.t(crew), words));
end;
$$;

do $$ begin
  perform pg_temp.become(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.party', public.create_event(
    current_setting('test.usuals')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 16:00 America/Chicago',
    event_time_zone => 'America/Chicago', bring_list_on => true)::text, true);
  perform set_config('test.movie', public.create_event(
    current_setting('test.usuals')::uuid, 'Movie night',
    event_starts_on => '2030-12-01', event_time_zone => 'America/Chicago')::text, true);
  reset role;
end $$;
do $$
declare
  i integer;
begin
  foreach i in array array[2, 3, 6] loop
    perform pg_temp.become(i);
    perform public.join_group(current_setting('test.code'));
    reset role;
  end loop;
  perform pg_temp.become(4);
  perform set_config('test.book', public.start_group('Book Club')::text, true);
  perform set_config('test.book_code',
    (select i.code from public.group_invite(current_setting('test.book')::uuid) i), true);
  reset role;
  perform pg_temp.become(1);
  perform public.join_group(current_setting('test.book_code'));
  reset role;
  perform pg_temp.become(2);
  perform set_config('test.planners', public.create_circle(
    current_setting('test.usuals')::uuid, 'Planners', array[pg_temp.person(3)])::text, true);
  perform set_config('test.secret', public.create_event(
    current_setting('test.usuals')::uuid, 'Surprise party for Sam',
    event_starts_on => '2030-08-01', event_time_zone => 'America/Chicago',
    bring_list_on => true, event_circle_id => current_setting('test.planners')::uuid)::text, true);
  reset role;
  perform pg_temp.become(3);
  insert into public.blocks (blocker_id, blocked_id) values (auth.uid(), pg_temp.person(6));
  reset role;
  perform pg_temp.become(7);
  perform set_config('test.birthday', public.create_event(
    null, 'Taylor''s birthday',
    event_starts_on => '2030-08-08', event_time_zone => 'America/Chicago')::text, true);
  reset role;
end $$;

-- Sam was bringing rolls.
select pg_temp.keep(1, 'rolls', format(
  $$ select (public.add_slot(%L, 'Rolls')).id $$, pg_temp.t('party')));
select pg_temp.run(1, format($$ select (public.claim_slot(%L)).id $$, pg_temp.t('rolls')));

select pg_temp.say(1, 'chips_msg', 'party', 'I''ll bring chips');
select pg_temp.say(2, 'ice_msg', 'party', 'Can someone grab ice?');
select pg_temp.say(1, 'paid_msg', 'party', 'I paid $40 for ice and drinks');
select pg_temp.say(3, 'alex_msg', 'party', 'Bringing a pie');
select pg_temp.say(6, 'morgan_msg', 'party', 'I can bring cups');
select pg_temp.say(1, 'movie_msg', 'movie', 'Popcorn?');
select pg_temp.say(2, 'secret_msg', 'secret', 'I''ll bring the cake');
select pg_temp.say(7, 'birthday_msg', 'birthday', 'Brunch after, Sunday at 11?');
select pg_temp.say_crew(1, 'lunch_msg', 'usuals', 'Leftovers lunch Sunday at 1?');
select pg_temp.say_crew(2, 'game_msg', 'usuals', 'Game night, Fri or Sat?');


-- 1. bring_from_message ---------------------------------------------------------------------

select pg_temp.keep(1, 'chips', format(
  $$ select public.bring_from_message(%L, '  Chips ', true) $$, pg_temp.t('chips_msg')));

select is(
  (select concat_ws('|', s.label, s.event_id = pg_temp.t('party'), s.added_by = pg_temp.person(1),
                    s.claimed_by = pg_temp.person(1))
     from public.slots s where s.id = pg_temp.t('chips')),
  'Chips|t|t|t',
  'Add to bring list from "I''ll bring chips": Chips, trimmed, on the event''s list, added and claimed by Sam');
select is(
  (select s.claimed_by from public.slots s where s.id = pg_temp.t('rolls')),
  null::uuid,
  'Sam''s rolls go back to open: one each still holds');
select is(
  (select count(*)::int from public.slots s
    where s.event_id = pg_temp.t('party') and s.claimed_by = pg_temp.person(1)),
  1, 'Sam brings exactly one thing');
select is(
  (select m.data from public.event_messages m
    where m.event_id = pg_temp.t('party') and m.data ->> 'made_id' = pg_temp.t('chips')::text),
  jsonb_build_object('line', 'bring_added', 'actor_id', pg_temp.person(1)::text, 'actor_name', 'Sam',
                     'source_id', pg_temp.t('chips_msg')::text, 'made_id', pg_temp.t('chips')::text),
  'the grey line: bring_added, Sam, the source message and the item, ids only');
select is(
  (select concat_ws('|', m.kind, m.user_id is null, m.body = '')
     from public.event_messages m where m.data ->> 'made_id' = pg_temp.t('chips')::text),
  'system|t|t', 'the line is a system row with no user and no words');

select pg_temp.keep(1, 'ice', format(
  $$ select public.bring_from_message(%L, 'Ice') $$, pg_temp.t('ice_msg')));
select is(
  (select concat_ws('|', s.label, s.claimed_by is null, s.added_by = pg_temp.person(1))
     from public.slots s where s.id = pg_temp.t('ice')),
  'Ice|t|t', 'from Jordan''s "Can someone grab ice?", the item goes on open, added by Sam');
select is(
  (select s.claimed_by from public.slots s where s.id = pg_temp.t('chips')),
  pg_temp.person(1), 'without bring_it, Sam keeps bringing chips');
select is(
  (select m.data ->> 'source_id' from public.event_messages m
    where m.data ->> 'made_id' = pg_temp.t('ice')::text),
  pg_temp.t('ice_msg')::text, 'its line names Jordan''s message as its source');

select pg_temp.keep(2, 'cake', format(
  $$ select public.bring_from_message(%L, 'Cake', true) $$, pg_temp.t('secret_msg')));
select is(
  (select s.claimed_by from public.slots s where s.id = pg_temp.t('cake')),
  pg_temp.person(2), 'Jordan adds Cake from the circle event''s chat, and brings it');
select is(
  (select count(*)::int from public.notifications n
    where n.data::text like '%' || pg_temp.t('chips') || '%'
       or n.data::text like '%' || pg_temp.t('cake') || '%'),
  0, 'adding to the bring list from a message sends no push');


-- 2. bring_from_message refusals ------------------------------------------------------------

select is(pg_temp.fails(0, format($$ select public.bring_from_message(%L, 'Chips') $$, pg_temp.t('chips_msg'))),
  '42501', 'signed out: refused');
select is(pg_temp.fails(4, format($$ select public.bring_from_message(%L, 'Chips') $$, pg_temp.t('chips_msg'))),
  'RD072', 'Riley, outside the group, can''t use a message of its chat (RD072)');
select is(pg_temp.fails(5, format($$ select public.bring_from_message(%L, 'Chips') $$, pg_temp.t('chips_msg'))),
  'RD072', 'Casey, in no group, can''t either (RD072)');
select is(pg_temp.fails(1, format($$ select public.bring_from_message(%L, 'Cake') $$, pg_temp.t('secret_msg'))),
  'RD072', 'Sam, outside the circle, can''t use a message of the circle event''s chat (RD072)');
select is(pg_temp.fails(3, format($$ select public.bring_from_message(%L, 'Cups') $$, pg_temp.t('morgan_msg'))),
  'RD072', 'Alex can''t use a message by Morgan, whom Alex blocked (RD072)');
select is(pg_temp.fails(6, format($$ select public.bring_from_message(%L, 'Pie') $$, pg_temp.t('alex_msg'))),
  'RD072', 'Morgan can''t use a message by Alex, who blocked Morgan (RD072)');
select is(pg_temp.fails(1, format($$ select public.bring_from_message(%L, 'Chips') $$, gen_random_uuid())),
  'RD072', 'no such message (RD072)');
select is(pg_temp.fails(1, format(
  $$ select public.bring_from_message(m.id, 'Chips') from public.event_messages m where m.data ->> 'made_id' = %L $$,
  pg_temp.t('chips'))),
  'RD073', 'a grey line is not a message to make from (RD073)');
select is(pg_temp.fails(1, format($$ select public.bring_from_message(%L, 'Chips') $$, pg_temp.t('lunch_msg'))),
  'RD074', 'a crew chat message has no bring list (RD074)');
select is(pg_temp.fails(1, format($$ select public.bring_from_message(%L, 'Popcorn') $$, pg_temp.t('movie_msg'))),
  'RD039', 'an event whose bring list is off (RD039)');
select is(pg_temp.fails(1, format($$ select public.bring_from_message(%L, '   ') $$, pg_temp.t('chips_msg'))),
  '23514', 'an empty label (23514)');
select is(pg_temp.fails(1, format($$ select public.bring_from_message(%L, repeat('x', 41)) $$, pg_temp.t('chips_msg'))),
  '23514', 'a label over slot_label_max_length (23514)');

-- A deleted message.
select pg_temp.say(3, 'gone_msg', 'party', 'I''ll bring napkins');
select pg_temp.run(3, format($$ select public.delete_message(%L)::text $$, pg_temp.t('gone_msg')));
select is(pg_temp.fails(3, format($$ select public.bring_from_message(%L, 'Napkins') $$, pg_temp.t('gone_msg'))),
  'RD072', 'a deleted message (RD072)');

-- A full list.
do $$
declare
  i integer;
begin
  perform pg_temp.become(1);
  for i in 1..((select (c.value #>> '{}')::int from public.app_config c where c.key = 'slots_max_per_event')
               - (select count(*)::int from public.slots s where s.event_id = current_setting('test.party')::uuid)) loop
    perform public.add_slot(current_setting('test.party')::uuid, 'Thing ' || i);
  end loop;
  reset role;
end $$;
select is(pg_temp.fails(1, format($$ select public.bring_from_message(%L, 'One more') $$, pg_temp.t('chips_msg'))),
  'RD044', 'a full bring list (RD044)');
select is(
  (select count(*)::int from public.event_messages m
    where m.event_id = pg_temp.t('party') and m.data ->> 'line' = 'bring_added'),
  2, 'no refused call wrote a line');


-- 3. mark_made_from_message --------------------------------------------------------------

-- An event from the crew chat.
select pg_temp.keep(1, 'lunch', format(
  $$ select public.create_event(%L, 'Leftovers lunch', event_starts_at => '2030-12-01 13:00 America/Chicago',
       event_time_zone => 'America/Chicago') $$, pg_temp.t('usuals')));
select pg_temp.keep(1, 'lunch_line', format(
  $$ select public.mark_made_from_message(%L, 'event', %L) $$, pg_temp.t('lunch_msg'), pg_temp.t('lunch')));
select is(
  (select concat_ws('|', m.group_id = pg_temp.t('usuals'), m.kind, m.user_id is null, m.body = '')
     from public.group_messages m where m.id = pg_temp.t('lunch_line')),
  't|system|t|t', 'Make an event from the crew chat: the line is a system row in that crew chat');
select is(
  (select m.data from public.group_messages m where m.id = pg_temp.t('lunch_line')),
  jsonb_build_object('line', 'event_made', 'actor_id', pg_temp.person(1)::text, 'actor_name', 'Sam',
                     'source_id', pg_temp.t('lunch_msg')::text, 'made_id', pg_temp.t('lunch')::text),
  'its data: event_made, Sam, the source and the event, ids only');

-- A date poll from the crew chat, by Jordan, from Jordan's message.
select pg_temp.keep(2, 'games', format(
  $$ select public.create_poll(%L, gen_random_uuid(), 'Game night', array['2030-12-06', '2030-12-07']::date[],
       null, 'America/Chicago', null, null, null) $$, pg_temp.t('usuals')));
select pg_temp.keep(2, 'games_line', format(
  $$ select public.mark_made_from_message(%L, 'poll', %L) $$, pg_temp.t('game_msg'), pg_temp.t('games')));
select is(
  (select m.data ->> 'line' from public.group_messages m where m.id = pg_temp.t('games_line')),
  'poll_started', 'Start a date poll from the crew chat: poll_started');

-- A date poll from an event chat, by Sam from Jordan's message.
select pg_temp.keep(1, 'rematch', format(
  $$ select public.create_poll(%L, gen_random_uuid(), 'Rematch', array['2030-12-13', '2030-12-14']::date[],
       null, 'America/Chicago', null, null, null) $$, pg_temp.t('usuals')));
select pg_temp.keep(1, 'rematch_line', format(
  $$ select public.mark_made_from_message(%L, 'poll', %L) $$, pg_temp.t('ice_msg'), pg_temp.t('rematch')));
select is(
  (select concat_ws('|', m.event_id = pg_temp.t('party'), m.data ->> 'line', m.data ->> 'source_id' = pg_temp.t('ice_msg')::text)
     from public.event_messages m where m.id = pg_temp.t('rematch_line')),
  't|poll_started|t', 'a date poll from an event chat: its line is in that event''s chat');

-- A cost from Sam's own message.
select pg_temp.keep(1, 'drinks', format(
  $$ select (public.add_expense(gen_random_uuid(), %L, 4000, 'Ice and drinks',
       array[%L, %L, %L]::uuid[])).id $$,
  pg_temp.t('party'), pg_temp.person(1), pg_temp.person(2), pg_temp.person(3)));
select pg_temp.keep(1, 'drinks_line', format(
  $$ select public.mark_made_from_message(%L, 'cost', %L) $$, pg_temp.t('paid_msg'), pg_temp.t('drinks')));
select is(
  (select m.data from public.event_messages m where m.id = pg_temp.t('drinks_line')),
  jsonb_build_object('line', 'cost_split', 'actor_id', pg_temp.person(1)::text, 'actor_name', 'Sam',
                     'source_id', pg_temp.t('paid_msg')::text, 'made_id', pg_temp.t('drinks')::text),
  'Split it: cost_split, ids only, no amount or note');
select is(
  (select count(*)::int from public.notifications n
    where n.kind = 'expense_new' and n.event_id = pg_temp.t('party')),
  2, 'the cost''s own expense_new push still goes out, to Jordan and Alex');

-- An event from a one-off's chat is a one-off.
select pg_temp.keep(7, 'brunch', $$ select public.create_event(null, 'Brunch',
  event_starts_on => '2030-08-11', event_time_zone => 'America/Chicago') $$);
select pg_temp.keep(7, 'brunch_line', format(
  $$ select public.mark_made_from_message(%L, 'event', %L) $$, pg_temp.t('birthday_msg'), pg_temp.t('brunch')));
select is(
  (select m.event_id from public.event_messages m where m.id = pg_temp.t('brunch_line')),
  pg_temp.t('birthday'), 'Taylor makes a one-off from the one-off''s chat; the line is in that chat');

select is(
  (select count(*)::int from public.notifications n
    where n.data::text like '%' || pg_temp.t('lunch_line') || '%'
       or n.data::text like '%' || pg_temp.t('rematch_line') || '%'
       or n.data::text like '%' || pg_temp.t('drinks_line') || '%'),
  0, 'no line sends a push of its own');


-- 4. mark_made_from_message refusals -----------------------------------------------------

select pg_temp.keep(1, 'dinner', format(
  $$ select public.create_event(%L, 'Dinner', event_starts_on => '2030-12-20',
       event_time_zone => 'America/Chicago') $$, pg_temp.t('usuals')));

select is(pg_temp.fails(0, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('dinner'))),
  '42501', 'signed out: refused');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'slot', %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('dinner'))),
  '22023', 'a made_kind that isn''t event, poll or cost (22023)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, null, %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('dinner'))),
  '22023', 'no made_kind (22023)');
select is(pg_temp.fails(4, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('dinner'))),
  'RD072', 'Riley can''t use a message of a chat Riley can''t read (RD072)');
select is(pg_temp.fails(6, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('alex_msg'), pg_temp.t('dinner'))),
  'RD072', 'Morgan can''t use a message by Alex, who blocked Morgan (RD072)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('lunch_line'), pg_temp.t('dinner'))),
  'RD073', 'a grey line is not a message to make from (RD073)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('gone_msg'), pg_temp.t('dinner'))),
  'RD072', 'a deleted message (RD072)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'cost', %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('drinks'))),
  'RD074', 'a cost from a crew chat message (RD074)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'cost', %L) $$,
  pg_temp.t('ice_msg'), pg_temp.t('drinks'))),
  'RD075', 'Split it on someone else''s message (RD075)');
select is(pg_temp.fails(2, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('game_msg'), pg_temp.t('dinner'))),
  'RD076', 'a line for an event the caller didn''t make (RD076)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'poll', %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('dinner'))),
  'RD076', 'an event is not a date poll (RD076)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('rematch'))),
  'RD076', 'a date poll is not an event (RD076)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('lunch_msg'), gen_random_uuid())),
  'RD076', 'nothing with that id (RD076)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', null) $$,
  pg_temp.t('lunch_msg'))),
  'RD076', 'no made_id (RD076)');

update public.events set created_at = now() - interval '11 minutes' where id = pg_temp.t('dinner');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('dinner'))),
  'RD076', 'an event made more than made_line_window_minutes ago (RD076)');
update public.events set created_at = now() - interval '9 minutes' where id = pg_temp.t('dinner');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('dinner'))),
  'none', 'one made 9 minutes ago still gets its line');

select pg_temp.keep(1, 'old_cost', format(
  $$ select (public.add_expense(gen_random_uuid(), %L, 1200, 'Plates', array[%L, %L]::uuid[])).id $$,
  pg_temp.t('party'), pg_temp.person(1), pg_temp.person(2)));
update public.expenses set created_at = now() - interval '11 minutes' where id = pg_temp.t('old_cost');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'cost', %L) $$,
  pg_temp.t('paid_msg'), pg_temp.t('old_cost'))),
  'RD076', 'a cost added more than made_line_window_minutes ago (RD076)');

select pg_temp.say(1, 'popcorn_paid_msg', 'movie', 'I paid $12 for popcorn');
select pg_temp.keep(1, 'popcorn', format(
  $$ select (public.add_expense(gen_random_uuid(), %L, 1200, 'Popcorn', array[%L, %L]::uuid[])).id $$,
  pg_temp.t('movie'), pg_temp.person(1), pg_temp.person(2)));
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'cost', %L) $$,
  pg_temp.t('paid_msg'), pg_temp.t('popcorn'))),
  'RD076', 'a cost on another event than the chat''s (RD076)');
select pg_temp.keep(2, 'jordan_cost', format(
  $$ select (public.add_expense(gen_random_uuid(), %L, 900, 'Napkins', array[%L, %L]::uuid[])).id $$,
  pg_temp.t('party'), pg_temp.person(1), pg_temp.person(2)));
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'cost', %L) $$,
  pg_temp.t('paid_msg'), pg_temp.t('jordan_cost'))),
  'RD076', 'a cost the caller didn''t pay (RD076)');

select pg_temp.keep(1, 'book_night', format(
  $$ select public.create_event(%L, 'Book night', event_starts_on => '2030-12-05',
       event_time_zone => 'America/Chicago') $$, pg_temp.t('book')));
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('book_night'))),
  'RD074', 'an event in another group than the crew chat''s (RD074)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('chips_msg'), pg_temp.t('book_night'))),
  'RD074', 'an event in another group than the event chat''s (RD074)');
select pg_temp.keep(1, 'solo', $$ select public.create_event(null, 'Solo trip',
  event_starts_on => '2030-09-01', event_time_zone => 'America/Chicago') $$);
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('solo'))),
  'RD074', 'a one-off from a crew chat message (RD074)');

select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('lunch_msg'), pg_temp.t('lunch'))),
  'RD077', 'a second line for the same event (RD077)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('chips_msg'), pg_temp.t('lunch'))),
  'RD077', 'nor from another message, in another chat (RD077)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'cost', %L) $$,
  pg_temp.t('paid_msg'), pg_temp.t('drinks'))),
  'RD077', 'a second line for the same cost (RD077)');
select is(
  (select count(*)::int from public.group_messages m where m.data ->> 'made_id' = pg_temp.t('lunch')::text)
  + (select count(*)::int from public.event_messages m where m.data ->> 'made_id' = pg_temp.t('lunch')::text),
  1, 'the event still has one line');


-- 5. Who reads the lines ------------------------------------------------------------------

-- Jordan makes a circle event from the crew chat.
select pg_temp.say_crew(2, 'plan_msg', 'usuals', 'Picnic Saturday?');
select pg_temp.keep(2, 'picnic', format(
  $$ select public.create_event(%L, 'Picnic for the planners', event_starts_on => '2030-07-06',
       event_time_zone => 'America/Chicago', event_circle_id => %L) $$,
  pg_temp.t('usuals'), pg_temp.t('planners')));
select pg_temp.keep(2, 'picnic_line', format(
  $$ select public.mark_made_from_message(%L, 'event', %L) $$, pg_temp.t('plan_msg'), pg_temp.t('picnic')));
select is(pg_temp.seen(1, format('select 1 from public.group_messages m where m.id = %L', pg_temp.t('picnic_line'))), 1,
  'Sam, outside the circle, reads the line in the crew chat');
select is(pg_temp.seen(1, format('select 1 from public.events e where e.id = %L', pg_temp.t('picnic'))), 0,
  'but can''t read the event it names, so sees "Jordan made an event" with no name and no link');
select is(
  (select count(*)::int from public.group_messages m where m.data::text like '%Picnic%'),
  0, 'the crew chat holds the circle event''s title nowhere');
select is(pg_temp.seen(3, format('select 1 from public.events e where e.id = %L', pg_temp.t('picnic'))), 1,
  'Alex, in the circle, reads the event the line names');
select is(pg_temp.seen(4, format('select 1 from public.group_messages m where m.id = %L', pg_temp.t('picnic_line'))), 0,
  'Riley, outside the group, doesn''t read the line');

-- Morgan's line in the party chat, with room made on the full list.
delete from public.slots s where s.event_id = pg_temp.t('party') and s.label = 'Thing 1';
select pg_temp.keep(6, 'cups', format(
  $$ select public.bring_from_message(%L, 'Cups', true) $$, pg_temp.t('chips_msg')));
select is(pg_temp.seen(1, format(
  $$ select 1 from public.event_messages m where m.data ->> 'made_id' = %L $$, pg_temp.t('cups'))), 1,
  'Sam reads Morgan''s line');
select is(pg_temp.seen(3, format(
  $$ select 1 from public.event_messages m where m.data ->> 'made_id' = %L $$, pg_temp.t('cups'))), 0,
  'Alex, who blocked Morgan, doesn''t read Morgan''s line');
select is(pg_temp.seen(3, format(
  $$ select 1 from public.event_messages m where m.data ->> 'made_id' = %L $$, pg_temp.t('chips'))), 1,
  'Alex still reads Sam''s line');
select is(pg_temp.seen(6, format(
  $$ select 1 from public.event_messages m where m.data ->> 'made_id' = %L $$, pg_temp.t('chips'))), 1,
  'Morgan reads Sam''s line');
select is(pg_temp.run(3, format(
  $$ select coalesce(s.last_message_data ->> 'made_id', '') = %L from public.chat_summary(%L) s $$,
  pg_temp.t('cups'), pg_temp.t('party'))), 'false',
  'Alex''s chat summary doesn''t show Morgan''s hidden line');
select is(pg_temp.seen(1, format(
  $$ select 1 from public.event_messages m where m.data ->> 'made_id' = %L $$, pg_temp.t('cake'))), 0,
  'Sam, outside the circle, doesn''t read the circle event''s chat line');
select is(pg_temp.seen(5, $$ select 1 from public.event_messages m where m.data ? 'made_id' $$), 0,
  'Casey reads no line');

select pg_temp.become(0);
select throws_ok($$ select count(*) from public.event_messages $$, '42501', null,
  'signed out: reading an event chat is refused');
reset role;

select is(pg_temp.fails(1, format(
  $$ insert into public.event_messages (event_id, kind, data) values (%L, 'system',
       jsonb_build_object('line', 'event_made', 'actor_id', %L, 'actor_name', 'Sam', 'source_id', %L, 'made_id', %L)) $$,
  pg_temp.t('party'), pg_temp.person(1), pg_temp.t('chips_msg'), gen_random_uuid())),
  '42501', 'nobody writes a line into an event chat from the phone');
select is(pg_temp.fails(1, format(
  $$ insert into public.group_messages (group_id, kind, data) values (%L, 'system',
       jsonb_build_object('line', 'event_made', 'actor_id', %L, 'actor_name', 'Sam', 'source_id', %L, 'made_id', %L)) $$,
  pg_temp.t('usuals'), pg_temp.person(1), pg_temp.t('lunch_msg'), gen_random_uuid())),
  '42501', 'nor into a crew chat');
select is(pg_temp.fails(1, format($$ select public.chat_made_source(%L) $$, pg_temp.t('chips_msg'))),
  '42501', 'the phone can''t call chat_made_source');
select is(pg_temp.fails(1, format($$ select public.chat_made_line_data('event_made', %L, %L) $$,
  pg_temp.t('chips_msg'), gen_random_uuid())),
  '42501', 'nor chat_made_line_data');

select is(pg_temp.fails(1, format(
  $$ update public.event_messages set data = data || '{"title": "x"}' where id = %L $$, pg_temp.t('drinks_line'))),
  '42501', 'nobody changes a line from the phone');
select throws_ok(format(
  $$ insert into public.event_messages (event_id, kind, data) values (%L, 'system',
       jsonb_build_object('line', 'cost_split', 'actor_id', 'a', 'source_id', 'b', 'made_id', 'c', 'amount', 4000)) $$,
  pg_temp.t('party')),
  '23514', null, 'a made line can''t carry anything but its ids and the actor''s name');
select throws_ok(format(
  $$ insert into public.group_messages (group_id, kind, data) values (%L, 'system',
       jsonb_build_object('line', 'event_made', 'actor_id', 'a', 'source_id', 'b', 'made_id', 'c', 'title', 'Picnic')) $$,
  pg_temp.t('usuals')),
  '23514', null, 'nor in a crew chat');


-- 6. The line follows its chat; the calls of 1.5 phones write none -------------------------

select pg_temp.keep(2, 'napkins_slot', format(
  $$ select (public.add_slot(%L, 'Napkins')).id $$, pg_temp.t('secret')));
select is(pg_temp.fails(3, format($$ select (public.add_slot(%L, 'Forks')).id $$, pg_temp.t('secret'))),
  'none', 'add_slot works as before');
select is(
  (select count(*)::int from public.event_messages m where m.event_id = pg_temp.t('secret') and m.kind = 'system'),
  1, 'add_slot, create_event, create_poll and add_expense write no line of their own (only bring_from_message''s)');

select pg_temp.run(1, format($$ select public.cancel_event(%L)::text $$, pg_temp.t('party')));
select is(
  (select count(*)::int from public.event_messages m
    where m.event_id = pg_temp.t('party') and m.data ? 'made_id'),
  0, 'cancelling the event clears its chat, the lines with it');
select is(
  (select count(*)::int from public.events e where e.id = pg_temp.t('rematch')),
  1, 'what was made stays');
select is(pg_temp.fails(2, format($$ select public.bring_from_message(%L, 'Cups') $$, pg_temp.t('chips_msg'))),
  'RD072', 'a message of a cancelled event''s chat is gone (RD072)');

select * from finish();
rollback;
