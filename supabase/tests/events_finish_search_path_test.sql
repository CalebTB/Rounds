-- Sprint 5's paths can't be hijacked through the caller's temp schema.
--
-- The same trap as definer_search_path_test.sql, which explains it: first
-- thing in the session, Alex plants temp types named uuid, text and int4
-- whose check counts its calls and writes down every role it runs as other
-- than the signed-in one. cancel_event runs as its owner; create_event,
-- update_event and the new triggers run as the caller but call
-- is_group_member, which runs as its owner, and so does every policy they
-- meet. None of the caller's code may run as that owner on the way.
--   Sam makes his profile and starts The Usuals; Jordan makes his and joins.
--   Sam makes Game night with a zone and a weekly repeat, then edits it.
--   Jordan answers going with guests, then maybe, and tries to cancel it.
--   Sam cancels it, twice. Jordan's answer and Sam's edit are then refused.
begin;
create extension if not exists pgtap with schema extensions;
select plan(19);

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

-- The trap is live: Alex's own cast to uuid runs it (as Alex, so no role is
-- written down).
do $$ begin
  perform pg_catalog.set_config('test.trap_calls', '0', true);
  perform '00000000-0000-4000-8000-000000000001'::uuid;
  perform pg_catalog.set_config('test.trap_live',
    pg_catalog.current_setting('test.trap_calls'), true);
end $$;

-- Sam and Jordan get into a group ---------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  insert into public.profiles (id, display_name, birth_month, birth_day)
  values ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14);
  perform pg_catalog.set_config('test.usuals',
    public.start_group('The Usuals')::pg_catalog.text, true);
  perform pg_catalog.set_config('test.code',
    (select i.code from public.group_invite(
       pg_catalog.current_setting('test.usuals')::pg_catalog.uuid) i), true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  insert into public.profiles (id, display_name, birth_month, birth_day)
  values ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2);
  perform public.join_group(pg_catalog.current_setting('test.code'));
end $$;

-- Sam: create_event and update_event with a zone and a repeat ----------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

-- The insert fires set_ends_at, set_series_id and the repeat limit.
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform pg_catalog.set_config('test.game_night', public.create_event(
    event_group_id => pg_catalog.current_setting('test.usuals')::pg_catalog.uuid,
    event_title => 'Game night',
    event_starts_at => '2026-12-03 19:00:00 America/Chicago',
    event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week',
    event_repeat_every => 1)::pg_catalog.text, true);
  perform pg_catalog.set_config('test.in_create_event',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.update_event(
    pg_catalog.current_setting('test.game_night')::pg_catalog.uuid, 'Game night',
    event_starts_at => '2026-12-03 20:00:00 America/Chicago',
    event_time_zone => 'America/New_York',
    event_repeat_unit => 'week', event_repeat_every => 2);
  perform pg_catalog.set_config('test.in_update_event',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan: answers with guests, changes to maybe, tries to cancel -----------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

-- Fires refuse_answer_after_cancel, reset_plus_ones and the guest limit.
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  insert into public.rsvps (event_id, user_id, response, plus_ones)
  values (pg_catalog.current_setting('test.game_night')::pg_catalog.uuid,
          '00000000-0000-4000-8000-000000000002'::pg_catalog.uuid, 'going', 2);
  insert into public.rsvps (event_id, user_id, response, plus_ones)
  values (pg_catalog.current_setting('test.game_night')::pg_catalog.uuid,
          '00000000-0000-4000-8000-000000000002'::pg_catalog.uuid, 'maybe', 2)
  on conflict (event_id, user_id) do update
    set event_id = excluded.event_id, user_id = excluded.user_id,
        response = excluded.response, plus_ones = excluded.plus_ones;
  perform pg_catalog.set_config('test.in_rsvps',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  begin
    perform public.cancel_event(pg_catalog.current_setting('test.game_night')::pg_catalog.uuid);
    perform pg_catalog.set_config('test.jordan_cancel', 'cancelled', true);
  exception when sqlstate 'RD007' then
    perform pg_catalog.set_config('test.jordan_cancel', 'RD007', true);
  end;
  perform pg_catalog.set_config('test.in_refused_cancel',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Sam cancels, twice ------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.cancel_event(pg_catalog.current_setting('test.game_night')::pg_catalog.uuid);
  perform public.cancel_event(pg_catalog.current_setting('test.game_night')::pg_catalog.uuid);
  perform pg_catalog.set_config('test.in_cancel_event',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  begin
    perform public.update_event(
      pg_catalog.current_setting('test.game_night')::pg_catalog.uuid, 'Back on',
      event_starts_on => '2026-12-10');
    perform pg_catalog.set_config('test.sam_edit', 'saved', true);
  exception when sqlstate 'RD015' then
    perform pg_catalog.set_config('test.sam_edit', 'RD015', true);
  end;
  perform pg_catalog.set_config('test.in_refused_update',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan's answer is refused now ---------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  begin
    update public.rsvps set response = 'going', plus_ones = 1
     where event_id = pg_catalog.current_setting('test.game_night')::pg_catalog.uuid;
    perform pg_catalog.set_config('test.jordan_answer', 'saved', true);
  exception when sqlstate 'RD015' then
    perform pg_catalog.set_config('test.jordan_answer', 'RD015', true);
  end;
  perform pg_catalog.set_config('test.in_refused_answer',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- The trap comes down before anything else runs.
drop domain pg_temp.int4;
drop domain pg_temp.text;
drop domain pg_temp.uuid;
drop function pg_temp.hijack(pg_catalog.text);
reset role;

-- What ran --------------------------------------------------------------------------------------

select ok(current_setting('test.trap_live')::int > 0,
  'the trap is live: a cast to uuid in the caller''s own SQL runs it');

select results_eq(
  $$ select title, time_zone, repeat_unit, repeat_every, series_id = id, ends_at, status
       from public.events $$,
  $$ values ('Game night'::text, 'America/New_York'::text, 'week'::text, 2, true,
             '2026-12-04 05:00:00+00'::timestamptz, 'cancelled'::text) $$,
  'with the trap set, Sam made Game night, edited its zone and repeat, and cancelled it'
);
select is(current_setting('test.in_create_event'), '',
  'create_event with a zone and a repeat, and the triggers it fires, ran none of the caller''s code as another role');
select is(current_setting('test.in_update_event'), '',
  'update_event with a zone and a repeat ran none of the caller''s code as another role');

select results_eq(
  $$ select response, plus_ones from public.rsvps
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('maybe'::text, 0) $$,
  'with the trap set, Jordan answered going with guests, then maybe, and the guests reset'
);
select is(current_setting('test.in_rsvps'), '',
  'answering with guests, and the rsvps triggers, ran none of the caller''s code as another role');

select is(current_setting('test.jordan_cancel'), 'RD007',
  'with the trap set, Jordan still can''t cancel Sam''s event');
select is(current_setting('test.in_refused_cancel'), '',
  'a refused cancel_event ran none of the caller''s code as its owner');

select is(current_setting('test.in_cancel_event'), '',
  'cancel_event, run twice, ran none of the caller''s code as its owner');

select is(current_setting('test.sam_edit'), 'RD015',
  'with the trap set, an edit of the cancelled event is still refused');
select is(current_setting('test.in_refused_update'), '',
  'the refused edit ran none of the caller''s code as another role');

select is(current_setting('test.jordan_answer'), 'RD015',
  'with the trap set, an answer to the cancelled event is still refused');
select is(current_setting('test.in_refused_answer'), '',
  'the refused answer ran none of the caller''s code as another role');

-- make_next_repeats runs as the owner, from pg_cron, in a session of its own,
-- so no caller's temp schema is ever on its path. It pins search_path anyway.
select is(public.make_next_repeats(at => '2026-12-04 05:00:00+00'), 1,
  'make_next_repeats runs as the owner, and makes the cancelled event''s next one');

select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('set_ends_at', 'set_series_id', 'refuse_change_after_cancel',
                      'refuse_answer_after_cancel', 'reset_plus_ones', 'cancel_event',
                      'repeat_day', 'make_next_repeats', 'create_event', 'update_event',
                      'lock_secret_santa')
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  11,
  'the eleven new or replaced functions pin search_path to pg_catalog, with pg_temp searched last'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace and prosecdef
      and proconfig is distinct from array['search_path=pg_catalog, pg_temp']),
  0,
  'every security definer function in public, cancel_event included, pins its search_path'
);
select ok(
  (select prosecdef from pg_proc where oid = 'public.cancel_event(uuid)'::regprocedure),
  'cancel_event runs as its owner, and checks the caller itself'
);
select ok(
  not (select prosecdef from pg_proc where oid = 'public.make_next_repeats(timestamptz)'::regprocedure),
  'make_next_repeats runs as its caller, who can only be the owner'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname = 'cancel_event'
      and prosrc ~ '(^|[^.a-z_])(events|secret_santa|memberships|is_group_member)\s*[ (]'),
  0,
  'cancel_event names every table and function with its schema'
);

select * from finish();
rollback;
