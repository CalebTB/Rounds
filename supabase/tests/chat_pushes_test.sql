-- Event chat (Sprint 9): the chat_message push and its one bell row per
-- person per chat.
--
-- The Usuals: Sam (owner), Jordan, Alex, Casey and Morgan.
--   Alex has blocked Jordan.
--   Casey has muted Friendsgiving's chat.
--   Morgan has chat pushes off in her settings (notification_prefs).
-- Book Club:  Riley (owner). Taylor is signed in with no profile.
-- Friendsgiving is Sam's. send-push is played here by the service role's
-- claim: one update that sets pushed_at on rows that have none.
-- Done when: "A muted chat sends no push."
begin;
create extension if not exists pgtap with schema extensions;
select plan(28);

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

update public.notification_prefs set chat_messages = false
 where user_id = '00000000-0000-4000-8000-000000000006';

-- Sends a message as person n and keeps its id as test.<name>.
create function pg_temp.post(n integer, name text, words text)
returns void
language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', format(
    '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(n::text, 12, '0')), true);
  set local role authenticated;
  perform set_config('test.' || name, (public.send_message(
    current_setting('test.party')::uuid, gen_random_uuid(), words)).id::text, true);
  reset role;
end;
$$;

-- Everyone's chat rows: who, how many messages, how many waiting to push,
-- and whether send-push still has to look at it.
create temp view chat_rows as
  select n.user_id, (n.data ->> 'message_count')::int as messages,
         jsonb_array_length(coalesce(n.data -> 'pending', '[]')) as pending,
         n.pushed_at is null as unpushed
    from public.notifications n
   where n.kind = 'chat_message';


-- The first message --------------------------------------------------------------

select pg_temp.post(2, 'm1', 'Hi all');

select results_eq(
  $$ select user_id, messages, pending, unpushed from chat_rows order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 1, 1, true),
            ('00000000-0000-4000-8000-000000000005'::uuid, 1, 0, true),
            ('00000000-0000-4000-8000-000000000006'::uuid, 1, 1, true) $$,
  'Jordan posts: Sam gets a row with a push waiting; Casey, muted, a row with none; Morgan''s waits for send-push to read her switch. Not Jordan, the sender, not Alex, who blocked him, not Riley or Taylor');
select results_eq(
  $$ select actor_id, event_id, data from public.notifications
      where kind = 'chat_message' and user_id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, current_setting('test.party')::uuid,
             jsonb_build_object(
               'title', 'Friendsgiving', 'starts_at', '2030-11-28T22:00:00Z',
               'time_zone', 'America/Chicago', 'actor_name', 'Jordan',
               'message_count', 1,
               'sender_ids', jsonb_build_array('00000000-0000-4000-8000-000000000002'),
               'pending', jsonb_build_array(jsonb_build_object(
                 'message_id', current_setting('test.m1'), 'actor_name', 'Jordan')))) $$,
  'Sam''s row: the event''s snapshot, Jordan as the actor, and the message to push by its id');
select is(
  (select count(*)::int from public.notifications where data::text like '%Hi all%'),
  0, 'no bell row holds the message''s words');


-- One row per chat until it is read ------------------------------------------------

select pg_temp.post(2, 'm2', 'Anyone need a ride?');
select results_eq(
  $$ select user_id, messages, pending from chat_rows order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 2, 2),
            ('00000000-0000-4000-8000-000000000005'::uuid, 2, 0),
            ('00000000-0000-4000-8000-000000000006'::uuid, 2, 2) $$,
  'Jordan''s second message joins each row: two messages, and for Sam two pushes waiting, one each');

select pg_temp.post(5, 'm3', 'I do');
select results_eq(
  $$ select user_id, messages, pending from chat_rows order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 3, 3),
            ('00000000-0000-4000-8000-000000000002'::uuid, 1, 1),
            ('00000000-0000-4000-8000-000000000003'::uuid, 1, 1),
            ('00000000-0000-4000-8000-000000000005'::uuid, 2, 0),
            ('00000000-0000-4000-8000-000000000006'::uuid, 3, 3) $$,
  'Casey posts: Sam''s row grows to three; Jordan and Alex hear from Casey; Casey gets nothing for her own');
select results_eq(
  $$ select actor_id, data ->> 'actor_name', data -> 'sender_ids'
       from public.notifications
      where kind = 'chat_message' and user_id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values ('00000000-0000-4000-8000-000000000005'::uuid, 'Casey'::text,
             '["00000000-0000-4000-8000-000000000005", "00000000-0000-4000-8000-000000000002"]'::jsonb) $$,
  'Sam''s row reads "Casey and 1 other wrote": Casey last, Jordan once');


-- send-push claims ---------------------------------------------------------------------

set local role service_role;
select results_eq(
  $$ update public.notifications set pushed_at = now()
      where user_id = '00000000-0000-4000-8000-000000000001' and pushed_at is null
     returning data ? 'pending',
               (select array_agg(x ->> 'message_id' order by o)
                  from jsonb_array_elements(data -> 'sending') with ordinality as s(x, o)) $$,
  $$ values (false, array[current_setting('test.m1'), current_setting('test.m2'), current_setting('test.m3')]) $$,
  'send-push''s claim takes Sam''s row with its three messages to push, one each, oldest first');
select results_eq(
  $$ update public.notifications set pushed_at = now()
      where user_id = '00000000-0000-4000-8000-000000000005' and pushed_at is null
     returning data -> 'sending' $$,
  $$ values ('[]'::jsonb) $$,
  'Done when: the claim of Casey''s muted row has nothing to push');
select is(
  (select count(*)::int from public.notifications where pushed_at is null
     and user_id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005')),
  0, 'a second claim finds neither row');
reset role;

-- The clock: Sam's row was last written 5 minutes ago.
update public.notifications set created_at = now() - interval '5 minutes'
 where kind = 'chat_message' and user_id = '00000000-0000-4000-8000-000000000001';

select pg_temp.post(2, 'm4', 'Leaving now');
select results_eq(
  $$ select n.user_id, (n.data ->> 'message_count')::int, n.data -> 'pending' -> 0 ->> 'message_id',
            jsonb_array_length(n.data -> 'sending'), n.pushed_at is null
       from public.notifications n
      where n.kind = 'chat_message'
        and n.user_id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005')
      order by n.user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 4, current_setting('test.m4'), 3, true),
            ('00000000-0000-4000-8000-000000000005'::uuid, 3, null, 0, false) $$,
  'a message after the claim: Sam''s same row has it waiting and is up for send-push again; Casey''s, muted, counts it and stays pushed');
select is(
  (select count(*)::int from public.notifications where kind = 'chat_message'
     and user_id = '00000000-0000-4000-8000-000000000001'),
  1, 'Sam still has one row for the chat');
select ok(
  (select created_at = now() from public.notifications where kind = 'chat_message'
     and user_id = '00000000-0000-4000-8000-000000000001'),
  'and it moved to the latest message''s time, so the bell shows it as new');


-- A blocked sender never reaches the blocker ---------------------------------------------

select results_eq(
  $$ select messages, pending from chat_rows where user_id = '00000000-0000-4000-8000-000000000003' $$,
  $$ values (1, 1) $$,
  'Alex''s row has Casey''s message only: none of Jordan''s four, no push and no count');
select is(
  (select count(*)::int from public.notifications n,
          jsonb_array_elements(coalesce(n.data -> 'pending', '[]') || coalesce(n.data -> 'sending', '[]')) x
    where n.user_id = '00000000-0000-4000-8000-000000000003'
      and x ->> 'actor_name' = 'Jordan'),
  0, 'not one of Jordan''s messages is waiting to push to Alex');


-- Read, then a new row ---------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok($$ select public.mark_chat_read(current_setting('test.party')::uuid) $$,
  'Sam reads the chat');
reset role;
-- The clock: the row was last written 2 minutes ago, and Sam read it 1
-- minute ago.
update public.notifications set created_at = now() - interval '2 minutes'
 where kind = 'chat_message' and user_id = '00000000-0000-4000-8000-000000000001';
update public.event_chat_state set last_read_at = now() - interval '1 minute'
 where user_id = '00000000-0000-4000-8000-000000000001';

select pg_temp.post(2, 'm5', 'See you there');
select results_eq(
  $$ select messages, pending, unpushed from chat_rows
      where user_id = '00000000-0000-4000-8000-000000000001' order by messages $$,
  $$ values (1, 1, true), (4, 1, true) $$,
  'the next message after Sam read starts a new row; the old one stays as it was');

select pg_temp.post(3, 'm6', 'Me too');
select results_eq(
  $$ select messages, data -> 'sender_ids'
       from public.notifications n
       cross join lateral (select (n.data ->> 'message_count')::int as messages) c
      where n.kind = 'chat_message' and n.user_id = '00000000-0000-4000-8000-000000000001'
      order by messages $$,
  $$ values (2, '["00000000-0000-4000-8000-000000000003", "00000000-0000-4000-8000-000000000002"]'::jsonb),
            (4, '["00000000-0000-4000-8000-000000000002", "00000000-0000-4000-8000-000000000005"]'::jsonb) $$,
  'Alex''s message joins the new row, not the read one, which still ends with Jordan''s m4');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select count(*)::int from public.notifications where kind = 'chat_message' $$,
  $$ values (2) $$,
  'Sam reads his two chat rows in his bell');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select user_id, (data ->> 'message_count')::int from public.notifications where kind = 'chat_message' $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 2) $$,
  'Jordan reads only his own: Casey''s and Alex''s messages, never his');
reset role;


-- Unmuting, a new title, leaving -------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select is(public.set_chat_muted(current_setting('test.party')::uuid, false), false,
  'Casey turns the chat''s bell back on');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.update_event(current_setting('test.party')::uuid, 'Friendsgiving 2030',
    event_starts_at => '2030-11-28 16:00 America/Chicago', event_place_name => 'Sam''s',
    event_time_zone => 'America/Chicago');
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.leave_group(current_setting('test.usuals')::uuid); end $$;
reset role;

select pg_temp.post(2, 'm7', 'Pie is done');
select results_eq(
  $$ select n.data -> 'pending' -> -1 ->> 'message_id', n.pushed_at is null, n.data ->> 'title'
       from public.notifications n
      where n.kind = 'chat_message' and n.user_id = '00000000-0000-4000-8000-000000000005' $$,
  $$ values (current_setting('test.m7'), true, 'Friendsgiving 2030'::text) $$,
  'unmuted, Casey''s row has Jordan''s next message to push, under the event''s new title');
select results_eq(
  $$ select messages from chat_rows where user_id = '00000000-0000-4000-8000-000000000006' $$,
  $$ values (6) $$,
  'Morgan, who left, hears nothing more: her row stopped at the six from before she went');


-- Other kinds aren't touched by the claim ----------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.create_event(current_setting('test.usuals')::uuid, 'Pizza',
    event_starts_on => '2030-12-11', event_time_zone => 'America/Chicago');
end $$;
set local role service_role;
select results_eq(
  $$ update public.notifications set pushed_at = now()
      where kind = 'event_new' and user_id = '00000000-0000-4000-8000-000000000002'
     returning data ? 'sending', data ->> 'title' $$,
  $$ values (false, 'Pizza'::text) $$,
  'claiming an event_new row leaves its data as it was');
reset role;


-- The kind and the claim's trigger --------------------------------------------------------------

select lives_ok(
  $$ insert into public.notifications (user_id, kind, data)
     values ('00000000-0000-4000-8000-000000000001', 'chat_message', '{}') $$,
  'chat_message is a known kind');
select throws_ok(
  $$ insert into public.notifications (user_id, kind, data)
     values ('00000000-0000-4000-8000-000000000001', 'chat_typing', '{}') $$,
  '23514', null, 'a kind that isn''t known is still refused');
select throws_ok(
  $$ select public.notify_people(array['00000000-0000-4000-8000-000000000001'::uuid], 'chat_message',
       current_setting('test.party')::uuid, '00000000-0000-4000-8000-000000000002', '{}') $$,
  'P0001', 'chat_message needs an event, an actor and data.message_id',
  'notify_people refuses a chat_message with no message');
select is(
  (select count(*)::int from public.notifications where kind = 'chat_message'
     and user_id = '00000000-0000-4000-8000-000000000004'),
  0, 'Riley, in another group, has no chat row at all');
select is(
  (select count(*)::int from public.notifications where kind = 'chat_message'
     and user_id = '00000000-0000-4000-8000-000000000007'),
  0, 'nor does Taylor');

select * from finish();
rollback;
