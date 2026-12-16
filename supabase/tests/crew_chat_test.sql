-- Chat piece 2 (chat-2), Part A: the crew chat, its access rules, its
-- functions, its pushes, the clearing job and the app version.
--
-- The Usuals: Sam (1, owner), Jordan (2), Alex (3), Casey (5), Morgan (6).
--   Alex has blocked Jordan.
--   Casey writes, then leaves the group.
-- Book Club:  Riley (4, owner), who isn't in The Usuals; Sam and Morgan join
--   it later.
-- Signed out: person 0.
-- send-push is played by the claim: one update that sets pushed_at on rows
-- that have none.
-- Done when (chat-2): 4 (server: someone who left, and anyone outside,
-- reads nothing; a blocked person's messages and reactions are never
-- shown), 5 (the nightly clear), 7 (server: the app version), 13 (access
-- rules as each test person, nothing written from the phone, sending
-- rate-limited).
begin;
create extension if not exists pgtap with schema extensions;
select plan(131);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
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

-- Sends a crew message as person n and keeps its id as test.<name>.
create function pg_temp.say(
  n integer, group_name text, name text, words text,
  reply_to uuid default null, mentioned uuid[] default null)
returns void
language plpgsql
as $$
begin
  perform set_config('test.' || name, pg_temp.run(n, format(
    'select (public.send_group_message(%L, gen_random_uuid(), %L, %L, %L)).id',
    pg_temp.t(group_name), words, reply_to, mentioned)), true);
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
  foreach i in array array[2, 3, 5, 6] loop
    perform pg_temp.become(i);
    perform public.join_group(current_setting('test.code'));
    reset role;
  end loop;
  perform pg_temp.become(4);
  perform set_config('test.book', public.start_group('Book Club')::text, true);
  perform set_config('test.book_code',
    (select i.code from public.group_invite(current_setting('test.book')::uuid) i), true);
  reset role;
  perform pg_temp.become(3);
  insert into public.blocks (blocker_id, blocked_id) values (auth.uid(), pg_temp.person(2));
  reset role;
end $$;

select pg_temp.say(1, 'usuals', 'sam_hi', 'Hi all');
select pg_temp.say(2, 'usuals', 'jordan_lake', 'Lake this weekend?');
select pg_temp.say(3, 'usuals', 'alex_in', 'I''m in');
select pg_temp.say(5, 'usuals', 'casey_bye', 'Moving away, bye!');
select pg_temp.say(4, 'book', 'riley_book', 'Next book?');
select pg_temp.run(5, format('select public.leave_group(%L)', pg_temp.t('usuals')));


-- The tables ---------------------------------------------------------------------

select is(
  (select count(*)::int from pg_class
    where oid in ('public.group_messages'::regclass, 'public.group_message_reactions'::regclass,
                  'public.group_chat_state'::regclass)
      and relrowsecurity),
  3, 'Done when 13: the three crew chat tables have row-level security');
select table_privs_are('public', 'group_messages', 'authenticated', array['SELECT'],
  'signed in: the phone may only read group_messages');
select table_privs_are('public', 'group_message_reactions', 'authenticated', array['SELECT'],
  'signed in: the phone may only read group_message_reactions');
select table_privs_are('public', 'group_chat_state', 'authenticated', array['SELECT'],
  'signed in: the phone may only read group_chat_state');
select table_privs_are('public', 'group_messages', 'anon', array[]::text[],
  'signed out: nothing on group_messages');
select table_privs_are('public', 'group_message_reactions', 'anon', array[]::text[],
  'signed out: nothing on group_message_reactions');
select table_privs_are('public', 'group_chat_state', 'anon', array[]::text[],
  'signed out: nothing on group_chat_state');
select results_eq(
  $$ select tablename::text collate "default" from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public'
        and tablename in ('group_messages', 'group_message_reactions', 'group_chat_state')
      order by tablename $$,
  $$ values ('group_message_reactions'), ('group_messages') $$,
  'group_messages and group_message_reactions are in Realtime; group_chat_state isn''t');
select results_eq(
  $$ select relreplident::text from pg_class
      where oid in ('public.group_messages'::regclass, 'public.group_message_reactions'::regclass) $$,
  $$ values ('d'), ('d') $$,
  'both keep the default replica identity: a delete sends the key alone');
select results_eq(
  $$ select a.attname::text collate "default" from pg_index i
       join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any (i.indkey)
      where i.indrelid = 'public.group_message_reactions'::regclass and i.indisprimary $$,
  $$ values ('id') $$,
  'a reaction''s key is its own random id, so a delete Realtime sends names nobody');


-- Who reads the crew chat ----------------------------------------------------------

select is(pg_temp.seen(1, 'select * from public.group_messages'), 4,
  'Done when 4: Sam, a member, reads the crew chat, Casey''s message from before she left too');
select is(pg_temp.seen(2, 'select * from public.group_messages'), 4,
  'Jordan, whom Alex blocked, still reads everything, Alex''s message too: a block is one way');
select is(pg_temp.seen(3, 'select * from public.group_messages'), 3,
  'Done when 4: Alex reads everything but the messages of Jordan, whom he blocked');
select is(pg_temp.seen(3, format('select * from public.group_messages where id = %L', pg_temp.t('jordan_lake'))), 0,
  'Alex never reads Jordan''s message');
select is(pg_temp.seen(5, 'select * from public.group_messages'), 0,
  'Done when 4: Casey, who left, reads nothing, her own message included');
select is(pg_temp.seen(4, format('select * from public.group_messages where group_id = %L', pg_temp.t('usuals'))), 0,
  'Done when 4: Riley, outside the group, reads nothing of it');
select is(pg_temp.seen(4, 'select * from public.group_messages'), 1,
  'Riley reads his own group''s crew chat');
select pg_temp.become(0);
select throws_ok($$ select count(*) from public.group_messages $$, '42501', null,
  'signed out: reading group_messages is refused');
select throws_ok($$ select count(*) from public.group_message_reactions $$, '42501', null,
  'signed out: reading group_message_reactions is refused');
select throws_ok($$ select count(*) from public.group_chat_state $$, '42501', null,
  'signed out: reading group_chat_state is refused');
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), 'hi') $$, pg_temp.t('usuals')),
  '42501', null, 'signed out: sending is refused');
reset role;


-- Nobody writes from the phone ------------------------------------------------------

select pg_temp.become(1);
select throws_ok(format($$ insert into public.group_messages (group_id, user_id, kind, body)
                          values (%L, auth.uid(), 'text', 'sneaky') $$, pg_temp.t('usuals')),
  '42501', null, 'Done when 13: a member can''t insert a crew message');
select throws_ok($$ update public.group_messages set body = 'changed' $$, '42501', null,
  'a member can''t change a crew message');
select throws_ok($$ delete from public.group_messages $$, '42501', null,
  'a member can''t delete a crew message directly');
select throws_ok(format($$ insert into public.group_message_reactions (message_id, group_id, user_id, reaction)
                          values (%L, %L, auth.uid(), 'love') $$, pg_temp.t('jordan_lake'), pg_temp.t('usuals')),
  '42501', null, 'a member can''t insert a reaction');
select throws_ok(format($$ insert into public.group_chat_state (group_id, user_id, muted)
                          values (%L, auth.uid(), true) $$, pg_temp.t('usuals')),
  '42501', null, 'a member can''t write their crew chat state');
reset role;


-- send_group_message --------------------------------------------------------------

select is(
  (select row(kind, body, user_id, data)::text from public.group_messages where id = pg_temp.t('sam_hi')),
  row('text', 'Hi all', pg_temp.person(1), '{}'::jsonb)::text,
  'a message is saved trimmed, as the caller, with empty data');
select is(
  pg_temp.run(1, format(
    $$ select (public.send_group_message(%L, '11111111-1111-4111-8111-111111111111', '  Retry me  ')).id $$,
    pg_temp.t('usuals'))),
  pg_temp.run(1, format(
    $$ select (public.send_group_message(%L, '11111111-1111-4111-8111-111111111111', 'Another text')).id $$,
    pg_temp.t('usuals'))),
  'a retry with the same client_id returns the first row');
select is(
  (select count(*)::int from public.group_messages
    where client_id = '11111111-1111-4111-8111-111111111111'),
  1, 'and posts nothing twice');
select pg_temp.run(1, format('select public.join_group(%L)', current_setting('test.book_code')));
select pg_temp.become(1);
select throws_ok(format(
    $$ select public.send_group_message(%L, '11111111-1111-4111-8111-111111111111', 'Elsewhere') $$,
    pg_temp.t('book')),
  'RD030', 'client_id_taken', 'the same client_id in another group is refused');
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), '   ') $$, pg_temp.t('usuals')),
  '23514', null, 'an empty message is refused');
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), %L) $$,
    pg_temp.t('usuals'), repeat('x', 1001)),
  '23514', null, 'a message over chat_message_max_length is refused');
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), 'Hi', %L) $$,
    pg_temp.t('usuals'), pg_temp.t('riley_book')),
  'RD062', 'bad_reply', 'a reply to another group''s message is refused');
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), 'Hi', null, %L) $$,
    pg_temp.t('usuals'), array[pg_temp.person(4)]),
  'RD063', 'bad_mentions', 'a mention of someone outside the group is refused');
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), 'Hi', null, %L) $$,
    pg_temp.t('usuals'), array[pg_temp.person(5)]),
  'RD063', 'bad_mentions', 'a mention of someone who left is refused');
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), 'Hi', null, %L) $$,
    pg_temp.t('usuals'), array_fill(pg_temp.person(2), array[21])),
  'RD063', 'bad_mentions', 'more than 20 mentions are refused');
select throws_ok(format($$ select public.send_group_message(%L, null, 'Hi') $$, pg_temp.t('usuals')),
  '23502', null, 'a message with no client_id is refused');
reset role;

select pg_temp.become(3);
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), 'Hi', %L) $$,
    pg_temp.t('usuals'), pg_temp.t('jordan_lake')),
  'RD062', 'bad_reply', 'Alex can''t reply to Jordan, whom he blocked');
reset role;
select pg_temp.become(4);
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), 'Hi') $$, pg_temp.t('usuals')),
  'RD006', 'not_a_member', 'Done when 4: Riley, outside the group, can''t send');
reset role;
select pg_temp.become(5);
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), 'Hi') $$, pg_temp.t('usuals')),
  'RD006', 'not_a_member', 'Casey, who left, can''t send');
reset role;
set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), 'Hi') $$, pg_temp.t('usuals')),
  'RD001', 'not_signed_in', 'a token with no person is refused');
reset role;

select pg_temp.say(2, 'usuals', 'jordan_reply', 'Saturday works', pg_temp.t('sam_hi'));
select is(
  (select row(reply_to_id, data ->> 'reply_to')::text from public.group_messages where id = pg_temp.t('jordan_reply')),
  row(pg_temp.t('sam_hi'), pg_temp.t('sam_hi')::text)::text,
  'a reply keeps the message it answers, and its id in data.reply_to');

select pg_temp.say(3, 'usuals', 'alex_mentions', '@Jordan @Sam', null,
  array[pg_temp.person(2), pg_temp.person(1), pg_temp.person(1)]);
select is(
  (select data -> 'mentions' from public.group_messages where id = pg_temp.t('alex_mentions')),
  jsonb_build_array(pg_temp.person(1)::text),
  'a mention of someone blocked either way is dropped, without an error; the rest kept once each');
select pg_temp.say(2, 'usuals', 'jordan_mentions', '@Alex', null, array[pg_temp.person(3)]);
select is(
  (select data ? 'mentions' from public.group_messages where id = pg_temp.t('jordan_mentions')),
  false, 'Jordan''s mention of Alex, who blocked him, is dropped: nothing tells him of the block');
select is(
  (select count(*)::int from public.notifications
    where kind = 'chat_mention' and data ->> 'message_id' = pg_temp.t('jordan_mentions')::text),
  0, 'and no mention push is written for it');

-- The event chat drops a mention across a block the same way (piece 1's audit).
select is(
  pg_temp.run(3, format(
    $$ select (public.send_message(%L, gen_random_uuid(), '@Jordan @Sam', null, %L)).data -> 'mentions' $$,
    pg_temp.t('party'), array[pg_temp.person(2), pg_temp.person(1)])),
  jsonb_build_array(pg_temp.person(1)::text)::text,
  'send_message drops a mention of someone blocked either way, too');


-- The bell row and the pushes: crew_message -----------------------------------------------

select is(
  (select count(*)::int from public.notifications
    where user_id = pg_temp.person(6) and kind = 'crew_message'),
  1, 'Done when 6 (server): Morgan has one crew chat row for every message so far');
select is(
  (select row(event_id, group_id, data ->> 'group_name', data ->> 'actor_name')::text
     from public.notifications where user_id = pg_temp.person(6) and kind = 'crew_message'),
  row(null::uuid, pg_temp.t('usuals'), 'The Usuals', 'Jordan')::text,
  'it has no event, the group, the group''s name, and the latest sender');
select is(
  (select (data ->> 'message_count')::int from public.notifications
    where user_id = pg_temp.person(6) and kind = 'crew_message'),
  (select count(*)::int from public.group_messages
    where group_id = pg_temp.t('usuals') and kind = 'text' and user_id <> pg_temp.person(6)),
  'it counts every message in the crew chat but Morgan''s own');
select is(
  (select count(*)::int from public.notifications n
    where n.user_id = pg_temp.person(3) and n.kind = 'crew_message'
      and n.data -> 'sender_ids' @> jsonb_build_array(pg_temp.person(2))),
  0, 'Alex, who blocked Jordan, is never told of Jordan''s messages');
select is(
  (select (data ->> 'message_count')::int from public.notifications
    where user_id = pg_temp.person(5) and kind = 'crew_message'),
  3, 'Casey, who left, was told only of the three messages before she left');
select is(pg_temp.seen(6, $$ select * from public.notifications where kind = 'crew_message' $$), 1,
  'Morgan reads the crew chat''s bell row');
select is(pg_temp.seen(5, $$ select * from public.notifications where kind = 'crew_message' $$), 0,
  'Casey, who left, no longer reads hers');
select is(
  (select jsonb_array_length(data -> 'pending') from public.notifications
    where user_id = pg_temp.person(6) and kind = 'crew_message'),
  8, 'every message is waiting to be pushed to Morgan, whose chat isn''t muted');

update public.notifications set pushed_at = now() where pushed_at is null;

select is(pg_temp.run(1, format('select public.set_group_chat_muted(%L, true)', pg_temp.t('usuals'))), 'true',
  'Sam mutes the crew chat');
select pg_temp.run(6, format('select public.set_group_muted(%L, true)', pg_temp.t('usuals')));
select pg_temp.say(2, 'usuals', 'jordan_after_mute', 'Bring towels');
select is(
  (select row(pushed_at is not null, data -> 'pending', (data ->> 'message_count')::int)::text
     from public.notifications where user_id = pg_temp.person(1) and kind = 'crew_message'),
  row(true, '[]'::jsonb,
      (select count(*)::int from public.group_messages
        where group_id = pg_temp.t('usuals') and kind = 'text' and user_id <> pg_temp.person(1)))::text,
  'Done when 6: muting the crew chat stops the push, not the row: Sam''s row counts the message, has nothing to push and stays pushed');
select is(
  (select row(pushed_at is not null, data -> 'pending')::text
     from public.notifications where user_id = pg_temp.person(6) and kind = 'crew_message'),
  row(true, '[]'::jsonb)::text,
  'Done when 6: muting the whole group stops it too; Morgan''s row still counts it');
select is(
  (select row(pushed_at is null, coalesce(jsonb_array_length(data -> 'pending'), 0))::text
     from public.notifications where user_id = pg_temp.person(3) and kind = 'crew_message'),
  row(false, 0)::text,
  'Alex, who blocked Jordan, is still not told');
select is(
  (select (data ->> 'message_count')::int from public.notifications
    where user_id = pg_temp.person(5) and kind = 'crew_message'),
  3, 'Casey is still not told');

select is(pg_temp.run(1, format('select public.mark_group_chat_read(%L)', pg_temp.t('usuals'))), null,
  'mark_group_chat_read returns null the first time');
select isnt(pg_temp.run(1, format('select public.mark_group_chat_read(%L)', pg_temp.t('usuals'))), null,
  'and when it was last read the next time');
-- Everything here happens at one now(): put the read, and the row read,
-- a moment before it, as two moments on a phone would be.
update public.group_chat_state set last_read_at = now() - interval '1 minute'
 where user_id = pg_temp.person(1);
update public.notifications set created_at = now() - interval '2 minutes'
 where user_id = pg_temp.person(1) and kind = 'crew_message';
select pg_temp.say(2, 'usuals', 'jordan_after_read', 'See you there');
select is(
  (select count(*)::int from public.notifications where user_id = pg_temp.person(1) and kind = 'crew_message'),
  2, 'after Sam reads the crew chat, the next message starts a new bell row');

select pg_temp.run(1, format('select public.set_group_chat_muted(%L, false)', pg_temp.t('usuals')));
select pg_temp.say(2, 'usuals', 'jordan_mentions_sam', '@Sam towels?', null, array[pg_temp.person(1)]);
select is(
  (select row(event_id, group_id, data ->> 'group_name', pushed_at is null)::text
     from public.notifications
    where kind = 'chat_mention' and user_id = pg_temp.person(1)
      and data ->> 'message_id' = pg_temp.t('jordan_mentions_sam')::text),
  row(null::uuid, pg_temp.t('usuals'), 'The Usuals', true)::text,
  'Done when 6 (chat_mention): a mention in the crew chat is a push to Sam, with the group and no event');
select is(
  (select count(*)::int
     from public.notifications n, jsonb_array_elements(n.data -> 'pending') p(item)
    where n.user_id = pg_temp.person(1) and n.kind = 'crew_message'
      and p.item ->> 'message_id' = pg_temp.t('jordan_mentions_sam')::text),
  0, 'the mention is Sam''s one push for that message: his crew row doesn''t push it again');
select is(
  (select (data ->> 'message_count')::int from public.notifications
    where user_id = pg_temp.person(1) and kind = 'crew_message'
    order by (data ->> 'message_count')::int limit 1),
  2, 'but his new crew row still counts it');
select is(pg_temp.seen(1, $$ select * from public.notifications where kind = 'chat_mention' $$), 0,
  'the phone can''t read a mention row: it is a push only');


-- Reactions ------------------------------------------------------------------------

select is(pg_temp.run(1, format($$ select (public.react_to_group_message(%L, 'love')).reaction $$,
    pg_temp.t('jordan_lake'))), 'love', 'Sam loves Jordan''s message');
select is(pg_temp.run(1, format($$ select (public.react_to_group_message(%L, 'haha')).reaction $$,
    pg_temp.t('jordan_lake'))), 'haha', 'and swaps it');
select is(
  (select count(*)::int from public.group_message_reactions where message_id = pg_temp.t('jordan_lake')),
  1, 'one reaction per person per message');
select is(
  (select row(user_id, event_id, group_id, data ->> 'reaction', data ->> 'group_name')::text
     from public.notifications where kind = 'chat_reaction'),
  row(pg_temp.person(2), null::uuid, pg_temp.t('usuals'), 'love', 'The Usuals')::text,
  'Jordan gets one chat_reaction push, for the first reaction only, with the group and no event');
select pg_temp.run(2, format($$ select (public.react_to_group_message(%L, 'like')).reaction $$, pg_temp.t('sam_hi')));
select pg_temp.run(6, format($$ select (public.react_to_group_message(%L, 'wow')).reaction $$, pg_temp.t('alex_in')));
select is(pg_temp.seen(1, 'select * from public.group_message_reactions'), 3,
  'Sam reads every reaction');
select is(pg_temp.seen(3, 'select * from public.group_message_reactions'), 1,
  'Done when 4: Alex reads neither Jordan''s reaction nor the reactions on Jordan''s message');
select is(pg_temp.seen(5, 'select * from public.group_message_reactions'), 0,
  'Casey, who left, reads no reactions');
select is(pg_temp.seen(4, 'select * from public.group_message_reactions'), 0,
  'Riley, outside, reads no reactions');
select pg_temp.become(3);
select throws_ok(format($$ select public.react_to_group_message(%L, 'like') $$, pg_temp.t('jordan_lake')),
  'RD027', 'message_not_found', 'Alex can''t react to Jordan''s message');
reset role;
select pg_temp.become(4);
select throws_ok(format($$ select public.react_to_group_message(%L, 'like') $$, pg_temp.t('sam_hi')),
  'RD027', 'message_not_found', 'Riley can''t react in a crew chat not his');
reset role;
select pg_temp.become(1);
select throws_ok(format($$ select public.react_to_group_message(%L, 'heart') $$, pg_temp.t('alex_in')),
  '23514', null, 'an unknown reaction is refused');
reset role;
insert into public.group_messages (group_id, kind, data)
values (pg_temp.t('usuals'), 'system', '{"line": "test"}');
select set_config('test.line', (select id::text from public.group_messages where kind = 'system' limit 1), true);
select pg_temp.become(1);
select throws_ok(format($$ select public.react_to_group_message(%L, 'like') $$, pg_temp.t('line')),
  'RD064', 'not_reactable', 'a grey line can''t be reacted to');
reset role;
select pg_temp.run(1, format($$ select public.set_group_chat_muted(%L, true) $$, pg_temp.t('usuals')));
select pg_temp.run(2, format($$ select (public.react_to_group_message(%L, 'love')).reaction $$, pg_temp.t('sam_hi')));
select is(
  (select count(*)::int from public.notifications where kind = 'chat_reaction' and user_id = pg_temp.person(1)),
  1, 'Sam, now muted, gets no push for Jordan''s second reaction (a swap); nor would he for a new one');
select pg_temp.run(6, format($$ select (public.react_to_group_message(%L, 'like')).reaction $$, pg_temp.t('sam_hi')));
select is(
  (select count(*)::int from public.notifications
    where kind = 'chat_reaction' and user_id = pg_temp.person(1) and actor_id = pg_temp.person(6)),
  0, 'a new reaction on a muted crew chat writes no push');
select pg_temp.run(2, format($$ select public.take_back_group_reaction(%L) $$, pg_temp.t('sam_hi')));
select is(
  (select count(*)::int from public.group_message_reactions
    where message_id = pg_temp.t('sam_hi') and user_id = pg_temp.person(2)),
  0, 'take_back_group_reaction takes it back');
select lives_ok(format($$ select pg_temp.run(2, %L) $$,
    format('select public.take_back_group_reaction(%L)', pg_temp.t('sam_hi'))),
  'taking back nothing is fine');


-- Delete and report ------------------------------------------------------------------

select pg_temp.become(2);
select throws_ok(format($$ select public.delete_group_message(%L) $$, pg_temp.t('sam_hi')),
  'RD028', 'not_your_message', 'Jordan can''t delete Sam''s message');
select throws_ok(format($$ select public.delete_group_message(%L) $$, pg_temp.t('line')),
  'RD028', 'not_your_message', 'nobody deletes a grey line');
reset role;
select pg_temp.become(4);
select throws_ok(format($$ select public.delete_group_message(%L) $$, pg_temp.t('sam_hi')),
  'RD027', 'message_not_found', 'Riley can''t delete in a crew chat not his');
reset role;

select isnt(pg_temp.run(1, format('select public.report_group_message(%L)', pg_temp.t('jordan_lake'))), null,
  'Sam reports Jordan''s message');
select is(
  pg_temp.run(1, format('select public.report_group_message(%L)', pg_temp.t('jordan_lake'))),
  (select id::text from public.reports where message_id = pg_temp.t('jordan_lake')),
  'reporting it again returns the first report');
select is(
  (select row(reported_user_id, message_body)::text from public.reports where message_id = pg_temp.t('jordan_lake')),
  row(pg_temp.person(2), 'Lake this weekend?')::text,
  'the report names Jordan and keeps a copy of the words');
select is(pg_temp.seen(1, format('select message_id from public.reports where message_id = %L', pg_temp.t('jordan_lake'))), 1,
  'Sam reads the report''s message_id, so his phone hides the message');
select pg_temp.become(1);
select throws_ok(format($$ select public.report_group_message(%L) $$, pg_temp.t('sam_hi')),
  'RD029', 'not_reportable', 'Sam can''t report his own message');
select throws_ok(format($$ select public.report_group_message(%L) $$, pg_temp.t('line')),
  'RD029', 'not_reportable', 'nor a grey line');
reset role;
select pg_temp.become(3);
select throws_ok(format($$ select public.report_group_message(%L) $$, pg_temp.t('jordan_lake')),
  'RD027', 'message_not_found', 'Alex can''t report a message of someone he blocked: he never sees it');
reset role;
select pg_temp.become(4);
select throws_ok(format($$ select public.report_group_message(%L) $$, pg_temp.t('jordan_lake')),
  'RD027', 'message_not_found', 'Riley can''t report in a crew chat not his');
reset role;

select pg_temp.run(2, format('select public.delete_group_message(%L)', pg_temp.t('jordan_lake')));
select is(
  (select row(message_id, message_body)::text from public.reports where reporter_id = pg_temp.person(1)),
  row(null::uuid, 'Lake this weekend?')::text,
  'Jordan deletes it: the report keeps its words, with message_id null');
select is(
  (select count(*)::int from public.group_message_reactions where message_id = pg_temp.t('jordan_lake')),
  0, 'its reactions went with it');
select pg_temp.become(2);
select throws_ok(format($$ select public.delete_group_message(%L) $$, pg_temp.t('jordan_lake')),
  'RD027', 'message_not_found', 'a second delete finds nothing');
reset role;

-- A report of an event chat message still nulls its message_id on delete.
select set_config('test.party_msg', pg_temp.run(2, format(
  $$ select (public.send_message(%L, gen_random_uuid(), 'Pie?')).id $$, pg_temp.t('party'))), true);
select pg_temp.run(1, format('select public.report_message(%L)', pg_temp.t('party_msg')));
select pg_temp.run(2, format('select public.delete_message(%L)', pg_temp.t('party_msg')));
select is(
  (select row(message_id, message_body)::text from public.reports where message_body = 'Pie?'),
  row(null::uuid, 'Pie?')::text,
  'an event chat message''s report still loses its message_id when the message goes');

-- resolve_report removes from the crew message's own group.
select pg_temp.run(6, format('select public.join_group(%L)', current_setting('test.book_code')));
select pg_temp.say(6, 'book', 'morgan_book', 'Spoilers!');
select set_config('test.morgan_report',
  pg_temp.run(1, format('select public.report_group_message(%L)', pg_temp.t('morgan_book'))), true);
select lives_ok(format($$ select public.resolve_report(%L, 'remove_member') $$, pg_temp.t('morgan_report')),
  'Caleb resolves the report of a crew message by removing Morgan');
select results_eq(
  format($$ select group_id, left_at is not null from public.memberships
             where user_id = %L order by left_at is not null $$, pg_temp.person(6)),
  format($$ values (%L::uuid, false), (%L::uuid, true) $$, pg_temp.t('usuals'), pg_temp.t('book')),
  'she leaves the group whose crew chat it was, Book Club, and stays in The Usuals');


-- set_group_chat_muted, mark_group_chat_read, group_chat_summary --------------------------

select is(pg_temp.seen(1, 'select * from public.group_chat_state'), 1,
  'Sam reads his own crew chat state');
select is(pg_temp.seen(2, format('select * from public.group_chat_state where user_id = %L', pg_temp.person(1))), 0,
  'Jordan doesn''t read Sam''s');
select pg_temp.become(1);
select throws_ok(format($$ select public.set_group_chat_muted(%L, null) $$, pg_temp.t('usuals')),
  '23502', null, 'muted must be true or false');
reset role;
select pg_temp.become(4);
select throws_ok(format($$ select public.set_group_chat_muted(%L, true) $$, pg_temp.t('usuals')),
  'RD006', 'not_a_member', 'Riley can''t mute a crew chat not his');
select throws_ok(format($$ select public.mark_group_chat_read(%L) $$, pg_temp.t('usuals')),
  'RD006', 'not_a_member', 'nor mark it read');
select throws_ok(format($$ select * from public.group_chat_summary(%L) $$, pg_temp.t('usuals')),
  'RD006', 'not_a_member', 'nor read its summary');
reset role;
select pg_temp.become(5);
select throws_ok(format($$ select * from public.group_chat_summary(%L) $$, pg_temp.t('usuals')),
  'RD006', 'not_a_member', 'Casey, who left, reads no summary');
reset role;

select is(
  pg_temp.run(3, format($$ select row(s.last_message_id, s.unread_count, s.chat_muted)::text
                             from public.group_chat_summary(%L) s $$, pg_temp.t('usuals'))),
  (select row(m.id, (select count(*) from public.group_messages x
                      where x.group_id = pg_temp.t('usuals')
                        and x.user_id is distinct from pg_temp.person(3)
                        and x.user_id is distinct from pg_temp.person(2)), false)::text
     from public.group_messages m
    where m.group_id = pg_temp.t('usuals') and m.user_id is distinct from pg_temp.person(2)
    order by m.created_at desc, m.id desc limit 1),
  'Alex''s summary: the newest message he can see, never Jordan''s, and an unread count without Jordan''s or his own');
select is(
  pg_temp.run(1, format($$ select row(s.unread_count, s.chat_muted)::text
                             from public.group_chat_summary(%L) s $$, pg_temp.t('usuals'))),
  row((select count(*)::int from public.group_messages m
         where m.group_id = pg_temp.t('usuals') and m.user_id is distinct from pg_temp.person(1)
           and m.id not in (select r.message_id from public.reports r
                             where r.reporter_id = pg_temp.person(1) and r.message_id is not null)),
      true)::text,
  'Sam''s: every message since he read it but his own and those he reported, and muted');


-- The nightly clear -------------------------------------------------------------------

insert into public.group_messages (group_id, user_id, kind, body, created_at) values
  (pg_temp.t('usuals'), pg_temp.person(1), 'text', 'Old news', now() - interval '366 days'),
  (pg_temp.t('usuals'), pg_temp.person(1), 'text', 'Nearly a year', now() - interval '364 days');
select set_config('test.old', (select id::text from public.group_messages where body = 'Old news'), true);
insert into public.group_message_reactions (message_id, group_id, user_id, reaction)
values (pg_temp.t('old'), pg_temp.t('usuals'), pg_temp.person(2), 'like');
select pg_temp.run(2, format('select public.report_group_message(%L)', pg_temp.t('old')));

select is(
  (select (value #>> '{}')::int from public.app_config where key = 'crew_chat_keep_days'),
  365, 'crew chat talk is kept 365 days (crew_chat_keep_days)');
select is(public.clear_old_group_chats(), 1,
  'Done when 5: the clear deletes the one message older than a year');
select is(
  (select count(*)::int from public.group_messages where body in ('Old news', 'Nearly a year')),
  1, 'the message of 364 days stays');
select is(
  (select count(*)::int from public.group_message_reactions where message_id = pg_temp.t('old')),
  0, 'its reactions went with it');
select is(
  (select message_body from public.reports where reporter_id = pg_temp.person(2) and message_id is null),
  'Old news', 'a report of it keeps its words');
select is(public.clear_old_group_chats(now() + interval '2 days'), 1,
  'counted from two days on, the 364-day message goes too');
select results_eq(
  $$ select schedule, command from cron.job where jobname = 'clear_old_group_chats' $$,
  $$ values ('41 3 * * *'::text, 'select public.clear_old_group_chats()'::text) $$,
  'pg_cron clears the crew chats nightly');
select function_privs_are('public', 'clear_old_group_chats', array['timestamptz'], 'authenticated',
  array[]::text[], 'signed in: nobody runs the clear from the phone');
select function_privs_are('public', 'push_message_texts', array['uuid[]'], 'authenticated',
  array[]::text[], 'signed in: push_message_texts is for send-push only');
select function_privs_are('public', 'push_message_texts', array['uuid[]'], 'service_role',
  array['EXECUTE'], 'send-push, as the service role, reads the words');


-- Rate limits -----------------------------------------------------------------------

delete from public.rate_counts where user_id = pg_temp.person(2);
update public.app_config set value = '1' where key = 'rate_messages_max_count';
update public.app_config set value = '1' where key = 'rate_reactions_max_count';
select lives_ok(format($$ select pg_temp.say(2, 'usuals', 'within', 'One more') $$),
  'Jordan sends within the messages limit');
select pg_temp.become(2);
select throws_ok(format($$ select public.send_group_message(%L, gen_random_uuid(), 'Too many') $$, pg_temp.t('usuals')),
  'RD047', 'too_many_writes', 'Done when 13: sending in the crew chat is rate-limited (messages)');
select lives_ok(format($$ select public.react_to_group_message(%L, 'like') $$, pg_temp.t('alex_in')),
  'Jordan reacts within the reactions limit');
select throws_ok(format($$ select public.react_to_group_message(%L, 'like') $$, pg_temp.t('within')),
  'RD047', 'too_many_writes', 'reacting in the crew chat is rate-limited (reactions)');
reset role;
update public.app_config set value = '300' where key = 'rate_messages_max_count';
update public.app_config set value = '300' where key = 'rate_reactions_max_count';


-- register_device and the app version -----------------------------------------------

select lives_ok(
  $$ select pg_temp.run(1, $q$ select public.register_device('sam-old-phone', 'ios', 'America/Chicago') $q$) $$,
  'Done when 7: a 1.5 phone''s three-argument call still works');
select is((select app_version from public.device_tokens where token = 'sam-old-phone'), null,
  'and saves no version: an old build');
select lives_ok(
  $$ select pg_temp.run(1, $q$ select public.register_device('sam-new-phone', 'ios', 'America/Chicago', '1.6.0') $q$) $$,
  'a 1.6 phone tells its version');
select is((select app_version from public.device_tokens where token = 'sam-new-phone'), '1.6.0',
  'and it is saved');
select pg_temp.run(1, $q$ select public.register_device('sam-new-phone', 'ios', 'America/Chicago') $q$);
select is((select app_version from public.device_tokens where token = 'sam-new-phone'), null,
  'the same phone back on an old build saves no version again');
select pg_temp.become(1);
select throws_ok($$ select public.register_device('sam-new-phone', 'ios', 'America/Chicago', '1.6') $$,
  '23514', null, 'a version that isn''t major.minor.patch is refused');
reset role;
select is(
  (select value #>> '{}' from public.app_config where key = 'crew_pushes_min_app_version'),
  '1.6.0', 'crew, headcount and poll pushes need 1.6.0 (crew_pushes_min_app_version), read by send-push');
select is(pg_temp.seen(1, 'select app_version from public.device_tokens'), 2,
  'Sam reads his own phones, with their version');


-- Deleting the group takes its crew chat ----------------------------------------------

select pg_temp.run(4, format($$ select (public.react_to_group_message(%L, 'like')).reaction $$, pg_temp.t('riley_book')));
select pg_temp.run(4, format('select public.mark_group_chat_read(%L)', pg_temp.t('book')));
select pg_temp.run(4, format('select public.delete_group(%L)', pg_temp.t('book')));
select is(
  (select count(*)::int from public.group_messages where group_id = pg_temp.t('book'))
  + (select count(*)::int from public.group_message_reactions where group_id = pg_temp.t('book'))
  + (select count(*)::int from public.group_chat_state where group_id = pg_temp.t('book')),
  0, 'Done when 6 (Build 6): deleting Book Club takes its crew chat, reactions and chat state');

select * from finish();
rollback;
