-- The host is Going on every event they make (Caleb, Dec 15, 2026), and can
-- change it afterwards like anyone else.
--
-- The Usuals: Sam (owner) and Jordan. Book Club: Riley (owner).
-- Events: Game night (Sam's, by create_event), Movie night (Jordan's, by a
-- direct insert), Taylor's party (Sam's one-off), and Sam's date poll Brunch,
-- which takes no reply until he picks its day. The next event of a repeat is
-- checked in repeat_series_test.sql.
begin;
create extension if not exists pgtap with schema extensions;
select plan(24);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9);

-- The trigger and its function ---------------------------------------------------

select trigger_is('public', 'events', 'events_host_going', 'public', 'host_is_going',
  'events: host_is_going runs on every new event');
select is(
  (select prosecdef from pg_proc where oid = 'public.host_is_going()'::regprocedure),
  true, 'host_is_going runs as its owner');
select is(
  (select proconfig from pg_proc where oid = 'public.host_is_going()'::regprocedure),
  array['search_path=pg_catalog, pg_temp'], 'with its search_path pinned');
select function_privs_are('public', 'host_is_going', array[]::text[], 'anon', array[]::text[],
  'signed out: cannot run host_is_going');
select function_privs_are('public', 'host_is_going', array[]::text[], 'authenticated', array[]::text[],
  'signed in: cannot run host_is_going; it only runs as a trigger');

-- Setup ----------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform set_config('test.book_club', public.start_group('Book Club')::text, true); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;

-- Done when: making an event makes its host Going ---------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.game', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_on => '2030-01-15', event_time_zone => 'America/Chicago')::text, true);
end $$;
select results_eq(
  $$ select user_id, response, plus_ones from public.rsvps
      where event_id = current_setting('test.game')::uuid $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'going'::text, 0) $$,
  'Done when: Sam makes Game night and is Going, with no guests; nobody else has a reply'
);

-- The rest of the group reads it; Jordan has no reply of his own.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select user_id, response from public.rsvps
      where event_id = current_setting('test.game')::uuid $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'going'::text) $$,
  'member: Jordan reads Sam''s Going, and has no reply himself'
);

-- Someone outside the group, and the signed-out caller, read nothing.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is(
  (select count(*)::int from public.rsvps where event_id = current_setting('test.game')::uuid),
  0, 'outside the group: Riley reads no reply to Game night');
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select event_id from public.rsvps $$, '42501', null,
  'signed out: cannot read the host''s reply');
set local role authenticated;

-- Done when: the host can change it afterwards ------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ update public.rsvps set response = 'maybe'
      where event_id = current_setting('test.game')::uuid
        and user_id = '00000000-0000-4000-8000-000000000001' $$,
  'Done when: Sam changes his answer to maybe');
select is(
  (select response from public.rsvps
    where event_id = current_setting('test.game')::uuid
      and user_id = '00000000-0000-4000-8000-000000000001'),
  'maybe', 'and it stays maybe');
select lives_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.game')::uuid, '00000000-0000-4000-8000-000000000001', 'no')
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id, response = excluded.response $$,
  'the phone''s upsert changes it to no');
select lives_ok(
  $$ update public.rsvps set response = 'going', plus_ones = 1
      where event_id = current_setting('test.game')::uuid
        and user_id = '00000000-0000-4000-8000-000000000001' $$,
  'and back to going, bringing one');
select results_eq(
  $$ select response, plus_ones from public.rsvps
      where event_id = current_setting('test.game')::uuid $$,
  $$ values ('going'::text, 1) $$,
  'one reply, as Sam last left it');

-- An edit doesn't put it back.
select lives_ok(
  $$ update public.rsvps set response = 'no', plus_ones = 0
      where event_id = current_setting('test.game')::uuid
        and user_id = '00000000-0000-4000-8000-000000000001' $$,
  'Sam says no');
do $$ begin
  perform public.update_event(current_setting('test.game')::uuid, 'Game night!',
    event_starts_on => '2030-01-16', event_time_zone => 'America/Chicago');
end $$;
select is(
  (select response from public.rsvps
    where event_id = current_setting('test.game')::uuid
      and user_id = '00000000-0000-4000-8000-000000000001'),
  'no', 'editing the event leaves the host''s no as it is');

-- Jordan can't touch Sam's reply.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is_empty(
  $$ update public.rsvps set response = 'going'
      where event_id = current_setting('test.game')::uuid
        and user_id = '00000000-0000-4000-8000-000000000001'
     returning 1 $$,
  'Jordan can''t change Sam''s reply');

-- Every way an event is made ------------------------------------------------------

-- A direct insert, which the events policy allows the host.
select lives_ok(
  $$ insert into public.events (id, group_id, creator_id, title, starts_on)
     values ('00000000-0000-4000-9000-000000000001', current_setting('test.usuals')::uuid,
             '00000000-0000-4000-8000-000000000002', 'Movie night', '2030-02-01') $$,
  'Jordan makes Movie night by a direct insert');
select results_eq(
  $$ select user_id, response from public.rsvps
      where event_id = '00000000-0000-4000-9000-000000000001' $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'going'::text) $$,
  'and is Going on it');

-- A one-off.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.party', public.create_event(null, 'Taylor''s party',
    event_starts_on => '2030-03-01', event_time_zone => 'America/Chicago')::text, true);
end $$;
select results_eq(
  $$ select user_id, response from public.rsvps
      where event_id = current_setting('test.party')::uuid $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'going'::text) $$,
  'Sam is Going on his one-off');

-- A date poll takes no reply until its day is picked; then the host is Going.
do $$ begin
  perform set_config('test.brunch', public.create_poll(current_setting('test.usuals')::uuid,
    'Brunch', array['2030-04-05', '2030-04-06']::date[], '10:00', 'America/Chicago')::text, true);
end $$;
select is(
  (select count(*)::int from public.rsvps where event_id = current_setting('test.brunch')::uuid),
  0, 'a date poll has no reply, not even the host''s');
select lives_ok(
  $$ select public.pick_poll_day(current_setting('test.brunch')::uuid,
       (select o.id from public.date_poll_options o
         where o.event_id = current_setting('test.brunch')::uuid
         order by o.starts_at limit 1)) $$,
  'Sam picks Brunch''s day');
select results_eq(
  $$ select user_id, response from public.rsvps
      where event_id = current_setting('test.brunch')::uuid $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'going'::text) $$,
  'and is then Going');

-- A host the event doesn't reach gets no reply. Only the database's owner
-- could make such an event; Riley is not in The Usuals.
reset role;
insert into public.events (id, group_id, creator_id, title, starts_on)
values ('00000000-0000-4000-9000-000000000002', current_setting('test.usuals')::uuid,
        '00000000-0000-4000-8000-000000000004', 'Stray', '2030-05-01');
select is(
  (select count(*)::int from public.rsvps where event_id = '00000000-0000-4000-9000-000000000002'),
  0, 'a host outside the event''s group gets no reply');

select * from finish();
rollback;
