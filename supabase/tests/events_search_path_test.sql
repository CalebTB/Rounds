-- Sprint 2's paths can't be hijacked through the caller's temp schema.
--
-- The same trap as definer_search_path_test.sql, which explains it: first
-- thing in the session, Alex plants temp types named uuid and text whose
-- check counts its calls and writes down every role it runs as other than
-- the signed-in one. create_event, update_event and the two trigger functions
-- run as the caller, but they call is_group_member, which runs as its owner,
-- and so does every policy on events, rsvps and secret_santa. None of the
-- caller's code may run as that owner on the way.
--   Sam makes his profile and starts The Usuals; Jordan makes his and joins.
--   Sam makes the swap with Secret Santa on, then edits it twice.
--   Jordan answers, changes his answer by upsert, reads all three tables, and
--   tries to edit Sam's event.
begin;
create extension if not exists pgtap with schema extensions;
select plan(10);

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

-- Sam: create_event, then update_event ------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

-- The insert fires the four length triggers and the insert policies, and the
-- Secret Santa row's policy reads events.
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform pg_catalog.set_config('test.swap', public.create_event(
    event_group_id => pg_catalog.current_setting('test.usuals')::pg_catalog.uuid,
    event_title => 'Holiday swap',
    event_starts_at => '2026-12-05 20:00:00-06',
    event_place_name => 'Sam''s place',
    event_address => '12 Elm St',
    event_note => 'Bring a wrapped gift',
    secret_santa_on => true)::pg_catalog.text, true);
  perform pg_catalog.set_config('test.in_create_event',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Off, then on again: the delete policy, then the insert's on conflict.
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.update_event(
    pg_catalog.current_setting('test.swap')::pg_catalog.uuid, 'Holiday swap!',
    event_starts_on => '2026-12-05', event_note => 'Bring a gift', secret_santa_on => false);
  perform public.update_event(
    pg_catalog.current_setting('test.swap')::pg_catalog.uuid, 'Holiday swap',
    event_starts_at => '2026-12-05 20:00:00-06', event_place_name => 'Sam''s place',
    secret_santa_on => true);
  perform pg_catalog.set_config('test.in_update_event',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan: answers, upserts, reads, and tries to edit --------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

-- The upsert fires set_updated_at and refuse_key_change.
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  insert into public.rsvps (event_id, user_id, response)
  values (pg_catalog.current_setting('test.swap')::pg_catalog.uuid,
          '00000000-0000-4000-8000-000000000002'::pg_catalog.uuid, 'going');
  insert into public.rsvps (event_id, user_id, response)
  values (pg_catalog.current_setting('test.swap')::pg_catalog.uuid,
          '00000000-0000-4000-8000-000000000002'::pg_catalog.uuid, 'maybe')
  on conflict (event_id, user_id) do update
    set event_id = excluded.event_id, user_id = excluded.user_id, response = excluded.response;
  perform pg_catalog.set_config('test.in_rsvps',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform pg_catalog.set_config('test.read',
    pg_catalog.concat_ws(' ',
      (select pg_catalog.count(*) from public.events e),
      (select r.response from public.rsvps r
        where r.user_id = '00000000-0000-4000-8000-000000000002'::pg_catalog.uuid),
      (select pg_catalog.count(*) from public.secret_santa s)), true);
  perform pg_catalog.set_config('test.in_reads',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  begin
    perform public.update_event(
      pg_catalog.current_setting('test.swap')::pg_catalog.uuid, 'Jordan''s now',
      event_starts_on => '2026-12-05');
    perform pg_catalog.set_config('test.jordan_edit', 'saved', true);
  exception when sqlstate 'RD007' then
    perform pg_catalog.set_config('test.jordan_edit', 'RD007', true);
  end;
  perform pg_catalog.set_config('test.in_refused_update',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- The trap comes down before anything else runs.
drop domain pg_temp.text;
drop domain pg_temp.uuid;
drop function pg_temp.hijack(pg_catalog.text);
reset role;

-- What ran --------------------------------------------------------------------------------------

select ok(current_setting('test.trap_live')::int > 0,
  'the trap is live: a cast to uuid in the caller''s own SQL runs it');

select ok(current_setting('test.swap') ~ '^[0-9a-f-]{36}$',
  'with the trap set, Sam made the swap');
select is(current_setting('test.in_create_event'), '',
  'create_event, its triggers and the policies it meets ran none of the caller''s code as another role');

select results_eq(
  $$ select e.title, (select count(*)::int from public.secret_santa s where s.event_id = e.id)
       from public.events e $$,
  $$ values ('Holiday swap', 1) $$,
  'with the trap set, Sam edited the swap and turned Secret Santa off and on again'
);
select is(current_setting('test.in_update_event'), '',
  'update_event and the policies it meets ran none of the caller''s code as another role');

select is(current_setting('test.read'), '1 maybe 1',
  'with the trap set, Jordan answered, changed his answer by upsert, and read all three tables');
select is(current_setting('test.in_rsvps'), '',
  'answering, the upsert and the rsvps triggers ran none of the caller''s code as another role');
select is(current_setting('test.in_reads'), '',
  'the read policies on events, rsvps and secret_santa ran none of the caller''s code as another role');

select is(current_setting('test.jordan_edit'), 'RD007',
  'with the trap set, Jordan still can''t edit Sam''s event');
select is(current_setting('test.in_refused_update'), '',
  'a refused update_event ran none of the caller''s code as another role');

select * from finish();
rollback;
