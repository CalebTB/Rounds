-- Chat piece 6 follow-up (chat-6/plus-menu): Make an event and Start a date
-- poll from the crew chat's + land in the chat
-- (migration 20261216060000_chat_made_in_crew_chat).
--
-- The Usuals: Sam (1, owner), Jordan (2), Alex (3), Morgan (6).
--   Jordan and Alex are a circle, "Planners".
--   Alex blocks Morgan.
-- Book Club:  Riley (4, owner); Sam joins it too.
-- Casey (5):  in no group.
-- Taylor (7): in no group; hosts a one-off.
-- Signed out: person 0.
--
--   1. An event and a date poll from the +: the line, ids only, no source
--   2. Who reads the lines: the crew; not another group, not signed out;
--      a blocked maker's line is hidden; a circle's event leaves only ids
--   3. Refusals
--   4. The line's shape: only a crew chat's event or poll line leaves out
--      its source; nobody writes one from the phone
begin;
create extension if not exists pgtap with schema extensions;
select plan(38);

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

-- An event test person n makes in group, kept as test.<name>.
create function pg_temp.make_event(n integer, name text, crew text, title text)
returns void
language plpgsql
as $$
begin
  perform pg_temp.keep(n, name, format(
    $q$ select public.create_event(%L, %L, event_starts_on => '2030-12-01',
         event_time_zone => 'America/Chicago') $q$, pg_temp.t(crew), title));
end;
$$;

do $$ begin
  perform pg_temp.become(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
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
  reset role;
  perform pg_temp.become(3);
  insert into public.blocks (blocker_id, blocked_id) values (auth.uid(), pg_temp.person(6));
  reset role;
end $$;


-- 1. An event and a date poll from the + ------------------------------------------------

select pg_temp.make_event(1, 'lake', 'usuals', 'Lake day');
select pg_temp.keep(1, 'lake_line', format(
  $$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$, pg_temp.t('usuals'), pg_temp.t('lake')));
select is(
  (select concat_ws('|', m.group_id = pg_temp.t('usuals'), m.kind, m.user_id is null, m.body = '')
     from public.group_messages m where m.id = pg_temp.t('lake_line')),
  't|system|t|t', 'Make an event from the crew chat''s +: a system row in that crew chat');
select is(
  (select m.data from public.group_messages m where m.id = pg_temp.t('lake_line')),
  jsonb_build_object('line', 'event_made', 'actor_id', pg_temp.person(1)::text, 'actor_name', 'Sam',
                     'made_id', pg_temp.t('lake')::text),
  'its data: event_made, Sam and the event, ids only, with no source');
select is(
  (select count(*)::int from public.event_messages m where m.data ->> 'made_id' = pg_temp.t('lake')::text),
  0, 'nothing goes in an event chat');

select pg_temp.keep(2, 'games', format(
  $$ select public.create_poll(%L, gen_random_uuid(), 'Game night', array['2030-12-06', '2030-12-07']::date[],
       null, 'America/Chicago', null, null, null) $$, pg_temp.t('usuals')));
select pg_temp.keep(2, 'games_line', format(
  $$ select public.mark_made_in_crew_chat(%L, 'poll', %L) $$, pg_temp.t('usuals'), pg_temp.t('games')));
select is(
  (select concat_ws('|', m.data ->> 'line', m.data ->> 'actor_name', m.data ? 'source_id')
     from public.group_messages m where m.id = pg_temp.t('games_line')),
  'poll_started|Jordan|f', 'Start a date poll from the +: poll_started, Jordan''s, no source');

select is(
  (select count(*)::int from public.notifications n
    where n.data::text like '%' || pg_temp.t('lake_line') || '%'
       or n.data::text like '%' || pg_temp.t('games_line') || '%'),
  0, 'no line sends a push of its own');
select ok(
  (select count(*) > 0 from public.notifications n where n.kind = 'event_new' and n.event_id = pg_temp.t('lake')),
  'the event''s own event_new push still goes out');


-- 2. Who reads the lines ---------------------------------------------------------------------

select is(pg_temp.seen(2, format(
  $$ select 1 from public.group_messages m where m.id = %L $$, pg_temp.t('lake_line'))), 1,
  'Jordan reads Sam''s line in the crew chat');
select is(pg_temp.seen(6, format(
  $$ select 1 from public.group_messages m where m.id = %L $$, pg_temp.t('games_line'))), 1,
  'Morgan reads Jordan''s line');
select is(pg_temp.seen(4, $$ select 1 from public.group_messages m where m.data ? 'made_id' $$), 0,
  'Riley, in another group, reads none');
select is(pg_temp.seen(5, $$ select 1 from public.group_messages m where m.data ? 'made_id' $$), 0,
  'Casey, in no group, reads none');

select pg_temp.make_event(6, 'karaoke', 'usuals', 'Karaoke');
select pg_temp.keep(6, 'karaoke_line', format(
  $$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$, pg_temp.t('usuals'), pg_temp.t('karaoke')));
select is(pg_temp.seen(3, format(
  $$ select 1 from public.group_messages m where m.id = %L $$, pg_temp.t('karaoke_line'))), 0,
  'Alex, who blocked Morgan, doesn''t read Morgan''s line');
select is(pg_temp.seen(2, format(
  $$ select 1 from public.group_messages m where m.id = %L $$, pg_temp.t('karaoke_line'))), 1,
  'Jordan does');

select pg_temp.keep(2, 'cake', format(
  $$ select public.create_event(%L, 'Surprise for Sam', event_starts_on => '2030-08-01',
       event_time_zone => 'America/Chicago', event_circle_id => %L) $$,
  pg_temp.t('usuals'), pg_temp.t('planners')));
select pg_temp.keep(2, 'cake_line', format(
  $$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$, pg_temp.t('usuals'), pg_temp.t('cake')));
select is(pg_temp.seen(1, format(
  $$ select 1 from public.group_messages m where m.id = %L $$, pg_temp.t('cake_line'))), 1,
  'a circle''s event made from the +: Sam, outside the circle, reads the line');
select is(pg_temp.seen(1, format(
  $$ select 1 from public.events e where e.id = %L $$, pg_temp.t('cake'))), 0,
  'but can''t read the event, so learns only its id');

select pg_temp.become(0);
select throws_ok($$ select count(*) from public.group_messages $$, '42501', null,
  'signed out: reading a crew chat is refused');
reset role;


-- 3. Refusals ---------------------------------------------------------------------------------

select pg_temp.make_event(1, 'dinner', 'usuals', 'Dinner');

select is(pg_temp.fails(0, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('dinner'))),
  '42501', 'signed out: refused');
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, 'cost', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('dinner'))),
  '22023', 'a made_kind that isn''t event or poll (22023)');
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, null, %L) $$,
  pg_temp.t('usuals'), pg_temp.t('dinner'))),
  '22023', 'no made_kind (22023)');
select is(pg_temp.fails(5, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('dinner'))),
  'RD006', 'Casey isn''t in the group (RD006)');
select is(pg_temp.fails(4, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('dinner'))),
  'RD006', 'nor is Riley (RD006)');
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(null, 'event', %L) $$,
  pg_temp.t('dinner'))),
  'RD006', 'no group (RD006)');
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  gen_random_uuid(), pg_temp.t('dinner'))),
  'RD006', 'no such group (RD006)');
select is(pg_temp.fails(2, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('dinner'))),
  'RD076', 'a line for an event Jordan didn''t make (RD076)');
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, 'poll', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('dinner'))),
  'RD076', 'an event is not a date poll (RD076)');
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  pg_temp.t('usuals'), gen_random_uuid())),
  'RD076', 'nothing with that id (RD076)');
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, 'event', null) $$,
  pg_temp.t('usuals'))),
  'RD076', 'no made_id (RD076)');

update public.events set created_at = now() - interval '11 minutes' where id = pg_temp.t('dinner');
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('dinner'))),
  'RD076', 'an event made more than made_line_window_minutes ago (RD076)');
update public.events set created_at = now() - interval '9 minutes' where id = pg_temp.t('dinner');
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('dinner'))),
  'none', 'one made 9 minutes ago still gets its line');
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('dinner'))),
  'RD077', 'a second line for it (RD077)');

select pg_temp.make_event(1, 'chapter', 'book', 'Chapter 4');
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('chapter'))),
  'RD074', 'a Book Club event into The Usuals'' chat (RD074)');
select pg_temp.keep(1, 'oneoff', $$ select public.create_event(null, 'Brunch',
  event_starts_on => '2030-08-11', event_time_zone => 'America/Chicago') $$);
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('oneoff'))),
  'RD074', 'a one-off (RD074)');

select pg_temp.keep(1, 'picnic_msg', format(
  $$ select (public.send_group_message(%L, gen_random_uuid(), 'Picnic Sunday?')).id $$, pg_temp.t('usuals')));
select pg_temp.make_event(1, 'picnic', 'usuals', 'Picnic');
select pg_temp.run(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('picnic_msg'), pg_temp.t('picnic')));
select is(pg_temp.fails(1, format($$ select public.mark_made_in_crew_chat(%L, 'event', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('picnic'))),
  'RD077', 'one already marked from a message (RD077)');
select is(pg_temp.fails(1, format($$ select public.mark_made_from_message(%L, 'event', %L) $$,
  pg_temp.t('picnic_msg'), pg_temp.t('lake'))),
  'RD077', 'and one made from the + can''t be marked from a message after (RD077)');


-- 4. The line's shape ---------------------------------------------------------------------------

select throws_ok(format(
  $$ insert into public.group_messages (group_id, kind, data) values (%L, 'system',
       jsonb_build_object('line', 'event_made', 'actor_id', 'a', 'source_id', null, 'made_id', 'c')) $$,
  pg_temp.t('usuals')),
  '23514', null, 'a crew chat line''s source is text when it is there');
select throws_ok(format(
  $$ insert into public.group_messages (group_id, kind, data) values (%L, 'system',
       jsonb_build_object('line', 'bring_added', 'actor_id', 'a', 'made_id', 'c')) $$,
  pg_temp.t('usuals')),
  '23514', null, 'only an event or a poll line leaves its source out');
select throws_ok(format(
  $$ insert into public.event_messages (event_id, kind, data) values (%L, 'system',
       jsonb_build_object('line', 'event_made', 'actor_id', 'a', 'made_id', 'c')) $$,
  pg_temp.t('lake')),
  '23514', null, 'and only in a crew chat: an event chat''s line still names its message');
select throws_ok(format(
  $$ insert into public.group_messages (group_id, kind, data) values (%L, 'system',
       jsonb_build_object('line', 'poll_started', 'actor_id', 'a')) $$,
  pg_temp.t('usuals')),
  '23514', null, 'a line with no made_id is refused (chat-4''s rule let a missing key through)');
select is(pg_temp.fails(1, format(
  $$ insert into public.group_messages (group_id, kind, data) values (%L, 'system',
       jsonb_build_object('line', 'event_made', 'actor_id', %L, 'actor_name', 'Sam', 'made_id', %L)) $$,
  pg_temp.t('usuals'), pg_temp.person(1), pg_temp.t('dinner'))),
  '42501', 'nobody writes a line into a crew chat from the phone');

select * from finish();
rollback;
