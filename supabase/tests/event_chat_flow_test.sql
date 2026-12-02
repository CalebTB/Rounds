-- Event chat (Sprint 9): sending and retrying, the text rules, blocks,
-- reports, cancelling and the Chat card.
--
-- The Usuals: Sam (owner), Jordan, Alex, Casey and Morgan.
-- Book Club:  Riley (owner).
-- Taylor is signed in with no profile.
-- The chats:
--   Friendsgiving  Sam's. Five messages, set 50 to 10 minutes ago:
--                    m1 Jordan  Hi all
--                    m2 Sam     Bring pie
--                    m3 Alex    Count me in
--                    m4 Jordan  Anyone need a ride?
--                    m5 Casey   I do
--   Game night     Sam's date poll, still picking its day.
-- Done when:
--   "A message typed offline goes out once when the phone is back online,
--   never twice." The server's part: a retried client_id posts once.
--   "A reported message is hidden for the reporter only, and a blocked
--   person's messages for the blocker only."
--   "Cancelling removes them at once."
begin;
create extension if not exists pgtap with schema extensions;
select plan(68);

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
  perform set_config('test.poll', public.create_poll(null, 'Game night',
    array['2030-01-15', '2030-01-16']::date[], '20:00', 'America/Chicago')::text, true);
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
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;


-- Sending, and a retry ----------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select event_id, user_id, kind, body, client_id, data, created_at = now()
       from public.send_message(current_setting('test.party')::uuid,
              'b0000000-0000-4000-8000-000000000001', E'  Hi all \n') $$,
  $$ values (current_setting('test.party')::uuid, '00000000-0000-4000-8000-000000000002'::uuid,
             'text'::text, 'Hi all'::text, 'b0000000-0000-4000-8000-000000000001'::uuid,
             '{}'::jsonb, true) $$,
  'Jordan posts: the row comes back, trimmed, as his');
do $$ begin
  perform set_config('test.m1', (select m.id::text from public.event_messages m
    where m.client_id = 'b0000000-0000-4000-8000-000000000001'), true);
end $$;
select results_eq(
  $$ select id::text, body
       from public.send_message(current_setting('test.party')::uuid,
              'b0000000-0000-4000-8000-000000000001', 'Hi all') $$,
  $$ values (current_setting('test.m1'), 'Hi all'::text) $$,
  'Done when: the phone retries the same send, and gets the same row back');
select results_eq(
  $$ select id::text, body
       from public.send_message(current_setting('test.party')::uuid,
              'b0000000-0000-4000-8000-000000000001', 'Hi all, edited offline') $$,
  $$ values (current_setting('test.m1'), 'Hi all'::text) $$,
  'a retry never changes what was posted');
select is(
  (select count(*)::int from public.event_messages where user_id = auth.uid()),
  1, 'Done when: three sends with one client_id posted once');
select throws_ok(
  $$ select public.send_message(current_setting('test.poll')::uuid,
       'b0000000-0000-4000-8000-000000000001', 'Hi all') $$,
  'RD030', 'client_id_taken', 'the same client_id in another chat is refused, not merged');
select throws_ok(
  $$ select public.send_message(current_setting('test.party')::uuid, null, 'No id') $$,
  '23502', null, 'a send with no client_id is refused');
reset role;
select results_eq(
  $$ select (data ->> 'message_count')::int, jsonb_array_length(data -> 'pending')
       from public.notifications
      where user_id = '00000000-0000-4000-8000-000000000003' and kind = 'chat_message' $$,
  $$ values (1, 1) $$,
  'the retries told nobody again: Alex''s bell counts one message, one push');
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'b0000000-0000-4000-8000-000000000001', 'Count me in') $$,
  'Alex can use the same client_id as Jordan: it is unique per sender');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'b0000000-0000-4000-8000-000000000002', 'Bring pie') $$,
  'Sam, the host, posts');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'b0000000-0000-4000-8000-000000000003', 'Anyone need a ride?') $$,
  'Jordan posts again');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select lives_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'b0000000-0000-4000-8000-000000000004', 'I do') $$,
  'Casey posts');
reset role;

-- The clock: m1 to m5, 50 to 10 minutes ago.
do $$ begin
  update public.event_messages m
     set created_at = now() - case m.body
           when 'Hi all' then interval '50 minutes'
           when 'Bring pie' then interval '40 minutes'
           when 'Count me in' then interval '30 minutes'
           when 'Anyone need a ride?' then interval '20 minutes'
           when 'I do' then interval '10 minutes' end
   where m.event_id = current_setting('test.party')::uuid;
  perform set_config('test.m2', (select m.id::text from public.event_messages m where m.body = 'Bring pie'), true);
  perform set_config('test.m3', (select m.id::text from public.event_messages m where m.body = 'Count me in'), true);
  perform set_config('test.m4', (select m.id::text from public.event_messages m where m.body = 'Anyone need a ride?'), true);
  perform set_config('test.m5', (select m.id::text from public.event_messages m where m.body = 'I do'), true);
end $$;
set local role authenticated;


-- Polls have chat too -------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select results_eq(
  $$ select e.status, (select m.body from public.send_message(e.id,
                         'b0000000-0000-4000-8000-000000000005', 'Tuesday works') m)
       from public.events e where e.id = current_setting('test.poll')::uuid $$,
  $$ values ('polling'::text, 'Tuesday works'::text) $$,
  'Morgan posts in a date poll still picking its day');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select body from public.event_messages where event_id = current_setting('test.poll')::uuid $$,
  $$ values ('Tuesday works'::text) $$,
  'Sam reads it in the poll''s chat');


-- The text rules -------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.send_message(current_setting('test.poll')::uuid, gen_random_uuid(), '') $$,
  '23514', null, 'an empty message is refused');
select throws_ok(
  $$ select public.send_message(current_setting('test.poll')::uuid, gen_random_uuid(), '    ') $$,
  '23514', null, 'a message of spaces is refused');
select throws_ok(
  $$ select public.send_message(current_setting('test.poll')::uuid, gen_random_uuid(), E' \n\t\r\n ') $$,
  '23514', null, 'a message of line breaks and tabs is refused');
select throws_ok(
  $$ select public.send_message(current_setting('test.poll')::uuid, gen_random_uuid(), null) $$,
  '23514', null, 'no message at all is refused');
select throws_ok(
  $$ select public.send_message(current_setting('test.poll')::uuid, gen_random_uuid(), chr(8203) || chr(8203)) $$,
  '23514', null, 'a message of zero-width spaces, which show nothing, is refused');
select throws_ok(
  $$ select public.send_message(current_setting('test.poll')::uuid, gen_random_uuid(), 'ring' || chr(7)) $$,
  '23514', null, 'a control character other than a tab or a line break is refused');
select throws_ok(
  $$ select public.send_message(current_setting('test.poll')::uuid, gen_random_uuid(), chr(8238) || 'olleh') $$,
  '23514', null, 'a text-direction override is refused');
select results_eq(
  $$ select char_length(body) from public.send_message(current_setting('test.poll')::uuid,
       gen_random_uuid(), repeat('a', 1000)) $$,
  $$ values (1000) $$,
  'a message of chat_message_max_length (1000) characters is fine');
select throws_ok(
  $$ select public.send_message(current_setting('test.poll')::uuid, gen_random_uuid(), repeat('a', 1001)) $$,
  '23514', 'body is longer than 1000 characters', 'one character more is refused');
select results_eq(
  $$ select char_length(body) from public.send_message(current_setting('test.poll')::uuid,
       gen_random_uuid(), repeat('é', 1000)) $$,
  $$ values (1000) $$,
  'the limit counts characters, not bytes');
select results_eq(
  $$ select char_length(body) from public.send_message(current_setting('test.poll')::uuid,
       gen_random_uuid(), '  ' || repeat('b', 1000) || E'\n ') $$,
  $$ values (1000) $$,
  'the limit is checked on the trimmed message');
select results_eq(
  $$ select body from public.send_message(current_setting('test.poll')::uuid,
       gen_random_uuid(), E'Line one\n\nLine two') $$,
  $$ values (E'Line one\n\nLine two'::text) $$,
  'a message keeps its lines');

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select results_eq(
  $$ select key, value from public.app_config
      where key in ('chat_message_max_length', 'chat_keep_days') order by key $$,
  $$ values ('chat_keep_days'::text, '7'::jsonb), ('chat_message_max_length', '1000'::jsonb) $$,
  'the two chat limits are in app_config, readable signed out, for the phone''s countdown and counter');
set local role authenticated;


-- Blocks hide a sender from the blocker only ------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
insert into public.blocks (blocker_id, blocked_id)
values (auth.uid(), '00000000-0000-4000-8000-000000000002');

select results_eq(
  $$ select body from public.event_messages
      where event_id = current_setting('test.party')::uuid order by created_at $$,
  $$ values ('Bring pie'::text), ('Count me in'), ('I do') $$,
  'Done when: Alex, who blocked Jordan, reads none of Jordan''s messages');
select is(
  (select count(*)::int from public.event_messages where id = current_setting('test.m1')::uuid),
  0, 'Alex finds Jordan''s message even by its id: nothing');
select results_eq(
  $$ select last_message_id::text, last_message_body, unread_count, chat_muted, chat_read_at
       from public.chat_summary(current_setting('test.party')::uuid) $$,
  $$ values (current_setting('test.m5'), 'I do'::text, 2, false, null::timestamptz) $$,
  'Alex''s Chat card: Casey''s message last, and two unread (Sam''s and Casey''s; not his own, not Jordan''s)');
select throws_ok(
  $$ select public.report_message(current_setting('test.m4')::uuid) $$,
  'RD027', 'message_not_found', 'Alex can''t report a message he can''t see');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.party')::uuid),
  5, 'Done when: Sam still reads all five, Jordan''s too');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.party')::uuid),
  5, 'Casey still reads all five');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.party')::uuid),
  5, 'Jordan, the one blocked, reads all five, Alex''s included, and can''t tell');
select results_eq(
  $$ select last_message_id::text, unread_count
       from public.chat_summary(current_setting('test.party')::uuid) $$,
  $$ values (current_setting('test.m5'), 3) $$,
  'Jordan''s Chat card is untouched: three unread that aren''t his');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
delete from public.blocks where blocker_id = auth.uid();
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.party')::uuid),
  5, 'Alex unblocks Jordan, and his messages are back');


-- Reports --------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin
  perform set_config('test.report', public.report_message(current_setting('test.m4')::uuid)::text, true);
end $$;
select results_eq(
  $$ select id::text, reporter_id, reported_user_id, message_id::text, created_at = now()
       from public.reports $$,
  $$ values (current_setting('test.report'), '00000000-0000-4000-8000-000000000005'::uuid,
             '00000000-0000-4000-8000-000000000002'::uuid, current_setting('test.m4'), true) $$,
  'Done when: Casey reads her report of Jordan''s message, so her phone hides it');
select is(public.report_message(current_setting('test.m4')::uuid)::text, current_setting('test.report'),
  'reporting it again returns the same report');
select is((select count(*)::int from public.reports), 1, 'and writes no second one');
select results_eq(
  $$ select count(*)::int from public.event_messages where id = current_setting('test.m4')::uuid $$,
  $$ values (1) $$,
  'the row still reads for Casey, so her phone can show "You reported this message" in its place');
select throws_ok(
  $$ select public.report_message(current_setting('test.m5')::uuid) $$,
  'RD029', 'not_reportable', 'Casey can''t report her own message');
reset role;
select results_eq(
  $$ select reporter_id, reported_user_id, message_id::text, message_body, resolved_at
       from public.reports $$,
  $$ values ('00000000-0000-4000-8000-000000000005'::uuid, '00000000-0000-4000-8000-000000000002'::uuid,
             current_setting('test.m4'), 'Anyone need a ride?'::text, null::timestamptz) $$,
  'the report keeps the sender, the message and a copy of its words, for the dashboard');
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is((select count(*)::int from public.reports), 0, 'Jordan, reported, can''t tell');
select is(
  (select count(*)::int from public.event_messages where id = current_setting('test.m4')::uuid),
  1, 'Done when: Jordan''s message still reads for everyone else');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is((select count(*)::int from public.reports), 0, 'Sam can''t read Casey''s report');
select lives_ok(
  $$ select public.report_message(current_setting('test.m5')::uuid) $$,
  'Sam reports Casey''s message');
reset role;
insert into public.event_chat_state (event_id, user_id, last_read_at)
values (current_setting('test.party')::uuid, '00000000-0000-4000-8000-000000000001', now() - interval '25 minutes')
on conflict (event_id, user_id) do update set last_read_at = excluded.last_read_at;
set local role authenticated;
select results_eq(
  $$ select last_message_id::text, last_message_body, unread_count, chat_read_at = now() - interval '25 minutes'
       from public.chat_summary(current_setting('test.party')::uuid) $$,
  $$ values (current_setting('test.m4'), 'Anyone need a ride?'::text, 1, true) $$,
  'Sam''s Chat card skips the message he reported: Jordan''s is last, and one is unread since he read 25 minutes ago');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select last_message_id::text, unread_count
       from public.chat_summary(current_setting('test.party')::uuid) $$,
  $$ values (current_setting('test.m5'), 4) $$,
  'Alex''s Chat card still shows Casey''s message: reports hide for the reporter only');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.delete_message(current_setting('test.m4')::uuid) $$,
  'Jordan deletes the message Casey reported');
reset role;
select results_eq(
  $$ select message_id, message_body from public.reports
      where id = current_setting('test.report')::uuid $$,
  $$ values (null::uuid, 'Anyone need a ride?'::text) $$,
  'the report''s message_id went null with the message, and the copy stayed');
set local role authenticated;


-- A system line can't be reported, and doesn't count as unread for whoever made it ------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.update_event(current_setting('test.party')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 17:00 America/Chicago', event_place_name => 'Sam''s',
    event_time_zone => 'America/Chicago');
end $$;
select results_eq(
  $$ select last_message_kind, last_message_user_id, last_message_data ->> 'change', unread_count
       from public.chat_summary(current_setting('test.party')::uuid) $$,
  $$ values ('system'::text, null::uuid, 'edited'::text, 0) $$,
  'Sam moves the time: the grey line is last on his card, and isn''t unread for him');
do $$ begin
  perform set_config('test.line', (select m.id::text from public.event_messages m
    where m.event_id = current_setting('test.party')::uuid and m.kind = 'system'), true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select last_message_id::text, unread_count
       from public.chat_summary(current_setting('test.party')::uuid) $$,
  $$ values (current_setting('test.line'), 4) $$,
  'for Alex the line is last and unread');
select throws_ok(
  $$ select public.report_message(current_setting('test.line')::uuid) $$,
  'RD029', 'not_reportable', 'a grey line can''t be reported');
select lives_ok(
  $$ select public.mark_chat_read(current_setting('test.party')::uuid) $$,
  'Alex reads the chat');
select results_eq(
  $$ select unread_count, chat_read_at = now()
       from public.chat_summary(current_setting('test.party')::uuid) $$,
  $$ values (0, true) $$,
  'and nothing is unread');
select is(public.mark_chat_read(current_setting('test.party')::uuid), now(),
  'mark_chat_read returns the time it had before, for the New line');


-- Cancelling clears the chat at once ----------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.cancel_event(current_setting('test.party')::uuid) $$,
  'Sam cancels Friendsgiving');
reset role;
select results_eq(
  $$ select kind, user_id, body, data
       from public.event_messages where event_id = current_setting('test.party')::uuid $$,
  $$ values ('system'::text, null::uuid, ''::text,
             '{"change": "cancelled", "actor_id": "00000000-0000-4000-8000-000000000001", "actor_name": "Sam"}'::jsonb) $$,
  'Done when: every message is gone at once, and one grey line says Sam cancelled it');
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.poll')::uuid),
  5, 'the poll''s chat is untouched: Morgan''s message and Jordan''s four');
select results_eq(
  $$ select count(*)::int, count(message_id)::int, count(message_body)::int from public.reports $$,
  $$ values (2, 0, 2) $$,
  'both reports keep their copies; neither points at a message any more');
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'b0000000-0000-4000-8000-000000000009', 'Wait, why?') $$,
  'RD015', 'event_cancelled', 'posting on a cancelled event is refused');
select throws_ok(
  $$ select public.send_message(current_setting('test.party')::uuid,
       'b0000000-0000-4000-8000-000000000001', 'Hi all') $$,
  'RD015', 'event_cancelled', 'a retry of a send the cancel deleted is refused too, never posted again');
select results_eq(
  $$ select data ->> 'change', data ->> 'actor_name' from public.event_messages
      where event_id = current_setting('test.party')::uuid $$,
  $$ values ('cancelled'::text, 'Sam'::text) $$,
  'Jordan still reads the chat: the cancelled line');
select results_eq(
  $$ select last_message_kind, unread_count from public.chat_summary(current_setting('test.party')::uuid) $$,
  $$ values ('system'::text, 1) $$,
  'his Chat card shows it, unread');
select lives_ok(
  $$ select public.mark_chat_read(current_setting('test.party')::uuid) $$,
  'he can still mark it read');
select lives_ok(
  $$ select public.set_chat_muted(current_setting('test.party')::uuid, true) $$,
  'and mute it');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.cancel_event(current_setting('test.party')::uuid) $$,
  'Sam cancelling again succeeds');
select is(
  (select count(*)::int from public.event_messages where event_id = current_setting('test.party')::uuid),
  1, 'and writes no second line');


-- An empty chat's card --------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_swap', public.create_event(
    (select g.id from public.groups g where g.name = 'Book Club'), 'Book swap',
    event_starts_on => '2030-12-05', event_time_zone => 'America/Chicago')::text, true);
end $$;
select results_eq(
  $$ select last_message_id, last_message_kind, last_message_body, last_message_at, unread_count, chat_muted
       from public.chat_summary(current_setting('test.book_swap')::uuid) $$,
  $$ values (null::uuid, null::text, null::text, null::timestamptz, 0, false) $$,
  'a chat with no messages: one row, nothing in it, nothing unread');

select * from finish();
rollback;
