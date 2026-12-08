-- Sprint 7's paths can't be hijacked through the caller's temp schema.
--
-- The same trap as definer_search_path_test.sql, which explains it: first
-- thing in the session, Alex plants temp types named uuid, text, int4, bool,
-- date, time, timestamptz and jsonb whose check counts its calls and writes
-- down every role it runs as other than the signed-in one. create_poll,
-- vote_on_poll, pick_poll_day and send_nudge run as their owner, and
-- tell_about_event, notify_people and the reminders' triggers run inside
-- them. None of the caller's code may run as that owner on the way.
--   Sam, Jordan and Alex make their profiles; Sam starts The Usuals and the
--   others join.
--   Sam sends Game night (poll_new) and Movie night; Jordan and Alex vote.
--   Sam nudges Alex about Movie night, picks Game night's day (poll_picked,
--   Going rows, reminders) and cancels Movie night (event_cancelled).
--   Jordan's pick is refused.
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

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
create domain pg_temp.date as pg_catalog.date check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.time as pg_catalog.time check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.timestamptz as pg_catalog.timestamptz
  check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.jsonb as pg_catalog.jsonb check (pg_temp.hijack(value::pg_catalog.text));

-- The trap is live: Alex's own casts run it (as Alex, so no role is
-- written down).
do $$ begin
  perform pg_catalog.set_config('test.trap_calls', '0', true);
  perform '00000000-0000-4000-8000-000000000001'::uuid;
  perform '2030-01-15'::date;
  perform pg_catalog.set_config('test.trap_live',
    pg_catalog.current_setting('test.trap_calls'), true);
end $$;

-- Profiles and the group ---------------------------------------------------------------------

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
    else
      perform public.join_group(pg_catalog.current_setting('test.code'));
    end if;
  end loop;
end $$;

-- Sam sends two polls --------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform pg_catalog.set_config('test.game', public.create_poll(
    poll_event_id => '00000000-0000-4000-8000-0000000000a1',
    poll_title => 'Game night',
    poll_days => array['2030-01-15', '2030-01-16']::pg_catalog.date[],
    poll_time => '20:00'::pg_catalog.time,
    poll_time_zone => 'America/Chicago')::pg_catalog.text, true);
  perform pg_catalog.set_config('test.movie', public.create_poll(
    poll_event_id => '00000000-0000-4000-8000-0000000000a2',
    poll_title => 'Movie night',
    poll_days => array['2030-02-08', '2030-02-09']::pg_catalog.date[],
    poll_time => null,
    poll_time_zone => 'UTC')::pg_catalog.text, true);
  perform pg_catalog.set_config('test.in_create', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan and Alex vote ----------------------------------------------------------------------------

do $$
declare
  n pg_catalog.int4;
  day pg_catalog.uuid;
begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  foreach n in array array[2, 3] loop
    perform pg_catalog.set_config('request.jwt.claims', pg_catalog.format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}',
      pg_catalog.lpad(n::pg_catalog.text, 12, '0')), true);
    for day in
      select o.id from public.date_poll_options o
       where o.event_id = '00000000-0000-4000-8000-0000000000a1'::pg_catalog.uuid
       order by o.starts_at
    loop
      perform public.vote_on_poll(day, true);
    end loop;
  end loop;
  perform pg_catalog.set_config('request.jwt.claims',
    '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}', true);
  perform public.vote_on_poll(
    (select o.id from public.date_poll_options o
      where o.event_id = '00000000-0000-4000-8000-0000000000a2'::pg_catalog.uuid
      order by o.starts_on limit 1), false);
  perform pg_catalog.set_config('test.in_vote', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Sam nudges, picks and cancels ---------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.send_nudge('00000000-0000-4000-8000-0000000000a2'::pg_catalog.uuid,
    '00000000-0000-4000-8000-000000000003'::pg_catalog.uuid, 'poll');
  perform pg_catalog.set_config('test.in_nudge', pg_catalog.current_setting('test.ran_as'), true);
end $$;

do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.pick_poll_day('00000000-0000-4000-8000-0000000000a1'::pg_catalog.uuid,
    (select o.id from public.date_poll_options o
      where o.event_id = '00000000-0000-4000-8000-0000000000a1'::pg_catalog.uuid
      order by o.starts_at limit 1));
  perform pg_catalog.set_config('test.in_pick', pg_catalog.current_setting('test.ran_as'), true);
end $$;

do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.cancel_event('00000000-0000-4000-8000-0000000000a2'::pg_catalog.uuid);
  perform pg_catalog.set_config('test.in_cancel', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan's pick is refused -------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  begin
    perform public.pick_poll_day('00000000-0000-4000-8000-0000000000a1'::pg_catalog.uuid,
      '00000000-0000-4000-8000-0000000000ff'::pg_catalog.uuid);
    perform pg_catalog.set_config('test.jordan_pick', 'picked', true);
  exception when sqlstate 'RD007' then
    perform pg_catalog.set_config('test.jordan_pick', 'RD007', true);
  end;
  perform pg_catalog.set_config('test.in_refused_pick',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- The trap comes down before anything else runs.
drop domain pg_temp.jsonb;
drop domain pg_temp.timestamptz;
drop domain pg_temp.time;
drop domain pg_temp.date;
drop domain pg_temp.bool;
drop domain pg_temp.int4;
drop domain pg_temp.text;
drop domain pg_temp.uuid;
drop function pg_temp.hijack(pg_catalog.text);
reset role;

-- What ran --------------------------------------------------------------------------------------

select ok(current_setting('test.trap_live')::int >= 2,
  'the trap is live: casts to uuid and date in the caller''s own SQL run it');

select is(current_setting('test.in_create'), '',
  'create_poll, with its options, the host''s votes and poll_new, ran none of the caller''s code as its owner');
select is(current_setting('test.in_vote'), '',
  'vote_on_poll ran none of the caller''s code as its owner');
select is(current_setting('test.in_nudge'), '',
  'send_nudge, for a poll, ran none of the caller''s code as its owner');
select is(current_setting('test.in_pick'), '',
  'pick_poll_day, with poll_picked, the Going replies and the reminders, ran none of the caller''s code as its owner');
select is(current_setting('test.in_cancel'), '',
  'cancel_event on a poll, telling those who voted, ran none of the caller''s code as its owner');
select is(current_setting('test.jordan_pick'), 'RD007',
  'with the trap set, Jordan still can''t pick Sam''s day');
select is(current_setting('test.in_refused_pick'), '',
  'the refused pick ran none of the caller''s code as its owner');

select results_eq(
  $$ select (select count(*)::int from public.date_poll_votes),
            (select string_agg(user_id::text || ':' || response, ',' order by user_id)
               from public.rsvps where event_id = '00000000-0000-4000-8000-0000000000a1'),
            (select status from public.events where id = '00000000-0000-4000-8000-0000000000a2') $$,
  $$ values (9, '00000000-0000-4000-8000-000000000001:going,00000000-0000-4000-8000-000000000002:going,00000000-0000-4000-8000-000000000003:going', 'cancelled'::text) $$,
  'with the trap set, every vote landed (Sam 4, Jordan 3, Alex 2), the pick marked all three Going, and Movie night is cancelled'
);
select results_eq(
  $$ select kind, count(*)::int from public.notifications group by kind order by kind $$,
  $$ values ('event_cancelled'::text, 1), ('poll_new', 4), ('poll_nudge', 1), ('poll_picked', 2) $$,
  'with the trap set, every notification was still written: two poll_new each for Jordan and Alex, the nudge to Alex, the pick to both, the cancel to Jordan who voted'
);

select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('create_poll', 'vote_on_poll', 'pick_poll_day', 'enforce_poll_max_days',
                      'refuse_change_while_polling', 'refuse_santa_while_polling',
                      'refuse_answer_after_cancel', 'tell_about_event', 'update_event',
                      'lock_secret_santa', 'send_nudge')
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  12,
  'the eleven new and replaced functions, and Sprint 16''s create_poll overload, pin search_path to pg_catalog, with pg_temp searched last'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('create_poll', 'vote_on_poll', 'pick_poll_day', 'enforce_poll_max_days',
                      'refuse_change_while_polling', 'refuse_santa_while_polling',
                      'refuse_answer_after_cancel', 'tell_about_event', 'update_event',
                      'lock_secret_santa', 'send_nudge')
      and regexp_replace(prosrc, '--[^\n]*', '', 'g') ~ '(^|[^.a-z_])(events|rsvps|memberships|profiles|notifications|reminders|nudges|date_poll_options|date_poll_votes|secret_santa|ss_participants|is_group_member|notify_people|rebuild_reminders)\s*[ (]'),
  0,
  'they name every table and function with its schema, comments aside'
);
select is(
  (select array_agg(proname::text order by proname) from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('create_poll', 'vote_on_poll', 'pick_poll_day', 'enforce_poll_max_days',
                      'refuse_change_while_polling', 'refuse_santa_while_polling')
      and prosecdef),
  array['create_poll', 'create_poll', 'pick_poll_day', 'vote_on_poll'],
  'of Sprint 7''s new functions, only the three the phone calls run as their owner (create_poll with Sprint 16''s overload), and they check the caller themselves'
);

select * from finish();
rollback;
