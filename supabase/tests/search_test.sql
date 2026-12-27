-- Search piece 1, Parts A and A2: what search_group finds, and for whom, as
-- each of the seven test people and signed out
-- (docs/sprints/limits-search-plan.md, search-1 builds 2 to 5 and the server
-- side of its Done when).
--
-- Search is for a group with Rounds+ (Part A2, amendment 1). Both groups
-- have a pass for tests 1 to 70, which are Part A's and check what they
-- always did. Tests 71 on are Part A2's: who is refused, and when.
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley.  Book Club: Taylor
--   (owner), Casey, Alex.  Morgan: no group, a guest on Taco night.
--   Climbers: a circle in The Usuals, Sam and Jordan.
-- The Usuals' events, by when they are:
--   Beach day       a day, 20 days on, at Taco Cove
--   Movie marathon  10 days on, at "casa azul, 12 main st" (Jordan's), with
--                   a note: Bring guacamole
--   Taco crawl      7 days on, at Old Shack, cancelled
--   Climbing trip   5 days on, at The Taco Wall, 9 Rock Rd: Climbers only
--   Taco night      3 days on, at "Casa Azul, 12 Main St", takes guests
--   Taco poll       a date poll, still open
-- Book Club's: Taco book swap, at Page Turner. Sam's one-off: Taco pop-up.
-- The Usuals' messages, oldest first:
--   1 Sam     crew         Tacos on Friday?
--   2 Jordan  crew         taco tuesday forever
--   3 Alex    Taco night   extra taco shells please
--   4 Riley   crew         who brings salsa
--   5 Jordan  Taco night   taco sauce too
--   6 Jordan  Climbing     secret taco plan
--   7 Alex    crew         TACO emergency: check-in at O'Malley's
-- and two that are gone: one Sam deleted, one in Taco crawl's chat.
-- Alex blocked Jordan. Riley reported messages 1 and 5.
-- The pass: Sam bought The Usuals', Taylor Book Club's, until Part A2's
-- tests give Book Club others. now() stands still in this transaction, so a
-- pass's dates are written as so long before or after it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(111);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 7, 2),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 9, 1),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 11),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17);

create function pg_temp.person(n integer)
returns uuid
language sql
immutable
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

create function pg_temp.act_as(n integer)
returns void
language sql
as $$
  select set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.person(n)), true);
$$;

-- Something the setup made, by the name it was kept under.
create function pg_temp.id(name text)
returns uuid
language sql
as $$ select current_setting('test.' || name)::uuid $$;

create function pg_temp.keep(name text, value text)
returns void
language sql
as $$ select set_config('test.' || name, value, true) $$;

-- Gives a group its one pass, a test pass with person n as its buyer: ended
-- (or ending) at so long from now, with grace days and a refund if given.
-- Without ends, the group has no pass at all.
create function pg_temp.pass(
  grp text, n integer default null, ends interval default null,
  grace interval default null, refund interval default null)
returns void
language sql
as $$
  delete from public.group_passes where group_id = pg_temp.id(grp);
  insert into public.group_passes
    (group_id, buyer_id, environment, plan, expires_at, grace_until, renews, revoked_at)
  select pg_temp.id(grp), pg_temp.person(n), 'test', 'yearly',
         now() + ends, now() + grace, false, now() + refund
   where ends is not null;
$$;

-- Person n's search of a group, whole.
create function pg_temp.search(n integer, grp text, query text)
returns jsonb
language plpgsql
as $$
begin
  perform pg_temp.act_as(n);
  return public.search_group(pg_temp.id(grp), query);
end;
$$;

-- One list of person n's search, in the order it came: event titles (with
-- the status of one that isn't scheduled), message bodies, or places with
-- how many events used each.
create function pg_temp.found(n integer, grp text, query text, list text)
returns text
language sql
as $$
  select coalesce(string_agg(
           case list
             when 'events' then (x.item ->> 'title')
               || case when x.item ->> 'status' = 'scheduled' then ''
                       else ' [' || (x.item ->> 'status') || ']' end
             when 'messages' then x.item ->> 'body'
             else coalesce(x.item ->> 'place_name', '-') || ', '
               || coalesce(x.item ->> 'address', '-')
               || ' (' || (x.item ->> 'event_count') || ')'
           end, ' | ' order by x.position), '')
    from jsonb_array_elements(pg_temp.search(n, grp, query) -> list)
           with ordinality as x(item, position)
$$;

-- How many of person n's results they can't read straight from the tables,
-- through the read policies: an event, a message of either chat, or a place
-- whose event they can't read. -1 when the search refuses them.
create function pg_temp.unreadable(n integer, grp text, query text)
returns integer
language plpgsql
as $$
declare
  r jsonb;
  c integer;
begin
  begin
    r := pg_temp.search(n, grp, query);
  exception when sqlstate 'RD006' then
    return -1;
  end;
  select (select count(*) from jsonb_array_elements(r -> 'events') x
           where not exists (
             select 1 from public.events e
              where e.id = (x ->> 'id')::uuid
                and e.group_id = pg_temp.id(grp)))
       + (select count(*) from jsonb_array_elements(r -> 'messages') x
           where not exists (
                   select 1 from public.group_messages m
                    where m.id = (x ->> 'id')::uuid
                      and m.group_id = pg_temp.id(grp)
                      and x ->> 'chat' = 'crew')
             and not exists (
                   select 1 from public.event_messages m
                     join public.events e on e.id = m.event_id
                    where m.id = (x ->> 'id')::uuid
                      and m.event_id = (x ->> 'event_id')::uuid
                      and e.group_id = pg_temp.id(grp)
                      and x ->> 'chat' = 'event'))
       + (select count(*) from jsonb_array_elements(r -> 'places') x
           where not exists (
             select 1 from public.events e
              where e.id = (x ->> 'last_event_id')::uuid
                and e.group_id = pg_temp.id(grp)
                and e.place_name is not distinct from x ->> 'place_name'
                and e.address is not distinct from x ->> 'address'))
    into c;
  return c;
end;
$$;

-- What person n's search of a group comes to: found, with how many results,
-- or the error's code and words.
create function pg_temp.answer(n integer, grp text, query text)
returns text
language plpgsql
as $$
declare
  r jsonb;
begin
  r := pg_temp.search(n, grp, query);
  return 'found ' || (jsonb_array_length(r -> 'events') + jsonb_array_length(r -> 'messages')
                      + jsonb_array_length(r -> 'places'));
exception when others then
  return sqlstate || ' ' || sqlerrm;
end;
$$;

-- The same for each of the seven test people, in order.
create function pg_temp.answers(grp text, query text)
returns text
language sql
as $$
  select string_agg(n || ' ' || pg_temp.answer(n, grp, query), ', ' order by n)
    from generate_series(1, 7) n
$$;

-- How many results person n's search has in all.
create function pg_temp.total(n integer, grp text, query text)
returns integer
language sql
as $$
  select (jsonb_array_length(r -> 'events') + jsonb_array_length(r -> 'messages')
          + jsonb_array_length(r -> 'places'))::integer
    from (select pg_temp.search(n, grp, query) as r) s
$$;

grant execute on all functions in schema pg_temp to anon, authenticated, service_role;

set local role authenticated;
do $$
declare
  i integer;
begin
  perform pg_temp.act_as(1);
  perform pg_temp.keep('usuals', public.start_group('The Usuals')::text);
  perform pg_temp.keep('usuals_code',
    (select g.code from public.group_invite(pg_temp.id('usuals')) g));
  foreach i in array array[2, 3, 4] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.usuals_code'));
  end loop;
  perform pg_temp.act_as(7);
  perform pg_temp.keep('book_club', public.start_group('Book Club')::text);
  perform pg_temp.keep('book_club_code',
    (select g.code from public.group_invite(pg_temp.id('book_club')) g));
  foreach i in array array[5, 3] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.book_club_code'));
  end loop;

  -- The Usuals' circle and events.
  perform pg_temp.act_as(1);
  perform pg_temp.keep('climbers', public.create_circle(
    pg_temp.id('usuals'), 'Climbers', array[pg_temp.person(2)])::text);
  perform pg_temp.keep('night', public.create_event(
    pg_temp.id('usuals'), 'Taco night',
    event_starts_at => now() + interval '3 days',
    event_place_name => 'Casa Azul', event_address => '12 Main St',
    event_time_zone => 'UTC', event_guests_on => true)::text);
  perform pg_temp.keep('night_link', public.event_link(pg_temp.id('night')));
  perform pg_temp.keep('climb', public.create_event(
    pg_temp.id('usuals'), 'Climbing trip',
    event_starts_at => now() + interval '5 days',
    event_place_name => 'The Taco Wall', event_address => '9 Rock Rd',
    event_time_zone => 'UTC', event_circle_id => pg_temp.id('climbers'))::text);
  perform pg_temp.keep('crawl', public.create_event(
    pg_temp.id('usuals'), 'Taco crawl',
    event_starts_at => now() + interval '7 days',
    event_place_name => 'Old Shack', event_time_zone => 'UTC')::text);
  perform pg_temp.keep('beach', public.create_event(
    pg_temp.id('usuals'), 'Beach day',
    event_starts_on => (now() at time zone 'UTC')::date + 20,
    event_place_name => 'Taco Cove', event_time_zone => 'UTC')::text);
  perform pg_temp.keep('poll', public.create_poll(
    pg_temp.id('usuals'), gen_random_uuid(), 'Taco poll',
    array[(now() at time zone 'UTC')::date + 30, (now() at time zone 'UTC')::date + 31],
    null, 'UTC', null, null, null)::text);
  -- Sam's one-off, in no group.
  perform pg_temp.keep('popup', public.create_event(
    null, 'Taco pop-up',
    event_starts_at => now() + interval '2 days',
    event_place_name => 'Casa Azul', event_address => '12 Main St',
    event_time_zone => 'UTC')::text);
  perform public.send_message(pg_temp.id('popup'), gen_random_uuid(), 'taco popup hype');
  -- Two messages that go: one Sam deletes, one with Taco crawl's chat.
  perform pg_temp.keep('gone',
    (public.send_group_message(pg_temp.id('usuals'), gen_random_uuid(), 'old taco talk')).id::text);
  perform public.delete_group_message(pg_temp.id('gone'));
  perform public.send_message(pg_temp.id('crawl'), gen_random_uuid(), 'taco crawl route');
  perform public.cancel_event(pg_temp.id('crawl'));
  perform pg_temp.keep('m1',
    (public.send_group_message(pg_temp.id('usuals'), gen_random_uuid(), 'Tacos on Friday?')).id::text);

  perform pg_temp.act_as(2);
  perform pg_temp.keep('movie', public.create_event(
    pg_temp.id('usuals'), 'Movie marathon',
    event_starts_at => now() + interval '10 days',
    event_place_name => 'casa azul', event_address => '12 main st',
    event_note => 'Bring guacamole', event_time_zone => 'UTC')::text);
  perform public.send_group_message(pg_temp.id('usuals'), gen_random_uuid(), 'taco tuesday forever');
  perform pg_temp.keep('m5',
    (public.send_message(pg_temp.id('night'), gen_random_uuid(), 'taco sauce too')).id::text);
  perform public.send_message(pg_temp.id('climb'), gen_random_uuid(), 'secret taco plan');

  perform pg_temp.act_as(3);
  perform public.send_message(pg_temp.id('night'), gen_random_uuid(), 'extra taco shells please');
  perform public.send_group_message(pg_temp.id('usuals'), gen_random_uuid(),
    'TACO emergency: check-in at O''Malley''s');
  insert into public.blocks (blocker_id, blocked_id) values (auth.uid(), pg_temp.person(2));
  perform public.send_group_message(pg_temp.id('book_club'), gen_random_uuid(), 'taco cookbooks');

  perform pg_temp.act_as(4);
  perform public.send_group_message(pg_temp.id('usuals'), gen_random_uuid(), 'who brings salsa');
  perform public.report_group_message(pg_temp.id('m1'));
  perform public.report_message(pg_temp.id('m5'));

  -- Book Club.
  perform pg_temp.act_as(7);
  perform pg_temp.keep('swap', public.create_event(
    pg_temp.id('book_club'), 'Taco book swap',
    event_starts_at => now() + interval '4 days',
    event_place_name => 'Page Turner', event_time_zone => 'UTC')::text);
  perform public.send_message(pg_temp.id('swap'), gen_random_uuid(), 'taco themed snacks');
  perform pg_temp.act_as(5);
  perform public.send_group_message(pg_temp.id('book_club'), gen_random_uuid(), 'taco chapter one');
end $$;
reset role;

-- Both groups have Rounds+ (see the top of this file). The test switch is
-- what lets a test pass count.
update public.app_config set value = 'true' where key = 'plus_test_switch';
select pg_temp.pass('usuals', 1, interval '30 days');
select pg_temp.pass('book_club', 7, interval '30 days');

-- Morgan answers Taco night on the web, then claims the answer in the app.
set local role service_role;
do $$ begin
  perform pg_temp.keep('morgan_tok', public.guest_answer(
    current_setting('test.night_link'), null, 'Morgan', 'going', 0, '198.51.100.7') ->> 'token');
end $$;
reset role;
set local role authenticated;
do $$ begin
  perform pg_temp.act_as(6);
  perform public.claim_guest(current_setting('test.night_link'), current_setting('test.morgan_tok'));
end $$;
reset role;

-- Everything above was posted in one moment. Give each message its own, a
-- minute apart, in the order at the top of this file.
do $$
declare
  bodies constant text[] := array[
    'Tacos on Friday?', 'taco tuesday forever', 'extra taco shells please', 'who brings salsa',
    'taco sauce too', 'secret taco plan', 'TACO emergency: check-in at O''Malley''s',
    'taco chapter one', 'taco cookbooks', 'taco themed snacks'];
  i integer;
begin
  for i in 1 .. array_length(bodies, 1) loop
    update public.group_messages
       set created_at = now() - interval '1 day' + make_interval(mins => i)
     where body = bodies[i];
    update public.event_messages
       set created_at = now() - interval '1 day' + make_interval(mins => i)
     where body = bodies[i];
  end loop;
end $$;

-- Tests -----------------------------------------------------------------------

-- 1 to 8: what it is.
select has_function('public', 'search_group', array['uuid', 'text'], 'search_group(uuid, text) is there');
select function_returns('public', 'search_group', array['uuid', 'text'], 'jsonb', 'and answers one object');
select is(
  (select p.prosecdef and p.proconfig @> array['search_path=pg_catalog, pg_temp']
     from pg_proc p where p.oid = 'public.search_group(uuid, text)'::regprocedure),
  true, 'it runs as its owner with its search_path set, pg_temp last');
select ok(
  not has_function_privilege('anon', 'public.search_group(uuid, text)', 'execute')
  and not has_function_privilege('public', 'public.search_group(uuid, text)', 'execute')
  and has_function_privilege('authenticated', 'public.search_group(uuid, text)', 'execute'),
  'signed in may call it; signed out may not');
select has_index('public', 'group_messages', 'group_messages_search_idx', 'the crew chat has its search index');
select has_index('public', 'event_messages', 'event_messages_search_idx', 'the event chat has its search index');
select is(
  (select string_agg(c.key || '=' || (c.value #>> '{}'), ', ' order by c.key)
     from public.app_config c where c.key like 'search_%'),
  'search_query_max_length=100, search_results_max_count=20',
  'app_config has search''s two limits');
select ok(
  obj_description('public.app_config'::regclass) ~ 'search_results_max_count .* and search_query_max_length'
    and obj_description('public.app_config'::regclass) ~ 'plus_slots .* and plus_test_switch',
  'app_config''s comment lists search''s keys and still lists the pass''s');
select is(
  (select count(*)::integer from pg_indexes i
    where i.schemaname = 'public' and i.indexname like '%search_idx'
      and i.indexdef like '%USING gin (%_id, to_tsvector(''simple''::regconfig, body))%'
      and i.indexdef like '%(kind = ''text''::text)%'),
  2, 'both indexes hold each text message''s chat and its words, in the simple configuration');

-- 9 to 14: who may search a group.
set local role anon;
select throws_ok(
  $$ select public.search_group(pg_temp.id('usuals'), 'taco') $$,
  '42501', null, 'signed out: refused outright');
reset role;
set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.search_group(pg_temp.id('usuals'), 'taco') $$,
  'RD001', 'not_signed_in', 'no signed-in person: RD001');
select throws_ok(
  $$ select pg_temp.search(6, 'usuals', 'taco') $$,
  'RD006', 'not_a_member', 'Morgan, in no group: RD006');
select throws_ok(
  $$ select pg_temp.search(5, 'usuals', 'taco') $$,
  'RD006', 'not_a_member', 'Casey, in another group: RD006');
select throws_ok(
  $$ select pg_temp.search(1, 'book_club', 'taco') $$,
  'RD006', 'not_a_member', 'Sam can''t search Book Club: RD006');
select throws_ok(
  $$ select set_config('test.nowhere', gen_random_uuid()::text, true), pg_temp.search(1, 'nowhere', 'taco') $$,
  'RD006', 'not_a_member', 'no such group: RD006, the same answer');

-- 15 to 17: Morgan reaches Taco night as a guest, and can read it, but a
-- guest isn't in the group: no search of it.
do $$ begin perform pg_temp.act_as(6); end $$;
select is((select count(*)::integer from public.events e where e.id = pg_temp.id('night')), 1,
  'Morgan reads Taco night as its guest');
select throws_ok(
  $$ select pg_temp.search(6, 'usuals', 'casa') $$,
  'RD006', 'not_a_member', 'and still can''t search The Usuals');
select is(pg_temp.total(4, 'usuals', 'morgan'), 0, 'a guest''s name isn''t searched');

-- 18 to 23: events, newest first, a circle's only for its people.
select is(pg_temp.found(1, 'usuals', 'taco', 'events'),
  'Beach day | Taco crawl [cancelled] | Climbing trip | Taco night | Taco poll [polling]',
  'Sam: events by name or place, newest first; the open poll goes by when it was made; no one-off');
select is(pg_temp.found(2, 'usuals', 'taco', 'events'),
  'Beach day | Taco crawl [cancelled] | Climbing trip | Taco night | Taco poll [polling]',
  'Jordan, in Climbers: the same');
select is(pg_temp.found(3, 'usuals', 'taco', 'events'),
  'Beach day | Taco crawl [cancelled] | Taco night | Taco poll [polling]',
  'Alex, not in Climbers: no Climbing trip');
select is(pg_temp.found(4, 'usuals', 'rock', 'events') || '/' || pg_temp.found(4, 'usuals', 'rock', 'places'),
  '/', 'Riley, not in Climbers: its address finds nothing');
select is(pg_temp.found(1, 'usuals', 'rock', 'events'), 'Climbing trip', 'Sam finds an event by its address');
select is(pg_temp.found(3, 'usuals', 'main st', 'events'), 'Movie marathon | Taco night',
  'two words, both in the address, whatever their capitals');

-- 24 to 29: messages, in both chats, newest first.
select is(pg_temp.found(1, 'usuals', 'taco', 'messages'),
  'TACO emergency: check-in at O''Malley''s | secret taco plan | taco sauce too | extra taco shells please | taco tuesday forever | Tacos on Friday?',
  'Sam: the crew chat and his events'' chats, newest first; nothing deleted, cancelled or from a one-off');
select is(pg_temp.found(2, 'usuals', 'taco', 'messages'),
  'TACO emergency: check-in at O''Malley''s | secret taco plan | taco sauce too | extra taco shells please | taco tuesday forever | Tacos on Friday?',
  'Jordan, whom Alex blocked, still finds Alex''s');
select is(pg_temp.found(3, 'usuals', 'taco', 'messages'),
  'TACO emergency: check-in at O''Malley''s | extra taco shells please | Tacos on Friday?',
  'Alex: nothing from Jordan, whom he blocked, and nothing from Climbing trip''s chat');
select is(pg_temp.found(4, 'usuals', 'taco', 'messages'),
  'TACO emergency: check-in at O''Malley''s | extra taco shells please | taco tuesday forever',
  'Riley: not the two messages she reported, nor Climbing trip''s chat');
select is(pg_temp.found(3, 'usuals', 'shells emergency', 'messages'), '',
  'every word must be in the one message');
select is(
  (select string_agg(concat_ws(':', x ->> 'chat', coalesce(x ->> 'event_title', '-'),
                               (x ->> 'event_id' is not distinct from pg_temp.id('night')::text)::text,
                               (x ->> 'user_id' = pg_temp.person(3)::text)::text), ' | ')
     from jsonb_array_elements(pg_temp.search(3, 'usuals', 'e') -> 'messages') x),
  'crew:-:false:true | event:Taco night:true:true',
  'a message says its chat, its event and who sent it');

-- 30 to 35: places.
select is(pg_temp.found(1, 'usuals', 'taco', 'places'), 'Taco Cove, - (1) | The Taco Wall, 9 Rock Rd (1)',
  'Sam: places by name, newest first');
select is(pg_temp.found(3, 'usuals', 'taco', 'places'), 'Taco Cove, - (1)',
  'Alex: never a place only Climbers used');
select is(pg_temp.found(1, 'usuals', 'casa', 'places'), 'casa azul, 12 main st (2)',
  'one place whatever its capitals, as last written, with its two events; the one-off isn''t counted');
select is(
  (select (x ->> 'last_event_id' = pg_temp.id('movie')::text)::text || ':' || (x ->> 'last_starts_at' is not null)::text
            || ':' || (x ->> 'last_starts_on' is null)::text
     from jsonb_array_elements(pg_temp.search(4, 'usuals', '12 main') -> 'places') x),
  'true:true:true', 'a place names its newest event and when it is');
select is(pg_temp.found(1, 'usuals', 'shack', 'events') || '/' || pg_temp.found(1, 'usuals', 'shack', 'places'),
  'Taco crawl [cancelled]/', 'a cancelled event is found, its place isn''t one');
select is(
  (select (x ->> 'last_starts_on' = ((now() at time zone 'UTC')::date + 20)::text)::text
            || ':' || (x ->> 'last_starts_at' is null)::text
     from jsonb_array_elements(pg_temp.search(1, 'usuals', 'cove') -> 'places') x),
  'true:true', 'a place whose newest event has a day and no time gives the day');

-- 36 to 38: the other group, and nothing across groups.
select is(
  pg_temp.found(3, 'book_club', 'taco', 'events') || '/' || pg_temp.found(3, 'book_club', 'taco', 'messages')
    || '/' || pg_temp.found(3, 'book_club', 'taco', 'places'),
  'Taco book swap/taco themed snacks | taco cookbooks | taco chapter one/',
  'Alex in Book Club: only Book Club''s');
select is(pg_temp.found(5, 'book_club', 'page', 'places'), 'Page Turner, - (1)', 'Casey finds Book Club''s place');
select is(pg_temp.total(7, 'book_club', 'casa') + pg_temp.total(7, 'book_club', 'emergency')
            + pg_temp.total(7, 'book_club', 'climbing'), 0,
  'Taylor finds nothing of The Usuals'' in Book Club');

-- 39 to 49: the words.
select is(pg_temp.found(1, 'usuals', 'tac', 'messages'), pg_temp.found(1, 'usuals', 'taco', 'messages'),
  'a word is matched from its start, as it is typed');
select is(pg_temp.found(1, 'usuals', 'aco', 'messages'), '', 'never from its middle');
select is(pg_temp.found(1, 'usuals', 'TACO Tues', 'messages'), 'taco tuesday forever',
  'two words, any capitals, the last one unfinished');
select is(pg_temp.found(1, 'usuals', 'forever taco', 'messages'), 'taco tuesday forever', 'in any order');
select is(pg_temp.found(1, 'usuals', 'o''malley', 'messages'), 'TACO emergency: check-in at O''Malley''s',
  'an apostrophe in the query');
select is(pg_temp.found(1, 'usuals', 'check-in', 'messages'), 'TACO emergency: check-in at O''Malley''s',
  'a hyphen in the query');
select is(pg_temp.found(1, 'usuals', $q$ taco & | ! ( ) <-> :* \ ' " $q$, 'messages'),
  pg_temp.found(1, 'usuals', 'taco', 'messages'),
  'search signs are never read as search syntax');
select is(pg_temp.found(1, 'usuals', $q$ salsa' | 'taco $q$, 'messages'), '',
  'and can''t widen a search: both words must still be there');
select is(pg_temp.search(1, 'usuals', ''),
  '{"events": [], "messages": [], "places": [], "more": {"events": false, "messages": false, "places": false}}'::jsonb,
  'an empty query finds nothing');
select is(pg_temp.total(1, 'usuals', null) + pg_temp.total(1, 'usuals', '   ') + pg_temp.total(1, 'usuals', '?!… 🌮'),
  0, 'no query, only spaces or only signs: nothing, and no error');
select is(pg_temp.total(1, 'usuals', 'guacamole') + pg_temp.total(1, 'usuals', 'cancelled'), 0,
  'an event''s note and a grey system line aren''t searched');

-- 50 to 54: the limits.
reset role;
update public.app_config set value = '2' where key = 'search_results_max_count';
set local role authenticated;
select is(pg_temp.found(1, 'usuals', 'taco', 'messages'),
  'TACO emergency: check-in at O''Malley''s | secret taco plan', 'at most search_results_max_count messages, the newest');
select is(pg_temp.found(1, 'usuals', 'taco', 'events'), 'Beach day | Taco crawl [cancelled]', 'and events');
select is(pg_temp.search(1, 'usuals', 'taco') -> 'more',
  '{"events": true, "messages": true, "places": false}'::jsonb,
  'more says which lists had more: two places is exactly the limit');
reset role;
update public.app_config set value = '20' where key = 'search_results_max_count';
update public.app_config set value = '4' where key = 'search_query_max_length';
set local role authenticated;
select is(pg_temp.found(1, 'usuals', 'taco zzzzzz', 'messages'), pg_temp.found(1, 'usuals', 'taco', 'messages'),
  'a query is cut to search_query_max_length characters');
reset role;
update public.app_config set value = '100' where key = 'search_query_max_length';
set local role authenticated;
select is(pg_temp.total(1, 'usuals', repeat('taco ', 2000)), 13, 'a very long query is cut, not refused');

-- 55 to 61: every result is a row its reader can read straight from the
-- tables, for wide searches as each person in each group.
select is(
  (select string_agg(n || ':' || pg_temp.unreadable(n, 'usuals', 'taco'), ' ' order by n)
     from generate_series(1, 7) n),
  '1:0 2:0 3:0 4:0 5:-1 6:-1 7:-1', 'The Usuals, "taco": nothing its reader can''t read; outsiders refused');
select is(
  (select string_agg(n || ':' || pg_temp.unreadable(n, 'book_club', 'taco'), ' ' order by n)
     from generate_series(1, 7) n),
  '1:-1 2:-1 3:0 4:-1 5:0 6:-1 7:0', 'Book Club, "taco": the same');
select is(
  (select coalesce(sum(pg_temp.unreadable(n, 'usuals', q)), 0)::integer
     from generate_series(1, 4) n, unnest(array['t', 'c', 's', 'e', 'a', 'm', 'o', '1', '9']) q),
  0, 'The Usuals, one letter at a time: nothing its reader can''t read');
select is(
  (select coalesce(sum(pg_temp.unreadable(n, 'book_club', q)), 0)::integer
     from unnest(array[3, 5, 7]) n, unnest(array['t', 'c', 's', 'e', 'a', 'm', 'o', 'p']) q),
  0, 'Book Club, one letter at a time: the same');
select cmp_ok(
  (select sum(pg_temp.total(1, 'usuals', q))::integer
     from unnest(array['t', 'c', 's', 'e', 'a', 'm', 'o', '1', '9']) q),
  '>', 30, 'and those searches do find things');
select is(
  (select count(*)::integer
     from jsonb_array_elements(pg_temp.search(3, 'usuals', 't') -> 'messages') x
    where x ->> 'user_id' = pg_temp.person(2)::text),
  0, 'Alex never gets a message of Jordan''s');
select is(
  (select count(*)::integer
     from jsonb_array_elements(pg_temp.search(1, 'usuals', 't') -> 'events') x
    where x ->> 'id' in (pg_temp.id('popup')::text, pg_temp.id('swap')::text)),
  0, 'Sam never gets his one-off or another group''s event');

-- 62 to 69: what changes when access does.
do $$ begin
  perform pg_temp.act_as(1);
  perform public.update_circle(pg_temp.id('climbers'), 'Climbers',
    array[pg_temp.person(2), pg_temp.person(3)]);
end $$;
select is(pg_temp.found(3, 'usuals', 'climbing', 'events') || '/' || pg_temp.found(3, 'usuals', 'wall', 'places'),
  'Climbing trip/The Taco Wall, 9 Rock Rd (1)', 'added to Climbers, Alex finds its event and place');
select is(pg_temp.found(3, 'usuals', 'secret', 'messages'), '',
  'but not Jordan''s message in its chat, while he blocks Jordan');
do $$ begin
  perform pg_temp.act_as(3);
  delete from public.blocks where blocker_id = auth.uid();
end $$;
select is(pg_temp.found(3, 'usuals', 'secret', 'messages'), 'secret taco plan', 'unblocked, he finds it');
do $$ begin
  perform pg_temp.act_as(1);
  perform public.delete_circle(pg_temp.id('climbers'));
end $$;
select is(pg_temp.found(1, 'usuals', 'climbing', 'events') || '/' || pg_temp.found(4, 'usuals', 'climbing', 'events'),
  'Climbing trip/', 'a deleted circle''s event is still found by its people only');
select is(pg_temp.unreadable(3, 'usuals', 't') + pg_temp.unreadable(4, 'usuals', 't'), 0,
  'and still nothing its reader can''t read');
do $$ begin
  perform pg_temp.act_as(2);
  perform public.delete_message(pg_temp.id('m5'));
end $$;
select is(pg_temp.found(1, 'usuals', 'sauce', 'messages'), '', 'a deleted message is no longer found');
do $$ begin
  perform pg_temp.act_as(4);
  perform public.leave_group(pg_temp.id('usuals'));
end $$;
select throws_ok(
  $$ select pg_temp.search(4, 'usuals', 'taco') $$,
  'RD006', 'not_a_member', 'Riley left The Usuals: RD006');
select is(pg_temp.found(1, 'usuals', 'salsa', 'messages'), 'who brings salsa',
  'what Riley wrote stays for the others to find');
reset role;

-- Part A2: search asks for Rounds+ --------------------------------------------
-- From here Riley has left The Usuals. Book Club is Taylor, Casey and Alex;
-- Alex is in The Usuals too, which keeps its pass throughout.

-- 71 to 74: what it is, still.
select ok(
  not has_function_privilege('anon', 'public.search_group(uuid, text)', 'execute')
  and not has_function_privilege('public', 'public.search_group(uuid, text)', 'execute')
  and has_function_privilege('authenticated', 'public.search_group(uuid, text)', 'execute'),
  'after Part A2: signed in may call it; signed out may not');
select is(
  (select p.prosecdef and p.proconfig = array['search_path=pg_catalog, pg_temp'] and p.provolatile = 's'
     from pg_proc p where p.oid = 'public.search_group(uuid, text)'::regprocedure),
  true, 'it still runs as its owner, reads only, and its one setting is its search_path');
select matches(obj_description('public.search_group(uuid, text)'::regprocedure, 'pg_proc'),
  'Rounds\+.*RD001 not_signed_in, RD006 not_a_member, RD105 plus_only',
  'its comment says it is for Rounds+ and lists RD105');
select is(public.group_has_plus(pg_temp.id('usuals')) and public.group_has_plus(pg_temp.id('book_club')),
  true, 'both groups had Rounds+ for every test above');

-- 75 to 86: a free group, one that never had a pass.
select pg_temp.pass('book_club');
set local role authenticated;
select is(public.group_has_plus(pg_temp.id('book_club')), false, 'Book Club has no pass now');
select throws_ok(
  $$ select pg_temp.search(7, 'book_club', 'taco') $$,
  'RD105', 'plus_only', 'free: Taylor, its owner, is refused with RD105');
select throws_ok(
  $$ select pg_temp.search(5, 'book_club', 'taco') $$,
  'RD105', 'plus_only', 'and Casey');
select throws_ok(
  $$ select pg_temp.search(3, 'book_club', 'taco') $$,
  'RD105', 'plus_only', 'and Alex, though his other group has Rounds+');
select is(pg_temp.found(3, 'usuals', 'taco', 'events'),
  'Beach day | Taco crawl [cancelled] | Climbing trip | Taco night | Taco poll [polling]',
  'Alex still searches The Usuals, which has it');
select is(
  pg_temp.answer(7, 'book_club', '') || ' / ' || pg_temp.answer(7, 'book_club', null)
    || ' / ' || pg_temp.answer(7, 'book_club', '?!')  || ' / ' || pg_temp.answer(7, 'book_club', 'zzzz'),
  'RD105 plus_only / RD105 plus_only / RD105 plus_only / RD105 plus_only',
  'whatever is asked: an empty query, none, only signs, or a word nothing has');
select is(pg_temp.answers('book_club', 'taco'),
  '1 RD006 not_a_member, 2 RD006 not_a_member, 3 RD105 plus_only, 4 RD006 not_a_member, '
    || '5 RD105 plus_only, 6 RD006 not_a_member, 7 RD105 plus_only',
  'all seven: its members hear RD105, everyone else RD006 as before');
select throws_ok(
  $$ select set_config('test.nowhere', gen_random_uuid()::text, true), pg_temp.search(1, 'nowhere', 'taco') $$,
  'RD006', 'not_a_member', 'no such group: RD006, never RD105');
select throws_ok(
  $$ select set_config('request.jwt.claims', '{"role": "authenticated"}', true),
            public.search_group(pg_temp.id('book_club'), 'taco') $$,
  'RD001', 'not_signed_in', 'no signed-in person: RD001 first');
set local role anon;
select throws_ok(
  $$ select public.search_group(pg_temp.id('book_club'), 'taco') $$,
  '42501', null, 'signed out: refused outright, as before');
reset role;
set local role authenticated;
select is(pg_temp.answers('usuals', 'taco'),
  '1 found 12, 2 found 12, 3 found 12, 4 RD006 not_a_member, 5 RD006 not_a_member, '
    || '6 RD006 not_a_member, 7 RD006 not_a_member',
  'The Usuals, with Rounds+: its members find, the rest hear RD006');
select is(
  (select string_agg(distinct pg_temp.answer(o.n, o.grp, 'taco'), ', ')
     from (values (1, 'book_club'), (2, 'book_club'), (4, 'book_club'), (6, 'book_club'),
                  (4, 'usuals'), (5, 'usuals'), (6, 'usuals'), (7, 'usuals')) o(n, grp)),
  'RD006 not_a_member',
  'someone outside hears the same of a group without Rounds+ and of one with it');

-- 87 to 90: on.
reset role;
select pg_temp.pass('book_club', 5, interval '30 days');
set local role authenticated;
select is(
  pg_temp.found(3, 'book_club', 'taco', 'events') || '/' || pg_temp.found(3, 'book_club', 'taco', 'messages')
    || '/' || pg_temp.found(3, 'book_club', 'taco', 'places'),
  'Taco book swap/taco themed snacks | taco cookbooks | taco chapter one/',
  'Rounds+ starts, bought by Casey: Alex finds Book Club''s at once, as before');
select is(pg_temp.answers('book_club', 'taco'),
  '1 RD006 not_a_member, 2 RD006 not_a_member, 3 found 4, 4 RD006 not_a_member, '
    || '5 found 4, 6 RD006 not_a_member, 7 found 4',
  'all seven: its members find, everyone else RD006');
select is(pg_temp.search(7, 'book_club', ''),
  '{"events": [], "messages": [], "places": [], "more": {"events": false, "messages": false, "places": false}}'::jsonb,
  'and an empty query finds nothing again, without an error');
select is(pg_temp.unreadable(3, 'book_club', 't') + pg_temp.unreadable(5, 'book_club', 't')
            + pg_temp.unreadable(7, 'book_club', 't'), 0,
  'still nothing its reader can''t read');

-- 91 to 97: Apple's days of grace count, while the buyer is in the group.
reset role;
select pg_temp.pass('book_club', 5, interval '-1 day', interval '15 days');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'found 4', 'in its days of grace: search answers');
select is(pg_temp.answer(5, 'book_club', 'page'), 'found 2', 'for its buyer too');
reset role;
select pg_temp.pass('book_club', 5, interval '-20 days', interval '-4 days');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'RD105 plus_only', 'past its days of grace: refused');
reset role;
select pg_temp.pass('book_club', 5, interval '-1 day', interval '15 days');
-- What deleting the buyer's account leaves of the pass: nobody's.
update public.group_passes set buyer_id = null where group_id = pg_temp.id('book_club');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'RD105 plus_only',
  'the buyer''s account is gone in the days of grace: they end, and search with them');
reset role;
select pg_temp.pass('book_club', 5, interval '-1 day', interval '15 days');
set local role authenticated;
do $$ begin
  perform pg_temp.act_as(5);
  perform public.leave_group(pg_temp.id('book_club'));
end $$;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'RD105 plus_only',
  'the buyer leaves in the days of grace: they end, and search with them');
select is(pg_temp.answer(5, 'book_club', 'taco'), 'RD006 not_a_member', 'and Casey, gone, hears RD006');
select is(pg_temp.answer(3, 'usuals', 'salsa'), 'found 1', 'The Usuals is untouched');

-- 98 to 102: ended.
reset role;
select pg_temp.pass('book_club', 7, interval '-1 day');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'RD105 plus_only', 'the pass ended a day ago: refused');
select is(pg_temp.answer(3, 'book_club', 'taco'), 'RD105 plus_only', 'for every member');
reset role;
select pg_temp.pass('book_club', 7, interval '-1 second');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'RD105 plus_only', 'a second ago: refused');
reset role;
select pg_temp.pass('book_club', 7, interval '1 second');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'found 4', 'a second to go: answered');
reset role;
select pg_temp.pass('book_club', 7, interval '-400 days');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'RD105 plus_only', 'ended long ago: refused');

-- 103 to 105: refunded.
reset role;
select pg_temp.pass('book_club', 7, interval '30 days', null, interval '-1 hour');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'RD105 plus_only',
  'refunded with a month still to run: refused');
reset role;
select pg_temp.pass('book_club', 7, interval '-1 day', interval '15 days', interval '-1 hour');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'RD105 plus_only', 'refunded in its days of grace: refused');
select is(pg_temp.answer(3, 'usuals', 'salsa'), 'found 1', 'The Usuals is untouched');

-- 106 to 108: another group's pass is never this group's.
reset role;
select pg_temp.pass('book_club');
-- A group has one test pass at most, so this second one is as Apple signs
-- them.
insert into public.group_passes
  (group_id, buyer_id, environment, plan, expires_at, renews,
   original_transaction_id, slot, apple_expires_at, apple_signed_at)
values (pg_temp.id('usuals'), pg_temp.person(7), 'production', 'monthly', now() + interval '30 days', true,
        'T-search-1', 1, now() + interval '30 days', now());
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'RD105 plus_only',
  'Taylor buys The Usuals a pass: Book Club, her own group, is still refused');
select is(pg_temp.answer(3, 'book_club', 'taco'), 'RD105 plus_only',
  'Alex, in a group with two passes, is refused in the one with none');
select is(pg_temp.answer(7, 'usuals', 'taco'), 'RD006 not_a_member',
  'and buying a group a pass doesn''t let Taylor search it');

-- 109 to 111: a test pass counts only where the test switch is on, a pass
-- Apple signed counts anywhere, and search comes back the moment a pass
-- does.
reset role;
select pg_temp.pass('book_club', 7, interval '30 days');
update public.app_config set value = 'false' where key = 'plus_test_switch';
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco') || ' / ' || pg_temp.answer(1, 'usuals', 'taco'),
  'RD105 plus_only / found 12',
  'the test switch off: Book Club''s test pass is no pass; The Usuals has one Apple signed');
reset role;
update public.app_config set value = 'true' where key = 'plus_test_switch';
set local role authenticated;
select is(pg_temp.answer(7, 'book_club', 'taco'), 'found 4', 'on again: Book Club searches at once');
select is(pg_temp.found(1, 'usuals', 'salsa', 'messages'), 'who brings salsa', 'and The Usuals');
reset role;

select * from finish();
rollback;
