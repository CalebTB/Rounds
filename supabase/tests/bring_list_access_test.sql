-- Bring list (Sprint 12): who can read and write slots, read as each of the
-- seven test people and signed out.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner, host of Friendsgiving), Jordan, Alex, Casey and
--               Morgan. Morgan adds Chips and claims it, then leaves.
--   Book Club:  Riley (owner), with Book swap and its own list (Snacks).
--   Taylor is signed in with no profile.
-- Friendsgiving's list: Turkey (Sam), Pie (Jordan, claimed by Alex), Chips
-- (Morgan, who left: it stays, open).
-- Done when: nobody outside the group can read the list, and nothing is
-- written to it but through the server functions.
begin;
create extension if not exists pgtap with schema extensions;
select plan(38);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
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
    event_starts_at => '2030-11-28 16:00 America/Chicago',
    event_time_zone => 'America/Chicago', bring_list_on => true)::text, true);
  perform set_config('test.turkey',
    (public.add_slot(current_setting('test.party')::uuid, 'Turkey')).id::text, true);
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
  perform set_config('test.pie',
    (public.add_slot(current_setting('test.party')::uuid, 'Pie')).id::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.claim_slot(current_setting('test.pie')::uuid); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  perform set_config('test.chips',
    (public.add_slot(current_setting('test.party')::uuid, 'Chips')).id::text, true);
  perform public.claim_slot(current_setting('test.chips')::uuid);
  perform public.leave_group(current_setting('test.usuals')::uuid);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_swap', public.create_event(
    current_setting('test.book_club')::uuid, 'Book swap',
    event_starts_on => '2030-12-05', event_time_zone => 'America/Chicago',
    bring_list_on => true)::text, true);
  perform set_config('test.snacks',
    (public.add_slot(current_setting('test.book_swap')::uuid, 'Snacks')).id::text, true);
end $$;
reset role;


-- The table's rules -------------------------------------------------------------

select is(
  (select relrowsecurity from pg_class where oid = 'public.slots'::regclass),
  true, 'row-level security is on for slots');
select results_eq(
  $$ select cmd::text collate "default" from pg_policies
      where schemaname = 'public' and tablename = 'slots' $$,
  $$ values ('SELECT') $$,
  'slots has one policy, for reading; nothing is written from the phone');
select results_eq(
  $$ select privilege_type::text collate "default" from information_schema.table_privileges
      where table_schema = 'public' and table_name = 'slots' and grantee = 'authenticated'
      order by 1 $$,
  $$ values ('SELECT') $$,
  'signed in, the only grant on slots is reading');
select is(
  (select count(*)::int from information_schema.table_privileges
    where table_schema = 'public' and table_name = 'slots' and grantee in ('anon', 'PUBLIC')),
  0, 'signed out, slots has no grant at all');
select is(
  (select count(*)::int from information_schema.column_privileges
    where table_schema = 'public' and table_name = 'slots'
      and grantee in ('anon', 'authenticated', 'PUBLIC')
      and privilege_type in ('INSERT', 'UPDATE')),
  0, 'no column of slots can be written by anyone signed in or out');


-- Who reads what -------------------------------------------------------------------

set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select label from public.slots order by label $$,
  $$ values ('Chips'), ('Pie'), ('Turkey') $$,
  'Sam (host) reads Friendsgiving''s list, Chips included after Morgan left, and nothing of Book Club''s');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select label from public.slots order by label $$,
  $$ values ('Chips'), ('Pie'), ('Turkey') $$,
  'Jordan (member) reads Friendsgiving''s list');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select label, claimed_by from public.slots order by label $$,
  $$ values ('Chips', null::uuid), ('Pie', '00000000-0000-4000-8000-000000000003'::uuid),
            ('Turkey', null::uuid) $$,
  'Alex (member) reads the list with his claim on Pie, and Chips open again after Morgan left');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select is((select count(*)::int from public.slots), 3,
  'Casey (member) reads the three things');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is((select count(*)::int from public.slots), 0,
  'Morgan, who left, reads nothing, not even the thing he added');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select results_eq(
  $$ select label from public.slots $$,
  $$ values ('Snacks') $$,
  'Riley (another group) reads only her own group''s list');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is((select count(*)::int from public.slots), 0,
  'Taylor, signed in with no profile and no group, reads nothing');


-- Nothing is written straight to the table --------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  format($$ insert into public.slots (event_id, label, added_by)
            values (%L, 'Wine', '00000000-0000-4000-8000-000000000001') $$,
         current_setting('test.party')),
  '42501', null, 'the host can''t insert a slot straight into the table');
select throws_ok(
  format($$ update public.slots set claimed_by = null, claimed_at = null where id = %L $$,
         current_setting('test.pie')),
  '42501', null, 'the host can''t update a slot straight in the table');
select throws_ok(
  format($$ delete from public.slots where id = %L $$, current_setting('test.turkey')),
  '42501', null, 'the host can''t delete a slot straight from the table');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  format($$ insert into public.slots (event_id, label, added_by)
            values (%L, 'Wine', '00000000-0000-4000-8000-000000000002') $$,
         current_setting('test.party')),
  '42501', null, 'a member can''t insert a slot straight into the table');
select throws_ok(
  format($$ update public.slots
               set claimed_by = '00000000-0000-4000-8000-000000000002', claimed_at = now()
             where id = %L $$, current_setting('test.turkey')),
  '42501', null, 'a member can''t claim straight in the table');
select throws_ok(
  format($$ delete from public.slots where id = %L $$, current_setting('test.pie')),
  '42501', null, 'a member can''t delete a slot straight from the table');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  format($$ select public.claim_slot(%L) $$, current_setting('test.turkey')),
  'RD040', 'slot_not_found', 'Riley can''t claim in another group: the slot isn''t found');
select throws_ok(
  format($$ select public.add_slot(%L, 'Wine') $$, current_setting('test.party')),
  'RD007', 'event_not_found', 'Riley can''t add to another group''s event');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select throws_ok(
  format($$ select public.remove_slot(%L) $$, current_setting('test.chips')),
  'RD040', 'slot_not_found', 'Morgan, who left, can''t remove the thing he added');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  format($$ select public.claim_slot(%L) $$, current_setting('test.turkey')),
  'RD040', 'slot_not_found', 'Taylor, in no group, can''t claim');


-- Signed out ----------------------------------------------------------------------------

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select 1 from public.slots $$, '42501', null,
  'signed out can''t read slots');
select throws_ok(
  format($$ select public.add_slot(%L, 'Wine') $$, current_setting('test.party')),
  '42501', null, 'signed out can''t add a slot');
select throws_ok(
  format($$ select public.claim_slot(%L) $$, current_setting('test.turkey')),
  '42501', null, 'signed out can''t claim');
select throws_ok(
  format($$ select public.unclaim_slot(%L) $$, current_setting('test.pie')),
  '42501', null, 'signed out can''t unclaim');
select throws_ok(
  format($$ select public.remove_slot(%L) $$, current_setting('test.turkey')),
  '42501', null, 'signed out can''t remove a slot');
reset role;


-- The functions ----------------------------------------------------------------------------

select ok(
  has_function_privilege('authenticated', 'public.add_slot(uuid, text)', 'execute')
  and has_function_privilege('authenticated', 'public.claim_slot(uuid)', 'execute')
  and has_function_privilege('authenticated', 'public.unclaim_slot(uuid)', 'execute')
  and has_function_privilege('authenticated', 'public.remove_slot(uuid)', 'execute'),
  'signed in can run the four bring list functions');
select ok(
  not has_function_privilege('anon', 'public.add_slot(uuid, text)', 'execute')
  and not has_function_privilege('anon', 'public.claim_slot(uuid)', 'execute')
  and not has_function_privilege('anon', 'public.unclaim_slot(uuid)', 'execute')
  and not has_function_privilege('anon', 'public.remove_slot(uuid)', 'execute'),
  'signed out can run none of them');
select ok(
  not has_function_privilege('public', 'public.add_slot(uuid, text)', 'execute')
  and not has_function_privilege('public', 'public.claim_slot(uuid)', 'execute')
  and not has_function_privilege('public', 'public.unclaim_slot(uuid)', 'execute')
  and not has_function_privilege('public', 'public.remove_slot(uuid)', 'execute'),
  'PUBLIC can run none of them');
select ok(
  not has_function_privilege('authenticated', 'public.check_slot_count()', 'execute')
  and not has_function_privilege('authenticated', 'public.clear_slots_on_cancel()', 'execute')
  and not has_function_privilege('authenticated', 'public.release_claims_on_leave()', 'execute')
  and not has_function_privilege('anon', 'public.check_slot_count()', 'execute')
  and not has_function_privilege('anon', 'public.clear_slots_on_cancel()', 'execute')
  and not has_function_privilege('anon', 'public.release_claims_on_leave()', 'execute'),
  'nobody signed in or out can run the three trigger functions');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('add_slot', 'claim_slot', 'unclaim_slot', 'remove_slot',
                      'clear_slots_on_cancel', 'release_claims_on_leave')
      and prosecdef
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  6, 'the six that run as their owner pin search_path to pg_catalog, with pg_temp searched last');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname = 'check_slot_count'
      and not prosecdef
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  1, 'check_slot_count runs as its caller (only ever add_slot''s owner), with the same path');
select ok(
  has_function_privilege('authenticated',
    'public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean, integer)',
    'execute')
  and has_function_privilege('authenticated',
    'public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer, boolean, integer)',
    'execute'),
  'signed in can run create_event and update_event with bring_list_on');
select ok(
  not has_function_privilege('anon',
    'public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean, integer)',
    'execute')
  and not has_function_privilege('anon',
    'public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer, boolean, integer)',
    'execute'),
  'signed out can run neither');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace and proname in ('create_event', 'update_event')),
  2, 'one create_event and one update_event: the old signatures are gone');
select is(
  (select count(*)::int from information_schema.column_privileges
    where table_schema = 'public' and table_name = 'events' and column_name = 'bring_list_on'
      and grantee = 'authenticated' and privilege_type in ('INSERT', 'UPDATE')),
  2, 'events.bring_list_on has the form''s insert and update grants, as the other fields do');
select is(
  (select count(*)::int from information_schema.column_privileges
    where table_schema = 'public' and table_name = 'events' and column_name = 'bring_list_on'
      and grantee = 'anon' and privilege_type in ('INSERT', 'UPDATE')),
  0, 'signed out can''t write events.bring_list_on');

select * from finish();
rollback;
