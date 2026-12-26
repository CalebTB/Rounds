-- Act from a notification, piece 1 (act-1), Part A: answer_from_push, the
-- one function a button on a notification calls, and the version setting
-- send-push reads.
--
-- The Usuals: Sam (1, owner), Jordan (2), Casey (5), Morgan (6).
--   Morgan answers Game night, then leaves the group.
--   Casey has blocked Jordan.
-- Book Club: Riley (4). Alex (3) has a profile and no group. Taylor (7) has
-- signed in and has no profile. Signed out: person 0.
-- The Usuals' plans, all Sam's: Game night (to come), Old dinner (over),
-- Ski trip (cancelled), Lake day (a date poll still picking its day) and
-- Planning call (for the circle of Sam and Jordan).
-- The Usuals' headcounts: Sam's "Lake on Saturday?" (open), "Movie night?"
-- (closed) and "Tacos Tuesday?" (became a plan); Jordan's "Pickup game?".
--
-- Done when (act-1), the server's half: the answer shows for everyone else
-- as if made in the app; a wrong tap can be changed as today. Builds 5: an
-- answer to a cancelled or past plan says so and changes nothing.
-- The buttons themselves, and a phone on 1.6 getting the plain
-- notification, are send-push's (its buttons tests).
begin;
create extension if not exists pgtap with schema extensions;
select plan(93);

-- Setup -----------------------------------------------------------------------

-- Taylor has an account and no profile; the six below get theirs here.
insert into auth.users (id)
select '00000000-0000-4000-8000-000000000007'
 where not exists (select 1 from auth.users where id = '00000000-0000-4000-8000-000000000007');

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

-- Runs query as test person n; returns 'ok', or the error as 'SQLSTATE message'.
create function pg_temp.fails(n integer, query text)
returns text
language plpgsql
as $$
declare
  answer text := 'ok';
begin
  perform pg_temp.become(n);
  begin
    execute query;
  exception when others then
    answer := sqlstate || ' ' || sqlerrm;
  end;
  reset role;
  return answer;
end;
$$;

-- Person n presses a button on a notification about plan test.<name>.
create function pg_temp.press_plan(n integer, name text, answer text)
returns jsonb
language sql
as $$
  select pg_temp.run(n, format('select public.answer_from_push(%L, %L, event_id => %L)',
                               answer, pg_temp.person(n), pg_temp.t(name)))::jsonb;
$$;

-- Person n presses a button on a notification about headcount test.<name>.
create function pg_temp.press_card(n integer, name text, answer text)
returns jsonb
language sql
as $$
  select pg_temp.run(n, format('select public.answer_from_push(%L, %L, headcount_id => %L)',
                               answer, pg_temp.person(n), pg_temp.t(name)))::jsonb;
$$;

-- Person n's answer to plan test.<name>, or 'none'.
create function pg_temp.plan_answer(n integer, name text)
returns text
language sql
as $$
  select coalesce((select r.response from public.rsvps r
                    where r.event_id = pg_temp.t(name) and r.user_id = pg_temp.person(n)), 'none');
$$;

-- Person n's answer to headcount test.<name>, or 'none'.
create function pg_temp.card_answer(n integer, name text)
returns text
language sql
as $$
  select coalesce((select a.answer from public.headcount_answers a
                    where a.headcount_id = pg_temp.t(name) and a.user_id = pg_temp.person(n)), 'none');
$$;

-- Asks a headcount as person n in The Usuals; keeps its id as test.<name>.
create function pg_temp.ask(n integer, name text, question text)
returns void
language plpgsql
as $$
declare
  card text;
begin
  card := pg_temp.run(n, format(
    'select (public.ask_headcount(%L, gen_random_uuid(), %L)).id', pg_temp.t('usuals'), question));
  perform set_config('test.' || name,
    (select h.id::text from public.headcounts h where h.message_id = card::uuid), true);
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
  foreach i in array array[2, 5, 6] loop
    perform pg_temp.become(i);
    perform public.join_group(current_setting('test.code'));
    reset role;
  end loop;
  perform pg_temp.become(4);
  perform set_config('test.book', public.start_group('Book Club')::text, true);
  reset role;
  perform pg_temp.become(5);
  insert into public.blocks (blocker_id, blocked_id) values (auth.uid(), pg_temp.person(2));
  reset role;
end $$;
do $$ begin
  perform pg_temp.become(1);
  perform set_config('test.game_night', public.create_event(
    pg_temp.t('usuals'), 'Game night', event_starts_on => '2099-06-05')::text, true);
  perform set_config('test.old_dinner', public.create_event(
    pg_temp.t('usuals'), 'Old dinner', event_starts_on => '2099-06-06')::text, true);
  perform set_config('test.ski_trip', public.create_event(
    pg_temp.t('usuals'), 'Ski trip', event_starts_on => '2099-06-07')::text, true);
  perform public.cancel_event(pg_temp.t('ski_trip'));
  perform set_config('test.lake_day', public.create_poll(
    pg_temp.t('usuals'), gen_random_uuid(), 'Lake day',
    array[current_date + 3, current_date + 4], null, 'America/Chicago', null, null, null)::text, true);
  perform set_config('test.circle', public.create_circle(
    pg_temp.t('usuals'), 'Planners', array[pg_temp.person(2)])::text, true);
  perform set_config('test.planning_call', public.create_event(
    pg_temp.t('usuals'), 'Planning call', event_starts_on => '2099-06-08',
    event_circle_id => pg_temp.t('circle'))::text, true);
  reset role;
end $$;

-- Old dinner is over: its day is moved back as the owner, and the database
-- works out its end.
update public.events set starts_on = '2020-01-05' where id = pg_temp.t('old_dinner');

select pg_temp.ask(1, 'lake', 'Lake on Saturday?');
select pg_temp.ask(1, 'movie', 'Movie night?');
select pg_temp.ask(1, 'tacos', 'Tacos Tuesday?');
select pg_temp.ask(2, 'pickup', 'Pickup game?');
select pg_temp.run(1, format('select (public.close_headcount(%L)).id', pg_temp.t('movie')));
select pg_temp.run(1, format('select (public.answer_headcount(%L, %L)).id', pg_temp.t('tacos'), 'in'));
select set_config('test.tacos_plan', pg_temp.run(1, format(
  'select public.headcount_to_event(%L, %L, event_starts_on => %L)',
  pg_temp.t('tacos'), 'Tacos Tuesday', '2099-06-09')), true);

-- Morgan answers Game night in the app, then leaves.
select pg_temp.run(6, format(
  'insert into public.rsvps (event_id, user_id, response) values (%L, %L, %L) returning response',
  pg_temp.t('game_night'), pg_temp.person(6), 'maybe'));
select pg_temp.run(6, format('select public.leave_group(%L)', pg_temp.t('usuals')));


-- The function and the setting ---------------------------------------------------

select is(
  (select p.prosecdef from pg_proc p where p.oid = 'public.answer_from_push(text, uuid, uuid, uuid)'::regprocedure),
  false, 'answer_from_push runs as the caller, so the access rules already there apply to it');
select is(
  (select p.proconfig from pg_proc p where p.oid = 'public.answer_from_push(text, uuid, uuid, uuid)'::regprocedure),
  array['search_path=pg_catalog, pg_temp'], 'it pins search_path to pg_catalog, with pg_temp last');
select function_privs_are('public', 'answer_from_push', array['text', 'uuid', 'uuid', 'uuid'], 'authenticated',
  array['EXECUTE'], 'signed in: may run answer_from_push');
select function_privs_are('public', 'answer_from_push', array['text', 'uuid', 'uuid', 'uuid'], 'anon',
  array[]::text[], 'signed out: may not');
select function_privs_are('public', 'answer_from_push', array['text', 'uuid', 'uuid', 'uuid'], 'public',
  array[]::text[], 'nor anyone by default');
select is(
  (select value #>> '{}' from public.app_config where key = 'push_buttons_min_app_version'),
  '2.0.0', 'buttons go to phones on 2.0.0 or later (push_buttons_min_app_version), read by send-push');
select ok(
  obj_description('public.app_config'::regclass) like '%push_buttons_min_app_version%'
  and obj_description('public.app_config'::regclass) like '% Readable without signing in.',
  'app_config''s comment lists the new key and keeps its last sentence');
select has_trigger('public', 'rsvps', 'rsvps_cancelled_event_closed',
  'rsvps still refuses an answer to a cancelled plan itself, which answer_from_push relies on in a race');
select is(
  (select conname::text from pg_constraint
    where conrelid = 'public.rsvps'::regclass and contype = 'p'),
  'rsvps_pkey', 'rsvps'' key is the constraint answer_from_push names');


-- A plan: saved as if made in the app ----------------------------------------------

select is(pg_temp.plan_answer(2, 'game_night'), 'none', 'Jordan hasn''t answered Game night');
select is(
  pg_temp.press_plan(2, 'game_night', 'going'),
  '{"outcome": "saved", "answer": "going", "title": "Game night"}'::jsonb,
  'Jordan presses Going: saved, with the plan''s name for the confirmation');
select is(pg_temp.plan_answer(2, 'game_night'), 'going', 'his answer is Going');
select is(
  pg_temp.run(5, format('select response from public.rsvps where event_id = %L and user_id = %L',
                        pg_temp.t('game_night'), pg_temp.person(2))),
  'going', 'Done when: Casey reads it like any answer made in the app');
select is(
  pg_temp.press_plan(2, 'game_night', 'no'),
  '{"outcome": "saved", "answer": "no", "title": "Game night"}'::jsonb,
  'Jordan presses Can''t on the same notification: saved');
select is(pg_temp.plan_answer(2, 'game_night'), 'no', 'his answer changed, in the one row');
select is(
  pg_temp.run(2, format(
    'with changed as (update public.rsvps set response = %L where event_id = %L and user_id = %L returning response) select response from changed',
    'maybe', pg_temp.t('game_night'), pg_temp.person(2))),
  'maybe', 'Done when: a wrong tap can be changed in the app as today');
select is(
  pg_temp.press_plan(1, 'game_night', 'maybe'),
  '{"outcome": "saved", "answer": "maybe", "title": "Game night"}'::jsonb,
  'Sam, the host and Going since he made it, presses Maybe: saved');
select is(pg_temp.plan_answer(1, 'game_night'), 'maybe', 'the host''s answer changed');
select is(pg_temp.plan_answer(2, 'game_night'), 'maybe', 'and nobody else''s did');

-- Pressing the answer already held writes nothing.
select pg_temp.press_plan(2, 'game_night', 'going');
do $$ begin
  perform set_config('test.before_at', (
    select r.updated_at::text from public.rsvps r
     where r.event_id = pg_temp.t('game_night') and r.user_id = pg_temp.person(2)), true);
  perform set_config('test.before_count', (
    select count(*)::text from public.rate_counts c
     where c.user_id = pg_temp.person(2) and c.kind = 'answers'), true);
end $$;
select is(
  pg_temp.press_plan(2, 'game_night', 'going'),
  '{"outcome": "saved", "answer": "going", "title": "Game night"}'::jsonb,
  'Jordan presses Going when he is Going: still saved');
select is(
  (select r.updated_at::text from public.rsvps r
    where r.event_id = pg_temp.t('game_night') and r.user_id = pg_temp.person(2)),
  current_setting('test.before_at'), 'the row isn''t written again');
select is(
  (select count(*)::text from public.rate_counts c
    where c.user_id = pg_temp.person(2) and c.kind = 'answers'),
  current_setting('test.before_count'), 'and it isn''t counted as another answer');

-- Guests follow the answer as they do in the app.
select pg_temp.run(2, format(
  'with changed as (update public.rsvps set plus_ones = 2 where event_id = %L and user_id = %L returning plus_ones) select plus_ones from changed',
  pg_temp.t('game_night'), pg_temp.person(2)));
select pg_temp.press_plan(2, 'game_night', 'going');
select is(
  (select r.plus_ones from public.rsvps r
    where r.event_id = pg_temp.t('game_night') and r.user_id = pg_temp.person(2)),
  2, 'Going again keeps the guests Jordan added in the app');
select pg_temp.press_plan(2, 'game_night', 'maybe');
select is(
  (select r.plus_ones from public.rsvps r
    where r.event_id = pg_temp.t('game_night') and r.user_id = pg_temp.person(2)),
  0, 'Maybe drops them, as it does in the app');


-- Old buttons are harmless (Builds 5) ----------------------------------------------

select is(
  pg_temp.press_plan(2, 'ski_trip', 'going'),
  '{"outcome": "cancelled", "title": "Ski trip"}'::jsonb,
  'a cancelled plan says so');
select is(pg_temp.plan_answer(2, 'ski_trip'), 'none', 'and nothing is saved');
select is(pg_temp.plan_answer(1, 'ski_trip'), 'going', 'the host''s answer to it is as it was');
select is(
  pg_temp.press_plan(1, 'ski_trip', 'no'),
  '{"outcome": "cancelled", "title": "Ski trip"}'::jsonb,
  'its host is told the same');
select is(pg_temp.plan_answer(1, 'ski_trip'), 'going', 'and his answer stays');
select ok(
  (select e.ends_at <= now() from public.events e where e.id = pg_temp.t('old_dinner')),
  'Old dinner is over');
select is(
  pg_temp.press_plan(2, 'old_dinner', 'going'),
  '{"outcome": "past", "title": "Old dinner"}'::jsonb,
  'a plan that is over says so');
select is(pg_temp.plan_answer(2, 'old_dinner'), 'none', 'and nothing is saved');
select is(
  pg_temp.press_plan(1, 'old_dinner', 'no'),
  '{"outcome": "past", "title": "Old dinner"}'::jsonb,
  'someone who answered it is told the same');
select is(pg_temp.plan_answer(1, 'old_dinner'), 'going', 'and their answer stays');
select is(
  pg_temp.fails(2, format('select public.answer_from_push(%L, %L, event_id => %L)', 'going', pg_temp.person(2), pg_temp.t('lake_day'))),
  'RD018 event_polling', 'a date poll still picking its day takes no answer, as in the app');
select is(pg_temp.plan_answer(2, 'lake_day'), 'none', 'and nothing is saved');


-- Who may answer: only someone the plan reaches, only for themselves ----------------

select is(
  pg_temp.press_plan(2, 'planning_call', 'going'),
  '{"outcome": "saved", "answer": "going", "title": "Planning call"}'::jsonb,
  'Jordan, in the plan''s circle, answers it');
select is(
  pg_temp.press_plan(5, 'planning_call', 'going'), '{"outcome": "gone"}'::jsonb,
  'Casey, in the group and outside the circle: gone, with no name');
select is(pg_temp.plan_answer(5, 'planning_call'), 'none', 'and nothing is saved');
select is(
  pg_temp.press_plan(4, 'game_night', 'going'), '{"outcome": "gone"}'::jsonb,
  'Riley, in another group: gone, with no name');
select is(
  pg_temp.press_plan(3, 'game_night', 'going'), '{"outcome": "gone"}'::jsonb,
  'Alex, in no group: gone');
select is(
  pg_temp.press_plan(7, 'game_night', 'going'), '{"outcome": "gone"}'::jsonb,
  'Taylor, with no profile: gone');
select is(
  pg_temp.press_plan(6, 'game_night', 'going'), '{"outcome": "gone"}'::jsonb,
  'Morgan, who left the group with a notification still on her phone: gone');
select is(pg_temp.plan_answer(6, 'game_night'), 'maybe', 'and the answer she left behind is as it was');
select is(
  pg_temp.run(2, format('select public.answer_from_push(%L, %L, event_id => %L)', 'going', pg_temp.person(2), gen_random_uuid()))::jsonb,
  '{"outcome": "gone"}'::jsonb, 'a plan that doesn''t exist reads the same as one out of reach');
select is(
  (select count(*)::int from public.rsvps r where r.event_id = pg_temp.t('game_night')),
  3, 'Game night has Sam''s, Jordan''s and Morgan''s answers and no one else''s');
select is(
  pg_temp.fails(0, format('select public.answer_from_push(%L, %L, event_id => %L)', 'going', pg_temp.person(2), pg_temp.t('game_night'))),
  '42501 permission denied for function answer_from_push', 'signed out: refused');
do $$ begin
  perform set_config('request.jwt.claims', '{"role": "authenticated"}', true);
  set local role authenticated;
  begin
    perform public.answer_from_push('going', pg_temp.person(2), event_id => pg_temp.t('game_night'));
    perform set_config('test.no_sub', 'ok', true);
  exception when others then
    perform set_config('test.no_sub', sqlstate || ' ' || sqlerrm, true);
  end;
  reset role;
end $$;
select is(current_setting('test.no_sub'), 'RD001 not_signed_in', 'a sign-in that names nobody: refused');


-- Only for the person the notification was sent to ---------------------------------

-- Sam's notification is still on a phone Jordan has since signed in on.
select is(
  pg_temp.run(2, format('select public.answer_from_push(%L, %L, event_id => %L)',
                        'no', pg_temp.person(1), pg_temp.t('game_night')))::jsonb,
  '{"outcome": "other_account"}'::jsonb,
  'Jordan presses a button on a notification sent to Sam: it says so, with no name');
select is(pg_temp.plan_answer(2, 'game_night'), 'maybe', 'Jordan''s own answer is as it was');
select is(pg_temp.plan_answer(1, 'game_night'), 'maybe', 'and so is Sam''s');
select is(
  pg_temp.run(2, format('select public.answer_from_push(%L, %L, headcount_id => %L)',
                        'in', pg_temp.person(1), pg_temp.t('lake')))::jsonb,
  '{"outcome": "other_account"}'::jsonb, 'a headcount''s button the same');
select is(pg_temp.card_answer(2, 'lake'), 'none', 'and nothing is saved');
select is(
  pg_temp.run(4, format('select public.answer_from_push(%L, %L, event_id => %L)',
                        'going', pg_temp.person(2), pg_temp.t('game_night')))::jsonb,
  '{"outcome": "other_account"}'::jsonb,
  'naming a member as who it was sent to gets someone outside the group nothing');
select is(
  pg_temp.fails(2, format('select public.answer_from_push(%L, null, event_id => %L)', 'going', pg_temp.t('game_night'))),
  '23514 answer_from_push needs sent_to, the user_id of the push', 'a press that doesn''t say who it was sent to is refused');
select is(
  (select count(*)::int from public.rsvps r where r.event_id = pg_temp.t('game_night')),
  3, 'Game night still has three answers');

-- What a button can't have sent ---------------------------------------------------

select is(
  pg_temp.fails(2, format('select public.answer_from_push(%L, %L, event_id => %L)', 'in', pg_temp.person(2), pg_temp.t('game_night'))),
  '23514 a plan is answered going, maybe or no', 'a plan doesn''t take a headcount''s answer');
select is(
  pg_temp.fails(2, format('select public.answer_from_push(null, %L, event_id => %L)', pg_temp.person(2), pg_temp.t('game_night'))),
  '23514 a plan is answered going, maybe or no', 'or no answer: a button never takes an answer back');
select is(
  pg_temp.fails(2, format('select public.answer_from_push(%L, %L, headcount_id => %L)', 'going', pg_temp.person(2), pg_temp.t('lake'))),
  '23514 a headcount is answered in, maybe or out', 'a headcount doesn''t take a plan''s answer');
select is(
  pg_temp.fails(2, format('select public.answer_from_push(null, %L, headcount_id => %L)', pg_temp.person(2), pg_temp.t('lake'))),
  '23514 a headcount is answered in, maybe or out', 'or no answer, which would take theirs back');
select is(
  pg_temp.fails(2, format('select public.answer_from_push(%L, %L, %L, %L)', 'going', pg_temp.person(2), pg_temp.t('game_night'), pg_temp.t('lake'))),
  '23514 answer_from_push takes an event_id or a headcount_id, and not both', 'a plan and a headcount at once: refused');
select is(
  pg_temp.fails(2, format('select public.answer_from_push(%L, %L)', 'going', pg_temp.person(2))),
  '23514 answer_from_push takes an event_id or a headcount_id, and not both', 'neither: refused');
select is(pg_temp.plan_answer(2, 'game_night'), 'maybe', 'none of those changed Jordan''s answer');
select is(pg_temp.card_answer(2, 'lake'), 'none', 'or gave him one to the headcount');


-- Who's free ----------------------------------------------------------------------

select is(
  pg_temp.press_card(2, 'lake', 'in'),
  '{"outcome": "saved", "answer": "in", "title": "Lake on Saturday?"}'::jsonb,
  'Jordan presses I''m in: saved, with the question for the confirmation');
select is(pg_temp.card_answer(2, 'lake'), 'in', 'his answer is In');
select is(
  pg_temp.run(5, format('select count(*) from public.headcount_answers where headcount_id = %L and user_id = %L',
                        pg_temp.t('lake'), pg_temp.person(2))),
  '0', 'Casey, who blocked Jordan, doesn''t read his answer, as in the app');
select is(
  pg_temp.run(1, format('select answer from public.headcount_answers where headcount_id = %L and user_id = %L',
                        pg_temp.t('lake'), pg_temp.person(2))),
  'in', 'Done when: Sam reads it like any answer made in the app');
select is(
  pg_temp.press_card(2, 'lake', 'out'),
  '{"outcome": "saved", "answer": "out", "title": "Lake on Saturday?"}'::jsonb,
  'Jordan presses Can''t: saved');
select is(pg_temp.card_answer(2, 'lake'), 'out', 'his answer changed, in the one row');
select is(
  pg_temp.run(2, format('select (public.answer_headcount(%L, %L)).answer', pg_temp.t('lake'), 'maybe')),
  'maybe', 'Done when: a wrong tap can be changed in the app as today');
select is(
  pg_temp.press_card(5, 'lake', 'in'),
  '{"outcome": "saved", "answer": "in", "title": "Lake on Saturday?"}'::jsonb,
  'Casey answers Sam''s headcount too');
select is(
  (select count(*)::int from public.headcount_answers a where a.headcount_id = pg_temp.t('lake')),
  2, 'the headcount has Jordan''s and Casey''s answers and no one else''s');

select is(
  pg_temp.press_card(2, 'movie', 'in'),
  '{"outcome": "closed", "title": "Movie night?"}'::jsonb,
  'a closed headcount says so');
select is(pg_temp.card_answer(2, 'movie'), 'none', 'and nothing is saved');
select is(
  pg_temp.press_card(2, 'tacos', 'out'),
  jsonb_build_object('outcome', 'closed', 'title', 'Tacos Tuesday?', 'event_id', pg_temp.t('tacos_plan')),
  'a headcount that became a plan says it is closed, and names the plan so a tap can open it');
select is(pg_temp.card_answer(2, 'tacos'), 'none', 'and nothing is saved');
select is(pg_temp.card_answer(1, 'tacos'), 'in', 'Sam''s answer to it is as it was');

select is(
  pg_temp.press_card(5, 'pickup', 'in'), '{"outcome": "gone"}'::jsonb,
  'Casey blocked Jordan, so Jordan''s headcount is gone for her, with no question');
select is(pg_temp.card_answer(5, 'pickup'), 'none', 'and nothing is saved');
select is(
  pg_temp.press_card(4, 'lake', 'in'), '{"outcome": "gone"}'::jsonb,
  'Riley, in another group: gone, with no question');
select is(
  pg_temp.press_card(3, 'lake', 'in'), '{"outcome": "gone"}'::jsonb, 'Alex, in no group: gone');
select is(
  pg_temp.press_card(7, 'lake', 'in'), '{"outcome": "gone"}'::jsonb, 'Taylor, with no profile: gone');
select is(
  pg_temp.press_card(6, 'lake', 'in'), '{"outcome": "gone"}'::jsonb,
  'Morgan, who left the group: gone');
select is(
  pg_temp.run(2, format('select public.answer_from_push(%L, %L, headcount_id => %L)', 'in', pg_temp.person(2), gen_random_uuid()))::jsonb,
  '{"outcome": "gone"}'::jsonb, 'a headcount that doesn''t exist reads the same');
select is(
  pg_temp.fails(0, format('select public.answer_from_push(%L, %L, headcount_id => %L)', 'in', pg_temp.person(2), pg_temp.t('lake'))),
  '42501 permission denied for function answer_from_push', 'signed out: refused');
select is(
  (select count(*)::int from public.headcount_answers a
    where a.user_id in (pg_temp.person(3), pg_temp.person(4), pg_temp.person(6), pg_temp.person(7))),
  0, 'none of them has an answer anywhere');


-- The answers limit still holds -------------------------------------------------

update public.app_config set value = '0' where key = 'rate_answers_max_count';
select is(
  pg_temp.fails(2, format('select public.answer_from_push(%L, %L, event_id => %L)', 'no', pg_temp.person(2), pg_temp.t('game_night'))),
  'RD047 too_many_writes', 'over the answers limit, a plan''s button is refused like the app''s own answer');
select is(pg_temp.plan_answer(2, 'game_night'), 'maybe', 'and nothing changed');
select is(
  pg_temp.fails(2, format('select public.answer_from_push(%L, %L, headcount_id => %L)', 'in', pg_temp.person(2), pg_temp.t('lake'))),
  'RD047 too_many_writes', 'and a headcount''s button the same');
select is(pg_temp.card_answer(2, 'lake'), 'maybe', 'and nothing changed');
select is(
  pg_temp.press_plan(2, 'ski_trip', 'going') ->> 'outcome', 'cancelled',
  'an old button still says what happened: it writes nothing, so it isn''t counted');
select is(
  pg_temp.press_card(2, 'movie', 'in') ->> 'outcome', 'closed', 'for a headcount too');

select * from finish();
rollback;
