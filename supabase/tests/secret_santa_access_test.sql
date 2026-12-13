-- Who can read and write ss_participants, ss_exclusions, ss_assignments and
-- ss_wishes, and run the Secret Santa functions.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner), Jordan, Alex and Morgan. All four say "I'm in"
--               to Sam's Holiday swap and write a wish list; Sam blocks
--               Jordan and Alex; Sam draws. Then Morgan leaves.
--   Book Club:  Riley (owner) and Casey. Both say "I'm in" to Riley's Book
--               swap and write a wish list; Riley blocks the two of them.
--   Taylor has no profile and no group.
-- Each person then reads as a member, the host, someone in another group, a
-- past member, someone with no profile, and signed out, and tries the
-- writes the phone could send without the server functions.
begin;
create extension if not exists pgtap with schema extensions;
select plan(85);

-- From Sprint 16.7 the draw shuffles with gen_random_uuid(), which no seed
-- reaches, so every check here reads the pairs the draw made rather than
-- expecting some. The seed is left for anything else that uses random().
select setseed(0.75);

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
  perform set_config('test.usuals_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.swap', public.create_event(current_setting('test.usuals')::uuid,
    'Holiday swap', event_starts_on => '2026-12-19', secret_santa_on => true)::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select i.code from public.group_invite(current_setting('test.book_club')::uuid) i), true);
  perform set_config('test.book_swap', public.create_event(current_setting('test.book_club')::uuid,
    'Book swap', event_starts_on => '2026-12-08', secret_santa_on => true)::text, true);
end $$;

do $$
declare
  i integer;
  swap uuid;
begin
  for i in 1 .. 6 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    if i in (2, 3, 6) then
      perform public.join_group(current_setting('test.usuals_code'));
    elsif i = 5 then
      perform public.join_group(current_setting('test.book_club_code'));
    end if;
    swap := case when i in (4, 5) then current_setting('test.book_swap')::uuid
                 else current_setting('test.swap')::uuid end;
    insert into public.ss_participants (event_id, user_id, joined) values (swap, auth.uid(), true);
    insert into public.ss_wishes (event_id, user_id, note) values (swap, auth.uid(), 'Wishes ' || i);
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform public.add_ss_exclusion(current_setting('test.book_swap')::uuid,
    '00000000-0000-4000-8000-000000000004', '00000000-0000-4000-8000-000000000005');
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.add_ss_exclusion(current_setting('test.swap')::uuid,
    '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003');
  perform public.draw_secret_santa(current_setting('test.swap')::uuid);
end $$;
reset role;

update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

-- Jordan's match, read here as the database owner.
do $$ begin
  perform set_config('test.jordans_match',
    (select a.receiver::text from public.ss_assignments a
      where a.giver = '00000000-0000-4000-8000-000000000002'), true);
end $$;

-- Every value in the four tables, kept to compare at the end. Nothing below
-- the setup may change one.
create temp table rows_before as
select 'ss_participants' as source, md5(string_agg(t::text, '|' order by t::text)) as fingerprint
  from public.ss_participants t
union all
select 'ss_exclusions', md5(string_agg(t::text, '|' order by t::text)) from public.ss_exclusions t
union all
select 'ss_assignments', md5(string_agg(t::text, '|' order by t::text)) from public.ss_assignments t
union all
select 'ss_wishes', md5(string_agg(t::text, '|' order by t::text)) from public.ss_wishes t;

select results_eq(
  $$ select (select count(*)::int from public.ss_participants),
            (select count(*)::int from public.ss_exclusions),
            (select count(*)::int from public.ss_assignments),
            (select count(*)::int from public.ss_wishes) $$,
  $$ values (6, 2, 4, 6) $$,
  'setup: six answers, two pairs, four matches and six wish lists'
);

-- Row-level security and policies -----------------------------------------------

select ok((select relrowsecurity from pg_class where oid = 'public.ss_participants'::regclass),
  'ss_participants: row-level security is on');
select ok((select relrowsecurity from pg_class where oid = 'public.ss_exclusions'::regclass),
  'ss_exclusions: row-level security is on');
select ok((select relrowsecurity from pg_class where oid = 'public.ss_assignments'::regclass),
  'ss_assignments: row-level security is on');
select ok((select relrowsecurity from pg_class where oid = 'public.ss_wishes'::regclass),
  'ss_wishes: row-level security is on');

select policies_are('public', 'ss_participants', array[
  'Members read who''s in',
  'Members answer for themselves',
  'Members change their own answer'
], 'ss_participants: read, insert and update policies, and no delete');
select policies_are('public', 'ss_exclusions', array[
  'The host reads the pairs'
], 'ss_exclusions: a read policy only; writes go through the server functions');
select policies_are('public', 'ss_assignments', array[
  'A giver reads their own match'
], 'ss_assignments: a read policy only; only the draw writes');
select policies_are('public', 'ss_wishes', array[
  'Owners and their Santa read a wish list',
  'Members write their own wish list',
  'Members change their own wish list'
], 'ss_wishes: read, insert and update policies, and no delete');

select is(
  (select count(*)::int from pg_policies
    where schemaname = 'public'
      and tablename in ('ss_participants', 'ss_exclusions', 'ss_assignments', 'ss_wishes')
      and (coalesce(qual, '') || coalesce(with_check, '')) like '%memberships%'),
  0,
  'no policy on the four tables reads memberships itself'
);
select is(
  (select count(*)::int from pg_policies
    where schemaname = 'public'
      and tablename in ('ss_participants', 'ss_exclusions', 'ss_assignments', 'ss_wishes')
      and (coalesce(qual, '') || ' ' || coalesce(with_check, '')) ~ 'is_group_member|can_see_event|my_event_ids'),
  8,
  'all eight policies on the four tables call is_group_member, or since Sprint 16.5 can_see_event, which is built on it, or since Sprint 17 my_event_ids, its once-per-query form'
);
select is(
  (select count(*)::int from pg_policies
    where schemaname = 'public' and tablename = 'ss_assignments'
      and qual like '%giver = ( SELECT auth.uid()%'),
  1,
  'the one policy on ss_assignments lets a giver read their own row'
);

-- Privileges ----------------------------------------------------------------------

select table_privs_are('public', 'ss_participants', 'anon', array[]::text[],
  'signed out: no privilege on ss_participants');
select table_privs_are('public', 'ss_exclusions', 'anon', array[]::text[],
  'signed out: no privilege on ss_exclusions');
select table_privs_are('public', 'ss_assignments', 'anon', array[]::text[],
  'signed out: no privilege on ss_assignments');
select table_privs_are('public', 'ss_wishes', 'anon', array[]::text[],
  'signed out: no privilege on ss_wishes');

select table_privs_are('public', 'ss_participants', 'authenticated', array['SELECT'],
  'signed in: ss_participants is read in full; writes are column grants; no delete');
select table_privs_are('public', 'ss_exclusions', 'authenticated', array['SELECT'],
  'signed in: ss_exclusions is read only');
select table_privs_are('public', 'ss_assignments', 'authenticated', array['SELECT'],
  'signed in: ss_assignments is read only; nobody writes a match from the phone');
select table_privs_are('public', 'ss_wishes', 'authenticated', array['SELECT'],
  'signed in: ss_wishes is read in full; writes are column grants; no delete');

select column_privs_are('public', 'ss_participants', 'event_id', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'],
  'ss_participants.event_id: written, so an upsert can name it (ss_participants_keep_key holds it still)');
select column_privs_are('public', 'ss_participants', 'user_id', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'],
  'ss_participants.user_id: written, so an upsert can name it (ss_participants_keep_key holds it still)');
select column_privs_are('public', 'ss_participants', 'joined', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'ss_participants.joined: read and written');
select column_privs_are('public', 'ss_participants', 'answered_at', 'authenticated',
  array['SELECT'], 'ss_participants.answered_at: read, never written; the database sets it');
select column_privs_are('public', 'ss_wishes', 'event_id', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'],
  'ss_wishes.event_id: written, so an upsert can name it (ss_wishes_keep_key holds it still)');
select column_privs_are('public', 'ss_wishes', 'user_id', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'],
  'ss_wishes.user_id: written, so an upsert can name it (ss_wishes_keep_key holds it still)');
select column_privs_are('public', 'ss_wishes', 'note', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'ss_wishes.note: read and written');
select column_privs_are('public', 'ss_wishes', 'links', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'ss_wishes.links: read and written');
select column_privs_are('public', 'secret_santa', 'budget_cents', 'authenticated',
  array['SELECT'], 'secret_santa.budget_cents: read; written only by set_secret_santa_budget');
select column_privs_are('public', 'secret_santa', 'drawn_at', 'authenticated',
  array['SELECT'], 'secret_santa.drawn_at: read; written only by draw_secret_santa');

select function_privs_are('public', 'draw_secret_santa', array['uuid'], 'anon', array[]::text[],
  'signed out: cannot run draw_secret_santa');
select function_privs_are('public', 'set_secret_santa_budget', array['uuid', 'integer'], 'anon',
  array[]::text[], 'signed out: cannot run set_secret_santa_budget');
select function_privs_are('public', 'add_ss_exclusion', array['uuid', 'uuid', 'uuid'], 'anon',
  array[]::text[], 'signed out: cannot run add_ss_exclusion');
select function_privs_are('public', 'remove_ss_exclusion', array['uuid', 'uuid', 'uuid'], 'anon',
  array[]::text[], 'signed out: cannot run remove_ss_exclusion');
select function_privs_are('public', 'draw_secret_santa', array['uuid'], 'authenticated',
  array['EXECUTE'], 'signed in: can run draw_secret_santa');
select function_privs_are('public', 'set_secret_santa_budget', array['uuid', 'integer'],
  'authenticated', array['EXECUTE'], 'signed in: can run set_secret_santa_budget');
select function_privs_are('public', 'add_ss_exclusion', array['uuid', 'uuid', 'uuid'],
  'authenticated', array['EXECUTE'], 'signed in: can run add_ss_exclusion');
select function_privs_are('public', 'remove_ss_exclusion', array['uuid', 'uuid', 'uuid'],
  'authenticated', array['EXECUTE'], 'signed in: can run remove_ss_exclusion');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('enforce_max_value', 'refuse_after_draw', 'set_answered_at',
                      'refuse_delete_after_draw', 'check_wish_links', 'lock_secret_santa')
      and (has_function_privilege('anon', oid, 'execute')
           or has_function_privilege('authenticated', oid, 'execute'))),
  0,
  'nobody signed in or out can run the five trigger functions or lock_secret_santa'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('draw_secret_santa', 'set_secret_santa_budget',
                      'add_ss_exclusion', 'remove_ss_exclusion')
      and prosecdef),
  4,
  'the four Secret Santa server functions run as their owner, and check the caller themselves'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('enforce_max_value', 'refuse_after_draw', 'set_answered_at',
                      'refuse_delete_after_draw', 'check_wish_links', 'lock_secret_santa',
                      'update_event')
      and not prosecdef),
  7,
  'the trigger functions, lock_secret_santa and update_event run as the caller'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('enforce_max_value', 'refuse_after_draw', 'set_answered_at',
                      'refuse_delete_after_draw', 'check_wish_links', 'lock_secret_santa',
                      'draw_secret_santa', 'set_secret_santa_budget', 'add_ss_exclusion',
                      'remove_ss_exclusion', 'update_event')
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  11,
  'the eleven new or replaced functions pin search_path to pg_catalog, with pg_temp searched last'
);

-- A member: Jordan, in The Usuals ---------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select results_eq(
  $$ select user_id, joined from public.ss_participants order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, true),
            ('00000000-0000-4000-8000-000000000002'::uuid, true),
            ('00000000-0000-4000-8000-000000000003'::uuid, true),
            ('00000000-0000-4000-8000-000000000006'::uuid, true) $$,
  'member: reads every answer to their group''s swap, a past member''s included, and no other'
);
select is((select count(*)::int from public.ss_exclusions), 0,
  'member who isn''t the host: reads no pair, even one they are in');
select results_eq(
  $$ select giver, receiver from public.ss_assignments $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, current_setting('test.jordans_match')::uuid) $$,
  'member: reads their own match and no other'
);
select results_eq(
  $$ select user_id from public.ss_wishes order by user_id $$,
  $$ select x from (values ('00000000-0000-4000-8000-000000000002'::uuid),
                           (current_setting('test.jordans_match')::uuid)) v (x) order by x $$,
  'member: reads their own wish list and their match''s, and no other'
);

-- The host: Sam ----------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select results_eq(
  $$ select a, b from public.ss_exclusions $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, '00000000-0000-4000-8000-000000000003'::uuid) $$,
  'host: reads their swap''s pairs, and not another group''s'
);
select results_eq(
  $$ select giver from public.ss_assignments $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid) $$,
  'host: reads their own match only, like everyone else'
);
select is((select count(*)::int from public.ss_assignments where giver <> auth.uid()), 0,
  'host: asking for anyone else''s match by name returns nothing');

select throws_ok(
  $$ insert into public.ss_assignments (event_id, giver, receiver)
     values (current_setting('test.swap')::uuid,
             '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'host: cannot write a match');
select throws_ok(
  $$ update public.ss_assignments set receiver = '00000000-0000-4000-8000-000000000003' $$,
  '42501', null, 'host: cannot change a match, their own included');
select throws_ok(
  $$ delete from public.ss_assignments $$,
  '42501', null, 'host: cannot delete a match');

-- Someone in another group: Riley, host of the Book swap --------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';

select results_eq(
  $$ select user_id from public.ss_participants order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000004'::uuid), ('00000000-0000-4000-8000-000000000005'::uuid) $$,
  'in another group: reads only their own group''s answers'
);
select results_eq(
  $$ select event_id from public.ss_exclusions $$,
  $$ values (current_setting('test.book_swap')::uuid) $$,
  'in another group: reads only their own swap''s pair, as its host'
);
select is((select count(*)::int from public.ss_assignments), 0,
  'in another group: reads no match');
select results_eq(
  $$ select user_id from public.ss_wishes $$,
  $$ values ('00000000-0000-4000-8000-000000000004'::uuid) $$,
  'in another group: reads only their own wish list'
);
select is(
  (select count(*)::int from public.ss_wishes where event_id = current_setting('test.swap')::uuid)
  + (select count(*)::int from public.ss_participants where event_id = current_setting('test.swap')::uuid),
  0, 'in another group: reads nothing of The Usuals'' swap');
select throws_ok(
  $$ insert into public.ss_wishes (event_id, user_id, note)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000004', 'Me too') $$,
  '42501', 'new row violates row-level security policy for table "ss_wishes"',
  'in another group: cannot write a wish list for The Usuals'' swap'
);

-- A past member: Morgan, who was in the draw and then left ------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';

select is((select count(*)::int from public.ss_participants), 0,
  'past member: reads no answer, their own included');
select is((select count(*)::int from public.ss_exclusions), 0, 'past member: reads no pair');
select is((select count(*)::int from public.ss_assignments), 0,
  'past member: reads no match, their own included');
select is((select count(*)::int from public.ss_wishes), 0,
  'past member: reads no wish list, their own included');
select lives_ok(
  $$ update public.ss_wishes set note = 'Gone' where user_id = '00000000-0000-4000-8000-000000000006' $$,
  'past member: changing their old wish list runs, and touches no row');

-- No profile and no group: Taylor ---------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';

select is((select count(*)::int from public.ss_participants), 0, 'no profile: reads no answer');
select is((select count(*)::int from public.ss_exclusions), 0, 'no profile: reads no pair');
select is((select count(*)::int from public.ss_assignments), 0, 'no profile: reads no match');
select is((select count(*)::int from public.ss_wishes), 0, 'no profile: reads no wish list');

-- Signed out ------------------------------------------------------------------------

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select throws_ok($$ select event_id from public.ss_participants $$, '42501', null,
  'signed out: cannot read ss_participants');
select throws_ok($$ select event_id from public.ss_exclusions $$, '42501', null,
  'signed out: cannot read ss_exclusions');
select throws_ok($$ select event_id from public.ss_assignments $$, '42501', null,
  'signed out: cannot read ss_assignments');
select throws_ok($$ select event_id from public.ss_wishes $$, '42501', null,
  'signed out: cannot read ss_wishes');
select throws_ok(
  $$ insert into public.ss_wishes (event_id, user_id, note)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002', 'x') $$,
  '42501', null, 'signed out: cannot write a wish list');
select throws_ok(
  $$ insert into public.ss_assignments (event_id, giver, receiver)
     values (current_setting('test.swap')::uuid,
             '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'signed out: cannot write a match');
reset role;

-- Direct writes as a member: Jordan ----------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select throws_ok(
  $$ insert into public.ss_assignments (event_id, giver, receiver)
     values (current_setting('test.swap')::uuid,
             '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003') $$,
  '42501', null, 'member: cannot write a match');
select throws_ok(
  $$ update public.ss_assignments set receiver = '00000000-0000-4000-8000-000000000003' $$,
  '42501', null, 'member: cannot change their match');
select throws_ok(
  $$ insert into public.ss_exclusions (event_id, a, b)
     values (current_setting('test.swap')::uuid,
             '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002') $$,
  '42501', null, 'member: cannot write a pair');
select throws_ok(
  $$ insert into public.ss_wishes (event_id, user_id, note)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', 'For Alex') $$,
  '42501', null, 'member: cannot write a wish list for someone else');
select lives_ok(
  $$ update public.ss_wishes set note = 'Changed by my Santa'
      where user_id = current_setting('test.jordans_match')::uuid $$,
  'member: changing their match''s wish list, which they can read, runs and touches no row');
select throws_ok(
  $$ update public.ss_wishes set user_id = '00000000-0000-4000-8000-000000000003'
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', 'user_id cannot change', 'member: cannot move their wish list to someone else');
select throws_ok(
  $$ delete from public.ss_wishes where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'member: cannot delete their wish list; they empty it instead');
select throws_ok(
  $$ update public.secret_santa set drawn_at = null $$,
  '42501', null, 'member: cannot undo the draw');

select lives_ok(
  $$ update public.ss_wishes set note = 'Socks, after the draw'
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  'member: changes their own wish list after the draw');
select results_eq(
  $$ select note from public.ss_wishes where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('Socks, after the draw') $$,
  'and the change is saved'
);
select lives_ok(
  $$ update public.ss_wishes set note = 'Wishes 2'
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  'and put back');

-- Nothing changed ---------------------------------------------------------------------------

reset role;
select set_eq(
  $$ select source, fingerprint from rows_before $$,
  $$ select 'ss_participants', md5(string_agg(t::text, '|' order by t::text)) from public.ss_participants t
     union all
     select 'ss_exclusions', md5(string_agg(t::text, '|' order by t::text)) from public.ss_exclusions t
     union all
     select 'ss_assignments', md5(string_agg(t::text, '|' order by t::text)) from public.ss_assignments t
     union all
     select 'ss_wishes', md5(string_agg(t::text, '|' order by t::text)) from public.ss_wishes t $$,
  'nothing the callers tried changed a row in the four tables'
);

select * from finish();
rollback;
