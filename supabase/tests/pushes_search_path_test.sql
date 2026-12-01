-- Sprint 6's paths can't be hijacked through the caller's temp schema.
--
-- The same trap as definer_search_path_test.sql, which explains it: first
-- thing in the session, Alex plants temp types named uuid, text, int4,
-- timestamptz and jsonb whose check counts its calls and writes down every
-- role it runs as other than the signed-in one. Sprint 6's server functions
-- and its trigger functions run as their owner, and notify_people,
-- rebuild_reminders and kick_send_push run inside them. None of the
-- caller's code may run as that owner on the way.
--   Sam, Jordan and Alex make their profiles (the settings trigger); Sam
--   starts The Usuals and the others join (the membership trigger).
--   Sam makes Game night (event_new, reminders, the wake).
--   Jordan registers a phone, opens the bell twice, answers no, and forgets
--   the phone.
--   Sam nudges Alex, moves Game night (event_changed), runs a swap and draws
--   it (santa_drawn), and cancels Game night (event_cancelled).
--   Jordan's nudge is refused.
begin;
create extension if not exists pgtap with schema extensions;
select plan(20);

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
create domain pg_temp.timestamptz as pg_catalog.timestamptz
  check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.jsonb as pg_catalog.jsonb check (pg_temp.hijack(value::pg_catalog.text));

-- The trap is live: Alex's own casts run it (as Alex, so no role is
-- written down).
do $$ begin
  perform pg_catalog.set_config('test.trap_calls', '0', true);
  perform '00000000-0000-4000-8000-000000000001'::uuid;
  perform '{}'::jsonb;
  perform pg_catalog.set_config('test.trap_live',
    pg_catalog.current_setting('test.trap_calls'), true);
end $$;

-- Profiles and the group ---------------------------------------------------------------------

do $$
declare
  person record;
begin
  perform pg_catalog.set_config('test.ran_as', '', true);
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
    else
      perform public.join_group(pg_catalog.current_setting('test.code'));
    end if;
  end loop;
  perform pg_catalog.set_config('test.in_setup', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Sam makes Game night ------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform pg_catalog.set_config('test.game', public.create_event(
    event_group_id => pg_catalog.current_setting('test.usuals')::pg_catalog.uuid,
    event_title => 'Game night',
    event_starts_at => '2030-01-15 20:00 America/Chicago',
    event_time_zone => 'America/Chicago')::pg_catalog.text, true);
  perform pg_catalog.set_config('test.in_create',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan: phone, bell, answer ------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.register_device('jordan-phone', 'ios', 'America/New_York');
  perform public.register_device('jordan-phone', 'ios', 'America/Chicago');
  perform public.mark_inbox_seen();
  perform public.mark_inbox_seen();
  perform public.inbox_seen_at();
  insert into public.rsvps (event_id, user_id, response)
  values (pg_catalog.current_setting('test.game')::pg_catalog.uuid, auth.uid(), 'no');
  perform public.forget_device('jordan-phone');
  perform pg_catalog.set_config('test.in_jordan',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Sam: nudge, move, swap, draw, cancel -----------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.send_nudge(pg_catalog.current_setting('test.game')::pg_catalog.uuid,
    '00000000-0000-4000-8000-000000000003', 'rsvp');
  perform pg_catalog.set_config('test.in_nudge', pg_catalog.current_setting('test.ran_as'), true);
end $$;

do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.update_event(pg_catalog.current_setting('test.game')::pg_catalog.uuid,
    'Game night', event_starts_at => '2030-01-15 19:00 America/Chicago',
    event_place_name => 'Sam''s');
  perform pg_catalog.set_config('test.in_update', pg_catalog.current_setting('test.ran_as'), true);
end $$;

do $$
declare
  i pg_catalog.int4;
begin
  perform pg_catalog.set_config('test.swap', public.create_event(
    pg_catalog.current_setting('test.usuals')::pg_catalog.uuid, 'Holiday swap',
    event_starts_on => '2030-12-19', secret_santa_on => true)::pg_catalog.text, true);
  foreach i in array array[1, 2, 3] loop
    perform pg_catalog.set_config('request.jwt.claims', pg_catalog.format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}',
      pg_catalog.lpad(i::pg_catalog.text, 12, '0')), true);
    insert into public.ss_participants (event_id, user_id, joined)
    values (pg_catalog.current_setting('test.swap')::pg_catalog.uuid, auth.uid(), true);
  end loop;
  perform pg_catalog.set_config('request.jwt.claims',
    '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.draw_secret_santa(pg_catalog.current_setting('test.swap')::pg_catalog.uuid);
  perform pg_catalog.set_config('test.in_draw', pg_catalog.current_setting('test.ran_as'), true);
end $$;

do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.cancel_event(pg_catalog.current_setting('test.game')::pg_catalog.uuid);
  perform pg_catalog.set_config('test.in_cancel', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan's nudge is refused ---------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  begin
    perform public.send_nudge(pg_catalog.current_setting('test.swap')::pg_catalog.uuid,
      '00000000-0000-4000-8000-000000000003', 'rsvp');
    perform pg_catalog.set_config('test.jordan_nudge', 'sent', true);
  exception when sqlstate 'RD007' then
    perform pg_catalog.set_config('test.jordan_nudge', 'RD007', true);
  end;
  perform pg_catalog.set_config('test.in_refused_nudge',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- The trap comes down before anything else runs.
drop domain pg_temp.jsonb;
drop domain pg_temp.timestamptz;
drop domain pg_temp.int4;
drop domain pg_temp.text;
drop domain pg_temp.uuid;
drop function pg_temp.hijack(pg_catalog.text);
reset role;

-- What ran --------------------------------------------------------------------------------------

select ok(current_setting('test.trap_live')::int >= 2,
  'the trap is live: casts to uuid and jsonb in the caller''s own SQL run it');

select is(current_setting('test.in_setup'), '',
  'making profiles (the settings trigger) and joining (the reminders trigger) ran none of the caller''s code as another role');
select results_eq(
  $$ select (select count(*)::int from public.notification_prefs),
            (select count(*)::int from public.memberships where left_at is null) $$,
  $$ values (3, 3) $$,
  'with the trap set, three settings rows and three members'
);

select is(current_setting('test.in_create'), '',
  'create_event, with event_new, reminders and the wake, ran none of the caller''s code as another role');

select is(current_setting('test.in_jordan'), '',
  'register_device, mark_inbox_seen, inbox_seen_at, an answer of no and forget_device ran none of the caller''s code as their owner');
select results_eq(
  $$ select (select count(*)::int from public.device_tokens),
            (select inbox_seen_at = now() from public.profiles
              where id = '00000000-0000-4000-8000-000000000002'),
            (select count(*)::int from public.reminders
              where user_id = '00000000-0000-4000-8000-000000000002'
                and event_id = current_setting('test.game')::uuid) $$,
  $$ values (0, true, 0) $$,
  'with the trap set, Jordan''s phone came and went, the bell was seen, and no left Jordan without reminders'
);

select is(current_setting('test.in_nudge'), '',
  'send_nudge ran none of the caller''s code as its owner');
select is(current_setting('test.in_update'), '',
  'update_event, with event_changed and the moved reminders, ran none of the caller''s code as another role');
select is(current_setting('test.in_draw'), '',
  'draw_secret_santa, with santa_drawn, ran none of the caller''s code as its owner');
select is(current_setting('test.in_cancel'), '',
  'cancel_event, with event_cancelled and the reminders cleared, ran none of the caller''s code as its owner');

select is(current_setting('test.jordan_nudge'), 'RD007',
  'with the trap set, Jordan still can''t nudge about Sam''s swap');
select is(current_setting('test.in_refused_nudge'), '',
  'the refused nudge ran none of the caller''s code as its owner');

select results_eq(
  $$ select kind, count(*)::int from public.notifications group by kind order by kind $$,
  $$ values ('event_cancelled'::text, 1), ('event_changed', 1), ('event_new', 4),
            ('rsvp_nudge', 1), ('santa_drawn', 2) $$,
  'with the trap set, every notification was still written: two event_new each for Jordan and Alex, the nudge, the change and cancel to Jordan who replied, names drawn to both'
);

-- queue_due_reminders and the rest run as the owner, from pg_cron or a
-- trigger, never in a caller's session. They pin search_path anyway.
select is(public.queue_due_reminders(at => '2030-12-12 15:00+00'), 3,
  'queue_due_reminders runs as the owner: the swap''s week reminders (09:00 UTC) go to all three'
);

select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('register_device', 'forget_device', 'inbox_seen_at', 'mark_inbox_seen',
                      'send_nudge', 'notify_people', 'rebuild_reminders', 'queue_due_reminders',
                      'kick_send_push', 'make_notification_prefs', 'reminders_follow_event',
                      'reminders_follow_rsvp', 'reminders_follow_person', 'tell_about_event',
                      'tell_names_drawn', 'wake_send_push')
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  16,
  'the sixteen new functions pin search_path to pg_catalog, with pg_temp searched last'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace and prosecdef
      and proconfig is distinct from array['search_path=pg_catalog, pg_temp']),
  0,
  'every security definer function in public pins its search_path'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('register_device', 'forget_device', 'inbox_seen_at', 'mark_inbox_seen',
                      'send_nudge', 'notify_people', 'rebuild_reminders', 'queue_due_reminders',
                      'kick_send_push', 'make_notification_prefs', 'reminders_follow_event',
                      'reminders_follow_rsvp', 'reminders_follow_person', 'tell_about_event',
                      'tell_names_drawn', 'wake_send_push')
      and regexp_replace(prosrc, '--[^\n]*', '', 'g') ~ '(^|[^.a-z_])(events|rsvps|memberships|profiles|notifications|reminders|nudges|device_tokens|notification_prefs|ss_participants|secret_santa|is_group_member|notify_people|rebuild_reminders|kick_send_push|http_post|decrypted_secrets)\s*[ (]'),
  0,
  'the new functions name every table and function with its schema, comments aside'
);
select ok(
  (select prosecdef from pg_proc where oid = 'public.send_nudge(uuid, uuid, text)'::regprocedure),
  'send_nudge runs as its owner, and checks the caller itself'
);
select ok(
  not (select prosecdef from pg_proc where oid = 'public.queue_due_reminders(timestamptz)'::regprocedure),
  'queue_due_reminders runs as its caller, who can only be the owner'
);
select ok(
  not (select prosecdef from pg_proc where oid = 'public.kick_send_push()'::regprocedure),
  'kick_send_push runs as its caller, who can only be the owner'
);

select * from finish();
rollback;
