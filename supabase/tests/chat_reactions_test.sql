-- Chat piece 1 (chat-1): reactions, replies and mentions, their access
-- rules, and the chat_reaction and chat_mention pushes.
--
-- The Usuals: Sam (owner), Jordan, Alex, Casey and Morgan.
--   Alex has blocked Jordan.
--   Casey has muted Friendsgiving's chat.
-- Book Club:  Riley (owner), who isn't in The Usuals.
-- Friendsgiving, Brunch and Picnic are The Usuals' events. send-push is
-- played here by the claim: one update that sets pushed_at on rows that
-- have none.
-- Done when (chat-1): 7, the server half ("The writer of a message gets one
-- push for a reaction, with no bell row. A muted chat gets none."), and 12
-- ("a person reads a reaction only where they can read the message, nobody
-- writes message_reactions from the phone, and reactions are
-- rate-limited").
begin;
create extension if not exists pgtap with schema extensions;
select plan(70);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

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
    event_starts_at => '2030-12-07 10:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.picnic', public.create_event(
    current_setting('test.usuals')::uuid, 'Picnic',
    event_starts_at => '2030-06-07 12:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
end $$;
do $$
declare
  i integer;
begin
  foreach i in array array[2, 3, 5, 6] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
insert into public.blocks (blocker_id, blocked_id)
values (auth.uid(), '00000000-0000-4000-8000-000000000002');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.set_chat_muted(current_setting('test.party')::uuid, true); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;
reset role;

-- Test person n's id.
create function pg_temp.person(n integer)
returns uuid
language sql
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

-- Sends a message as person n in an event, and keeps its id as test.<name>.
create function pg_temp.post(
  n integer, event_name text, name text, words text,
  reply_to uuid default null, mentioned uuid[] default null)
returns void
language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.person(n)), true);
  set local role authenticated;
  perform set_config('test.' || name, (public.send_message(
    current_setting('test.' || event_name)::uuid, gen_random_uuid(), words,
    reply_to, mentioned)).id::text, true);
  reset role;
end;
$$;

-- Reacts as person n to the message kept as test.<name>.
create function pg_temp.react(n integer, name text, reaction text)
returns text
language plpgsql
as $$
declare
  saved text;
begin
  perform set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.person(n)), true);
  set local role authenticated;
  saved := (public.react_to_message(current_setting('test.' || name)::uuid, reaction)).reaction;
  reset role;
  return saved;
end;
$$;

-- Takes person n's reaction back from the message kept as test.<name>.
create function pg_temp.take_back(n integer, name text)
returns void
language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.person(n)), true);
  set local role authenticated;
  perform public.take_back_reaction(current_setting('test.' || name)::uuid);
  reset role;
end;
$$;

-- How many reactions person n reads on the message kept as test.<name>.
create function pg_temp.reads(n integer, name text)
returns integer
language plpgsql
as $$
declare
  seen integer;
begin
  perform set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.person(n)), true);
  set local role authenticated;
  select count(*)::int into seen
    from public.message_reactions r
   where r.message_id = current_setting('test.' || name)::uuid;
  reset role;
  return seen;
end;
$$;

-- The pushes only: chat_reaction and chat_mention rows.
create temp view pushes as
  select n.user_id, n.kind, n.actor_id, n.data ->> 'message_id' as message_id,
         n.data ->> 'reaction' as reaction, n.pushed_at is null as unpushed
    from public.notifications n
   where n.kind in ('chat_reaction', 'chat_mention');

select pg_temp.post(1, 'party', 'pie', 'Who''s bringing pie?');
select pg_temp.post(3, 'party', 'alex_says', 'I''ll bring rolls');
select pg_temp.post(2, 'party', 'jordan_says', 'Cranberry sauce here');
select pg_temp.post(5, 'party', 'casey_says', 'Running late');
select pg_temp.post(1, 'brunch', 'brunch_msg', 'Mimosas?');
insert into public.event_messages (event_id, kind, data)
values (current_setting('test.party')::uuid, 'system', '{"change": "place"}');
select set_config('test.line',
  (select m.id::text from public.event_messages m
    where m.event_id = current_setting('test.party')::uuid and m.kind = 'system'
    order by m.created_at desc limit 1), true);


-- The table ---------------------------------------------------------------------

select is(
  (select relrowsecurity from pg_class where oid = 'public.message_reactions'::regclass),
  true, 'message_reactions has row-level security');
select is(
  (select relreplident::text from pg_class where oid = 'public.message_reactions'::regclass),
  'f', 'message_reactions has replica identity full');
select is(
  (select count(*)::int from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public'
      and tablename = 'message_reactions'),
  1, 'message_reactions is in Realtime');
select table_privs_are('public', 'message_reactions', 'authenticated', array['SELECT'],
  'signed in: the phone may only read message_reactions');
select table_privs_are('public', 'message_reactions', 'anon', array[]::text[],
  'signed out: nothing on message_reactions');


-- A member reacts, swaps and takes back ----------------------------------------------

select is(pg_temp.react(2, 'pie', 'love'), 'love', 'Jordan loves Sam''s message');
select results_eq(
  $$ select user_id, kind, actor_id, message_id, reaction, unpushed from pushes $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'chat_reaction',
             '00000000-0000-4000-8000-000000000002'::uuid, current_setting('test.pie'),
             'love', true) $$,
  'Done when 7: Sam, the writer, gets one chat_reaction push, from Jordan, waiting for send-push; nobody else does');
select is(
  (select data ->> 'title' || '/' || (data ->> 'actor_name') from public.notifications
    where kind = 'chat_reaction'),
  'Friendsgiving/Jordan', 'the push carries the event''s title and the reactor''s name');
select is(
  (select count(*)::int from public.notifications
    where kind = 'chat_reaction' and data::text like '%pie%'),
  0, 'the push row doesn''t hold the message''s words');

update public.notifications set pushed_at = now() where pushed_at is null;

select is(pg_temp.react(2, 'pie', 'haha'), 'haha', 'Jordan swaps love for haha');
select results_eq(
  $$ select user_id, reaction from public.message_reactions
      where message_id = current_setting('test.pie')::uuid $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'haha') $$,
  'one reaction per person per message: the swap replaced it');
select is(
  (select count(*)::int from pushes where unpushed), 0, 'a swap pushes nothing');
select is(pg_temp.reads(1, 'pie'), 1, 'a member, Sam, reads Jordan''s reaction');
select is(pg_temp.reads(6, 'pie'), 1, 'a member, Morgan, reads it too');

select lives_ok($$ select pg_temp.take_back(2, 'pie') $$, 'Jordan takes his reaction back');
select is(
  (select count(*)::int from public.message_reactions
    where message_id = current_setting('test.pie')::uuid),
  0, 'the reaction is gone');
select is(
  (select count(*)::int from public.notifications where pushed_at is null), 0,
  'taking a reaction back sends nothing');
select lives_ok($$ select pg_temp.take_back(2, 'pie') $$,
  'taking back a reaction that isn''t there succeeds quietly');

select is(pg_temp.react(2, 'pie', 'like'), 'like', 'Jordan reacts again');
select is(
  (select count(*)::int from pushes where kind = 'chat_reaction'), 1,
  'reacting again to the same message doesn''t push again: Sam still has one');

-- A reaction taken back before send-push claims it is never pushed.
select is(pg_temp.react(6, 'pie', 'wow'), 'wow', 'Morgan reacts wow');
select is(
  (select count(*)::int from pushes
    where actor_id = '00000000-0000-4000-8000-000000000006' and unpushed),
  1, 'Morgan''s reaction waits to push to Sam');
select lives_ok($$ select pg_temp.take_back(6, 'pie') $$, 'Morgan takes it back at once');
select is(
  (select count(*)::int from pushes where actor_id = '00000000-0000-4000-8000-000000000006'),
  0, 'the push that hadn''t gone is dropped');


-- No bell row -------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(
  (select count(*)::int from public.notifications where kind = 'chat_reaction'),
  0, 'Done when 7: no bell row: Sam can''t read his chat_reaction row');
reset role;


-- Own message, a muted chat, a block ------------------------------------------------

select is(pg_temp.react(1, 'pie', 'like'), 'like', 'Sam reacts to his own message');
select is(
  (select count(*)::int from pushes where actor_id = '00000000-0000-4000-8000-000000000001'),
  0, 'no push for a reaction to your own message');

select is(pg_temp.react(1, 'casey_says', 'love'), 'love', 'Sam reacts to Casey''s message');
select is(
  (select count(*)::int from pushes where user_id = '00000000-0000-4000-8000-000000000005'),
  0, 'Done when 7: Casey muted the chat, so she gets no push');

select is(pg_temp.react(2, 'alex_says', 'like'), 'like',
  'Jordan, whom Alex blocked, can still react to Alex''s message, as he can read it');
select is(
  (select count(*)::int from pushes where user_id = '00000000-0000-4000-8000-000000000003'),
  0, 'no push to Alex across his block');
select is(pg_temp.react(3, 'pie', 'question'), 'question', 'Alex reacts to Sam''s message');
select is(pg_temp.reads(3, 'pie'), 2,
  'Alex reads Sam''s and his own reactions on it, not Jordan''s: he blocked Jordan');
select is(pg_temp.reads(3, 'alex_says'), 0,
  'nor Jordan''s reaction on his own message');
select is(pg_temp.reads(2, 'pie'), 3,
  'Jordan reads every reaction, Alex''s too: as with messages, a block isn''t shown to the blocked');
select throws_ok($$ select pg_temp.react(3, 'jordan_says', 'like') $$,
  'RD027', 'message_not_found', 'Alex can''t react to a message of Jordan''s, whom he blocked');


-- Someone else, signed out, the phone writing ------------------------------------------

select is(pg_temp.reads(4, 'pie'), 0, 'a non-member, Riley, reads no reactions');
select throws_ok($$ select pg_temp.react(4, 'pie', 'like') $$,
  'RD027', 'message_not_found', 'a non-member, Riley, can''t react');

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select count(*) from public.message_reactions $$,
  '42501', null, 'signed out: can''t read reactions');
select throws_ok(
  format($$ select public.react_to_message(%L, 'like') $$, current_setting('test.pie')),
  '42501', null, 'signed out: can''t react');
select throws_ok(
  format($$ select public.take_back_reaction(%L) $$, current_setting('test.pie')),
  '42501', null, 'signed out: can''t take back');
reset role;

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  format($$ insert into public.message_reactions (message_id, event_id, user_id, reaction)
            values (%L, %L, auth.uid(), 'like') $$,
         current_setting('test.casey_says'), current_setting('test.party')),
  '42501', null, 'Done when 12: a member can''t insert a reaction from the phone');
select throws_ok(
  $$ update public.message_reactions set reaction = 'dislike' where user_id = auth.uid() $$,
  '42501', null, 'nor update one');
select throws_ok(
  $$ delete from public.message_reactions where user_id = auth.uid() $$,
  '42501', null, 'nor delete one');
select throws_ok(
  format($$ select public.react_to_message(%L, 'heart') $$, current_setting('test.pie')),
  '23514', null, 'an unknown reaction is refused');
select throws_ok(
  format($$ select public.react_to_message(%L, 'like') $$, current_setting('test.line')),
  'RD064', 'not_reactable', 'a grey system line can''t be reacted to');
reset role;


-- The rate limit ------------------------------------------------------------------------

update public.app_config set value = '2' where key = 'rate_reactions_max_count';
delete from public.rate_counts where kind = 'reactions';
select is(pg_temp.react(6, 'alex_says', 'like'), 'like', 'Morgan''s first reaction in the window');
select is(pg_temp.react(6, 'alex_says', 'love'), 'love', 'and her second, a swap, counts too');
select throws_ok($$ select pg_temp.react(6, 'casey_says', 'like') $$,
  'RD047', 'too_many_writes', 'Done when 12: the third trips rate_reactions_max_count');
update public.app_config set value = '300' where key = 'rate_reactions_max_count';


-- A reaction goes with its message -----------------------------------------------------

select pg_temp.post(1, 'party', 'gone_soon', 'Typo');
select is(pg_temp.react(2, 'gone_soon', 'haha'), 'haha', 'Jordan reacts to a message');
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin perform public.delete_message(current_setting('test.gone_soon')::uuid); end $$;
reset role;
select is(
  (select count(*)::int from public.message_reactions
    where message_id = current_setting('test.gone_soon')::uuid),
  0, 'deleting the message takes its reactions');

select pg_temp.post(1, 'picnic', 'picnic_msg', 'Blankets?');
select is(pg_temp.react(2, 'picnic_msg', 'like'), 'like', 'Jordan reacts in Picnic');
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin perform public.cancel_event(current_setting('test.picnic')::uuid); end $$;
reset role;
select is(
  (select count(*)::int from public.message_reactions
    where event_id = current_setting('test.picnic')::uuid),
  0, 'cancelling the event takes its reactions with its messages');
select throws_ok($$ select pg_temp.react(2, 'picnic_msg', 'love') $$,
  'RD027', 'message_not_found', 'a cancelled event''s old message can''t be reacted to');
-- A text row in a cancelled event, as the database's owner, to reach the
-- cancel check itself.
with late as (
  insert into public.event_messages (event_id, user_id, kind, body)
  values (current_setting('test.picnic')::uuid,
          '00000000-0000-4000-8000-000000000001', 'text', 'Too late')
  returning id)
select set_config('test.late', late.id::text, true) from late;
select throws_ok($$ select pg_temp.react(2, 'late', 'love') $$,
  'RD015', 'event_cancelled', 'reacting in a cancelled event is refused');


-- Replies ---------------------------------------------------------------------------------

select pg_temp.post(2, 'party', 'answer', 'Me!', current_setting('test.pie')::uuid);
select results_eq(
  $$ select reply_to_id, data from public.event_messages
      where id = current_setting('test.answer')::uuid $$,
  $$ values (current_setting('test.pie')::uuid,
             jsonb_build_object('reply_to', current_setting('test.pie'))) $$,
  'a reply keeps the original in reply_to_id, and its id as text in data.reply_to');
select throws_ok(
  $$ select pg_temp.post(2, 'party', 'x1', 'Hm', current_setting('test.line')::uuid) $$,
  'RD062', 'bad_reply', 'a grey system line can''t be replied to');
select throws_ok(
  $$ select pg_temp.post(2, 'party', 'x2', 'Hm', current_setting('test.brunch_msg')::uuid) $$,
  'RD062', 'bad_reply', 'nor a message of another event''s chat');
select throws_ok(
  $$ select pg_temp.post(3, 'party', 'x3', 'Hm', current_setting('test.jordan_says')::uuid) $$,
  'RD062', 'bad_reply', 'nor a message from someone the caller blocked');

select pg_temp.post(1, 'party', 'oops', 'Wrong chat');
select pg_temp.post(2, 'party', 'to_oops', 'Ha', current_setting('test.oops')::uuid);
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin perform public.delete_message(current_setting('test.oops')::uuid); end $$;
reset role;
select results_eq(
  $$ select reply_to_id, data ->> 'reply_to' from public.event_messages
      where id = current_setting('test.to_oops')::uuid $$,
  $$ values (null::uuid, current_setting('test.oops')) $$,
  'deleting the original sets reply_to_id to null and keeps data.reply_to, so the phone reads "Message deleted"');

-- The phones out there call send_message by name with three arguments.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select results_eq(
  format($$ select kind, body, reply_to_id, data
              from public.send_message(event_id => %L, client_id => gen_random_uuid(),
                                       body => 'Old phone') $$,
         current_setting('test.party')),
  $$ values ('text', 'Old phone', null::uuid, '{}'::jsonb) $$,
  'the three-argument call by name still works, with no reply and no mentions');
reset role;


-- Mentions --------------------------------------------------------------------------------

select throws_ok(
  $$ select pg_temp.post(1, 'party', 'y1', 'Hi', null, array[pg_temp.person(4)]) $$,
  'RD063', 'bad_mentions', 'mentioning someone the event doesn''t reach is refused');
select throws_ok(
  $$ select pg_temp.post(1, 'party', 'y2', 'Hi', null, array[pg_temp.person(2), null]) $$,
  'RD063', 'bad_mentions', 'an empty mention is refused');
select throws_ok(
  $$ select pg_temp.post(1, 'party', 'y3', 'Hi', null, array_fill(pg_temp.person(2), array[21])) $$,
  'RD063', 'bad_mentions', 'more than 20 mentions are refused');

update public.notifications set pushed_at = now() where pushed_at is null;
select pg_temp.post(1, 'party', 'shout', 'Casey, Jordan: plates?', null,
  array[pg_temp.person(5), pg_temp.person(2), pg_temp.person(5)]);
select is(
  (select data -> 'mentions' from public.event_messages
    where id = current_setting('test.shout')::uuid),
  jsonb_build_array(pg_temp.person(5)::text, pg_temp.person(2)::text),
  'data.mentions keeps each person once, in the order given, as text');
select results_eq(
  $$ select user_id, kind, actor_id, message_id, unpushed from pushes
      where message_id = current_setting('test.shout') order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'chat_mention',
             '00000000-0000-4000-8000-000000000001'::uuid, current_setting('test.shout'), true),
            ('00000000-0000-4000-8000-000000000005'::uuid, 'chat_mention',
             '00000000-0000-4000-8000-000000000001'::uuid, current_setting('test.shout'), true) $$,
  'Jordan and Casey each get a chat_mention push; Casey though she muted the chat');
select is(
  (select count(*)::int from public.notifications n
    where n.kind = 'chat_message'
      and n.user_id in (pg_temp.person(2), pg_temp.person(5))
      and n.data -> 'pending' @> jsonb_build_array(jsonb_build_object(
            'message_id', current_setting('test.shout')))),
  0, 'and no chat_message push for it: the mention is their one push');
select is(
  (select count(*)::int from public.notifications n
    where n.kind = 'chat_message' and n.user_id = pg_temp.person(6)
      and n.data -> 'pending' @> jsonb_build_array(jsonb_build_object(
            'message_id', current_setting('test.shout')))),
  1, 'Morgan, not mentioned, gets the ordinary chat_message push');

select pg_temp.post(3, 'party', 'alex_shout', 'Jordan?', null, array[pg_temp.person(2)]);
select is(
  (select count(*)::int from pushes where message_id = current_setting('test.alex_shout')),
  0, 'a mention never crosses a block: Alex blocked Jordan, so Jordan gets no chat_mention');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select is(
  (select count(*)::int from public.notifications where kind = 'chat_mention'),
  0, 'the chat_mention row is a push only: Casey can''t read it');
reset role;

select * from finish();
rollback;
