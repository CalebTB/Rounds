-- Money (Sprint 10): who can read and write expenses, expense_shares and the
-- pay links on profiles, read as each of the seven test people and signed
-- out.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner), Jordan, Alex, Casey and Morgan. Casey is in a
--               cost, then Sam removes her; Morgan is in a cost, then leaves.
--   Book Club:  Riley (owner), with Book swap.
--   Taylor is signed in with no profile.
-- The costs, on Friendsgiving (Sam's event):
--   Groceries  Sam paid $10.00 for Sam, Jordan and Morgan
--   Pizza      Jordan paid $12.00 for Jordan, Sam, Alex and Casey
-- Jordan has saved all three pay links.
-- Done when: "Nobody outside the group can read a cost or a share."
begin;
create extension if not exists pgtap with schema extensions;
select plan(68);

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
    event_time_zone => 'America/Chicago')::text, true);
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
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.add_expense('e0000000-0000-4000-8000-000000000001',
    current_setting('test.party')::uuid, 1000, 'Groceries',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
          '00000000-0000-4000-8000-000000000006']::uuid[]);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.add_expense('e0000000-0000-4000-8000-000000000002',
    current_setting('test.party')::uuid, 1200, 'Pizza',
    array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001',
          '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000005']::uuid[]);
  perform public.set_pay_links('@jordan-k', '$jordank', 'jordan@example.com');
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.leave_group(current_setting('test.usuals')::uuid); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.remove_member(current_setting('test.usuals')::uuid,
    '00000000-0000-4000-8000-000000000005');
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_swap', public.create_event(
    current_setting('test.book_club')::uuid, 'Book swap',
    event_starts_on => '2030-12-05', event_time_zone => 'America/Chicago')::text, true);
end $$;
reset role;


-- The tables' rules -------------------------------------------------------------

select is(
  (select count(*)::int from pg_class
    where oid in ('public.expenses'::regclass, 'public.expense_shares'::regclass)
      and relrowsecurity),
  2, 'row-level security is on for expenses and expense_shares');
select results_eq(
  $$ select tablename::text collate "default", cmd::text collate "default"
       from pg_policies
      where schemaname = 'public' and tablename in ('expenses', 'expense_shares')
      order by tablename, cmd $$,
  $$ values ('expense_shares', 'SELECT'), ('expenses', 'SELECT') $$,
  'each table has one policy, for reading; nothing is written from the phone');
select is(
  (select count(*)::int from information_schema.table_privileges
    where table_schema = 'public' and table_name in ('expenses', 'expense_shares')
      and grantee in ('anon', 'authenticated', 'PUBLIC')
      and not (grantee = 'authenticated' and privilege_type = 'SELECT')),
  0, 'signed in reads and nothing more; signed out has no privilege at all');
select results_eq(
  $$ select column_name::text collate "default", privilege_type::text collate "default"
       from information_schema.column_privileges
      where table_schema = 'public' and table_name = 'profiles'
        and column_name in ('venmo', 'cashapp', 'zelle')
        and grantee in ('anon', 'authenticated', 'PUBLIC')
      order by 1, 2 $$,
  $$ values ('cashapp', 'SELECT'), ('venmo', 'SELECT'), ('zelle', 'SELECT') $$,
  'the pay links are read when signed in, and written only through set_pay_links');
select is(
  (select count(*)::int from information_schema.column_privileges
    where table_schema = 'public' and table_name = 'profiles'
      and column_name in ('venmo', 'cashapp', 'zelle') and grantee <> 'authenticated'
      and grantee in ('anon', 'PUBLIC')),
  0, 'signed out has no privilege on a pay link');
select results_eq(
  $$ select tablename::text collate "default" from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public'
        and tablename in ('expenses', 'expense_shares') order by 1 $$,
  $$ values ('expense_shares'), ('expenses') $$,
  'both tables are in Realtime, so Money and Home refresh live');

select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('add_expense', 'update_expense', 'delete_expense', 'mark_paid',
                      'undo_mark_paid', 'send_balance_nudge', 'set_pay_links', 'money_balances',
                      'balance_items', 'money_activity', 'expense_people')
      and has_function_privilege('authenticated', oid, 'execute')
      and not has_function_privilege('anon', oid, 'execute')),
  17, 'signed in runs the eleven money functions and Sprint 16''s six group overloads; signed out runs none');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('share_expense', 'refuse_delete_while_owed')
      and (has_function_privilege('authenticated', oid, 'execute')
           or has_function_privilege('anon', oid, 'execute'))),
  0, 'nobody from the app runs share_expense or the delete guard');
select ok(
  not has_function_privilege('service_role', 'public.share_expense(uuid, uuid[])', 'execute'),
  'not even the service role runs share_expense');


-- Members read the costs ----------------------------------------------------------

set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select note, amount_cents from public.expenses order by note $$,
  $$ values ('Groceries'::text, 1000), ('Pizza', 1200) $$,
  'Sam, the host, reads both costs');
select is((select count(*)::int from public.expense_shares), 7,
  'Sam reads every share of both, Morgan''s and Casey''s too');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is((select count(*)::int from public.expenses), 2, 'Jordan, a member, reads both costs');
select is((select count(*)::int from public.expense_shares), 7, 'and every share');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is((select count(*)::int from public.expenses), 2,
  'Alex, a member left out of Groceries, still reads it, as the group''s cost');
select is((select count(*)::int from public.expense_shares), 7, 'and every share');


-- Nobody outside reads them -------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is((select count(*)::int from public.expenses), 0,
  'Done when: Riley, in another group, reads no cost');
select is((select count(*)::int from public.expense_shares), 0,
  'Done when: and no share');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is((select count(*)::int from public.expenses), 0,
  'Morgan, who left, reads no cost, the one she is in included');
select is((select count(*)::int from public.expense_shares), 0,
  'nor any share, her own included');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select is((select count(*)::int from public.expenses), 0,
  'Casey, removed, reads no cost at once');
select is((select count(*)::int from public.expense_shares), 0, 'nor any share');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is((select count(*)::int from public.expenses), 0, 'Taylor, with no profile, reads no cost');
select is((select count(*)::int from public.expense_shares), 0, 'nor any share');

reset role;
set local role anon;
select throws_ok($$ select 1 from public.expenses $$, '42501', null,
  'Done when: signed out can''t read a cost');
select throws_ok($$ select 1 from public.expense_shares $$, '42501', null,
  'Done when: signed out can''t read a share');
select throws_ok($$ select venmo from public.profiles $$, '42501', null,
  'signed out can''t read a pay link');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 100, 'x',
       array['00000000-0000-4000-8000-000000000001']::uuid[]) $$,
  '42501', null, 'signed out can''t add a cost');
select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe') $$,
  '42501', null, 'signed out can''t mark paid');
select throws_ok($$ select * from public.money_balances() $$, '42501', null,
  'signed out can''t read balances');
select throws_ok($$ select public.set_pay_links('x', null, null) $$, '42501', null,
  'signed out can''t set pay links');
reset role;
set local role authenticated;


-- The read functions keep to the group ----------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is((select count(*)::int from public.money_balances()), 0, 'Riley has no balances here');
select is((select count(*)::int from public.money_activity()), 0, 'and no activity');
select is(
  (select count(*)::int from public.balance_items('00000000-0000-4000-8000-000000000001')), 0,
  'and nothing behind a balance with Sam');
select throws_ok(
  $$ select * from public.expense_people('e0000000-0000-4000-8000-000000000001') $$,
  'RD031', 'expense_not_found', 'and can''t list who is in a cost');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is((select count(*)::int from public.money_balances()), 0,
  'Morgan, who left, no longer reads what she owes Sam (it stays on the books)');
select is((select count(*)::int from public.money_activity()), 0, 'nor her activity');
select throws_ok(
  $$ select * from public.expense_people('e0000000-0000-4000-8000-000000000001') $$,
  'RD031', 'expense_not_found', 'nor who is in the cost she is in');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select is((select count(*)::int from public.money_balances()), 0,
  'Casey, removed, no longer reads her balance');
select is(
  (select count(*)::int from public.balance_items('00000000-0000-4000-8000-000000000002')), 0,
  'nor what she owes Jordan');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select display_name, i_owe_cents, they_owe_cents from public.money_balances() $$,
  $$ values ('Jordan'::text, 300::bigint, 333::bigint), ('Morgan', 0::bigint, 333::bigint) $$,
  'Sam still reads what Morgan owes him after she left, by her first name');

reset role;
select is(
  (select count(*)::int from public.expense_shares where paid_at is null), 5,
  'removing Casey and Morgan leaving kept every share on the books');
set local role authenticated;


-- Nobody writes the tables directly ---------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.expenses (event_id, payer_id, amount_cents, note)
     values (current_setting('test.party')::uuid, auth.uid(), 100, 'Ice') $$,
  '42501', null, 'Sam can''t add a cost directly');
select throws_ok(
  $$ update public.expenses set amount_cents = 1 $$,
  '42501', null, 'nor change one');
select throws_ok(
  $$ delete from public.expenses $$,
  '42501', null, 'nor delete one');
select throws_ok(
  $$ insert into public.expense_shares (expense_id, user_id, amount_cents)
     values ('e0000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003', 1) $$,
  '42501', null, 'nor add a share');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ update public.expense_shares set paid_at = now(), marked_by = auth.uid() $$,
  '42501', null, 'Jordan can''t mark his share paid directly');
select throws_ok(
  $$ delete from public.expense_shares $$,
  '42501', null, 'nor delete a share');
select throws_ok(
  $$ update public.profiles set venmo = 'someone-else' where id = auth.uid() $$,
  '42501', null, 'nor write his pay links directly');
select throws_ok(
  $$ delete from public.events where id = current_setting('test.party')::uuid $$,
  '42501', null, 'nobody deletes an event from the phone');


-- Pay links read by crewmates only ------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select venmo, cashapp, zelle from public.profiles where id = auth.uid() $$,
  $$ values ('jordan-k'::text, 'jordank'::text, 'jordan@example.com'::text) $$,
  'Jordan reads his own pay links');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select venmo, cashapp, zelle from public.profiles
      where id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('jordan-k'::text, 'jordank'::text, 'jordan@example.com'::text) $$,
  'Alex, in his group, reads Jordan''s pay links');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(
  (select venmo from public.profiles where id = '00000000-0000-4000-8000-000000000002'),
  'jordan-k', 'Sam, the owner, reads them too');
select results_eq(
  $$ select venmo, cashapp, zelle from public.profiles where id = auth.uid() $$,
  $$ values (null::text, null::text, null::text) $$,
  'Sam has none saved');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-4000-8000-000000000002'),
  0, 'Riley, in another group, can''t see Jordan''s row or his pay links');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-4000-8000-000000000002'),
  0, 'Morgan, who left, can''t any more');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-4000-8000-000000000002'),
  0, 'nor can Casey, removed');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-4000-8000-000000000002'),
  0, 'nor Taylor, with no profile');


-- Signed in with no person ------------------------------------------------------------

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 100, 'Ice',
       array['00000000-0000-4000-8000-000000000001']::uuid[]) $$,
  'RD001', 'not_signed_in', 'add_expense with no person is refused');
select throws_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.party')::uuid, 100, 'Ice',
       array['00000000-0000-4000-8000-000000000001']::uuid[]) $$,
  'RD001', 'not_signed_in', 'update_expense too');
select throws_ok(
  $$ select public.delete_expense('e0000000-0000-4000-8000-000000000001') $$,
  'RD001', 'not_signed_in', 'delete_expense too');
select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe') $$,
  'RD001', 'not_signed_in', 'mark_paid too');
select throws_ok(
  $$ select public.undo_mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe', now()) $$,
  'RD001', 'not_signed_in', 'undo_mark_paid too');
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000001') $$,
  'RD001', 'not_signed_in', 'send_balance_nudge too');
select throws_ok($$ select public.set_pay_links('x', null, null) $$,
  'RD001', 'not_signed_in', 'set_pay_links too');
select throws_ok($$ select * from public.money_balances() $$,
  'RD001', 'not_signed_in', 'money_balances too');
select throws_ok(
  $$ select * from public.balance_items('00000000-0000-4000-8000-000000000001') $$,
  'RD001', 'not_signed_in', 'balance_items too');
select throws_ok($$ select * from public.money_activity() $$,
  'RD001', 'not_signed_in', 'money_activity too');
select throws_ok(
  $$ select * from public.expense_people('e0000000-0000-4000-8000-000000000001') $$,
  'RD001', 'not_signed_in', 'and expense_people');

select * from finish();
rollback;
