-- Chat piece 2 (chat-2): the fixes from the /rls-audit of Part A
-- (migration 20261213233320_chat_2_audit_fixes).
--
-- The Usuals: Sam (1, owner), Jordan (2), Alex (3), Morgan (6).
--   Jordan and Alex are a circle, "Planners".
--   Alex blocks Morgan.
-- Book Club:  Riley (4, owner); Sam and Morgan join it later.
-- Signed out: person 0.
--
--   1. A circle's event made from a headcount puts nothing in the crew chat,
--      so its title never reaches Sam, who is outside the circle.
--   2. A grey line by someone the reader blocked is hidden.
--   3. resolve_report's fallback group is the one the reporter joined first.
--   4. A reaction on a crew message isn't pushed to someone who muted the
--      whole group.
--   5. A reply to a poll line or a card whose asker the caller blocked is
--      refused (RD062).
begin;
create extension if not exists pgtap with schema extensions;
select plan(37);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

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

do $$ begin
  perform pg_temp.become(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.party', public.create_event(
    current_setting('test.usuals')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 16:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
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
  foreach i in array array[1, 6] loop
    perform pg_temp.become(i);
    perform public.join_group(current_setting('test.book_code'));
    reset role;
  end loop;
  perform pg_temp.become(2);
  perform set_config('test.planners', public.create_circle(
    current_setting('test.usuals')::uuid, 'Planners', array[pg_temp.person(3)])::text, true);
  reset role;
end $$;


-- 1. A circle's event from a headcount ------------------------------------------

select pg_temp.keep(2, 'secret_hc', format(
  $$ select (public.ask_headcount(%L, gen_random_uuid(), 'Free Saturday?')).data ->> 'headcount_id' $$,
  pg_temp.t('usuals')));
select pg_temp.run(2, format($$ select (public.answer_headcount(%L, 'in')).answer $$, pg_temp.t('secret_hc')));
select pg_temp.run(3, format($$ select (public.answer_headcount(%L, 'in')).answer $$, pg_temp.t('secret_hc')));
select pg_temp.keep(2, 'secret_event', format(
  $$ select public.headcount_to_event(%L, 'Surprise party for Sam',
       event_starts_on => '2030-08-01', event_circle_id => %L) $$,
  pg_temp.t('secret_hc'), pg_temp.t('planners')));

select is(
  (select e.circle_id from public.events e where e.id = pg_temp.t('secret_event')),
  pg_temp.t('planners'),
  'Jordan makes the headcount an event for the Planners circle');
select is(
  (select count(*)::int from public.group_messages m
    where m.data ->> 'headcount_id' = pg_temp.t('secret_hc')::text
      and m.kind in ('system', 'event')),
  0, 'a circle''s event puts no grey line and no event card in the crew chat');
select is(
  (select count(*)::int from public.group_messages m
    where m.data::text like '%Surprise%' or m.body like '%Surprise%'),
  0, 'the crew chat holds the circle event''s title nowhere');
select ok(
  (select h.closed_at is not null and h.event_id = pg_temp.t('secret_event')
     from public.headcounts h where h.id = pg_temp.t('secret_hc')),
  'the headcount is still closed and still names the event');
select is(
  (select count(*)::int from public.rsvps r
    where r.event_id = pg_temp.t('secret_event') and r.response = 'going'
      and r.user_id = pg_temp.person(3)),
  1, 'Alex, who answered In and is in the circle, is marked Going');

select is(pg_temp.seen(1, format(
  $$ select 1 from public.group_messages m
      where m.group_id = %L and (m.data::text like '%%Surprise%%' or m.body like '%%Surprise%%') $$,
  pg_temp.t('usuals'))), 0,
  'Sam, outside the circle, reads the title in no crew message');
select is(pg_temp.run(1, format(
  $$ select coalesce(s.last_message_data::text, '') like '%%Surprise%%'
       from public.group_chat_summary(%L) s $$, pg_temp.t('usuals'))), 'false',
  'Sam''s crew chat summary doesn''t carry the title');
select is(pg_temp.run(1, format(
  $$ select concat_ws('|', h.closed_at is not null, h.event_id = %L)
       from public.headcounts h where h.id = %L $$,
  pg_temp.t('secret_event'), pg_temp.t('secret_hc'))), 't|t',
  'Sam reads the headcount as closed, naming the event');
select is(pg_temp.seen(1, format('select 1 from public.events e where e.id = %L', pg_temp.t('secret_event'))), 0,
  'Sam can''t read the event the headcount names');
select is(
  (select count(*)::int from public.notifications n
    where n.user_id = pg_temp.person(1) and n.data::text like '%Surprise%'),
  0, 'Sam gets no bell row or push with the title');
select is(pg_temp.seen(6, format(
  $$ select 1 from public.group_messages m where m.data::text like '%%Surprise%%' $$)), 0,
  'Morgan, outside the circle, reads the title in no crew message');
select is(pg_temp.seen(4, format(
  $$ select 1 from public.group_messages m where m.data::text like '%%Surprise%%' $$)), 0,
  'Riley, outside the group, reads the title in no crew message');
select is(pg_temp.seen(2, format(
  $$ select 1 from public.group_messages m where m.data::text like '%%Surprise%%' $$)), 0,
  'Jordan, who made it, finds no crew line with the title either: there is none');
select is(pg_temp.seen(3, format('select 1 from public.events e where e.id = %L', pg_temp.t('secret_event'))), 1,
  'Alex, in the circle, reads the event');
select pg_temp.become(0);
select throws_ok($$ select count(*) from public.group_messages $$, '42501', null,
  'signed out: reading the crew chat is refused');
reset role;

-- A group-wide event from a headcount still gets its line and card.
select pg_temp.keep(1, 'open_hc', format(
  $$ select (public.ask_headcount(%L, gen_random_uuid(), 'Lake day?')).data ->> 'headcount_id' $$,
  pg_temp.t('usuals')));
select pg_temp.run(1, format($$ select (public.answer_headcount(%L, 'in')).answer $$, pg_temp.t('open_hc')));


-- 2. A grey line by someone the reader blocked ------------------------------------

do $$ begin
  perform pg_temp.become(3);
  insert into public.blocks (blocker_id, blocked_id) values (auth.uid(), pg_temp.person(6));
  reset role;
end $$;

select pg_temp.keep(6, 'open_event', format(
  $$ select public.headcount_to_event(%L, 'Lake day', event_starts_on => '2030-07-04') $$,
  pg_temp.t('open_hc')));
select is(
  (select count(*)::int from public.group_messages m
    where m.data ->> 'headcount_id' = pg_temp.t('open_hc')::text and m.kind in ('system', 'event')),
  2, 'a group-wide event still gets its grey line and its event card');
select is(
  (select m.data ->> 'actor_id' from public.group_messages m
    where m.data ->> 'headcount_id' = pg_temp.t('open_hc')::text and m.kind = 'system'),
  pg_temp.person(6)::text, 'the grey line has no user_id but names Morgan as data.actor_id');
select is(pg_temp.seen(1, format(
  $$ select 1 from public.group_messages m where m.kind = 'system' and m.data ->> 'headcount_id' = %L $$,
  pg_temp.t('open_hc'))), 1,
  'Sam reads the grey line');
select is(pg_temp.seen(3, format(
  $$ select 1 from public.group_messages m where m.kind = 'system' and m.data ->> 'headcount_id' = %L $$,
  pg_temp.t('open_hc'))), 0,
  'Alex, who blocked Morgan, doesn''t read Morgan''s grey line');
select is(pg_temp.seen(3, format(
  $$ select 1 from public.group_messages m where m.kind = 'event' and m.data ->> 'headcount_id' = %L $$,
  pg_temp.t('open_hc'))), 0,
  'nor Morgan''s event card');
select is(pg_temp.run(3, format(
  $$ select coalesce(s.last_message_data::text, '') like '%%Lake day%%'
       from public.group_chat_summary(%L) s $$, pg_temp.t('usuals'))), 'false',
  'Alex''s crew chat summary doesn''t show the hidden line');
select is(pg_temp.seen(6, format(
  $$ select 1 from public.group_messages m where m.kind = 'system' and m.data ->> 'headcount_id' = %L $$,
  pg_temp.t('open_hc'))), 1,
  'Morgan, whom Alex blocked, reads the line as before: a block is one way');
select is(pg_temp.seen(4, format(
  $$ select 1 from public.group_messages m where m.data ->> 'headcount_id' = %L $$,
  pg_temp.t('open_hc'))), 0,
  'Riley, outside the group, reads neither');


-- 4. A crew reaction to someone who muted the group ---------------------------------

select pg_temp.keep(2, 'jordan_msg', format(
  $$ select (public.send_group_message(%L, gen_random_uuid(), 'Who''s driving?')).id $$, pg_temp.t('usuals')));
select pg_temp.keep(6, 'morgan_msg', format(
  $$ select (public.send_group_message(%L, gen_random_uuid(), 'I can drive')).id $$, pg_temp.t('usuals')));
select pg_temp.run(6, format('select public.set_group_muted(%L, true)', pg_temp.t('usuals')));
select pg_temp.run(1, format($$ select (public.react_to_group_message(%L, 'like')).id $$, pg_temp.t('jordan_msg')));
select pg_temp.run(1, format($$ select (public.react_to_group_message(%L, 'like')).id $$, pg_temp.t('morgan_msg')));

select is(
  (select count(*)::int from public.notifications n
    where n.kind = 'chat_reaction' and n.user_id = pg_temp.person(2)
      and n.data ->> 'message_id' = pg_temp.t('jordan_msg')::text),
  1, 'Jordan gets the reaction to his crew message');
select is(
  (select count(*)::int from public.notifications n
    where n.kind = 'chat_reaction' and n.user_id = pg_temp.person(6)),
  0, 'Morgan, who muted the whole group, gets no reaction push for a crew message');
select pg_temp.run(6, format('select public.set_group_muted(%L, false)', pg_temp.t('usuals')));
select pg_temp.run(2, format($$ select (public.react_to_group_message(%L, 'love')).id $$, pg_temp.t('morgan_msg')));
select is(
  (select count(*)::int from public.notifications n
    where n.kind = 'chat_reaction' and n.user_id = pg_temp.person(6)),
  1, 'unmuted, Morgan gets the next one, Jordan''s');


-- 5. A reply to a blocked asker's poll or card ----------------------------------------

select pg_temp.keep(6, 'event_poll_line', format(
  $$ select (public.start_chat_poll(gen_random_uuid(), 'Pie or cake?', array['Pie', 'Cake'],
       event_id => %L)).event_message_id $$, pg_temp.t('party')));
select pg_temp.keep(6, 'crew_poll_card', format(
  $$ select (public.start_chat_poll(gen_random_uuid(), 'Which beach?', array['North', 'South'],
       group_id => %L)).group_message_id $$, pg_temp.t('usuals')));
select pg_temp.keep(6, 'crew_hc_card', format(
  $$ select (public.ask_headcount(%L, gen_random_uuid(), 'Camping?')).id $$, pg_temp.t('usuals')));

select is(
  (select m.user_id from public.event_messages m where m.id = pg_temp.t('event_poll_line')),
  null::uuid, 'the event chat''s poll line has no user_id');

select pg_temp.become(3);
select throws_ok(format(
  $$ select public.send_message(%L, gen_random_uuid(), 'Pie!', %L) $$,
  pg_temp.t('party'), pg_temp.t('event_poll_line')),
  'RD062', 'bad_reply',
  'Alex can''t reply to the poll line of Morgan, whom he blocked');
select throws_ok(format(
  $$ select public.send_group_message(%L, gen_random_uuid(), 'North', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('crew_poll_card')),
  'RD062', 'bad_reply',
  'nor to Morgan''s poll card in the crew chat');
select throws_ok(format(
  $$ select public.send_group_message(%L, gen_random_uuid(), 'Maybe', %L) $$,
  pg_temp.t('usuals'), pg_temp.t('crew_hc_card')),
  'RD062', 'bad_reply',
  'nor to Morgan''s headcount card');
reset role;

select is(pg_temp.run(1, format(
  $$ select (public.send_message(%L, gen_random_uuid(), 'Pie!', %L)).reply_to_id $$,
  pg_temp.t('party'), pg_temp.t('event_poll_line'))), pg_temp.t('event_poll_line')::text,
  'Sam, who blocked nobody, replies to the poll line');
select is(pg_temp.run(1, format(
  $$ select (public.send_group_message(%L, gen_random_uuid(), 'Sure', %L)).reply_to_id $$,
  pg_temp.t('usuals'), pg_temp.t('crew_hc_card'))), pg_temp.t('crew_hc_card')::text,
  'and to the headcount card');
select is(pg_temp.run(6, format(
  $$ select (public.send_message(%L, gen_random_uuid(), 'Vote!', %L)).reply_to_id $$,
  pg_temp.t('party'), pg_temp.t('event_poll_line'))), pg_temp.t('event_poll_line')::text,
  'Morgan, whom Alex blocked, replies to his own poll line: a block is one way');


-- 3. resolve_report's fallback group -----------------------------------------------

-- Sam joined Book Club after The Usuals; this puts it first.
update public.memberships m
   set joined_at = '2020-01-01 00:00+00'
 where m.group_id = pg_temp.t('book') and m.user_id = pg_temp.person(1);

select pg_temp.keep(1, 'morgan_report', format(
  'select public.report_group_message(%L)', pg_temp.t('morgan_msg')));
select pg_temp.run(6, format('select public.delete_group_message(%L)', pg_temp.t('morgan_msg')));
select is(
  (select r.message_id from public.reports r where r.id = pg_temp.t('morgan_report')),
  null::uuid, 'Morgan deletes the reported message, so the report names none');

select lives_ok(format($$ select public.resolve_report(%L, 'remove_member') $$, pg_temp.t('morgan_report')),
  'the report is resolved by removing Morgan');
select ok(
  (select m.left_at is not null from public.memberships m
    where m.group_id = pg_temp.t('book') and m.user_id = pg_temp.person(6)),
  'Morgan is removed from Book Club, the group Sam joined first');
select ok(
  (select m.left_at is null from public.memberships m
    where m.group_id = pg_temp.t('usuals') and m.user_id = pg_temp.person(6)),
  'and stays in The Usuals');

select * from finish();
rollback;
