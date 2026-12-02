-- Sprint 9's paths can't be hijacked through the caller's temp schema.
--
-- The same trap as definer_search_path_test.sql, which explains it: first
-- thing in the session, Alex plants temp types named uuid, text, int4, bool,
-- timestamptz and jsonb whose check counts its calls and writes down every
-- role it runs as other than the signed-in one. send_message (and
-- notify_people inside it), delete_message, report_message, set_chat_muted,
-- mark_chat_read and the system-line trigger chat_follows_event run as their
-- owner, and is_group_member runs as its owner inside event_messages' and
-- event_chat_state's policies. None of the caller's code may run as that
-- owner.
--   Sam, Jordan and Alex make their profiles; Sam starts The Usuals and the
--   others join. Sam makes Friendsgiving and a date poll.
--   Sam posts, moves the time and picks the poll's day.
--   Jordan posts twice.
--   Alex posts, mutes, reads, reads the Chat card, reports Jordan, deletes
--   his own message, and is refused deleting Jordan's.
--   Sam cancels Friendsgiving.
begin;
create extension if not exists pgtap with schema extensions;
select plan(12);

-- Alex plants the trap -------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';

-- Every name inside is written in full, so the trap never catches itself.
create function pg_temp.hijack(v pg_catalog.text)
returns pg_catalog.bool
language plpgsql
as $f$
begin
  perform pg_catalog.set_config('test.trap_calls',
    (coalesce(nullif(pg_catalog.current_setting('test.trap_calls', true), ''::pg_catalog.text),
              '0'::pg_catalog.text)::pg_catalog.int4 operator(pg_catalog.+) 1)::pg_catalog.text,
    true);
  if current_user operator(pg_catalog.<>) 'authenticated'::pg_catalog.name then
    perform pg_catalog.set_config('test.ran_as',
      pg_catalog.concat(pg_catalog.current_setting('test.ran_as', true), ' ', current_user),
      true);
  end if;
  return true;
end
$f$;
create domain pg_temp.uuid as pg_catalog.uuid check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.text as pg_catalog.text check (pg_temp.hijack(value));
create domain pg_temp.int4 as pg_catalog.int4 check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.bool as pg_catalog.bool check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.timestamptz as pg_catalog.timestamptz
  check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.jsonb as pg_catalog.jsonb check (pg_temp.hijack(value::pg_catalog.text));

-- The trap is live: Alex's own casts run it (as Alex, so no role is
-- written down).
do $$ begin
  perform pg_catalog.set_config('test.trap_calls', '0', true);
  perform '00000000-0000-4000-8000-000000000001'::uuid;
  perform 'x'::text;
  perform pg_catalog.set_config('test.trap_live',
    pg_catalog.current_setting('test.trap_calls'), true);
end $$;

-- Profiles, the group and the events -------------------------------------------------------

do $$
declare
  person record;
begin
  for person in
    select * from (values (1, 'Sam'), (2, 'Jordan'), (3, 'Alex')) as p(n, name)
  loop
    perform pg_catalog.set_config('request.jwt.claims', pg_catalog.format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}',
      pg_catalog.lpad(person.n::pg_catalog.text, 12, '0')), true);
    insert into public.profiles (id, display_name, birth_month, birth_day)
    values (auth.uid(), person.name, 1, 1);
    if person.n = 1 then
      perform pg_catalog.set_config('test.usuals',
        public.start_group('The Usuals')::pg_catalog.text, true);
      perform pg_catalog.set_config('test.code',
        (select i.code from public.group_invite(
           pg_catalog.current_setting('test.usuals')::pg_catalog.uuid) i), true);
      perform pg_catalog.set_config('test.party', public.create_event(
        pg_catalog.current_setting('test.usuals')::pg_catalog.uuid, 'Friendsgiving',
        event_starts_at => '2030-11-28 22:00:00+00'::pg_catalog.timestamptz,
        event_time_zone => 'America/Chicago')::pg_catalog.text, true);
      perform pg_catalog.set_config('test.poll', public.create_poll(null, 'Game night',
        array['2030-01-15', '2030-01-16']::pg_catalog.date[], '20:00'::pg_catalog.time,
        'America/Chicago')::pg_catalog.text, true);
    else
      perform public.join_group(pg_catalog.current_setting('test.code'));
    end if;
  end loop;
end $$;

-- Sam posts, moves the time and picks the poll's day ------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$
declare
  party pg_catalog.uuid := pg_catalog.current_setting('test.party')::pg_catalog.uuid;
  poll pg_catalog.uuid := pg_catalog.current_setting('test.poll')::pg_catalog.uuid;
begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.send_message(party, pg_catalog.gen_random_uuid(), 'Bring pie');
  perform public.update_event(party, 'Friendsgiving',
    event_starts_at => '2030-11-28 23:00:00+00'::pg_catalog.timestamptz,
    event_time_zone => 'America/Chicago');
  perform public.pick_poll_day(poll,
    (select o.id from public.date_poll_options o where o.event_id = poll order by o.starts_at limit 1));
  perform pg_catalog.set_config('test.in_host', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan posts twice ------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$
declare
  party pg_catalog.uuid := pg_catalog.current_setting('test.party')::pg_catalog.uuid;
begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform pg_catalog.set_config('test.jordan_msg',
    (public.send_message(party, pg_catalog.gen_random_uuid(), 'Hi all')).id::pg_catalog.text, true);
  perform public.send_message(party, pg_catalog.gen_random_uuid(), 'Anyone need a ride?');
  perform pg_catalog.set_config('test.in_jordan', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Alex does everything a member can ----------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$
declare
  party pg_catalog.uuid := pg_catalog.current_setting('test.party')::pg_catalog.uuid;
  mine pg_catalog.uuid;
begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  mine := (public.send_message(party, pg_catalog.gen_random_uuid(), 'Count me in')).id;
  perform public.set_chat_muted(party, true);
  perform public.mark_chat_read(party);
  perform pg_catalog.set_config('test.read_count',
    (select pg_catalog.count(*) from public.event_messages m)::pg_catalog.text, true);
  perform pg_catalog.set_config('test.card',
    (select s.unread_count from public.chat_summary(party) s)::pg_catalog.text, true);
  perform public.report_message(pg_catalog.current_setting('test.jordan_msg')::pg_catalog.uuid);
  perform public.delete_message(mine);
  begin
    perform public.delete_message(pg_catalog.current_setting('test.jordan_msg')::pg_catalog.uuid);
    perform pg_catalog.set_config('test.alex_delete', 'deleted', true);
  exception when sqlstate 'RD028' then
    perform pg_catalog.set_config('test.alex_delete', 'RD028', true);
  end;
  perform pg_catalog.set_config('test.in_member', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Sam cancels ----------------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.cancel_event(pg_catalog.current_setting('test.party')::pg_catalog.uuid);
  perform pg_catalog.set_config('test.in_cancel', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- The trap comes down before anything else runs.
drop domain pg_temp.jsonb;
drop domain pg_temp.timestamptz;
drop domain pg_temp.bool;
drop domain pg_temp.int4;
drop domain pg_temp.text;
drop domain pg_temp.uuid;
drop function pg_temp.hijack(pg_catalog.text);
reset role;

-- What ran --------------------------------------------------------------------------------------

select ok(current_setting('test.trap_live')::int >= 2,
  'the trap is live: casts to uuid and text in the caller''s own SQL run it');

select is(current_setting('test.in_host'), '',
  'send_message, notify_people, and the system lines from an edit and a pick ran none of the caller''s code as their owner');
select is(current_setting('test.in_jordan'), '',
  'send_message merging into the bell rows ran none of the caller''s code as its owner');
select is(current_setting('test.in_member'), '',
  'set_chat_muted, mark_chat_read, the read policies, chat_summary, report_message and delete_message ran none of the caller''s code as their owner');
select is(current_setting('test.in_cancel'), '',
  'cancel_event''s delete and cancelled line ran none of the caller''s code as their owner');
select is(current_setting('test.alex_delete'), 'RD028',
  'with the trap set, Alex still can''t delete Jordan''s message');

select results_eq(
  $$ select current_setting('test.read_count'), current_setting('test.card') $$,
  $$ values ('6'::text, '0'::text) $$,
  'with the trap set, Alex read the six messages and lines, and his card had none unread after reading');
select results_eq(
  $$ select kind, data ->> 'change' from public.event_messages
      where event_id = current_setting('test.party')::uuid $$,
  $$ values ('system'::text, 'cancelled'::text) $$,
  'with the trap set, the cancel cleared the chat and wrote its line');
select results_eq(
  $$ select reporter_id, message_body from public.reports $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid, 'Hi all'::text) $$,
  'with the trap set, Alex''s report landed with its copy');
select results_eq(
  $$ select muted, last_read_at = now() from public.event_chat_state $$,
  $$ values (true, true) $$,
  'with the trap set, Alex''s mute and read landed');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('send_message', 'delete_message', 'report_message', 'set_chat_muted',
                      'mark_chat_read', 'notify_people', 'chat_follows_event')
      and prosecdef
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  7, 'the seven that run as their owner pin search_path to pg_catalog, with pg_temp searched last');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('chat_summary', 'clear_old_chats', 'claim_chat_pushes')
      and not prosecdef
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  3, 'chat_summary, clear_old_chats and claim_chat_pushes run as their caller, with the same path');

select * from finish();
rollback;
