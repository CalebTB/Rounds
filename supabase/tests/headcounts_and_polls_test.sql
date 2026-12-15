-- Chat piece 2 (chat-2), Part A: the headcount and chat polls, their access
-- rules and functions, and the event chat's poll line.
--
-- The Usuals: Sam (1, owner), Jordan (2), Alex (3), Casey (5), Morgan (6).
--   Alex has blocked Jordan.
--   Casey answers a headcount, then leaves the group.
-- Riley (4) is in Book Club, not The Usuals. Signed out: person 0.
-- Friendsgiving is The Usuals' event.
-- Done when (chat-2): 4 (server: a blocked person's answers and votes are
-- never shown), 5 (a headcount or poll goes with its message; an event made
-- from a headcount stays), 7 (server: an event chat with a poll holds only
-- kinds a 1.5 phone knows), 10 (a second Make it an event makes no event and
-- says it is already one), 12 (server: only whoever asked closes, and a
-- closed card takes nothing more), 13 (access rules as each test person,
-- nothing written from the phone, answering and voting rate-limited).
begin;
create extension if not exists pgtap with schema extensions;
select plan(152);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

create function pg_temp.person(n integer)
returns uuid
language sql
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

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

-- Asks a headcount as person n in The Usuals; keeps the headcount's id as
-- test.<name> and its card's as test.<name>_card.
create function pg_temp.ask(n integer, name text, question text, asked_day date default null)
returns void
language plpgsql
as $$
declare
  card text;
begin
  card := pg_temp.run(n, format(
    'select (public.ask_headcount(%L, gen_random_uuid(), %L, %L)).id',
    pg_temp.t('usuals'), question, asked_day));
  perform set_config('test.' || name || '_card', card, true);
  perform set_config('test.' || name,
    (select h.id::text from public.headcounts h where h.message_id = card::uuid), true);
end;
$$;

-- Answers headcount test.<name> as person n.
create function pg_temp.answer(n integer, name text, answer text)
returns text
language sql
as $$
  select pg_temp.run(n, format('select (public.answer_headcount(%L, %L)).answer',
                               pg_temp.t(name), answer));
$$;

-- Starts a poll as person n, in The Usuals' crew chat or (event_name)
-- an event's chat; keeps it as test.<name>, and its choices as
-- test.<name>_1, test.<name>_2 and on.
create function pg_temp.poll(
  n integer, name text, question text, choices text[], many boolean,
  event_name text default null)
returns void
language plpgsql
as $$
declare
  choice record;
begin
  perform set_config('test.' || name, pg_temp.run(n, format(
    'select (public.start_chat_poll(gen_random_uuid(), %L, %L, %L, %L, %L)).id',
    question, choices, many,
    case when event_name is not null then pg_temp.t(event_name) end,
    case when event_name is null then pg_temp.t('usuals') end)), true);
  for choice in
    select c.id, c.position from public.chat_poll_choices c where c.poll_id = pg_temp.t(name)
  loop
    perform set_config('test.' || name || '_' || choice.position, choice.id::text, true);
  end loop;
end;
$$;

-- Votes as person n for choice test.<name>; returns whether they now pick it.
create function pg_temp.vote(n integer, name text)
returns text
language sql
as $$
  select pg_temp.run(n, format('select public.vote_in_chat_poll(%L)', pg_temp.t(name)));
$$;

do $$ begin
  perform pg_temp.become(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.party', public.create_event(
    current_setting('test.usuals')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 16:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.brunch', public.create_event(
    current_setting('test.usuals')::uuid, 'Brunch',
    event_starts_at => '2030-12-07 10:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  reset role;
end $$;
do $$
declare
  i integer;
begin
  foreach i in array array[2, 3, 5, 6] loop
    perform pg_temp.become(i);
    perform public.join_group(current_setting('test.code'));
    reset role;
  end loop;
  perform pg_temp.become(4);
  perform set_config('test.book', public.start_group('Book Club')::text, true);
  reset role;
  perform pg_temp.become(3);
  insert into public.blocks (blocker_id, blocked_id) values (auth.uid(), pg_temp.person(2));
  reset role;
end $$;


-- The tables ---------------------------------------------------------------------

select is(
  (select count(*)::int from pg_class
    where oid in ('public.headcounts'::regclass, 'public.headcount_answers'::regclass,
                  'public.chat_polls'::regclass, 'public.chat_poll_choices'::regclass,
                  'public.chat_poll_votes'::regclass)
      and relrowsecurity),
  5, 'Done when 13: the five card tables have row-level security');
select table_privs_are('public', t, 'authenticated', array['SELECT'],
         format('signed in: the phone may only read %s', t))
  from unnest(array['headcounts', 'headcount_answers', 'chat_polls', 'chat_poll_choices',
                    'chat_poll_votes']) as t;
select table_privs_are('public', t, 'anon', array[]::text[], format('signed out: nothing on %s', t))
  from unnest(array['headcounts', 'headcount_answers', 'chat_polls', 'chat_poll_choices',
                    'chat_poll_votes']) as t;
select results_eq(
  $$ select tablename::text collate "default" from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public'
        and tablename in ('headcounts', 'headcount_answers', 'chat_polls', 'chat_poll_choices',
                          'chat_poll_votes')
      order by tablename $$,
  $$ values ('chat_poll_votes'), ('chat_polls'), ('headcount_answers'), ('headcounts') $$,
  'answers, votes and closes land live; a poll''s choices come with the poll');
select results_eq(
  $$ select c.relname::text collate "default", a.attname::text collate "default"
       from pg_index i
       join pg_class c on c.oid = i.indrelid
       join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any (i.indkey)
      where i.indisprimary
        and c.oid in ('public.headcount_answers'::regclass, 'public.chat_poll_votes'::regclass)
      order by 1 $$,
  $$ values ('chat_poll_votes', 'id'), ('headcount_answers', 'id') $$,
  'an answer''s and a vote''s key is a random id, so a delete Realtime sends names nobody');


-- Ask who's free ------------------------------------------------------------------

select pg_temp.ask(1, 'lake', '  Lake day?  ', '2030-07-04');
select is(
  (select row(m.kind, m.user_id, m.body, m.data ->> 'headcount_id')::text
     from public.group_messages m where m.id = pg_temp.t('lake_card')),
  row('headcount', pg_temp.person(1), '', pg_temp.t('lake')::text)::text,
  'Done when 8 (server): Ask who''s free puts a headcount card in the crew chat, naming its headcount');
select is(
  (select row(group_id, asker_id, question, day, closed_at, event_id)::text
     from public.headcounts where id = pg_temp.t('lake')),
  row(pg_temp.t('usuals'), pg_temp.person(1), 'Lake day?', '2030-07-04'::date, null::timestamptz, null::uuid)::text,
  'the headcount keeps the question trimmed, the day and the asker, open');
select is(
  pg_temp.run(1, format($$ select (public.ask_headcount(%L, %L, 'Again?')).id $$,
    pg_temp.t('usuals'), (select client_id from public.group_messages where id = pg_temp.t('lake_card')))),
  pg_temp.t('lake_card')::text,
  'a retry with the same client_id returns the first card');
select is((select count(*)::int from public.headcounts), 1, 'and asks nothing twice');
select is(
  (select count(*)::int
     from public.notifications n, jsonb_array_elements(n.data -> 'pending') p(item)
    where n.kind = 'crew_message' and p.item ->> 'card' = 'headcount'
      and p.item ->> 'message_id' = pg_temp.t('lake_card')::text),
  4, 'asking counts as a message: each other member''s crew row has it to push, as a headcount');

select set_config('test.text_client', pg_temp.run(1, format(
  $$ select (public.send_group_message(%L, gen_random_uuid(), 'hi')).client_id $$, pg_temp.t('usuals'))), true);
select pg_temp.become(1);
select throws_ok(format($$ select public.ask_headcount(%L, %L, 'Lake?') $$, pg_temp.t('usuals'), pg_temp.t('text_client')),
  'RD030', 'client_id_taken', 'a client_id already used for a message is refused');
select throws_ok(format($$ select public.ask_headcount(%L, gen_random_uuid(), '   ') $$, pg_temp.t('usuals')),
  '23514', null, 'an empty question is refused');
select throws_ok(format($$ select public.ask_headcount(%L, gen_random_uuid(), %L) $$, pg_temp.t('usuals'), repeat('x', 61)),
  '23514', null, 'a question over event_title_max_length is refused');
select throws_ok(format($$ select public.ask_headcount(%L, gen_random_uuid(), E'Lake\nday') $$, pg_temp.t('usuals')),
  '23514', null, 'a question of two lines is refused');
reset role;
select pg_temp.become(4);
select throws_ok(format($$ select public.ask_headcount(%L, gen_random_uuid(), 'Lake?') $$, pg_temp.t('usuals')),
  'RD006', 'not_a_member', 'Riley, outside the group, can''t ask');
reset role;
select pg_temp.become(0);
select throws_ok(format($$ select public.ask_headcount(%L, gen_random_uuid(), 'Lake?') $$, pg_temp.t('usuals')),
  '42501', null, 'signed out: asking is refused');
reset role;


-- Answering -----------------------------------------------------------------------

select set_config('test.bell_rows', (select count(*)::text from public.notifications), true);
select is(pg_temp.answer(2, 'lake', 'in'), 'in', 'Jordan is in');
select is(pg_temp.answer(2, 'lake', 'maybe'), 'maybe', 'Done when 8: and changes it to maybe');
select is(pg_temp.answer(2, 'lake', 'in'), 'in', 'and back to in');
select is(pg_temp.answer(3, 'lake', 'in'), 'in', 'Alex is in');
select is(pg_temp.answer(5, 'lake', 'in'), 'in', 'Casey is in');
select is(pg_temp.answer(1, 'lake', 'out'), 'out', 'Sam is out');
select is(pg_temp.answer(6, 'lake', 'in'), 'in', 'Morgan is in');
select is(pg_temp.answer(6, 'lake', null), null, 'Done when 8: Morgan takes hers back');
select is(
  (select count(*)::int from public.headcount_answers where user_id = pg_temp.person(6)),
  0, 'it is gone');
select is(pg_temp.answer(6, 'lake', 'in'), 'in', 'and she answers in again');
select is(
  (select count(*)::int from public.headcount_answers where headcount_id = pg_temp.t('lake')),
  5, 'one answer per person per headcount');
select is((select count(*)::text from public.notifications), current_setting('test.bell_rows'),
  'answering, changing and taking back write no notification');
select pg_temp.become(1);
select throws_ok(format($$ select public.answer_headcount(%L, 'yes') $$, pg_temp.t('lake')),
  '23514', null, 'an answer that isn''t in, maybe or out is refused');
reset role;
select pg_temp.become(4);
select throws_ok(format($$ select public.answer_headcount(%L, 'in') $$, pg_temp.t('lake')),
  'RD066', 'card_not_found', 'Riley can''t answer a headcount not his group''s');
reset role;
select pg_temp.run(5, format('select public.leave_group(%L)', pg_temp.t('usuals')));
select pg_temp.become(5);
select throws_ok(format($$ select public.answer_headcount(%L, 'out') $$, pg_temp.t('lake')),
  'RD066', 'card_not_found', 'Casey, who left, can''t answer any more');
reset role;

select pg_temp.ask(2, 'jordan_hc', 'Pizza tonight?');
select pg_temp.become(3);
select throws_ok(format($$ select public.answer_headcount(%L, 'in') $$, pg_temp.t('jordan_hc')),
  'RD066', 'card_not_found', 'Alex can''t answer the headcount of Jordan, whom he blocked');
reset role;
select is(pg_temp.answer(6, 'jordan_hc', 'in'), 'in', 'Morgan answers Jordan''s');


-- Who reads headcounts and answers ---------------------------------------------------

select is(pg_temp.seen(1, 'select * from public.headcounts'), 2, 'Sam reads both headcounts');
select is(pg_temp.seen(1, format('select * from public.headcount_answers where headcount_id = %L', pg_temp.t('lake'))), 5,
  'and every answer to his, Casey''s from before she left too');
select is(pg_temp.seen(3, 'select * from public.headcounts'), 1,
  'Done when 4: Alex doesn''t read the headcount of Jordan, whom he blocked');
select is(pg_temp.seen(3, format('select * from public.headcount_answers where headcount_id = %L', pg_temp.t('lake'))), 4,
  'Done when 4: nor Jordan''s answer: it is never shown or counted for him');
select is(pg_temp.seen(3, format('select * from public.headcount_answers where headcount_id = %L', pg_temp.t('jordan_hc'))), 0,
  'nor any answer to Jordan''s headcount');
select is(pg_temp.seen(2, format('select * from public.headcount_answers where headcount_id = %L', pg_temp.t('lake'))), 5,
  'Jordan, the one blocked, reads every answer: a block is one way');
select is(pg_temp.seen(5, 'select * from public.headcounts'), 0, 'Done when 4: Casey, who left, reads no headcount');
select is(pg_temp.seen(5, 'select * from public.headcount_answers'), 0, 'nor any answer');
select is(pg_temp.seen(4, 'select * from public.headcounts'), 0, 'Done when 4: Riley, outside, reads no headcount');
select is(pg_temp.seen(4, 'select * from public.headcount_answers'), 0, 'nor any answer');
select pg_temp.become(0);
select throws_ok($$ select count(*) from public.headcounts $$, '42501', null, 'signed out: headcounts are refused');
select throws_ok($$ select count(*) from public.headcount_answers $$, '42501', null, 'signed out: answers are refused');
reset role;
select pg_temp.become(2);
select throws_ok(format($$ insert into public.headcount_answers (headcount_id, group_id, user_id, answer)
                          values (%L, %L, auth.uid(), 'out') $$, pg_temp.t('lake'), pg_temp.t('usuals')),
  '42501', null, 'Done when 13: a member can''t write an answer from the phone');
select throws_ok($$ update public.headcounts set closed_at = now() $$, '42501', null,
  'nor close a headcount directly');
reset role;


-- Closing --------------------------------------------------------------------------

select pg_temp.ask(1, 'games', 'Board games?');
select pg_temp.become(2);
select throws_ok(format($$ select public.close_headcount(%L) $$, pg_temp.t('games')),
  'RD068', 'not_asker', 'Done when 12: Jordan can''t close Sam''s headcount');
reset role;
select pg_temp.become(4);
select throws_ok(format($$ select public.close_headcount(%L) $$, pg_temp.t('games')),
  'RD066', 'card_not_found', 'nor can Riley, outside');
reset role;
select isnt(pg_temp.run(1, format('select (public.close_headcount(%L)).closed_at', pg_temp.t('games'))), null,
  'Done when 12: Sam, who asked, closes it');
select is(
  pg_temp.run(1, format('select (public.close_headcount(%L)).closed_at', pg_temp.t('games'))),
  (select closed_at::text from public.headcounts where id = pg_temp.t('games')),
  'closing it again changes nothing');
select pg_temp.become(2);
select throws_ok(format($$ select public.answer_headcount(%L, 'in') $$, pg_temp.t('games')),
  'RD067', 'card_closed', 'Done when 12: a closed headcount takes no more answers');
select throws_ok(format($$ select public.headcount_to_event(%L, 'Board games') $$, pg_temp.t('games')),
  'RD067', 'card_closed', 'and can''t be made an event');
reset role;


-- Make it an event -------------------------------------------------------------------

select pg_temp.ask(6, 'movie', 'Movie night?');
select pg_temp.become(1);
select throws_ok(format($$ select public.headcount_to_event(%L, 'Movie night') $$, pg_temp.t('movie')),
  'RD070', 'nobody_in', 'a headcount nobody is in can''t be made an event yet');
reset role;
select pg_temp.answer(1, 'movie', 'in');
select pg_temp.become(1);
select throws_ok(format($$ select public.headcount_to_event(%L, '   ', event_starts_on => '2030-08-01') $$, pg_temp.t('movie')),
  '23514', null, 'the event is checked by create_event''s rules: an empty name is refused');
select throws_ok(format($$ select public.headcount_to_event(%L, 'Movie night') $$, pg_temp.t('movie')),
  '23514', null, 'and an event with neither a time nor a day');
select throws_ok(format($$ select public.headcount_to_event(%L, 'Movie night', event_starts_on => '2030-08-01', new_event_id => %L) $$,
    pg_temp.t('movie'), pg_temp.t('brunch')),
  'RD008', 'event_id_taken', 'an event id already in use is refused, even the caller''s own');
reset role;
select is((select closed_at from public.headcounts where id = pg_temp.t('movie')), null,
  'a refused event leaves the headcount open');
select pg_temp.become(4);
select throws_ok(format($$ select public.headcount_to_event(%L, 'Lake day', event_starts_on => '2030-07-04') $$, pg_temp.t('lake')),
  'RD066', 'card_not_found', 'Riley, outside, can''t make it an event');
reset role;

delete from public.rate_counts where user_id = pg_temp.person(2) and kind = 'events';
select is(
  pg_temp.run(2, format($$ select public.headcount_to_event(%L, 'Lake day', event_starts_on => '2030-07-04',
                                                            event_place_name => 'The lake',
                                                            new_event_id => 'aaaaaaaa-0000-4000-8000-000000000001') $$,
    pg_temp.t('lake'))),
  'aaaaaaaa-0000-4000-8000-000000000001',
  'Done when 9 (server): Jordan, who didn''t ask, makes Sam''s headcount an event, with the id his phone picked');
select is(
  (select row(group_id, creator_id, title, starts_on, place_name)::text from public.events
    where id = 'aaaaaaaa-0000-4000-8000-000000000001'),
  row(pg_temp.t('usuals'), pg_temp.person(2), 'Lake day', '2030-07-04'::date, 'The lake')::text,
  'the event is in the group, hosted by whoever made it, with the form''s fields');
select results_eq(
  $$ select user_id, response from public.rsvps
      where event_id = 'aaaaaaaa-0000-4000-8000-000000000001' order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'going'::text),
            ('00000000-0000-4000-8000-000000000006'::uuid, 'going'::text) $$,
  'Done when 9: the In people are marked Going: Jordan and Morgan; not Alex, who blocked Jordan; not Casey, who left; nobody who wasn''t In');
select is(
  (select row(closed_at is not null, event_id)::text from public.headcounts where id = pg_temp.t('lake')),
  row(true, 'aaaaaaaa-0000-4000-8000-000000000001'::uuid)::text,
  'the headcount is closed, and names its event');
select results_eq(
  format($$ select kind, user_id, data ->> 'event_id', data ->> 'line', data ->> 'title' from public.group_messages
             where group_id = %L and kind in ('system', 'event') order by created_at, id $$, pg_temp.t('usuals')),
  $$ values ('system'::text, null::uuid, 'aaaaaaaa-0000-4000-8000-000000000001'::text, 'headcount_event'::text, 'Lake day'::text),
            ('event'::text, '00000000-0000-4000-8000-000000000002'::uuid, 'aaaaaaaa-0000-4000-8000-000000000001'::text, null::text, null::text) $$,
  'the grey line "Jordan made Lake day an event", then the event card, join the crew chat');
select is(
  (select count(*)::int from public.rate_counts where user_id = pg_temp.person(2) and kind = 'events'),
  1, 'making the event counts against Jordan''s events limit');
select is(
  pg_temp.run(2, format($$ select public.headcount_to_event(%L, 'Lake day', event_starts_on => '2030-07-04',
                                                            new_event_id => 'aaaaaaaa-0000-4000-8000-000000000001') $$,
    pg_temp.t('lake'))),
  'aaaaaaaa-0000-4000-8000-000000000001', 'Jordan''s retry returns the same event');
select pg_temp.become(6);
select throws_ok(format($$ select public.headcount_to_event(%L, 'Lake day', event_starts_on => '2030-07-04',
                                                            new_event_id => 'aaaaaaaa-0000-4000-8000-000000000002') $$,
    pg_temp.t('lake')),
  'RD065', 'already_an_event', 'Done when 10: Make it an event a second time, from another phone, says it''s already an event');
reset role;
select is(
  (select count(*)::int from public.events where title = 'Lake day'),
  1, 'Done when 10: and no second event is made');
select is(
  (select count(*)::int from public.headcounts where event_id is not null),
  1, 'the headcount still names the one event');


-- Polls in the crew chat ---------------------------------------------------------------

select pg_temp.poll(1, 'pie', '  Which pie?  ', array['Pumpkin', ' Apple ', 'Pecan'], false);
select is(
  (select row(p.group_id, p.event_id, p.event_message_id, p.asker_id, p.question, p.many, m.kind, m.data ->> 'poll_id')::text
     from public.chat_polls p join public.group_messages m on m.id = p.group_message_id
    where p.id = pg_temp.t('pie')),
  row(pg_temp.t('usuals'), null::uuid, null::uuid, pg_temp.person(1), 'Which pie?', false, 'poll', pg_temp.t('pie')::text)::text,
  'Done when 11 (server): a poll in the crew chat is a poll card naming its poll, asked by Sam, one pick');
select results_eq(
  format($$ select position::int, label from public.chat_poll_choices where poll_id = %L order by position $$, pg_temp.t('pie')),
  $$ values (1, 'Pumpkin'::text), (2, 'Apple'::text), (3, 'Pecan'::text) $$,
  'its choices are kept trimmed, in order');
select is(
  (select count(*)::int
     from public.notifications n, jsonb_array_elements(n.data -> 'pending') p(item)
    where n.kind = 'crew_message' and p.item ->> 'card' = 'poll'),
  3, 'starting a poll counts as a message: each other member''s crew row has it to push, as a poll');

select is(pg_temp.vote(2, 'pie_1'), 'true', 'Jordan picks Pumpkin');
select is(pg_temp.vote(2, 'pie_2'), 'true', 'Done when 11: one pick: Apple moves his vote');
select results_eq(
  format($$ select c.label from public.chat_poll_votes v join public.chat_poll_choices c on c.id = v.choice_id
             where v.poll_id = %L and v.user_id = %L $$, pg_temp.t('pie'), pg_temp.person(2)),
  $$ values ('Apple'::text) $$,
  'his vote is on Apple alone');
select is(pg_temp.vote(2, 'pie_2'), 'false', 'Done when 11: tapping it again takes it back');
select is(
  (select count(*)::int from public.chat_poll_votes where user_id = pg_temp.person(2)),
  0, 'he has no vote');
select pg_temp.vote(2, 'pie_1');
select pg_temp.vote(3, 'pie_1');
select pg_temp.vote(6, 'pie_3');

select pg_temp.poll(2, 'snacks', 'Snacks?', array['Chips', 'Dip'], true);
select is(pg_temp.vote(6, 'snacks_1'), 'true', 'Morgan picks Chips in Jordan''s pick-any poll');
select is(pg_temp.vote(6, 'snacks_2'), 'true', 'and Dip too');
select is(
  (select count(*)::int from public.chat_poll_votes where poll_id = pg_temp.t('snacks')),
  2, 'Done when 11: many picks are kept');

select pg_temp.become(1);
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Pie?', array['A', 'B']) $$),
  '23514', null, 'a poll in no chat is refused');
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Pie?', array['A', 'B'], false, %L, %L) $$,
    pg_temp.t('party'), pg_temp.t('usuals')),
  '23514', null, 'a poll in two chats is refused');
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Pie?', array['A'], false, null, %L) $$, pg_temp.t('usuals')),
  'RD069', 'bad_choices', 'one choice is refused');
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Pie?', array['A','B','C','D','E','F','G'], false, null, %L) $$, pg_temp.t('usuals')),
  'RD069', 'bad_choices', 'seven choices are refused (poll_choices_max_count is 6)');
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Pie?', array['A', '  '], false, null, %L) $$, pg_temp.t('usuals')),
  'RD069', 'bad_choices', 'an empty choice is refused');
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Pie?', array['A', null], false, null, %L) $$, pg_temp.t('usuals')),
  'RD069', 'bad_choices', 'a missing choice is refused');
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Pie?', array['A', %L], false, null, %L) $$,
    repeat('x', 41), pg_temp.t('usuals')),
  '23514', null, 'a choice over poll_choice_max_length is refused');
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), '', array['A', 'B'], false, null, %L) $$, pg_temp.t('usuals')),
  '23514', null, 'an empty question is refused');
select lives_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Six?', array['A','B','C','D','E','F'], false, null, %L) $$, pg_temp.t('usuals')),
  'six choices are fine');
reset role;
select is(
  pg_temp.run(1, format($$ select (public.start_chat_poll(%L, 'Again?', array['A', 'B'], false, null, %L)).id $$,
    (select client_id from public.group_messages where id = (select group_message_id from public.chat_polls where id = pg_temp.t('pie'))),
    pg_temp.t('usuals'))),
  pg_temp.t('pie')::text, 'a retry with the same client_id returns the first poll');
select pg_temp.become(4);
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Pie?', array['A', 'B'], false, null, %L) $$, pg_temp.t('usuals')),
  'RD006', 'not_a_member', 'Riley can''t start a poll in a crew chat not his');
select throws_ok(format($$ select public.vote_in_chat_poll(%L) $$, pg_temp.t('pie_1')),
  'RD066', 'card_not_found', 'nor vote in one');
reset role;
select pg_temp.become(3);
select throws_ok(format($$ select public.vote_in_chat_poll(%L) $$, pg_temp.t('snacks_1')),
  'RD066', 'card_not_found', 'Alex can''t vote in the poll of Jordan, whom he blocked');
reset role;
select pg_temp.become(0);
select throws_ok(format($$ select public.vote_in_chat_poll(%L) $$, pg_temp.t('pie_1')),
  '42501', null, 'signed out: voting is refused');
reset role;


-- Polls in an event chat --------------------------------------------------------------

select pg_temp.poll(1, 'side', 'Which sides?', array['Stuffing', 'Greens', 'Rolls'], true, 'party');
select is(
  (select row(m.kind, m.user_id, m.body, m.data ->> 'line', m.data ->> 'poll_id', m.data ->> 'actor_id', p.event_id, p.group_id)::text
     from public.chat_polls p join public.event_messages m on m.id = p.event_message_id
    where p.id = pg_temp.t('side')),
  row('system', null::uuid, '', 'poll', pg_temp.t('side')::text, pg_temp.person(1)::text, pg_temp.t('party'), null::uuid)::text,
  'Done when 7 (server): in an event chat a poll is a grey line {line: poll, poll_id}, which a 1.5 phone leaves out');
select is(
  (select count(*)::int from public.event_messages where kind not in ('text', 'system')),
  0, 'Done when 7: an event chat with a poll holds only the kinds a 1.5 phone knows');
select is(
  (select count(*)::int
     from public.notifications n, jsonb_array_elements(n.data -> 'pending') p(item)
    where n.kind = 'chat_message' and n.event_id = pg_temp.t('party') and p.item ->> 'card' = 'poll'),
  3, 'it counts as a message there too: each other member''s chat row has it to push, as a poll');
select is(
  pg_temp.run(1, format($$ select s.unread_count from public.chat_summary(%L) s $$, pg_temp.t('party'))),
  '0', 'Sam''s own poll line isn''t unread for him');
select is(pg_temp.vote(2, 'side_1'), 'true', 'Jordan votes in the event chat''s poll');
select pg_temp.vote(3, 'side_2');
select is(pg_temp.seen(3, format('select * from public.chat_poll_votes where poll_id = %L', pg_temp.t('side'))), 1,
  'Done when 4: Alex doesn''t read Jordan''s vote');
select is(pg_temp.seen(2, format('select * from public.chat_poll_votes where poll_id = %L', pg_temp.t('side'))), 2,
  'Jordan reads both');
select is(pg_temp.seen(1, 'select * from public.chat_polls'), 4, 'Sam reads every poll');
select is(pg_temp.seen(1, format('select * from public.chat_poll_choices where poll_id = %L', pg_temp.t('side'))), 3,
  'and their choices');
select is(pg_temp.seen(3, 'select * from public.chat_polls'), 3, 'Alex reads every poll but Jordan''s');
select is(pg_temp.seen(3, format('select * from public.chat_poll_choices where poll_id = %L', pg_temp.t('snacks'))), 0,
  'nor its choices');
select is(pg_temp.seen(3, format('select * from public.chat_poll_votes where poll_id = %L', pg_temp.t('snacks'))), 0,
  'nor its votes');
select is(pg_temp.seen(5, 'select * from public.chat_polls'), 0, 'Done when 4: Casey, who left, reads no poll');
select is(pg_temp.seen(5, 'select * from public.chat_poll_votes'), 0, 'nor any vote');
select is(pg_temp.seen(4, 'select * from public.chat_polls'), 0, 'Done when 4: Riley, outside, reads no poll');
select is(pg_temp.seen(4, 'select * from public.chat_poll_choices'), 0, 'nor any choice');
select is(pg_temp.seen(4, 'select * from public.chat_poll_votes'), 0, 'nor any vote');
select pg_temp.become(0);
select throws_ok($$ select count(*) from public.chat_polls $$, '42501', null, 'signed out: polls are refused');
select throws_ok($$ select count(*) from public.chat_poll_choices $$, '42501', null, 'signed out: choices are refused');
select throws_ok($$ select count(*) from public.chat_poll_votes $$, '42501', null, 'signed out: votes are refused');
reset role;
select pg_temp.become(2);
select throws_ok(format($$ insert into public.chat_poll_votes (choice_id, poll_id, group_id, user_id)
                          values (%L, %L, %L, auth.uid()) $$, pg_temp.t('pie_3'), pg_temp.t('pie'), pg_temp.t('usuals')),
  '42501', null, 'Done when 13: a member can''t write a vote from the phone');
select throws_ok(format($$ insert into public.chat_poll_choices (poll_id, position, label) values (%L, 9, 'Mine') $$, pg_temp.t('pie')),
  '42501', null, 'nor a choice');
select throws_ok($$ update public.chat_polls set closed_at = now() $$, '42501', null, 'nor close a poll directly');
reset role;
select pg_temp.become(4);
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Pie?', array['A', 'B'], false, %L) $$, pg_temp.t('party')),
  'RD007', 'event_not_found', 'Riley can''t start a poll in an event chat he doesn''t reach');
reset role;

-- The event chat's own functions learn the poll line.
select is(
  pg_temp.run(2, format($$ select (public.react_to_message(%L, 'love')).reaction $$,
    (select event_message_id from public.chat_polls where id = pg_temp.t('side')))),
  'love', 'a poll''s line can be reacted to, as any message');
select is(
  (select count(*)::int from public.notifications
    where kind = 'chat_reaction' and user_id = pg_temp.person(1) and actor_id = pg_temp.person(2)),
  1, 'and the reaction pushes to its asker');
select set_config('test.side_line', (select event_message_id::text from public.chat_polls where id = pg_temp.t('side')), true);
select is(
  pg_temp.run(2, format($$ select (public.send_message(%L, gen_random_uuid(), 'Greens!', %L)).reply_to_id $$,
    pg_temp.t('party'), pg_temp.t('side_line'))),
  pg_temp.t('side_line')::text, 'a reply in an event chat can answer a poll''s line');
select pg_temp.become(2);
select throws_ok(format($$ select public.delete_message(%L) $$, pg_temp.t('side_line')),
  'RD028', 'not_your_message', 'Jordan can''t delete Sam''s poll');
reset role;
select set_config('test.side_report', pg_temp.run(2, format('select public.report_message(%L)', pg_temp.t('side_line'))), true);
select is(
  (select row(reported_user_id, message_body)::text from public.reports where id = pg_temp.t('side_report')),
  row(pg_temp.person(1), 'Which sides?')::text,
  'Jordan reports Sam''s poll: the report names Sam, the asker, and keeps the question');
select pg_temp.become(1);
select throws_ok(format($$ select public.report_message(%L) $$, pg_temp.t('side_line')),
  'RD029', 'not_reportable', 'Sam can''t report his own poll');
reset role;


-- Closing a poll --------------------------------------------------------------------

select pg_temp.become(2);
select throws_ok(format($$ select public.close_chat_poll(%L) $$, pg_temp.t('pie')),
  'RD068', 'not_asker', 'Done when 12: Jordan can''t close Sam''s poll');
reset role;
select pg_temp.become(4);
select throws_ok(format($$ select public.close_chat_poll(%L) $$, pg_temp.t('pie')),
  'RD066', 'card_not_found', 'nor can Riley, outside');
reset role;
select isnt(pg_temp.run(1, format('select (public.close_chat_poll(%L)).closed_at', pg_temp.t('pie'))), null,
  'Done when 12: Sam, who asked, closes it');
select pg_temp.become(6);
select throws_ok(format($$ select public.vote_in_chat_poll(%L) $$, pg_temp.t('pie_1')),
  'RD067', 'card_closed', 'Done when 12: a closed poll takes no more votes');
reset role;
select results_eq(
  format($$ select c.label, count(v.id)::int from public.chat_poll_choices c
             left join public.chat_poll_votes v on v.choice_id = c.id
            where c.poll_id = %L group by c.label, c.position order by c.position $$, pg_temp.t('pie')),
  $$ values ('Pumpkin'::text, 2), ('Apple'::text, 0), ('Pecan'::text, 1) $$,
  'its votes stand as they were: Pumpkin won');


-- Rate limits -----------------------------------------------------------------------

delete from public.rate_counts where user_id = pg_temp.person(6);
update public.app_config set value = '1' where key = 'rate_answers_max_count';
update public.app_config set value = '1' where key = 'rate_messages_max_count';
select pg_temp.become(6);
select lives_ok(format($$ select public.answer_headcount(%L, 'maybe') $$, pg_temp.t('jordan_hc')),
  'Morgan answers within the answers limit');
select throws_ok(format($$ select public.vote_in_chat_poll(%L) $$, pg_temp.t('snacks_1')),
  'RD047', 'too_many_writes', 'Done when 13: answering and voting share one limit (answers)');
select lives_ok(format($$ select public.ask_headcount(%L, gen_random_uuid(), 'Bowling?') $$, pg_temp.t('usuals')),
  'Morgan asks within the messages limit');
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Pie?', array['A', 'B'], false, null, %L) $$, pg_temp.t('usuals')),
  'RD047', 'too_many_writes', 'asking a headcount or a poll counts as a message (messages)');
reset role;
update public.app_config set value = '300' where key = 'rate_answers_max_count';
update public.app_config set value = '300' where key = 'rate_messages_max_count';
select is(
  (select (value #>> '{}')::int from public.app_config where key = 'poll_choices_max_count')
  + (select (value #>> '{}')::int from public.app_config where key = 'poll_choice_max_length'),
  46, 'poll_choices_max_count (6) and poll_choice_max_length (40) are in app_config');


-- A card goes with its message; the event it became stays --------------------------------

select pg_temp.run(1, format('select public.delete_message(%L)', pg_temp.t('side_line')));
select is(
  (select count(*)::int from public.chat_polls where id = pg_temp.t('side'))
  + (select count(*)::int from public.chat_poll_choices where poll_id = pg_temp.t('side'))
  + (select count(*)::int from public.chat_poll_votes where poll_id = pg_temp.t('side')),
  0, 'Sam deletes his poll''s line: the poll, its choices and votes go with it');
select is(
  (select count(*)::int from public.reports where message_body = 'Which sides?' and message_id is null),
  1, 'a report of it keeps its question');

select pg_temp.run(2, format('select public.delete_group_message(%L)', pg_temp.t('jordan_hc_card')));
select is(
  (select count(*)::int from public.headcounts where id = pg_temp.t('jordan_hc'))
  + (select count(*)::int from public.headcount_answers where headcount_id = pg_temp.t('jordan_hc')),
  0, 'Jordan deletes his headcount''s card: the headcount and its answers go with it');

update public.group_messages set created_at = now() - interval '400 days'
 where id in (pg_temp.t('lake_card'), (select group_message_id from public.chat_polls where id = pg_temp.t('snacks')));
select is(public.clear_old_group_chats(), 2, 'the nightly clear takes the year-old headcount and poll cards');
select is(
  (select count(*)::int from public.headcounts where id = pg_temp.t('lake'))
  + (select count(*)::int from public.headcount_answers where headcount_id = pg_temp.t('lake'))
  + (select count(*)::int from public.chat_polls where id = pg_temp.t('snacks'))
  + (select count(*)::int from public.chat_poll_votes where poll_id = pg_temp.t('snacks')),
  0, 'Done when 5: the headcount, the poll, their answers and votes go with them');
select is(
  (select count(*)::int from public.events where id = 'aaaaaaaa-0000-4000-8000-000000000001'),
  1, 'Done when 5: the event made from the headcount stays');
select is(
  (select count(*)::int from public.rsvps where event_id = 'aaaaaaaa-0000-4000-8000-000000000001'),
  2, 'with its Going marks');

-- A poll goes when its event is cancelled, as the chat does.
select pg_temp.poll(1, 'brunch_poll', 'Mimosas?', array['Yes', 'No'], false, 'brunch');
select pg_temp.run(1, format('select public.cancel_event(%L)', pg_temp.t('brunch')));
select is((select count(*)::int from public.chat_polls where event_id = pg_temp.t('brunch')), 0,
  'cancelling an event takes its chat''s polls');
select pg_temp.become(1);
select throws_ok(format($$ select public.start_chat_poll(gen_random_uuid(), 'Pie?', array['A', 'B'], false, %L) $$, pg_temp.t('brunch')),
  'RD015', 'event_cancelled', 'and a cancelled event takes no new poll');
reset role;

-- Deleting the group takes every card table's rows.
select pg_temp.ask(1, 'last', 'One more?');
select pg_temp.answer(2, 'last', 'in');
select pg_temp.poll(1, 'last_poll', 'Last?', array['Yes', 'No'], false);
select pg_temp.vote(2, 'last_poll_1');
select pg_temp.poll(1, 'party_poll', 'Dessert?', array['Pie', 'Cake'], false, 'party');
select pg_temp.vote(2, 'party_poll_1');
select pg_temp.run(1, format('select public.delete_group(%L)', pg_temp.t('usuals')));
select is(
  (select count(*)::int from public.headcounts) + (select count(*)::int from public.headcount_answers)
  + (select count(*)::int from public.chat_polls) + (select count(*)::int from public.chat_poll_choices)
  + (select count(*)::int from public.chat_poll_votes)
  + (select count(*)::int from public.group_messages where group_id = pg_temp.t('usuals')),
  0, 'deleting The Usuals takes its headcounts, answers, polls (crew and event chat), choices, votes and crew chat');

select * from finish();
rollback;
