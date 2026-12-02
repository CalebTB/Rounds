-- Event chat (Sprint 9): who can read and write event_messages and
-- event_chat_state, read as each of the seven test people and signed out.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner), Jordan, Alex and Casey. Morgan joined, posted,
--               read the chat, then left.
--   Book Club:  Riley (owner), with Book swap.
--   Taylor is signed in with no profile.
-- The chat: Friendsgiving, Sam's, with three messages (Jordan, Sam,
-- Morgan's from before she left) and one grey line (Sam moved the time).
-- Done when: "Someone outside the group can't read or post."
begin;
create extension if not exists pgtap with schema extensions;
select plan(69);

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
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform set_config('test.jordan_hi', (public.send_message(
    current_setting('test.party')::uuid, 'a0000000-0000-4000-8000-000000000001', 'Hi all')).id::text, true);
  perform public.set_chat_muted(current_setting('test.party')::uuid, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.sam_hi', (public.send_message(
    current_setting('test.party')::uuid, 'a0000000-0000-4000-8000-000000000002', 'Bring pie')).id::text, true);
  perform public.update_event(current_setting('test.party')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 17:00 America/Chicago', event_place_name => 'Sam''s',
    event_time_zone => 'America/Chicago');
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.mark_chat_read(current_setting('test.party')::uuid); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  perform set_config('test.morgan_bye', (public.send_message(
    current_setting('test.party')::uuid, 'a0000000-0000-4000-8000-000000000003', 'Bye soon')).id::text, true);
  perform public.mark_chat_read(current_setting('test.party')::uuid);
  perform public.leave_group(current_setting('test.usuals')::uuid);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_swap', public.create_event(
    current_setting('test.book_club')::uuid, 'Book swap',
    event_starts_on => '2030-12-05', event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.riley_hi', (public.send_message(
    current_setting('test.book_swap')::uuid, 'a0000000-0000-4000-8000-000000000004', 'Bring two')).id::text, true);
end $$;
reset role;

do $$ begin
  perform set_config('test.line', (select m.id::text from public.event_messages m
    where m.event_id = current_setting('test.party')::uuid and m.kind = 'system'), true);
end $$;


-- The tables' rules -------------------------------------------------------------

select is(
  (select count(*)::int from pg_class
    where oid in ('public.event_messages'::regclass, 'public.event_chat_state'::regclass)
      and relrowsecurity),
  2, 'row-level security is on for event_messages and event_chat_state');
select results_eq(
  $$ select tablename::text collate "default", cmd::text collate "default"
       from pg_policies
      where schemaname = 'public' and tablename in ('event_messages', 'event_chat_state')
      order by tablename, cmd $$,
  $$ values ('event_chat_state', 'SELECT'), ('event_messages', 'SELECT') $$,
  'each table has one policy, for reading; nothing is written from the phone');
select is(
  (select count(*)::int from information_schema.table_privileges
    where table_schema = 'public' and table_name in ('event_messages', 'event_chat_state')
      and grantee in ('anon', 'authenticated', 'PUBLIC')
      and not (grantee = 'authenticated' and privilege_type = 'SELECT')),
  0, 'signed in reads and nothing more; signed out has no privilege at all');


-- Members read the chat ---------------------------------------------------------

set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select kind, body from public.event_messages order by created_at, kind desc, body $$,
  $$ values ('text'::text, 'Bring pie'::text), ('text', 'Bye soon'), ('text', 'Hi all'), ('system', '') $$,
  'Sam, the host, reads every message of his event and its grey line, Morgan''s too');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is((select count(*)::int from public.event_messages), 4,
  'Jordan, a member, reads all four');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is((select count(*)::int from public.event_messages), 4,
  'Alex, a member with no reply, reads all four');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select is((select count(*)::int from public.event_messages), 4,
  'Casey, a member who never opened the chat, reads all four');
select lives_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'a0000000-0000-4000-8000-000000000005', 'On my way') $$,
  'Casey posts, whatever her reply');


-- Someone who left --------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is((select count(*)::int from public.event_messages), 0,
  'Morgan, who left, reads no message, her own included');
select is((select count(*)::int from public.event_chat_state), 0,
  'Morgan no longer reads her own chat state for the group''s event');
select throws_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'a0000000-0000-4000-8000-000000000006', 'Still here?') $$,
  'RD007', 'event_not_found', 'Morgan can''t post after leaving');
select throws_ok(
  $$ select public.chat_summary(current_setting('test.party')::uuid) $$,
  'RD007', 'event_not_found', 'Morgan can''t read the Chat card');
select throws_ok(
  $$ select public.mark_chat_read(current_setting('test.party')::uuid) $$,
  'RD007', 'event_not_found', 'Morgan can''t mark it read');
select throws_ok(
  $$ select public.delete_message(current_setting('test.morgan_bye')::uuid) $$,
  'RD027', 'message_not_found', 'Morgan can''t delete her own old message once she has left');
select throws_ok(
  $$ select public.report_message(current_setting('test.jordan_hi')::uuid) $$,
  'RD027', 'message_not_found', 'Morgan can''t report a message once she has left');


-- Someone in another group ----------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select results_eq(
  $$ select body from public.event_messages $$,
  $$ values ('Bring two'::text) $$,
  'Done when: Riley, in Book Club, reads only her own group''s chat');
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.party')::uuid),
  0, 'Riley finds nothing by asking for Friendsgiving''s messages');
select throws_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'a0000000-0000-4000-8000-000000000007', 'Hello?') $$,
  'RD007', 'event_not_found', 'Done when: Riley can''t post in The Usuals'' chat');
select throws_ok(
  $$ select public.chat_summary(current_setting('test.party')::uuid) $$,
  'RD007', 'event_not_found', 'Riley can''t read Friendsgiving''s Chat card');
select throws_ok(
  $$ select public.set_chat_muted(current_setting('test.party')::uuid, true) $$,
  'RD007', 'event_not_found', 'Riley can''t mute Friendsgiving''s chat');
select throws_ok(
  $$ select public.mark_chat_read(current_setting('test.party')::uuid) $$,
  'RD007', 'event_not_found', 'Riley can''t mark Friendsgiving''s chat read');
select throws_ok(
  $$ select public.delete_message(current_setting('test.sam_hi')::uuid) $$,
  'RD027', 'message_not_found', 'Riley can''t delete a message she can''t read');
select throws_ok(
  $$ select public.report_message(current_setting('test.sam_hi')::uuid) $$,
  'RD027', 'message_not_found', 'Riley can''t report a message she can''t read');
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.party')::uuid),
  0, 'still nothing for Riley after trying');


-- Taylor, signed in with no profile ----------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is((select count(*)::int from public.event_messages), 0, 'Taylor reads no message');
select is((select count(*)::int from public.event_chat_state), 0, 'Taylor reads no chat state');
select throws_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'a0000000-0000-4000-8000-000000000008', 'Hi') $$,
  'RD007', 'event_not_found', 'Taylor can''t post');
select throws_ok(
  $$ select public.set_chat_muted(current_setting('test.book_swap')::uuid, false) $$,
  'RD007', 'event_not_found', 'Taylor can''t mute a chat');


-- Nothing is written directly -----------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.event_messages (event_id, user_id, kind, body, client_id)
     values (current_setting('test.party')::uuid, auth.uid(), 'text', 'Sneaky',
             'a0000000-0000-4000-8000-000000000009') $$,
  '42501', null, 'Jordan can''t insert a message past send_message');
select throws_ok(
  $$ update public.event_messages set body = 'Edited'
      where id = current_setting('test.jordan_hi')::uuid $$,
  '42501', null, 'Jordan can''t edit his message');
select throws_ok(
  $$ delete from public.event_messages where id = current_setting('test.jordan_hi')::uuid $$,
  '42501', null, 'Jordan can''t delete past delete_message');
select throws_ok(
  $$ insert into public.event_chat_state (event_id, user_id, muted)
     values (current_setting('test.party')::uuid, auth.uid(), false) $$,
  '42501', null, 'Jordan can''t write his chat state directly');
select throws_ok(
  $$ update public.event_chat_state set last_read_at = now() + interval '1 year' $$,
  '42501', null, 'Jordan can''t move his read time directly');


-- Only your own chat state ----------------------------------------------------------------------

select results_eq(
  $$ select user_id, muted, last_read_at is null from public.event_chat_state $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, true, true) $$,
  'Jordan reads his own chat state only: muted, never read');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select user_id, muted, last_read_at = now() from public.event_chat_state $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid, false, true) $$,
  'Alex reads his own only: read, not muted');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is((select count(*)::int from public.event_chat_state), 0,
  'Sam, the host and owner, reads nobody''s chat state, having none of his own');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is((select count(*)::int from public.event_chat_state), 0,
  'Riley reads none of The Usuals'' chat state');
select lives_ok(
  $$ select public.set_chat_muted(current_setting('test.book_swap')::uuid, true) $$,
  'Riley mutes her own group''s chat');
select results_eq(
  $$ select event_id, user_id, muted from public.event_chat_state $$,
  $$ values (current_setting('test.book_swap')::uuid, '00000000-0000-4000-8000-000000000004'::uuid, true) $$,
  'and reads that one row');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ select public.set_chat_muted(current_setting('test.party')::uuid, true) $$,
  'Alex mutes his chat');
reset role;
select results_eq(
  $$ select user_id, muted from public.event_chat_state
      where event_id = current_setting('test.party')::uuid order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, true),
            ('00000000-0000-4000-8000-000000000003'::uuid, true),
            ('00000000-0000-4000-8000-000000000006'::uuid, false) $$,
  'every write landed on its caller''s own row, and nobody else''s');
set local role authenticated;


-- Only your own messages are deleted ------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select throws_ok(
  $$ select public.delete_message(current_setting('test.jordan_hi')::uuid) $$,
  'RD028', 'not_your_message', 'Alex can''t delete Jordan''s message');
select throws_ok(
  $$ select public.delete_message(current_setting('test.line')::uuid) $$,
  'RD028', 'not_your_message', 'Alex can''t delete a grey line');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.delete_message(current_setting('test.jordan_hi')::uuid) $$,
  'RD028', 'not_your_message', 'Sam, the host and the group''s owner, can''t delete Jordan''s message');
select throws_ok(
  $$ select public.delete_message(current_setting('test.line')::uuid) $$,
  'RD028', 'not_your_message', 'Sam can''t delete the grey line for his own change');
select throws_ok(
  $$ select public.delete_message(current_setting('test.morgan_bye')::uuid) $$,
  'RD028', 'not_your_message', 'Sam can''t delete the message of Morgan, who left');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.delete_message(current_setting('test.jordan_hi')::uuid) $$,
  'Jordan deletes his own message');
select throws_ok(
  $$ select public.delete_message(current_setting('test.jordan_hi')::uuid) $$,
  'RD027', 'message_not_found', 'deleting it again finds nothing');
select throws_ok(
  $$ select public.delete_message(null) $$,
  'RD027', 'message_not_found', 'deleting no message finds nothing');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is(
  (select count(*)::int from public.event_messages where id = current_setting('test.jordan_hi')::uuid),
  0, 'Jordan''s message is gone for Alex too: removed for everyone');


-- Reports: the copy stays out of reach ----------------------------------------------------------

select lives_ok(
  $$ select public.report_message(current_setting('test.sam_hi')::uuid) $$,
  'Alex reports Sam''s message');
select throws_ok(
  $$ select message_body from public.reports $$,
  '42501', null, 'Alex can''t read the copy he made');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id, message_id)
     values (auth.uid(), '00000000-0000-4000-8000-000000000001', current_setting('test.sam_hi')::uuid) $$,
  '42501', null, 'a message is reported only through report_message');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is((select count(*)::int from public.reports), 0,
  'Sam, reported, can''t tell he was');


-- Signed out ----------------------------------------------------------------------------------------

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select throws_ok($$ select id from public.event_messages $$, '42501', null,
  'signed out: can''t read event_messages');
select throws_ok($$ select muted from public.event_chat_state $$, '42501', null,
  'signed out: can''t read event_chat_state');
select throws_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'a0000000-0000-4000-8000-00000000000a', 'Hi') $$,
  '42501', null, 'signed out: can''t post');
select throws_ok(
  $$ select public.delete_message(current_setting('test.sam_hi')::uuid) $$,
  '42501', null, 'signed out: can''t delete');
select throws_ok(
  $$ select public.report_message(current_setting('test.sam_hi')::uuid) $$,
  '42501', null, 'signed out: can''t report');
select throws_ok(
  $$ select public.set_chat_muted(current_setting('test.party')::uuid, true) $$,
  '42501', null, 'signed out: can''t mute');
select throws_ok(
  $$ select public.mark_chat_read(current_setting('test.party')::uuid) $$,
  '42501', null, 'signed out: can''t mark read');
select throws_ok(
  $$ select public.chat_summary(current_setting('test.party')::uuid) $$,
  '42501', null, 'signed out: can''t read the Chat card');

-- Signed in with no user id: the functions say so.
set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'a0000000-0000-4000-8000-00000000000b', 'Hi') $$,
  'RD001', 'not_signed_in', 'no user: send_message says not signed in');
select throws_ok(
  $$ select public.chat_summary(current_setting('test.party')::uuid) $$,
  'RD001', 'not_signed_in', 'no user: chat_summary says not signed in');
reset role;


-- Who runs what -------------------------------------------------------------------------------------

select is(
  (select count(*)::int from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.proname in ('notify_people', 'clear_old_chats')
      and (has_function_privilege('authenticated', p.oid, 'execute')
           or has_function_privilege('anon', p.oid, 'execute')
           or has_function_privilege('service_role', p.oid, 'execute'))),
  0, 'only the database''s owner runs notify_people and clear_old_chats');
select is(
  (select count(*)::int from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.proname in ('chat_follows_event', 'claim_chat_pushes')
      and (has_function_privilege('authenticated', p.oid, 'execute')
           or has_function_privilege('anon', p.oid, 'execute'))),
  0, 'nobody from the app calls the two trigger functions');
select is(
  (select count(*)::int from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.proname in ('send_message', 'delete_message', 'report_message', 'set_chat_muted',
                        'mark_chat_read', 'chat_summary')),
  6, 'each server function has one signature, so PostgREST never has to choose');


-- Realtime ------------------------------------------------------------------------------------------

select ok(
  exists (select 1 from pg_publication_tables
           where pubname = 'supabase_realtime' and schemaname = 'public'
             and tablename = 'event_messages'),
  'event_messages is in Realtime');
select ok(
  not exists (select 1 from pg_publication_tables
               where pubname = 'supabase_realtime' and schemaname = 'public'
                 and tablename = 'event_chat_state'),
  'event_chat_state isn''t: it is one person''s own');

select * from finish();
rollback;
