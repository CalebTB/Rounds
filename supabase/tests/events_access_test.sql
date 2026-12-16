-- Who can read and write events, rsvps and secret_santa.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner) and Jordan. Morgan joined, made an event and
--               answered, then left.
--   Book Club:  Riley (owner) and Casey.
--   Alex has a profile and no group. Taylor has neither.
-- The events:
--   Holiday swap  Sam's, in The Usuals, with a time and Secret Santa on.
--   Game night    Jordan's, in The Usuals, a day and no Secret Santa.
--   Farewell      Morgan's, in The Usuals, made before Morgan left, with
--                 Secret Santa on.
--   Book swap     Riley's, in Book Club, with Secret Santa on.
-- Each host is Going on their own event from the moment it is made.
-- Each person then reads as a member, as someone outside the group, as a
-- past member, with no profile, and signed out, and tries the writes the
-- phone could send without the server functions.
-- Done when: "A test person outside the group can't read the event or its
-- replies."
begin;
create extension if not exists pgtap with schema extensions;
select plan(110);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day, birth_year) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14, 1994),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2, 1995),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30, null),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9, 1993),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29, 1996),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25, 1992);

-- Groups, events and replies are made the way the app makes them: through
-- the server functions and the phone's own writes, as each person.
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.usuals_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.usuals_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.usuals_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select i.code from public.group_invite(current_setting('test.book_club')::uuid) i), true);
  perform set_config('test.book_swap', public.create_event(
    current_setting('test.book_club')::uuid, 'Book swap',
    event_starts_on => '2026-12-08', secret_santa_on => true)::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.book_club_code')); end $$;
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.book_swap')::uuid, '00000000-0000-4000-8000-000000000005', 'going');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.swap', public.create_event(
    current_setting('test.usuals')::uuid, 'Holiday swap',
    event_starts_at => '2026-12-05 20:00:00-06',
    event_place_name => 'Sam''s place', event_address => '12 Elm St',
    event_note => 'Bring a wrapped gift', secret_santa_on => true)::text, true);
end $$;
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000001', 'going')
on conflict (event_id, user_id) do update set response = excluded.response;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform set_config('test.game_night', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_on => '2026-12-12')::text, true);
end $$;
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002', 'maybe');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  perform set_config('test.farewell', public.create_event(
    current_setting('test.usuals')::uuid, 'Farewell',
    event_starts_on => '2026-12-20', secret_santa_on => true)::text, true);
end $$;
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000006', 'going');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000001', 'no');

reset role;

-- Morgan leaves The Usuals. Leaving is a later sprint's server function, so
-- it is set by hand.
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

-- Every value in the three tables, kept to compare at the end. Nothing below
-- the setup may change one.
create temp table rows_before as
select 'events' as source, md5(string_agg(t::text, '|' order by t::text)) as fingerprint
  from public.events t
union all
select 'rsvps', md5(string_agg(t::text, '|' order by t::text)) from public.rsvps t
union all
select 'secret_santa', md5(string_agg(t::text, '|' order by t::text)) from public.secret_santa t;

select results_eq(
  $$ select (select count(*)::int from public.events),
            (select count(*)::int from public.rsvps),
            (select count(*)::int from public.secret_santa) $$,
  $$ values (4, 8, 3) $$,
  'setup: four events, eight replies (each host''s Going among them) and three Secret Santa rows'
);

-- Row-level security and policies -----------------------------------------------

select ok(
  (select relrowsecurity from pg_class where oid = 'public.events'::regclass),
  'events: row-level security is on'
);
select ok(
  (select relrowsecurity from pg_class where oid = 'public.rsvps'::regclass),
  'rsvps: row-level security is on'
);
select ok(
  (select relrowsecurity from pg_class where oid = 'public.secret_santa'::regclass),
  'secret_santa: row-level security is on'
);

select policies_are('public', 'events', array[
  'Members read their group''s events',
  'Members make events in their group, as the host',
  'The host changes their event'
], 'events: read, insert and update policies, and no delete');
select policies_are('public', 'rsvps', array[
  'Members read the replies to their group''s events',
  'Members answer for themselves',
  'Members change their own answer'
], 'rsvps: read, insert and update policies, and no delete');
select policies_are('public', 'secret_santa', array[
  'Members read their group''s Secret Santa switches',
  'The host turns Secret Santa on',
  'The host turns Secret Santa off'
], 'secret_santa: read, insert and delete policies, and no update');

-- Every policy reaches memberships only through the one helper.
select is(
  (select count(*)::int from pg_policies
    where schemaname = 'public' and tablename in ('events', 'rsvps', 'secret_santa')
      and (coalesce(qual, '') || coalesce(with_check, '')) like '%memberships%'),
  0,
  'no policy on the three tables reads memberships itself'
);
select is(
  (select count(*)::int from pg_policies
    where schemaname = 'public' and tablename in ('events', 'rsvps', 'secret_santa')
      and (coalesce(qual, '') || ' ' || coalesce(with_check, '')) ~ 'is_group_member|can_see_event|my_event_ids'),
  9,
  'all nine policies on the three tables call is_group_member, or since Sprint 16.5 can_see_event, which is built on it, or since Sprint 17 my_event_ids, its once-per-query form'
);

-- Privileges ----------------------------------------------------------------------

select table_privs_are('public', 'events', 'anon', array[]::text[],
  'signed out: no privilege on events');
select table_privs_are('public', 'rsvps', 'anon', array[]::text[],
  'signed out: no privilege on rsvps');
select table_privs_are('public', 'secret_santa', 'anon', array[]::text[],
  'signed out: no privilege on secret_santa');

select table_privs_are('public', 'events', 'authenticated', array['SELECT'],
  'signed in: events is read in full; writes are column grants; no delete');
select table_privs_are('public', 'rsvps', 'authenticated', array['SELECT'],
  'signed in: rsvps is read in full; writes are column grants; no delete');
select table_privs_are('public', 'secret_santa', 'authenticated', array['SELECT', 'DELETE'],
  'signed in: secret_santa is read in full and its rows deleted; inserts are a column grant; no update');

select column_privs_are('public', 'events', 'id', 'authenticated',
  array['SELECT', 'INSERT'],
  'events.id: set once, so create_event can take the phone''s id (decision 23); never changed');
select column_privs_are('public', 'events', 'group_id', 'authenticated',
  array['SELECT', 'INSERT'], 'events.group_id: set once, never moved');
select column_privs_are('public', 'events', 'creator_id', 'authenticated',
  array['SELECT', 'INSERT'], 'events.creator_id: set once, never changed');
select column_privs_are('public', 'events', 'title', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'events.title: read and written');
select column_privs_are('public', 'events', 'note', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'events.note: read and written');
select column_privs_are('public', 'events', 'starts_at', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'events.starts_at: read and written');
select column_privs_are('public', 'events', 'starts_on', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'events.starts_on: read and written');
select column_privs_are('public', 'events', 'place_name', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'events.place_name: read and written');
select column_privs_are('public', 'events', 'address', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'events.address: read and written');
select column_privs_are('public', 'events', 'created_at', 'authenticated',
  array['SELECT'], 'events.created_at: read, never written');

select column_privs_are('public', 'rsvps', 'event_id', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'],
  'rsvps.event_id: written, so a PostgREST upsert can name it (rsvps_keep_key holds it still)');
select column_privs_are('public', 'rsvps', 'user_id', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'],
  'rsvps.user_id: written, so a PostgREST upsert can name it (rsvps_keep_key holds it still)');
select column_privs_are('public', 'rsvps', 'response', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'rsvps.response: read and written');
select column_privs_are('public', 'rsvps', 'updated_at', 'authenticated',
  array['SELECT'], 'rsvps.updated_at: read, never written; the database sets it');

select column_privs_are('public', 'secret_santa', 'event_id', 'authenticated',
  array['SELECT', 'INSERT'], 'secret_santa.event_id: set when the switch goes on');
select column_privs_are('public', 'secret_santa', 'budget_cents', 'authenticated',
  array['SELECT'], 'secret_santa.budget_cents: read, not written until Sprint 3');
select column_privs_are('public', 'secret_santa', 'drawn_at', 'authenticated',
  array['SELECT'], 'secret_santa.drawn_at: read, not written until Sprint 3');

select function_privs_are('public', 'create_event',
  array['uuid', 'text', 'timestamp with time zone', 'date', 'text', 'text', 'text', 'boolean', 'uuid',
        'text', 'text', 'integer', 'boolean', 'uuid', 'boolean', 'integer'],
  'anon', array[]::text[], 'signed out: cannot run create_event');
select function_privs_are('public', 'update_event',
  array['uuid', 'text', 'timestamp with time zone', 'date', 'text', 'text', 'text', 'boolean',
        'text', 'text', 'integer', 'boolean', 'integer'],
  'anon', array[]::text[], 'signed out: cannot run update_event');
select function_privs_are('public', 'set_updated_at', array[]::text[], 'anon', array[]::text[],
  'signed out: cannot run set_updated_at');
select function_privs_are('public', 'refuse_key_change', array[]::text[], 'anon', array[]::text[],
  'signed out: cannot run refuse_key_change');
select function_privs_are('public', 'create_event',
  array['uuid', 'text', 'timestamp with time zone', 'date', 'text', 'text', 'text', 'boolean', 'uuid',
        'text', 'text', 'integer', 'boolean', 'uuid', 'boolean', 'integer'],
  'authenticated', array['EXECUTE'], 'signed in: can run create_event');
select function_privs_are('public', 'update_event',
  array['uuid', 'text', 'timestamp with time zone', 'date', 'text', 'text', 'text', 'boolean',
        'text', 'text', 'integer', 'boolean', 'integer'],
  'authenticated', array['EXECUTE'], 'signed in: can run update_event');
select function_privs_are('public', 'set_updated_at', array[]::text[], 'authenticated', array[]::text[],
  'signed in: cannot run set_updated_at; it only runs as a trigger');
select function_privs_are('public', 'refuse_key_change', array[]::text[], 'authenticated', array[]::text[],
  'signed in: cannot run refuse_key_change; it only runs as a trigger');

select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('create_event', 'update_event', 'set_updated_at', 'refuse_key_change')
      and not prosecdef),
  4,
  'the four new functions run as the caller, so row-level security decides what they write'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('create_event', 'update_event', 'set_updated_at', 'refuse_key_change')
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  4,
  'the four new functions pin search_path to pg_catalog, with pg_temp searched last'
);

-- A member: Jordan, in The Usuals -----------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select results_eq(
  $$ select title from public.events order by title $$,
  $$ values ('Farewell'), ('Game night'), ('Holiday swap') $$,
  'member: reads every event of their group, a past member''s included, and no other'
);
select results_eq(
  $$ select e.title, r.user_id, r.response
       from public.rsvps r join public.events e on e.id = r.event_id
      order by e.title, r.user_id $$,
  $$ values
       ('Farewell', '00000000-0000-4000-8000-000000000006'::uuid, 'going'),
       ('Game night', '00000000-0000-4000-8000-000000000001'::uuid, 'no'),
       ('Game night', '00000000-0000-4000-8000-000000000002'::uuid, 'going'),
       ('Holiday swap', '00000000-0000-4000-8000-000000000001'::uuid, 'going'),
       ('Holiday swap', '00000000-0000-4000-8000-000000000002'::uuid, 'maybe'),
       ('Holiday swap', '00000000-0000-4000-8000-000000000006'::uuid, 'going') $$,
  'member: reads every reply to their group''s events, a past member''s included, and no other'
);
select results_eq(
  $$ select e.title, s.budget_cents, s.drawn_at
       from public.secret_santa s join public.events e on e.id = s.event_id
      order by e.title $$,
  $$ values ('Farewell', null::integer, null::timestamptz),
            ('Holiday swap', null::integer, null::timestamptz) $$,
  'member: reads their group''s Secret Santa rows, empty until Sprint 3, and no other'
);
select results_eq(
  $$ select group_id, creator_id, title, note, starts_at, starts_on, place_name, address
       from public.events where id = current_setting('test.swap')::uuid $$,
  $$ values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001'::uuid,
             'Holiday swap', 'Bring a wrapped gift', '2026-12-05 20:00:00-06'::timestamptz,
             null::date, 'Sam''s place', '12 Elm St') $$,
  'member: reads every column of a crewmate''s event'
);

-- Outside, in no group: Alex ------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';

select is((select count(*)::int from public.events), 0, 'in no group: reads no event');
select is((select count(*)::int from public.rsvps), 0, 'in no group: reads no reply');
select is((select count(*)::int from public.secret_santa), 0,
  'in no group: reads no Secret Santa row');
select results_eq(
  $$ select (select count(*)::int from public.events where id = current_setting('test.swap')::uuid),
            (select count(*)::int from public.rsvps where event_id = current_setting('test.swap')::uuid) $$,
  $$ values (0, 0) $$,
  'Done when: a test person outside the group (Alex, in no group) can''t read the event or its replies'
);

-- Outside, in a different group: Riley, in Book Club ------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';

select results_eq(
  $$ select (select count(*)::int from public.events where id = current_setting('test.swap')::uuid),
            (select count(*)::int from public.rsvps where event_id = current_setting('test.swap')::uuid) $$,
  $$ values (0, 0) $$,
  'Done when: a test person outside the group (Riley, in another group) can''t read the event or its replies'
);
select is(
  (select count(*)::int from public.events where group_id = current_setting('test.usuals')::uuid),
  0, 'in another group: reads no event of The Usuals');
select is(
  (select count(*)::int from public.rsvps where user_id in (
     '00000000-0000-4000-8000-000000000001',
     '00000000-0000-4000-8000-000000000002',
     '00000000-0000-4000-8000-000000000006')),
  0, 'in another group: reads no reply by anyone in The Usuals');
select is(
  (select count(*)::int from public.secret_santa
    where event_id in (current_setting('test.swap')::uuid, current_setting('test.farewell')::uuid)),
  0, 'in another group: reads no Secret Santa row of The Usuals');
select results_eq(
  $$ select title from public.events $$,
  $$ values ('Book swap') $$,
  'in another group: reads only their own group''s event'
);
select results_eq(
  $$ select user_id, response from public.rsvps order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000004'::uuid, 'going'),
            ('00000000-0000-4000-8000-000000000005'::uuid, 'going') $$,
  'in another group: reads only the replies to their own group''s event'
);
select results_eq(
  $$ select event_id from public.secret_santa $$,
  $$ values (current_setting('test.book_swap')::uuid) $$,
  'in another group: reads only their own group''s Secret Santa row'
);

-- A past member: Morgan, who left The Usuals ---------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';

select is((select count(*)::int from public.events), 0,
  'past member: reads no event, their own included');
select is((select count(*)::int from public.rsvps), 0,
  'past member: reads no reply, their own included');
select is((select count(*)::int from public.secret_santa), 0,
  'past member: reads no Secret Santa row, their own event''s included');
select results_eq(
  $$ select (select count(*)::int from public.events where id = current_setting('test.swap')::uuid),
            (select count(*)::int from public.rsvps where event_id = current_setting('test.swap')::uuid) $$,
  $$ values (0, 0) $$,
  'Done when: a test person outside the group (Morgan, who left) can''t read the event or its replies'
);

-- No profile and no group: Taylor -------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';

select is((select count(*)::int from public.events), 0, 'no profile: reads no event');
select is((select count(*)::int from public.rsvps), 0, 'no profile: reads no reply');
select is((select count(*)::int from public.secret_santa), 0,
  'no profile: reads no Secret Santa row');
select results_eq(
  $$ select (select count(*)::int from public.events where id = current_setting('test.swap')::uuid),
            (select count(*)::int from public.rsvps where event_id = current_setting('test.swap')::uuid) $$,
  $$ values (0, 0) $$,
  'Done when: a test person outside the group (Taylor, with no profile) can''t read the event or its replies'
);

-- Signed out ------------------------------------------------------------------------

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select throws_ok($$ select id from public.events $$, '42501', null,
  'signed out: cannot read events');
select throws_ok($$ select event_id from public.rsvps $$, '42501', null,
  'signed out: cannot read rsvps');
select throws_ok($$ select event_id from public.secret_santa $$, '42501', null,
  'signed out: cannot read secret_santa');

select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
             'Crashers', '2026-12-31') $$,
  '42501', null, 'signed out: cannot add an event');
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', 'going') $$,
  '42501', null, 'signed out: cannot add a reply');
select throws_ok(
  $$ insert into public.secret_santa (event_id) values (current_setting('test.game_night')::uuid) $$,
  '42501', null, 'signed out: cannot turn Secret Santa on');

select throws_ok($$ update public.events set title = 'X' $$, '42501', null,
  'signed out: cannot change an event');
select throws_ok($$ update public.rsvps set response = 'no' $$, '42501', null,
  'signed out: cannot change a reply');
select throws_ok($$ update public.secret_santa set budget_cents = 1 $$, '42501', null,
  'signed out: cannot change a Secret Santa row');

select throws_ok($$ delete from public.events $$, '42501', null,
  'signed out: cannot delete an event');
select throws_ok($$ delete from public.rsvps $$, '42501', null,
  'signed out: cannot delete a reply');
select throws_ok($$ delete from public.secret_santa $$, '42501', null,
  'signed out: cannot turn Secret Santa off');

select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Crashers',
                                event_starts_on => '2026-12-31') $$,
  '42501', null, 'signed out: cannot run create_event');
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Crashed',
                                event_starts_on => '2026-12-31') $$,
  '42501', null, 'signed out: cannot run update_event');

-- Direct writes as a member who isn't the host: Jordan -----------------------------

reset role;
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select lives_ok(
  $$ update public.events set title = 'Hijacked' where id = current_setting('test.swap')::uuid $$,
  'member: changing someone else''s event runs, and touches no row'
);
select results_eq(
  $$ select title from public.events where id = current_setting('test.swap')::uuid $$,
  $$ values ('Holiday swap') $$,
  'member: the host''s event is as it was'
);
select throws_ok($$ delete from public.events where id = current_setting('test.swap')::uuid $$,
  '42501', null, 'member: cannot delete someone else''s event');
select throws_ok($$ delete from public.events where id = current_setting('test.game_night')::uuid $$,
  '42501', null, 'member: cannot delete their own event either');
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
             'Sam''s fake party', '2026-12-31') $$,
  '42501', 'new row violates row-level security policy for table "events"',
  'member: cannot make an event with someone else as its host'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on)
     values (current_setting('test.book_club')::uuid, '00000000-0000-4000-8000-000000000002',
             'Gatecrash', '2026-12-31') $$,
  '42501', 'new row violates row-level security policy for table "events"',
  'member: cannot make an event in another group'
);
select lives_ok(
  $$ delete from public.secret_santa where event_id = current_setting('test.swap')::uuid $$,
  'member: turning off Secret Santa on someone else''s event runs, and touches no row'
);
select throws_ok(
  $$ insert into public.secret_santa (event_id) values (current_setting('test.book_swap')::uuid) $$,
  '42501', 'new row violates row-level security policy for table "secret_santa"',
  'member: cannot write a Secret Santa row for another group''s event'
);
select throws_ok(
  $$ update public.secret_santa set budget_cents = 2500 $$,
  '42501', null, 'member: cannot set a Secret Santa budget yet (Sprint 3)'
);

-- Direct writes as the host: Sam ----------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select throws_ok($$ delete from public.events where id = current_setting('test.swap')::uuid $$,
  '42501', null, 'host: cannot delete their event (cancel comes later)');
select throws_ok(
  $$ update public.events set group_id = current_setting('test.book_club')::uuid
      where id = current_setting('test.swap')::uuid $$,
  '42501', null, 'host: cannot move their event to another group');
select throws_ok(
  $$ update public.events set creator_id = '00000000-0000-4000-8000-000000000002'
      where id = current_setting('test.swap')::uuid $$,
  '42501', null, 'host: cannot hand their event to someone else');
select throws_ok(
  $$ update public.events set created_at = now() - interval '1 year'
      where id = current_setting('test.swap')::uuid $$,
  '42501', null, 'host: cannot change when their event was made');
select throws_ok(
  $$ update public.events set id = gen_random_uuid()
      where id = current_setting('test.swap')::uuid $$,
  '42501', null, 'host: cannot change their event''s id');
select throws_ok(
  $$ insert into public.events (id, group_id, creator_id, title, starts_on)
     values (current_setting('test.book_swap')::uuid, current_setting('test.usuals')::uuid,
             '00000000-0000-4000-8000-000000000001', 'Chosen id', '2026-12-31') $$,
  '23505', null, 'host: a new event can''t take an id another event has, even one they can''t see');
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, created_at)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
             'Backdated', '2026-12-31', now() - interval '1 year') $$,
  '42501', null, 'host: cannot set when a new event was made');
select throws_ok(
  $$ insert into public.secret_santa (event_id) values (current_setting('test.game_night')::uuid) $$,
  '42501', 'new row violates row-level security policy for table "secret_santa"',
  'host: cannot turn Secret Santa on for someone else''s event'
);
select lives_ok(
  $$ delete from public.secret_santa where event_id = current_setting('test.farewell')::uuid $$,
  'host: turning off Secret Santa on a crewmate''s event runs, and touches no row'
);
select throws_ok(
  $$ insert into public.secret_santa (event_id, budget_cents)
     values (current_setting('test.game_night')::uuid, 2500) $$,
  '42501', null, 'host: cannot set a budget when turning Secret Santa on'
);
select throws_ok(
  $$ update public.secret_santa set drawn_at = now()
      where event_id = current_setting('test.swap')::uuid $$,
  '42501', null, 'host: cannot mark names drawn (Sprint 3)'
);
select lives_ok(
  $$ update public.events set title = 'Our book swap' where id = current_setting('test.book_swap')::uuid $$,
  'host: changing another group''s event runs, and touches no row'
);

-- Direct writes from outside: Riley, Alex and Morgan ---------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';

select lives_ok(
  $$ update public.events set title = 'Hijacked' where id = current_setting('test.swap')::uuid $$,
  'in another group: changing The Usuals'' event runs, and touches no row'
);
select throws_ok(
  $$ insert into public.secret_santa (event_id) values (current_setting('test.game_night')::uuid) $$,
  '42501', 'new row violates row-level security policy for table "secret_santa"',
  'in another group: cannot turn Secret Santa on for The Usuals'' event'
);
select lives_ok(
  $$ delete from public.secret_santa where event_id = current_setting('test.swap')::uuid $$,
  'in another group: turning off The Usuals'' Secret Santa runs, and touches no row'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';

select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000003',
             'Alex''s party', '2026-12-31') $$,
  '42501', 'new row violates row-level security policy for table "events"',
  'in no group: cannot make an event in The Usuals'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';

select lives_ok(
  $$ update public.events set title = 'Still here' where id = current_setting('test.farewell')::uuid $$,
  'past member: changing the event they made runs, and touches no row'
);
select lives_ok(
  $$ delete from public.secret_santa where event_id = current_setting('test.farewell')::uuid $$,
  'past member: turning off their old event''s Secret Santa runs, and touches no row'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000006',
             'One more', '2026-12-31') $$,
  '42501', 'new row violates row-level security policy for table "events"',
  'past member: cannot make an event in the group they left'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';

select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000007',
             'Taylor''s party', '2026-12-31') $$,
  '42501', 'new row violates row-level security policy for table "events"',
  'no profile: cannot make an event'
);

reset role;

select results_eq(
  $$ select (select count(*)::int from public.events),
            (select count(*)::int from public.rsvps),
            (select count(*)::int from public.secret_santa) $$,
  $$ values (4, 8, 3) $$,
  'nothing the callers tried added or removed a row'
);
select results_eq(
  $$ select 'events', md5(string_agg(t::text, '|' order by t::text)) from public.events t
     union all
     select 'rsvps', md5(string_agg(t::text, '|' order by t::text)) from public.rsvps t
     union all
     select 'secret_santa', md5(string_agg(t::text, '|' order by t::text)) from public.secret_santa t $$,
  $$ select source, fingerprint from rows_before $$,
  'nothing the callers tried changed a value in any of the three tables'
);

select * from finish();
rollback;
