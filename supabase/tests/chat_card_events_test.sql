-- Chat piece 5 (chat-5), Part A: chat_card_events and date_poll_votes in
-- Realtime (migration 20261215053000_chat_card_events).
--
-- The Usuals: Sam (1, owner), Jordan (2), Alex (3), Morgan (6). Casey (5)
--   joins, answers Friendsgiving, then leaves.
--   Jordan and Alex are a circle, "Planners".
--   Jordan blocks Morgan.
-- Book Club: Riley (4, owner), Casey (5), and six extra people (11 to 16).
-- Taylor (7) is signed in with no profile and no group. Signed out: 0.
--
-- Events:
--   Friendsgiving  Sam's, The Usuals. Sam going, Jordan going, Alex maybe,
--                  Morgan can't go, Casey going before she left
--   Planning       Jordan's, the Planners circle. Jordan (its host) and Alex
--                  going
--   Game night     Sam's date poll, The Usuals, three days at 7 PM Chicago.
--                  Sam, its host, can make every day (create_poll); Jordan
--                  and Alex can make the first; Jordan can't make the
--                  second; Morgan can
--   Picnic         Sam's, cancelled
--   Movie night    Sam's date poll, its day picked
--   Book swap      Riley's, Book Club. Seven going
--   Brunch         Alex's one-off, Riley a guest who claimed her row
-- Each host is Going on the event they made, as create_event leaves it.
--
-- Done when 7: "Someone outside an event's circle, reading the same chat,
-- sees only the grey line with no name, and chat_card_events returns nothing
-- for that event to them. A blocked person's answers are not counted or
-- shown. These are proved in the access tests as the seven test people."
-- The counts the cards show (Done when 1 to 6) are checked here too.
begin;
create extension if not exists pgtap with schema extensions;
select plan(43);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000011', 'Ari', 1, 1),
  ('00000000-0000-4000-8000-000000000012', 'Bo', 1, 2),
  ('00000000-0000-4000-8000-000000000013', 'Cy', 1, 3),
  ('00000000-0000-4000-8000-000000000014', 'Di', 1, 4),
  ('00000000-0000-4000-8000-000000000015', 'Ed', 1, 5),
  ('00000000-0000-4000-8000-000000000016', 'Flo', 1, 6);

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

-- chat_card_events for the kept ids, read as test person n, as JSON rows
-- (all columns but the poll days), in the order returned.
create function pg_temp.cards(n integer, names text[])
returns jsonb
language plpgsql
as $$
declare
  answer jsonb;
begin
  perform pg_temp.become(n);
  select coalesce(jsonb_agg(to_jsonb(c) - 'days'), '[]'::jsonb)
    into answer
    from public.chat_card_events(
           (select array_agg(pg_temp.t(x) order by i)
              from unnest(names) with ordinality as u(x, i))) as c;
  reset role;
  return answer;
end;
$$;

-- The days of one kept poll, read as test person n.
create function pg_temp.days(n integer, name text)
returns jsonb
language plpgsql
as $$
declare
  answer jsonb;
begin
  perform pg_temp.become(n);
  select c.days into answer from public.chat_card_events(array[pg_temp.t(name)]) c;
  reset role;
  return answer;
end;
$$;

-- How many rows chat_card_events returns for ids, read as test person n.
create function pg_temp.how_many(n integer, ids uuid[])
returns integer
language plpgsql
as $$
declare
  answer integer;
begin
  perform pg_temp.become(n);
  select count(*)::int into answer from public.chat_card_events(ids);
  reset role;
  return answer;
end;
$$;

do $$
declare
  i integer;
begin
  perform pg_temp.become(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select g.code from public.group_invite(pg_temp.t('usuals')) g), true);
  reset role;
  foreach i in array array[2, 3, 6, 5] loop
    perform pg_temp.become(i);
    perform public.join_group(current_setting('test.code'));
    reset role;
  end loop;

  perform pg_temp.become(4);
  perform set_config('test.book', public.start_group('Book Club')::text, true);
  perform set_config('test.book_code',
    (select g.code from public.group_invite(pg_temp.t('book')) g), true);
  reset role;
  foreach i in array array[5, 11, 12, 13, 14, 15, 16] loop
    perform pg_temp.become(i);
    perform public.join_group(current_setting('test.book_code'));
    reset role;
  end loop;

  perform pg_temp.become(2);
  perform set_config('test.planners', public.create_circle(
    pg_temp.t('usuals'), 'Planners', array[pg_temp.person(3)])::text, true);
  perform set_config('test.planning', public.create_event(
    pg_temp.t('usuals'), 'Planning', event_starts_on => '2030-11-01',
    event_circle_id => pg_temp.t('planners'))::text, true);
  reset role;

  perform pg_temp.become(1);
  perform set_config('test.party', public.create_event(
    pg_temp.t('usuals'), 'Friendsgiving',
    event_starts_at => '2030-11-28 16:00 America/Chicago',
    event_place_name => 'Sam''s', event_address => '12 Elm St',
    event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.game', public.create_poll(
    pg_temp.t('usuals'), gen_random_uuid(), 'Game night',
    array['2030-12-12', '2030-12-05', '2030-12-19']::date[], '19:00',
    'America/Chicago', null, null, null)::text, true);
  perform set_config('test.movie', public.create_poll(
    pg_temp.t('usuals'), gen_random_uuid(), 'Movie night',
    array['2030-10-03', '2030-10-10']::date[], '20:00',
    'America/Chicago', null, null, null)::text, true);
  perform set_config('test.picnic', public.create_event(
    pg_temp.t('usuals'), 'Picnic', event_starts_on => '2030-06-01')::text, true);
  reset role;

  perform pg_temp.become(4);
  perform set_config('test.swap', public.create_event(
    pg_temp.t('book'), 'Book swap', event_starts_on => '2030-09-09')::text, true);
  reset role;

  perform pg_temp.become(3);
  perform set_config('test.brunch', public.create_event(
    null, 'Brunch', event_starts_on => '2030-08-08', event_guests_on => true)::text, true);
  reset role;
end $$;

-- Each day of Game night, earliest first, kept as test.game1 to test.game3.
select set_config('test.game' || n, o.id::text, true)
  from (select o.id, row_number() over (order by o.starts_at) as n
          from public.date_poll_options o
         where o.event_id = pg_temp.t('game')) o;
select set_config('test.movie1', (select o.id::text from public.date_poll_options o
                                   where o.event_id = pg_temp.t('movie')
                                   order by o.starts_at limit 1), true);

-- Answers, each a minute apart so the faces have an order: the newest first.
-- They are given in 2020, so an answer changed now is newer than all of them.
-- Each host is Going from the moment they make the event; Sam's Going on
-- Friendsgiving and Riley's on Book swap are given again here, with a time.
delete from public.rsvps
 where (event_id, user_id) in ((pg_temp.t('party'), pg_temp.person(1)),
                               (pg_temp.t('swap'), pg_temp.person(4)));
insert into public.rsvps (event_id, user_id, response, updated_at) values
  (pg_temp.t('party'), pg_temp.person(1), 'going', '2020-01-01 10:01Z'),
  (pg_temp.t('party'), pg_temp.person(5), 'going', '2020-01-01 10:02Z'),
  (pg_temp.t('party'), pg_temp.person(2), 'going', '2020-01-01 10:03Z'),
  (pg_temp.t('party'), pg_temp.person(3), 'maybe', '2020-01-01 10:04Z'),
  (pg_temp.t('party'), pg_temp.person(6), 'no',    '2020-01-01 10:05Z'),
  (pg_temp.t('planning'), pg_temp.person(3), 'going', '2020-01-01 10:06Z');
insert into public.rsvps (event_id, user_id, response, updated_at)
select pg_temp.t('swap'), pg_temp.person(n), 'going', '2020-01-01 11:00Z'::timestamptz + n * interval '1 minute'
  from unnest(array[4, 5, 11, 12, 13, 14, 15]) as n;

-- Alex's Brunch: Riley is a guest who claimed her row.
insert into public.event_guests (event_id, name, user_id)
values (pg_temp.t('brunch'), 'Riley', pg_temp.person(4));

do $$ begin
  perform pg_temp.become(2);
  perform public.vote_on_poll(pg_temp.t('game1'), true);
  perform public.vote_on_poll(pg_temp.t('game2'), false);
  perform pg_temp.become(3);
  perform public.vote_on_poll(pg_temp.t('game1'), true);
  perform pg_temp.become(6);
  perform public.vote_on_poll(pg_temp.t('game2'), true);
  perform pg_temp.become(1);
  perform public.cancel_event(pg_temp.t('picnic'));
  perform public.pick_poll_day(pg_temp.t('movie'), pg_temp.t('movie1'));
  perform pg_temp.become(5);
  perform public.leave_group(pg_temp.t('usuals'));
  reset role;
end $$;

insert into public.blocks (blocker_id, blocked_id)
values (pg_temp.person(2), pg_temp.person(6));


-- Who may call it ---------------------------------------------------------------

select function_privs_are('public', 'chat_card_events', array['uuid[]'], 'anon', array[]::text[],
  'signed out: cannot run chat_card_events');
select function_privs_are('public', 'chat_card_events', array['uuid[]'], 'authenticated', array['EXECUTE'],
  'signed in: can run chat_card_events');
select is(
  (select prosecdef and proconfig = array['search_path=pg_catalog, pg_temp']
     from pg_proc where oid = 'public.chat_card_events(uuid[])'::regprocedure),
  true, 'it runs as its owner, with search_path pinned');
select is(
  (select provolatile::text from pg_proc where oid = 'public.chat_card_events(uuid[])'::regprocedure),
  's', 'it is stable: it only reads');

set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  format($$ select * from public.chat_card_events(array[%L]::uuid[]) $$, pg_temp.t('party')),
  'RD001', 'not_signed_in', 'no signed-in caller: RD001 not_signed_in');
reset role;

do $$ begin
  perform set_config('test.fifty_one',
    (select array_agg(gen_random_uuid())::text from generate_series(1, 51)), true);
end $$;
select pg_temp.become(1);
select throws_ok(
  format($$ select * from public.chat_card_events(%L::uuid[]) $$, current_setting('test.fifty_one')),
  'RD080', 'too_many_ids', 'more than 50 ids: RD080 too_many_ids');
select lives_ok(
  format($$ select * from public.chat_card_events(%L::uuid[]) $$,
         (select array_agg(gen_random_uuid())::text from generate_series(1, 50))),
  'fifty ids are fine');
reset role;


-- The event card ----------------------------------------------------------------

select is(
  pg_temp.cards(1, array['party']),
  jsonb_build_array(jsonb_build_object(
    'event_id', pg_temp.t('party'), 'title', 'Friendsgiving', 'state', 'open',
    'starts_at', '2030-11-28T22:00:00+00:00', 'starts_on', null,
    'place_name', 'Sam''s', 'address', '12 Elm St',
    'going', 2, 'maybe', 1, 'no', 1,
    'going_faces', jsonb_build_array(pg_temp.person(2), pg_temp.person(1)),
    'maybe_faces', jsonb_build_array(pg_temp.person(3)),
    'no_faces', jsonb_build_array(pg_temp.person(6)),
    'my_answer', 'going', 'answered', 4, 'asked', 4, 'host_id', pg_temp.person(1))),
  'Sam reads Friendsgiving''s card: its name, day, place, counts, faces newest first, his answer, 4 of 4 answered');
select is(
  pg_temp.cards(1, array['party']) -> 0 -> 'going_faces',
  jsonb_build_array(pg_temp.person(2), pg_temp.person(1)),
  'Casey, who left the group, isn''t counted or shown');
select is(
  (pg_temp.cards(3, array['party']) -> 0) ->> 'my_answer', 'maybe',
  'Alex reads his own answer, maybe');

-- Done when 7: a blocked person's answers are not counted or shown.
select is(
  (select jsonb_build_object('going', c -> 'going', 'maybe', c -> 'maybe', 'no', c -> 'no',
                             'no_faces', c -> 'no_faces', 'answered', c -> 'answered',
                             'asked', c -> 'asked')
     from jsonb_array_elements(pg_temp.cards(2, array['party'])) c),
  jsonb_build_object('going', 2, 'maybe', 1, 'no', 0, 'no_faces', '[]'::jsonb,
                     'answered', 3, 'asked', 3),
  'Jordan, who blocked Morgan: Morgan''s answer isn''t counted or shown, and he isn''t among those asked');
select is(
  (pg_temp.cards(6, array['party']) -> 0) -> 'no', '1'::jsonb,
  'a block is one way: Morgan still reads his own answer counted');

-- An answer changes the card at once.
select pg_temp.become(3);
update public.rsvps set response = 'going'
 where event_id = pg_temp.t('party') and user_id = pg_temp.person(3);
reset role;
select is(
  (select jsonb_build_object('going', c -> 'going', 'maybe', c -> 'maybe', 'first', c -> 'going_faces' -> 0)
     from jsonb_array_elements(pg_temp.cards(1, array['party'])) c),
  jsonb_build_object('going', 3, 'maybe', 0, 'first', pg_temp.person(3)),
  'Alex changes to Going: the counts move, and his face is the newest');

select is(
  (select jsonb_build_object('going', c -> 'going', 'going_faces', jsonb_array_length(c -> 'going_faces'))
     from jsonb_array_elements(pg_temp.cards(4, array['swap'])) c),
  jsonb_build_object('going', 7, 'going_faces', 5),
  'Book swap: seven going, five faces at most');
select is(
  (pg_temp.cards(4, array['swap']) -> 0 -> 'going_faces') -> 0, to_jsonb(pg_temp.person(15)),
  'the newest answer''s face comes first');
select is(
  (select jsonb_build_object('my_answer', c -> 'my_answer', 'answered', c -> 'answered',
                             'asked', c -> 'asked', 'maybe_faces', c -> 'maybe_faces')
     from jsonb_array_elements(pg_temp.cards(16, array['swap'])) c),
  jsonb_build_object('my_answer', null, 'answered', 7, 'asked', 8, 'maybe_faces', '[]'::jsonb),
  'Flo, who hasn''t answered: no answer of hers, 7 of 8 answered, and empty faces are empty lists');


-- Done when 7: who sees which cards --------------------------------------------

select is(pg_temp.how_many(1, array[pg_temp.t('planning')]), 0,
  'Sam, outside the Planners circle, gets nothing for its event');
select is(
  (select jsonb_build_object('title', c -> 'title', 'going', c -> 'going', 'asked', c -> 'asked',
                             'host_id', c -> 'host_id')
     from jsonb_array_elements(pg_temp.cards(3, array['planning'])) c),
  jsonb_build_object('title', 'Planning', 'going', 2, 'asked', 2, 'host_id', pg_temp.person(2)),
  'Alex, in the circle, reads its card: only the circle is asked, Jordan Going as its host and Alex');
select is(pg_temp.how_many(4, array[pg_temp.t('party')]), 0,
  'Riley, in another group, gets nothing for Friendsgiving');
select is(pg_temp.how_many(5, array[pg_temp.t('party')]), 0,
  'Casey, who left The Usuals, gets nothing for Friendsgiving');
select is(pg_temp.how_many(7, array[pg_temp.t('party'), pg_temp.t('swap'), pg_temp.t('brunch')]), 0,
  'Taylor, with no profile or group, gets nothing');
select is(pg_temp.how_many(6, array[pg_temp.t('swap'), pg_temp.t('brunch'), pg_temp.t('planning')]), 0,
  'Morgan gets nothing for another group''s event, a one-off he isn''t on, or a circle he isn''t in');
select is(
  (select jsonb_agg(c -> 'title') from jsonb_array_elements(
     pg_temp.cards(4, array['party', 'swap', 'planning', 'brunch'])) c),
  '["Book swap", "Brunch"]'::jsonb,
  'Riley, asking for four, gets only the two she reaches: her group''s, and the one-off she is a guest on');
select is(
  (select jsonb_build_object('asked', c -> 'asked', 'host_id', c -> 'host_id')
     from jsonb_array_elements(pg_temp.cards(4, array['brunch'])) c),
  jsonb_build_object('asked', 2, 'host_id', pg_temp.person(3)),
  'a one-off asks its host and its claimed guests');


-- The order of the rows ---------------------------------------------------------

select is(
  (select jsonb_agg(c -> 'title') from jsonb_array_elements(
     pg_temp.cards(1, array['picnic', 'party', 'game', 'party'])) c),
  '["Picnic", "Friendsgiving", "Game night"]'::jsonb,
  'rows come in the order asked, and an id asked twice comes once');
select is(pg_temp.how_many(1, array[]::uuid[]), 0, 'no ids: no rows');
select is(pg_temp.how_many(1, null), 0, 'null: no rows');
select is(pg_temp.how_many(1, array[gen_random_uuid()]), 0, 'an id that is no event: no row');


-- The date poll card ------------------------------------------------------------

select is(
  (select jsonb_build_object('state', c -> 'state', 'starts_at', c -> 'starts_at',
                             'starts_on', c -> 'starts_on', 'answered', c -> 'answered',
                             'asked', c -> 'asked', 'going', c -> 'going')
     from jsonb_array_elements(pg_temp.cards(1, array['game'])) c),
  jsonb_build_object('state', 'polling', 'starts_at', null, 'starts_on', null,
                     'answered', 4, 'asked', 4, 'going', 0),
  'Sam reads Game night as polling, with no day yet, and 4 of 4 answered');
select is(
  pg_temp.days(1, 'game'),
  jsonb_build_array(
    jsonb_build_object('option_id', pg_temp.t('game1'), 'starts_at', '2030-12-06T01:00:00+00:00',
                       'starts_on', null, 'can', 3, 'mine', true),
    jsonb_build_object('option_id', pg_temp.t('game2'), 'starts_at', '2030-12-13T01:00:00+00:00',
                       'starts_on', null, 'can', 2, 'mine', true),
    jsonb_build_object('option_id', pg_temp.t('game3'), 'starts_at', '2030-12-20T01:00:00+00:00',
                       'starts_on', null, 'can', 1, 'mine', true)),
  'its days, earliest first, with how many can and Sam''s own votes');
select is(
  pg_temp.days(2, 'game'),
  jsonb_build_array(
    jsonb_build_object('option_id', pg_temp.t('game1'), 'starts_at', '2030-12-06T01:00:00+00:00',
                       'starts_on', null, 'can', 3, 'mine', true),
    jsonb_build_object('option_id', pg_temp.t('game2'), 'starts_at', '2030-12-13T01:00:00+00:00',
                       'starts_on', null, 'can', 1, 'mine', false),
    jsonb_build_object('option_id', pg_temp.t('game3'), 'starts_at', '2030-12-20T01:00:00+00:00',
                       'starts_on', null, 'can', 1, 'mine', null)),
  'Jordan reads his own votes, and Morgan''s Can, whom he blocked, isn''t counted');
select is(
  (select jsonb_build_object('answered', c -> 'answered', 'asked', c -> 'asked')
     from jsonb_array_elements(pg_temp.cards(2, array['game'])) c),
  jsonb_build_object('answered', 3, 'asked', 3),
  'and Jordan reads 3 of 3 answered: Morgan is left out of both');

-- A vote changes the card at once.
select pg_temp.become(1);
select public.vote_on_poll(pg_temp.t('game3'), false);
reset role;
select is(
  (select jsonb_build_object('can', d -> 'can', 'mine', d -> 'mine')
     from jsonb_array_elements(pg_temp.days(1, 'game')) d
    where d ->> 'option_id' = pg_temp.t('game3')::text),
  jsonb_build_object('can', 0, 'mine', false),
  'Sam turns the last day to Can''t: its count and his vote change');
select is(
  (select d -> 'can'
     from jsonb_array_elements(pg_temp.days(3, 'game')) d
    where d ->> 'option_id' = pg_temp.t('game3')::text),
  '0'::jsonb,
  'and Alex reads the same count');

-- Done when 4: a picked poll reads as its event.
select is(
  (select jsonb_build_object('state', c -> 'state', 'starts_at', c -> 'starts_at', 'title', c -> 'title')
     from jsonb_array_elements(pg_temp.cards(2, array['movie'])) c),
  jsonb_build_object('state', 'open', 'starts_at', '2030-10-04T01:00:00+00:00', 'title', 'Movie night'),
  'Movie night, its day picked, reads as an open event on that day');
select is(pg_temp.days(2, 'movie'), null, 'and has no days any more');

-- Done when 6: a cancelled event keeps its row, so its card dims.
select is(
  (select jsonb_build_object('state', c -> 'state', 'title', c -> 'title')
     from jsonb_array_elements(pg_temp.cards(3, array['picnic'])) c),
  jsonb_build_object('state', 'cancelled', 'title', 'Picnic'),
  'Picnic, cancelled, still has its row, as cancelled');
select is(pg_temp.days(3, 'picnic'), null, 'an event that isn''t polling has no days');


-- Realtime ----------------------------------------------------------------------

select is(
  (select count(*)::int from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'date_poll_votes'),
  1, 'date_poll_votes is in Realtime');
select is(
  (select relreplident::text from pg_class where oid = 'public.date_poll_votes'::regclass),
  'd', 'it keeps the default replica identity: a delete sends its key alone');
select is(
  (select array_agg(a.attname::text order by a.attname)
     from pg_index i
     join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any(i.indkey)
    where i.indrelid = 'public.date_poll_votes'::regclass and i.indisprimary),
  array['option_id', 'user_id'],
  'its key is the day and the person, and nothing more');

-- What Realtime sends a reader is what they may read: Riley, in another
-- group, reads none of The Usuals' votes; Jordan reads them.
select pg_temp.become(4);
select is((select count(*)::int from public.date_poll_votes v
            where v.option_id in (pg_temp.t('game1'), pg_temp.t('game2'), pg_temp.t('game3'))), 0,
  'Riley reads none of Game night''s votes');
select pg_temp.become(2);
select is((select count(*)::int from public.date_poll_votes v
            where v.option_id in (pg_temp.t('game1'), pg_temp.t('game2'), pg_temp.t('game3'))), 7,
  'Jordan reads all seven of Game night''s votes');
reset role;

select * from finish();
rollback;
