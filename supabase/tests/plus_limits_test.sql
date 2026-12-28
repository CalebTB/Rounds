-- Raised limits piece 1, Part A: each limit for a free group, a group with
-- Rounds+ and one whose pass has ended, on the server, as the test people
-- and signed out (docs/sprints/limits-search-plan.md, limits-1: Builds 1, 2
-- and 5, and the server's half of its Done when). Search follows the same
-- pass (search-1 Part A2): refused free and lapsed, answered with Rounds+.
--
-- now() stands still inside this transaction, so every date is written as so
-- long before or after it, and the clearing job is given its own clock.
--
--   The Usuals: Sam (owner), Jordan, Alex. Free, then Rounds+, then lapsed.
--   Book Club: Taylor (owner), Casey. Free throughout: never had a pass.
--   Riley: in Book Club too, later in The Usuals. Morgan: no group.
begin;
create extension if not exists pgtap with schema extensions;
select plan(225);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17);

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

-- Runs query as test person n; returns 'ok', or the error's code and words.
create function pg_temp.try(n integer, query text)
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

-- Gives a group its one test pass: ended (or ending) at so long from now,
-- with Sam as the buyer, and grace days and a refund if given.
create function pg_temp.pass(
  name text, ends interval, grace interval default null, refund interval default null)
returns void
language sql
as $$
  delete from public.group_passes where group_id = pg_temp.t(name);
  insert into public.group_passes
    (group_id, buyer_id, environment, plan, expires_at, grace_until, renews, revoked_at)
  values (pg_temp.t(name), pg_temp.person(1), 'test', 'yearly',
          now() + ends, now() + grace, false, now() + refund);
$$;

-- A crew text sent so long ago, kept as test.<name>.
create function pg_temp.said(name text, group_name text, n integer, ago interval)
returns void
language plpgsql
as $$
declare
  made uuid;
begin
  insert into public.group_messages (group_id, user_id, kind, body, created_at)
  values (pg_temp.t(group_name), pg_temp.person(n), 'text', name, now() - ago)
  returning id into made;
  perform set_config('test.' || name, made::text, true);
end;
$$;

create function pg_temp.left_of(group_name text)
returns text
language sql
as $$
  select coalesce(string_agg(m.body, ', ' order by m.created_at), 'none')
    from public.group_messages m
   where m.group_id = pg_temp.t(group_name) and m.kind = 'text';
$$;

create function pg_temp.warnings(group_name text)
returns integer
language sql
as $$
  select count(*)::int from public.group_messages m
   where m.group_id = pg_temp.t(group_name)
     and m.kind = 'system' and m.data ->> 'line' = 'chat_clearing';
$$;

-- The crew messages search finds for a word, as person n; or, when search
-- refuses them, the error's code and words (search-1 Part A2: it asks for
-- Rounds+).
create function pg_temp.found(n integer, group_name text, word text)
returns text
language plpgsql
as $$
declare
  answer text;
begin
  perform pg_temp.become(n);
  begin
    execute format(
      'select coalesce(string_agg(m ->> ''body'', '', ''), ''none'')
         from jsonb_array_elements(public.search_group(%L, %L) -> ''messages'') m',
      pg_temp.t(group_name), word) into answer;
  exception when others then
    answer := sqlstate || ' ' || sqlerrm;
  end;
  reset role;
  return answer;
end;
$$;

create function pg_temp.limits(n integer, group_name text)
returns jsonb
language sql
as $$
  select pg_temp.run(n, format('select public.group_limits(%L)', pg_temp.t(group_name)))::jsonb;
$$;

-- n choices, or n days from tomorrow, as array literals.
create function pg_temp.choices(n integer)
returns text[]
language sql
as $$ select array_agg('Choice ' || i order by i) from generate_series(1, n) i $$;

create function pg_temp.days(n integer)
returns date[]
language sql
as $$ select array_agg(current_date + 1 + i order by i) from generate_series(1, n) i $$;

create function pg_temp.start_poll(n integer, choice_count integer, group_name text, event_name text default null)
returns text
language sql
as $$
  select pg_temp.try(n, format(
    'select public.start_chat_poll(gen_random_uuid(), %L, %L, false, %L, %L)',
    'Which one?', pg_temp.choices(choice_count),
    case when event_name is not null then pg_temp.t(event_name) end,
    case when event_name is null then pg_temp.t(group_name) end));
$$;

create function pg_temp.find_date(n integer, group_name text, day_count integer, id uuid default null)
returns text
language sql
as $$
  select pg_temp.try(n, format(
    'select public.create_poll(%L, %L, %L, %L, null, %L, null, null, null)',
    pg_temp.t(group_name), id, 'Lake day', pg_temp.days(day_count), 'UTC'));
$$;

create function pg_temp.wish(n integer, count integer default 1)
returns text
language sql
as $$
  select pg_temp.try(n, format(
    'insert into public.wishlist_items (url) select %L || i from generate_series(1, %s) i',
    'https://example.com/', count));
$$;

update public.app_config set value = 'true' where key = 'plus_test_switch';
update public.app_config set value = '100000' where key like 'rate\_%\_max\_count';

do $$
declare
  n integer;
begin
  perform set_config('test.usuals', pg_temp.run(1, 'select public.start_group(''The Usuals'')'), true);
  perform set_config('test.book', pg_temp.run(7, 'select public.start_group(''Book Club'')'), true);
  insert into public.memberships (group_id, user_id, role)
  values (pg_temp.t('usuals'), pg_temp.person(2), 'member'),
         (pg_temp.t('usuals'), pg_temp.person(3), 'member'),
         (pg_temp.t('book'), pg_temp.person(4), 'member'),
         (pg_temp.t('book'), pg_temp.person(5), 'member');
end;
$$;

insert into public.events (id, group_id, creator_id, title, starts_at, time_zone, guests_on) values
  ('00000000-0000-4000-9000-000000000001', pg_temp.t('usuals'), pg_temp.person(1), 'Lake day', now() + interval '5 days', 'UTC', false),
  ('00000000-0000-4000-9000-000000000002', pg_temp.t('book'), pg_temp.person(7), 'Reading', now() + interval '5 days', 'UTC', false),
  ('00000000-0000-4000-9000-000000000003', null, pg_temp.person(1), 'One-off', now() + interval '5 days', 'UTC', true);
select set_config('test.lake', '00000000-0000-4000-9000-000000000001', true);
select set_config('test.reading', '00000000-0000-4000-9000-000000000002', true);
select set_config('test.oneoff', '00000000-0000-4000-9000-000000000003', true);

insert into public.event_messages (id, event_id, user_id, kind, body) values
  ('00000000-0000-4000-a000-000000000001', pg_temp.t('lake'), pg_temp.person(2), 'text', 'Bring towels'),
  ('00000000-0000-4000-a000-000000000003', pg_temp.t('oneoff'), pg_temp.person(1), 'text', 'Who is in');
select set_config('test.towels', '00000000-0000-4000-a000-000000000001', true);
select set_config('test.oneoff_text', '00000000-0000-4000-a000-000000000003', true);
select pg_temp.said('hello', 'usuals', 2, interval '1 day');
select pg_temp.said('book_hello', 'book', 7, interval '1 day');


-- The settings, and who may call what ---------------------------------------------------

select results_eq(
  $$ select key, value #>> '{}' from public.app_config
      where key in ('wish_links_max_count', 'poll_choices_max_count', 'poll_max_days',
                    'crew_chat_keep_days', 'plus_wish_links_max_count',
                    'plus_poll_choices_max_count', 'plus_poll_max_days',
                    'crew_chat_lapse_days', 'crew_chat_warn_days')
      order by key $$,
  $$ values ('crew_chat_keep_days', '365'), ('crew_chat_lapse_days', '60'),
            ('crew_chat_warn_days', '14'), ('plus_poll_choices_max_count', '12'),
            ('plus_poll_max_days', '10'), ('plus_wish_links_max_count', '30'),
            ('poll_choices_max_count', '6'), ('poll_max_days', '5'),
            ('wish_links_max_count', '10') $$,
  'the free limits are as they were, and Rounds+''s are 30, 12 and 10');
select matches(obj_description('public.app_config'::regclass),
  'crew_chat_warn_days.*Readable without signing in\.$', 'the settings'' comment names the new ones');

select function_privs_are('public', f.name, f.args, 'authenticated', f.privs, f.name || ': signed in')
  from (values
    ('group_limits', array['uuid'], array['EXECUTE']),
    ('my_locked_crew_chats', array[]::text[], array['EXECUTE']),
    ('crew_chat_locked', array['uuid'], array[]::text[]),
    ('crew_chat_locks_before', array[]::text[], array['EXECUTE']),
    ('group_limit', array['uuid', 'text'], array[]::text[]),
    ('wishlist_limit', array['uuid'], array[]::text[]),
    ('is_emoji', array['text'], array[]::text[]),
    ('group_plus_until', array['uuid'], array[]::text[]),
    ('crew_chat_clears_at', array['uuid', 'timestamptz'], array[]::text[]),
    ('clear_old_group_chats', array['timestamptz'], array[]::text[]),
    ('wishlist_place_item', array[]::text[], array[]::text[]),
    ('refuse_locked_crew_message', array[]::text[], array[]::text[])) f(name, args, privs);
select function_privs_are('public', f.name, f.args, 'anon', array[]::text[], f.name || ': signed out, nothing')
  from (values
    ('group_limits', array['uuid']), ('my_locked_crew_chats', array[]::text[]),
    ('crew_chat_locked', array['uuid']),
    ('crew_chat_locks_before', array[]::text[]), ('group_limit', array['uuid', 'text']),
    ('wishlist_limit', array['uuid']), ('is_emoji', array['text']),
    ('group_plus_until', array['uuid']),
    ('crew_chat_clears_at', array['uuid', 'timestamptz'])) f(name, args);


-- One emoji, and nothing else -------------------------------------------------------------

select ok(public.is_emoji(e), 'an emoji: ' || e)
  from unnest(array['🎉', '❤️', '❤', '👍🏽', '👨‍👩‍👧‍👦', '👩🏽‍❤️‍💋‍👨🏻', '🏳️‍🌈', '🇺🇸',
                    '🏴󠁧󠁢󠁳󠁣󠁴󠁿', '1️⃣', '🫠', '☝🏿', '🤷🏾‍♀️', '©️']) e;
select ok(not public.is_emoji(e), 'not one emoji: ' || quote_nullable(e))
  from unnest(array[null, '', ' ', 'a', '1', '#', 'fire', '🎉🎉', '🎉 ', '🎉a', '🇺', '🇺🇸🇬🇧',
                    '🏽', E'\u200D', E'\uFE0F', '👨‍', '🎉' || E'\n', E'\u202E', repeat('👨‍', 12) || '👨']) e;


-- A free group: today's limits ------------------------------------------------------------

select is(pg_temp.limits(2, 'usuals'),
  '{"has_plus": false, "any_emoji": false, "wish_links_max_count": 10,
    "poll_choices_max_count": 6, "poll_max_days": 5,
    "with_plus": {"wish_links_max_count": 30, "poll_choices_max_count": 12, "poll_max_days": 10},
    "crew_chat": {"keep_days": 365, "locked_before": null, "clears_at": null},
    "event_chat": {"keep_days": 7, "month": null}}'::jsonb,
  'group_limits, free: today''s limits, and what Rounds+ raises them to');
select is(pg_temp.try(0, format('select public.group_limits(%L)', pg_temp.t('usuals'))),
  '42501 permission denied for function group_limits', 'signed out: no limits');
select is(pg_temp.try(4, format('select public.group_limits(%L)', pg_temp.t('usuals'))),
  'RD006 not_a_member', 'Riley, not in the group, can''t ask for its limits');
select is(pg_temp.try(6, 'select public.group_limits(null)'),
  'RD006 not_a_member', 'nor can anyone for no group');

select is(pg_temp.try(1, format('select public.react_to_group_message(%L, %L)', pg_temp.t('hello'), r)),
  'ok', 'free: ' || r || ' in the crew chat')
  from unnest(array['like', 'love', 'dislike', 'haha', 'wow', 'question']) r;
select is(pg_temp.try(1, format('select public.react_to_message(%L, %L)', pg_temp.t('towels'), r)),
  'ok', 'free: ' || r || ' in an event chat')
  from unnest(array['like', 'love', 'dislike', 'haha', 'wow', 'question']) r;
select is(pg_temp.try(1, format('select public.react_to_group_message(%L, ''🎉'')', pg_temp.t('hello'))),
  'RD105 plus_only', 'free: no other emoji in the crew chat');
select is(pg_temp.try(1, format('select public.react_to_message(%L, ''🎉'')', pg_temp.t('towels'))),
  'RD105 plus_only', 'nor in an event chat');
select is(
  (select reaction from public.group_message_reactions
    where message_id = pg_temp.t('hello') and user_id = pg_temp.person(1)),
  'question', 'the reaction they had stays');
select matches(pg_temp.try(1, format('select public.react_to_group_message(%L, ''fire'')', pg_temp.t('hello'))),
  '^23514', 'a word that isn''t a reaction is refused as before');

select is(pg_temp.start_poll(1, 6, 'usuals'), 'ok', 'free: a crew poll of 6 choices');
select is(pg_temp.start_poll(1, 7, 'usuals'), 'RD069 bad_choices', 'not 7');
select is(pg_temp.start_poll(1, 6, null, 'lake'), 'ok', 'free: an event poll of 6 choices');
select is(pg_temp.start_poll(1, 7, null, 'lake'), 'RD069 bad_choices', 'not 7');
select is(pg_temp.find_date(1, 'usuals', 5), 'ok', 'free: Find a date with 5 days');
select is(pg_temp.find_date(1, 'usuals', 6), '23514 a poll has more than 5 days', 'not 6');
select is(pg_temp.wish(2, 10), 'ok', 'free: a wishlist of 10 links');
select is(pg_temp.wish(2), '23514 a wishlist has at most 10 links', 'not 11');
select is(pg_temp.wish(6, 10), 'ok', 'in no group: 10 links too');
select is(pg_temp.wish(6), '23514 a wishlist has at most 10 links', 'not 11');
select is(pg_temp.found(2, 'usuals', 'hello'), 'RD105 plus_only', 'free: no search of the group');
select is(pg_temp.found(7, 'book', 'book_hello'), 'RD105 plus_only', 'nor of Book Club');


-- With Rounds+: more ----------------------------------------------------------------------

select pg_temp.pass('usuals', interval '30 days');

select is(pg_temp.found(2, 'usuals', 'hello'), 'hello', 'with Rounds+: search answers');
select is(pg_temp.found(7, 'book', 'book_hello'), 'RD105 plus_only',
  'Book Club still has none: The Usuals'' pass isn''t its own');
select is(pg_temp.limits(2, 'usuals'),
  '{"has_plus": true, "any_emoji": true, "wish_links_max_count": 30,
    "poll_choices_max_count": 12, "poll_max_days": 10,
    "with_plus": {"wish_links_max_count": 30, "poll_choices_max_count": 12, "poll_max_days": 10},
    "crew_chat": {"keep_days": null, "locked_before": null, "clears_at": null},
    "event_chat": {"keep_days": 7, "month": {"keep_days": 30, "warn_days": 3, "ended_by": null}}}'::jsonb,
  'group_limits, Rounds+: the raised limits, and a crew chat that is kept');
select is(pg_temp.limits(4, 'book') ->> 'poll_max_days', '5', 'another group stays free');

select is(pg_temp.try(1, format('select public.react_to_group_message(%L, ''🎉'')', pg_temp.t('hello'))),
  'ok', 'Rounds+: any emoji in the crew chat');
select is(pg_temp.try(1, format('select public.react_to_message(%L, ''👩🏽‍❤️‍💋‍👨🏻'')', pg_temp.t('towels'))),
  'ok', 'and in the group''s event chats');
select is(
  pg_temp.run(3, format('select reaction from public.group_message_reactions where message_id = %L', pg_temp.t('hello'))),
  '🎉', 'which the others read, in place of the one they had');
select matches(pg_temp.try(1, format('select public.react_to_group_message(%L, %L)', pg_temp.t('hello'), r)),
  '^23514', 'Rounds+: still not ' || quote_literal(r))
  from unnest(array['fire', '🎉🎉', '']) r;
select is(pg_temp.try(1, format('select public.react_to_message(%L, ''🎉'')', pg_temp.t('oneoff_text'))),
  'RD105 plus_only', 'a one-off has no group, so it has the six, even for someone whose group has Rounds+');
select is(pg_temp.try(4, format('select public.react_to_group_message(%L, ''🎉'')', pg_temp.t('book_hello'))),
  'RD105 plus_only', 'and so does a group without it');

select is(pg_temp.start_poll(1, 12, 'usuals'), 'ok', 'Rounds+: a crew poll of 12 choices');
select is(pg_temp.start_poll(1, 13, 'usuals'), 'RD069 bad_choices', 'not 13');
select is(pg_temp.start_poll(1, 12, null, 'lake'), 'ok', 'Rounds+: an event poll of 12 choices');
select is(pg_temp.start_poll(1, 13, null, 'lake'), 'RD069 bad_choices', 'not 13');
select is(pg_temp.start_poll(1, 7, null, 'oneoff'), 'RD069 bad_choices', 'a one-off''s poll stays at 6');
select is(pg_temp.start_poll(4, 7, 'book'), 'RD069 bad_choices', 'and another group''s');
select is(pg_temp.find_date(1, 'usuals', 10, '00000000-0000-4000-9000-000000000010'), 'ok',
  'Rounds+: Find a date with 10 days');
select is(pg_temp.find_date(1, 'usuals', 11), '23514 a poll has more than 10 days', 'not 11');
select is(pg_temp.find_date(4, 'book', 6), '23514 a poll has more than 5 days', 'another group''s stays at 5');
select is(pg_temp.wish(2, 20), 'ok', 'Rounds+: a wishlist of 30 links');
select is(pg_temp.wish(2), '23514 a wishlist has at most 30 links', 'not 31');
select is(pg_temp.wish(4, 11), '23514 a wishlist has at most 10 links', 'Riley, in Book Club alone, has 10');
insert into public.memberships (group_id, user_id, role)
values (pg_temp.t('usuals'), pg_temp.person(4), 'member');
select is(pg_temp.wish(4, 11), 'ok', 'and 30 once in The Usuals as well');
select is(pg_temp.limits(4, 'book') ->> 'wish_links_max_count', '30',
  'group_limits says so from either group: one wishlist serves both');

select pg_temp.pass('usuals', interval '-1 day', interval '15 days');
select is(pg_temp.limits(2, 'usuals') ->> 'poll_max_days', '10', 'Apple''s grace days keep the limits');
select is(pg_temp.found(2, 'usuals', 'hello'), 'hello', 'and search');


-- The crew chat with Rounds+ -----------------------------------------------------------------

select pg_temp.pass('usuals', interval '30 days');
select pg_temp.said('usuals_old', 'usuals', 2, interval '400 days');
select pg_temp.said('usuals_near', 'usuals', 2, interval '360 days');
select pg_temp.said('book_old', 'book', 7, interval '400 days');
select pg_temp.said('book_near', 'book', 7, interval '360 days');

-- A poll and a headcount as old as that.
do $$
declare
  card uuid;
  made uuid := gen_random_uuid();
begin
  insert into public.group_messages (group_id, user_id, kind, data, created_at)
  values (pg_temp.t('usuals'), pg_temp.person(2), 'poll', jsonb_build_object('poll_id', made), now() - interval '399 days')
  returning id into card;
  insert into public.chat_polls (id, group_message_id, group_id, asker_id, question)
  values (made, card, pg_temp.t('usuals'), pg_temp.person(2), 'Old question?');
  insert into public.chat_poll_choices (poll_id, position, label) values (made, 1, 'Yes'), (made, 2, 'No');
  perform set_config('test.old_poll', made::text, true);
  perform set_config('test.old_choice',
    (select id::text from public.chat_poll_choices where poll_id = made and position = 1), true);
  made := gen_random_uuid();
  insert into public.group_messages (group_id, user_id, kind, data, created_at)
  values (pg_temp.t('usuals'), pg_temp.person(2), 'headcount', jsonb_build_object('headcount_id', made), now() - interval '399 days')
  returning id into card;
  insert into public.headcounts (id, message_id, group_id, asker_id, question)
  values (made, card, pg_temp.t('usuals'), pg_temp.person(2), 'Old headcount?');
  insert into public.headcount_answers (headcount_id, group_id, user_id, answer)
  values (made, pg_temp.t('usuals'), pg_temp.person(1), 'in');
  perform set_config('test.old_headcount', made::text, true);
end;
$$;

select is(
  pg_temp.seen(3, format('select 1 from public.group_messages where id = %L', pg_temp.t('usuals_old'))),
  1, 'Rounds+: a message of 400 days is read');
select is(
  pg_temp.seen(3, format('select 1 from public.chat_polls where id = %L', pg_temp.t('old_poll'))),
  1, 'and an old poll');
select is(public.clear_old_group_chats(), 1,
  'the nightly clear takes Book Club''s message older than a year, and nothing of The Usuals''');
select is(pg_temp.left_of('book'), 'book_near, book_hello', 'a free group is cleared as before');
select is(pg_temp.left_of('usuals'), 'usuals_old, usuals_near, hello', 'a Rounds+ group''s is kept');
select is(public.clear_old_group_chats(now() + interval '10 days'), 1,
  'with the clock moved on ten days, the clear takes Book Club''s next');
select is(pg_temp.left_of('usuals'), 'usuals_old, usuals_near, hello', 'and still nothing of The Usuals''');
select is(public.clear_old_group_chats(now() + interval '5 years'), 1,
  'and on five years, when Book Club''s last goes');
select is(pg_temp.left_of('usuals'), 'usuals_old, usuals_near, hello', 'while the group has Rounds+');
select is(pg_temp.warnings('usuals') + pg_temp.warnings('book'), 0, 'and nobody is warned');
select pg_temp.said('book_hello2', 'book', 7, interval '1 day');


-- The pass ends: over a limit stays, and can't be added to -----------------------------------------

select pg_temp.pass('usuals', interval '-1 day');

select is(pg_temp.limits(2, 'usuals') - 'crew_chat' - 'event_chat' - 'with_plus',
  '{"has_plus": false, "any_emoji": false, "wish_links_max_count": 10,
    "poll_choices_max_count": 6, "poll_max_days": 5}'::jsonb,
  'lapsed: the limits go back');
select is(pg_temp.found(2, 'usuals', 'hello'), 'RD105 plus_only', 'and search goes');
select is(
  pg_temp.run(3, format('select reaction from public.group_message_reactions where message_id = %L', pg_temp.t('hello'))),
  '🎉', 'an emoji given with Rounds+ stays');
select is(pg_temp.try(1, format('select public.react_to_group_message(%L, ''🔥'')', pg_temp.t('hello'))),
  'RD105 plus_only', 'and can''t be swapped for another');
select is(pg_temp.try(2, format('select public.react_to_message(%L, ''🎉'')', pg_temp.t('towels'))),
  'RD105 plus_only', 'nor given in an event chat');
select is(pg_temp.try(1, format('select public.take_back_group_reaction(%L)', pg_temp.t('hello'))),
  'ok', 'it can be taken back');
select is(pg_temp.start_poll(1, 7, 'usuals'), 'RD069 bad_choices', 'a new poll has 6 choices again');
select is(
  (select max(n) from (select count(*)::int n from public.chat_poll_choices c
                         join public.chat_polls p on p.id = c.poll_id
                        where p.group_id = pg_temp.t('usuals') group by p.id) x),
  12, 'the poll of 12 keeps them');
select is(pg_temp.find_date(1, 'usuals', 6), '23514 a poll has more than 5 days', 'Find a date has 5 days again');
select is(
  (select count(*)::int from public.date_poll_options where event_id = '00000000-0000-4000-9000-000000000010'),
  10, 'the one with 10 days keeps them');
select throws_ok(
  $$ insert into public.date_poll_options (event_id, starts_on)
     values ('00000000-0000-4000-9000-000000000010', current_date + 40) $$,
  '23514', 'a poll has more than 5 days', 'and takes no more');
select is(pg_temp.seen(2, 'select 1 from public.wishlist_items'), 30, 'a wishlist of 30 stays');
select is(pg_temp.wish(2), '23514 a wishlist has at most 10 links', 'and takes no more');
select is(pg_temp.try(2, 'update public.wishlist_items set name = ''New name'' where position = 30'),
  'ok', 'its links can still be changed');
select is(pg_temp.try(2, 'delete from public.wishlist_items where position > 10'), 'ok', 'and removed');
select is(pg_temp.wish(2), '23514 a wishlist has at most 10 links', 'at 10, still no more');
select is(pg_temp.try(2, 'delete from public.wishlist_items where position = 1'), 'ok', 'below 10');
select is(pg_temp.wish(2), 'ok', 'it takes one again');


-- The pass ends: the old crew chat locks -----------------------------------------------------------

select is(pg_temp.limits(2, 'usuals') -> 'crew_chat',
  jsonb_build_object('keep_days', 365, 'locked_before', now() - interval '8760 hours',
                     'clears_at', now() + interval '1416 hours'),
  'group_limits says what is locked, and that it goes 60 days after the pass ended');
select is(pg_temp.limits(4, 'book') -> 'crew_chat',
  '{"keep_days": 365, "locked_before": null, "clears_at": null}'::jsonb, 'nothing is locked in Book Club');
select is(
  pg_temp.run(3, format($$ select string_agg(body, ', ' order by created_at) from public.group_messages
                            where group_id = %L and kind = 'text' $$, pg_temp.t('usuals'))),
  'usuals_near, hello', 'members read the last year, and no further');
select is(pg_temp.seen(2, format('select 1 from public.group_messages where id = %L', pg_temp.t('usuals_old'))),
  0, 'not even their own');
select is(pg_temp.run(4, 'select public.my_locked_crew_chats()'), format('{%s}', pg_temp.t('usuals')),
  'Riley, in both groups, has only The Usuals'' locked');
select is(pg_temp.run(5, 'select public.my_locked_crew_chats()'), '{}', 'Casey, in Book Club alone, none');
select is(pg_temp.seen(3, format('select 1 from public.chat_polls where id = %L', pg_temp.t('old_poll'))),
  0, 'an old poll is locked');
select is(pg_temp.seen(3, format('select 1 from public.chat_poll_choices where poll_id = %L', pg_temp.t('old_poll'))),
  0, 'with its choices');
select is(pg_temp.seen(3, format('select 1 from public.headcounts where id = %L', pg_temp.t('old_headcount'))),
  0, 'and an old headcount');
-- Search went with the pass (search-1 Part A2), so it finds no locked message
-- because it finds nothing: before, it answered here and left the locked one
-- out.
select is(pg_temp.found(3, 'usuals', 'usuals_old'), 'RD105 plus_only',
  'search finds no locked message: it is refused');
select is(pg_temp.found(3, 'usuals', 'usuals_near'), 'RD105 plus_only',
  'for one of the last year too, until the pass is renewed');
select ok(pg_temp.seen(3, format('select 1 from public.chat_polls where group_id = %L', pg_temp.t('usuals'))) > 0,
  'newer polls are read');
select is(pg_temp.try(3, format('select public.react_to_group_message(%L, ''like'')', pg_temp.t('usuals_old'))),
  'RD027 message_not_found', 'nobody reacts to a locked message');
select is(pg_temp.try(3, format('select public.send_group_message(%L, gen_random_uuid(), ''Hey'', %L)',
                                pg_temp.t('usuals'), pg_temp.t('usuals_old'))),
  'RD062 bad_reply', 'or answers it');
select is(pg_temp.try(3, format('select public.answer_headcount(%L, ''in'')', pg_temp.t('old_headcount'))),
  'RD066 card_not_found', 'or answers a locked headcount');
select is(pg_temp.try(3, format('select public.vote_in_chat_poll(%L)', pg_temp.t('old_choice'))),
  'RD066 card_not_found', 'or votes in a locked poll');
select is(pg_temp.try(3, format('select public.headcount_to_event(%L, ''Old plan'', now() + interval ''9 days'')',
                                pg_temp.t('old_headcount'))),
  'RD066 card_not_found', 'or makes an event from a locked headcount');
select is((select count(*)::int from public.events where title = 'Old plan'), 0, 'and no event is left behind');
select is(pg_temp.try(2, format('select public.close_headcount(%L)', pg_temp.t('old_headcount'))),
  'RD066 card_not_found', 'its asker can''t close it');
select is(pg_temp.try(2, format('select public.close_chat_poll(%L)', pg_temp.t('old_poll'))),
  'RD066 card_not_found', 'nor their locked poll');
insert into public.events (id, group_id, creator_id, title, starts_at, time_zone)
values ('00000000-0000-4000-9000-000000000020', pg_temp.t('usuals'), pg_temp.person(3), 'From a message', now() + interval '6 days', 'UTC');
select is(pg_temp.try(3, format('select public.mark_made_from_message(%L, ''event'', %L)',
                                pg_temp.t('usuals_old'), '00000000-0000-4000-9000-000000000020')),
  'RD072 message_not_found', 'nothing is marked as made from a locked message');
select is(pg_temp.try(3, format('select public.mark_made_from_message(%L, ''event'', %L)',
                                pg_temp.t('hello'), '00000000-0000-4000-9000-000000000020')),
  'ok', 'as it is from a newer one');
select is(pg_temp.try(3, format('select public.send_group_message(%L, gen_random_uuid(), ''Hey'', %L)',
                                pg_temp.t('usuals'), pg_temp.t('hello'))),
  'ok', 'newer messages are answered as ever');

select pg_temp.pass('usuals', interval '30 days');
select is(pg_temp.seen(3, format('select 1 from public.group_messages where id = %L', pg_temp.t('usuals_old'))),
  1, 'renewed: it opens again');
select is(pg_temp.found(3, 'usuals', 'usuals_old'), 'usuals_old', 'and search finds it again');
select is(pg_temp.try(3, format('select public.vote_in_chat_poll(%L)', pg_temp.t('old_choice'))), 'ok',
  'the old poll too');
select is(pg_temp.try(2, format('select public.close_chat_poll(%L)', pg_temp.t('old_poll'))), 'ok',
  'and its asker closes it');
select is(pg_temp.try(2, format('select public.close_headcount(%L)', pg_temp.t('old_headcount'))), 'ok',
  'and the old headcount');


-- The pass ends: warned, then cleared ---------------------------------------------------------------

select pg_temp.pass('usuals', interval '-45 days');
select is(public.clear_old_group_chats(), 0, '45 days after the pass ended, nothing goes');
select is(pg_temp.warnings('usuals'), 0, 'and nothing is said yet');

select pg_temp.pass('usuals', interval '-46 days');
select set_config('test.pushes', (select count(*)::text from public.notifications), true);
select is(public.clear_old_group_chats(), 0, 'at 46 days nothing goes');
select is(pg_temp.warnings('usuals'), 1, 'and the crew chat is warned');
select is(
  pg_temp.run(3, format($$ select row(kind, user_id, body, data)::text from public.group_messages
                            where group_id = %L and data ->> 'line' = 'chat_clearing' $$, pg_temp.t('usuals'))),
  row('system', null::uuid, '', jsonb_build_object('line', 'chat_clearing',
                                                   'clears_at', now() + interval '336 hours'))::text,
  'in a grey line that says when: 14 days on');
select is((select count(*)::text from public.notifications), current_setting('test.pushes'), 'nobody is pushed');
select is(public.clear_old_group_chats(now() + interval '1 day'), 0, 'the next night');
select is(pg_temp.warnings('usuals'), 1, 'says it no second time');
select is(public.clear_old_group_chats(now() + interval '13 days'), 0, 'nothing goes at 59 days');
select is(pg_temp.left_of('usuals'), 'usuals_old, usuals_near, hello, Hey', 'it is all still there');
select is(pg_temp.limits(2, 'usuals') #>> '{crew_chat,clears_at}',
  to_jsonb(now() + interval '336 hours') #>> '{}', 'group_limits gives the day the line gives');

-- What goes at 60 days, tried and taken back.
savepoint before_clear;
select is(public.clear_old_group_chats(now() + interval '14 days'), 4,
  'at 60 days the messages older than a year go: two texts, the poll and the headcount');
select is(pg_temp.left_of('usuals'), 'hello, Hey', 'the last year stays');
select is((select count(*)::int from public.chat_polls where id = pg_temp.t('old_poll')), 0, 'the old poll went with its message');
rollback to savepoint before_clear;

-- Renewed after the warning, then lapsed again: a new warning.
select pg_temp.pass('usuals', interval '30 days');
select is(public.clear_old_group_chats(now() + interval '20 days'), 0, 'renewed after the warning: nothing goes');
update public.group_messages set created_at = now() - interval '100 days'
 where group_id = pg_temp.t('usuals') and data ->> 'line' = 'chat_clearing';
select pg_temp.pass('usuals', interval '-61 days');
select is(public.clear_old_group_chats(), 0,
  'lapsed again for 61 days, with only the last lapse''s warning: nothing goes');
select is(pg_temp.warnings('usuals'), 2, 'it is warned again');
select is(public.clear_old_group_chats(now() + interval '13 days'), 0, 'and has its 14 days');
select is(public.clear_old_group_chats(now() + interval '14 days') > 0, true, 'before anything goes');

-- Nothing old: no warning. Something about to turn a year old: warned 14 days ahead.
delete from public.group_messages where group_id = pg_temp.t('usuals');
select pg_temp.said('young', 'usuals', 2, interval '350 days');
select public.clear_old_group_chats();
select is(pg_temp.warnings('usuals'), 0, 'lapsed with nothing older than a year: no warning');
select is(pg_temp.limits(2, 'usuals') -> 'crew_chat',
  '{"keep_days": 365, "locked_before": null, "clears_at": null}'::jsonb, 'and nothing locked to speak of');
select is(public.clear_old_group_chats(now() + interval '1 day'), 0, 'the night it is 14 days from a year old');
select is(pg_temp.warnings('usuals'), 1, 'the chat is warned');
select is(public.clear_old_group_chats(now() + interval '14 days'), 0, 'it isn''t a year old yet');
select is(public.clear_old_group_chats(now() + interval '15 days'), 1, 'and goes on the day');

-- Lapsed for more than a year: a free group like any other.
delete from public.group_messages where group_id = pg_temp.t('usuals');
select pg_temp.pass('usuals', interval '-366 days');
select pg_temp.said('since', 'usuals', 2, interval '365 days');
select is(public.clear_old_group_chats(), 1, 'a year after the pass, messages sent since go at a year');
select is(pg_temp.warnings('usuals'), 0, 'with no warning, as in a group that never had Rounds+');

-- The switch off: a test pass never was.
select pg_temp.said('usuals_old2', 'usuals', 2, interval '400 days');
select pg_temp.pass('usuals', interval '-1 day');
update public.app_config set value = 'false' where key = 'plus_test_switch';
select is(public.crew_chat_locked(pg_temp.t('usuals')), false, 'with the test switch off a test pass locks nothing');
select is(public.clear_old_group_chats(), 1, 'and the clear is as before');
update public.app_config set value = 'true' where key = 'plus_test_switch';


-- When a pass ended agrees with whether it is on -----------------------------------------------------

create function pg_temp.agrees(
  what text, ends interval, grace interval, refund interval, until interval)
returns setof text
language plpgsql
as $$
begin
  perform pg_temp.pass('usuals', ends, grace, refund);
  return next is(public.group_plus_until(pg_temp.t('usuals')), now() + until, 'ends: ' || what);
  return next is(public.group_has_plus(pg_temp.t('usuals')), until > interval '0',
    'on or off, the same: ' || what);
  return next is(
    pg_temp.try(2, format('select public.search_group(%L, ''since'')', pg_temp.t('usuals'))),
    case when until > interval '0' then 'ok' else 'RD105 plus_only' end,
    'and search answers or refuses with it: ' || what);
end;
$$;

select pg_temp.agrees(p.what, p.ends, p.grace, p.refund, p.until)
  from (values
    ('active', interval '30 days', null::interval, null::interval, interval '30 days'),
    ('ended', interval '-9 days', null, null, interval '-9 days'),
    ('in its grace days', interval '-1 day', interval '15 days', null, interval '15 days'),
    ('past its grace days', interval '-20 days', interval '-4 days', null, interval '-4 days'),
    ('refunded', interval '30 days', null, interval '-2 days', interval '-2 days'),
    ('refunded in its grace days', interval '-5 days', interval '9 days', interval '-1 day', interval '-1 day')
  ) p(what, ends, grace, refund, until);
select pg_temp.pass('usuals', interval '-10 days', interval '6 days');
update public.memberships
   set joined_at = now() - interval '90 days', left_at = now() - interval '3 days'
 where group_id = pg_temp.t('usuals') and user_id = pg_temp.person(1);
select is(public.group_plus_until(pg_temp.t('usuals')), now() - interval '3 days',
  'the buyer left in the grace days: it ended as they left');
select is(public.group_has_plus(pg_temp.t('usuals')), false, 'and it is off');
select is(pg_temp.try(2, format('select public.search_group(%L, ''since'')', pg_temp.t('usuals'))),
  'RD105 plus_only', 'so search is refused from that moment');
select is(public.group_plus_until(pg_temp.t('book')), null, 'a group that never had a pass has no end');
select is(public.crew_chat_locked(pg_temp.t('book')), false, 'and nothing locked');
insert into public.group_passes (group_id, buyer_id, environment, plan, expires_at, renews, original_transaction_id, slot, apple_expires_at, apple_signed_at)
values (pg_temp.t('usuals'), pg_temp.person(2), 'production', 'monthly', now() + interval '3 days', true, 'T-1', 1, now() + interval '3 days', now());
select is(public.group_plus_until(pg_temp.t('usuals')), now() + interval '3 days', 'of two passes, the last to end');

select * from finish();
rollback;
