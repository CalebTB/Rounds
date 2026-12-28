-- Rounds+ piece 3, Part N: who is told about a split of the pass, and
-- renewals that stop asking (docs/sprints/plus-plan.md, amendment 2). The
-- push itself, its words, switch and version, is tested in
-- supabase/functions/send-push/send_pending_pass_split_test.ts.
--
-- now() stands still inside this transaction, so every date is written as
-- so long before or after it.
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley.
--   Book Club: Taylor (owner), Casey, and Sam.
--   Trip: Sam alone.
--   Morgan: no group.
-- The subscriptions, by Apple's id, each transaction with its own:
--   T1  Sam's, slot 1, yearly, for The Usuals: T1-1, renewed as T1-2 to
--       T1-4
--   T2  Sam's, slot 2, monthly, for Book Club: T2-1, renewed as T2-2 to
--       T2-4, then moved to yearly as T2-5
--   T3  Sam's, slot 3, monthly, for Trip: T3-1, renewed as T3-2
begin;
create extension if not exists pgtap with schema extensions;
select plan(67);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 7, 2),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 9, 1),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 11),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17);

create function pg_temp.person(n integer)
returns uuid
language sql
immutable
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

create function pg_temp.act_as(n integer)
returns void
language sql
as $$
  select set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.person(n)), true);
$$;

create function pg_temp.id(name text)
returns uuid
language sql
as $$ select current_setting('test.' || name)::uuid $$;

-- A share, as split_pass_cost takes it.
create function pg_temp.share(n integer, cents integer)
returns jsonb
language sql
immutable
as $$ select jsonb_build_object('user_id', pg_temp.person(n), 'amount_cents', cents) $$;

set local role authenticated;
do $$
declare
  i integer;
begin
  perform pg_temp.act_as(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.usuals_code',
    (select g.code from public.group_invite(pg_temp.id('usuals')) g), true);
  foreach i in array array[2, 3, 4] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.usuals_code'));
  end loop;
  perform pg_temp.act_as(7);
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select g.code from public.group_invite(pg_temp.id('book_club')) g), true);
  foreach i in array array[5, 1] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.book_club_code'));
  end loop;
  perform pg_temp.act_as(1);
  perform set_config('test.sam_usuals',
    public.start_plus_purchase(pg_temp.id('usuals')) ->> 'token', true);
  perform set_config('test.sam_book_club',
    public.start_plus_purchase(pg_temp.id('book_club')) ->> 'token', true);
  perform set_config('test.trip', public.start_group('Trip')::text, true);
  perform set_config('test.sam_trip',
    public.start_plus_purchase(pg_temp.id('trip')) ->> 'token', true);
end $$;
reset role;
-- Taylor started Book Club before Sam joined it.
update public.memberships set joined_at = now() - interval '1 day'
 where group_id = pg_temp.id('book_club') and user_id = pg_temp.person(7);

-- One of Apple's signed transactions, as apple-notices hands it over. Runs
-- as the owner, whoever calls it: the tests of who may run
-- record_plus_transaction call it directly.
create function pg_temp.apple(
  txn text, one text, product text, token uuid, expires interval, signed interval,
  price bigint, currency text default 'USD', revoked interval default null)
returns text
language sql
security definer
as $$
  select public.record_plus_transaction(
    'Sandbox', txn, product, token, now() + expires, now() + revoked, now() + signed,
    true, true, null, one, now() - interval '1 minute', price, currency);
$$;

-- A charge as the owner reads it, whoever calls.
create function pg_temp.charge(one text)
returns public.pass_charges
language sql
security definer
as $$ select c.* from public.pass_charges c where c.transaction_id = one $$;

create function pg_temp.yearly(one text, expires interval, revoked interval default null)
returns text
language sql
as $$
  select pg_temp.apple('T1', one, 'com.calebbyers.rounds.plus.1.yearly',
    pg_temp.id('sam_usuals'), expires, interval '0', 24990, revoked => revoked);
$$;

create function pg_temp.monthly(one text, expires interval)
returns text
language sql
as $$
  select pg_temp.apple('T2', one, 'com.calebbyers.rounds.plus.2.monthly',
    pg_temp.id('sam_book_club'), expires, interval '0', 2990);
$$;

create function pg_temp.charge_id(one text)
returns uuid
language sql
as $$ select (pg_temp.charge(one)).id $$;

-- Every pass_split row there is, as the owner reads them.
create function pg_temp.told()
returns setof public.notifications
language sql
security definer
as $$ select n.* from public.notifications n where n.kind = 'pass_split' $$;

-- Who has one, by the number they have here.
create function pg_temp.who_told()
returns integer[]
language sql
as $$
  select coalesce(array_agg(right(t.user_id::text, 2)::int order by t.user_id), '{}')
    from pg_temp.told() t
$$;


-- What the migration leaves ---------------------------------------------------------

select is(
  (select c.value from public.app_config c where c.key = 'pass_split_min_app_version'),
  '"2.0.0"'::jsonb, 'app_config: the push goes to phones on 2.0.0 or later');
select matches(obj_description('public.app_config'::regclass),
  'pass_split_min_app_version \(the first app version sent the push that the Rounds\+ pass was split\)',
  'and the table''s comment lists it');
select matches(
  (select col_description(a.attrelid, a.attnum) from pg_attribute a
    where a.attrelid = 'public.notifications'::regclass and a.attname = 'kind'),
  'birthday_card, birthday_today or pass_split\.$', 'the kind is listed on notifications');
select matches(
  (select col_description(a.attrelid, a.attnum) from pg_attribute a
    where a.attrelid = 'public.notifications'::regclass and a.attname = 'data'),
  'pass_split \(no event, plus-3\): group_name, expense_id', 'and what its data holds');
select matches(obj_description('public.check_rate(text)'::regprocedure), 'add_expense, split_pass_cost,',
  'check_rate lists split_pass_cost');
select table_privs_are('public', 'pass_charges', 'authenticated', array[]::text[],
  'signed in: still nothing on pass_charges');
select is(
  (select array_agg(p.proname::text order by p.proname)
     from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.proname in ('pass_split_asks', 'split_pass_cost', 'unsplit_pass_cost', 'close_pass_split_ask')
      and p.prosecdef
      and p.proconfig @> array['search_path=pg_catalog, pg_temp']
      and has_function_privilege('authenticated', p.oid, 'EXECUTE')
      and not has_function_privilege('anon', p.oid, 'EXECUTE')),
  array['close_pass_split_ask', 'pass_split_asks', 'split_pass_cost', 'unsplit_pass_cost'],
  'the four made again: owner-run, path pinned, signed in only');
select function_privs_are('public', 'drop_refunded_split', array['uuid'], 'service_role',
  array[]::text[], 'drop_refunded_split is still nobody''s to run');
select function_privs_are('public', 'keep_split_ask_closed', array[]::text[], 'authenticated',
  array[]::text[], 'nor is the trigger''s function');


-- A split tells everyone in it but the buyer ----------------------------------------

set local role authenticated;
select pg_temp.act_as(1);
select is(pg_temp.yearly('T1-1', interval '365 days'), 'recorded', 'Sam buys a year for The Usuals');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.charge_id('T1-1'),
       jsonb_build_array(pg_temp.share(2, 2500))) $$,
  '23514', 'the shares must add up to the charge', 'a split that is refused');
select is(pg_temp.who_told(), '{}'::int[], 'tells nobody');
select set_config('test.cost', (public.split_pass_cost(pg_temp.charge_id('T1-1'),
  jsonb_build_array(pg_temp.share(1, 625), pg_temp.share(2, 625), pg_temp.share(3, 625),
                    pg_temp.share(4, 624)))).id::text, true) is not null as split;
select is(pg_temp.who_told(), array[2, 3, 4],
  'Done when: Jordan, Alex and Riley get one row each, and Sam none');
select results_eq(
  $$ select t.user_id, t.event_id, t.group_id, t.actor_id, t.data, t.pushed_at
       from pg_temp.told() t order by t.user_id $$,
  $$ select pg_temp.person(p.n), null::uuid, pg_temp.id('usuals'), pg_temp.person(1),
            jsonb_build_object('actor_name', 'Sam', 'group_name', 'The Usuals',
              'expense_id', pg_temp.id('cost'), 'amount_cents', 2499, 'people_count', 4,
              'share_cents', p.cents),
            null::timestamptz
       from (values (2, 625), (3, 625), (4, 624)) as p(n, cents) order by p.n $$,
  'each names Sam, the group and four people, with that person''s own share, still to push');
select is((select count(*)::int from public.notifications where kind = 'pass_split'), 0,
  'Sam reads none of them');
select pg_temp.act_as(4);
select results_eq(
  $$ select data -> 'share_cents' from public.notifications where kind = 'pass_split' $$,
  $$ values ('624'::jsonb) $$, 'Riley reads their own row and no other');
select pg_temp.act_as(6);
select is((select count(*)::int from public.notifications where kind = 'pass_split'), 0,
  'Morgan, outside the group, reads none');


-- Undoing it takes the rows away ----------------------------------------------------

-- Riley's was pushed and seen; the other two weren't.
reset role;
update public.notifications set pushed_at = now()
 where kind = 'pass_split' and user_id = pg_temp.person(4);
update public.profiles set inbox_seen_at = now() + interval '1 minute' where id = pg_temp.person(4);
insert into public.notifications (user_id, kind, actor_id, group_id, data) values
  (pg_temp.person(2), 'pass_split', pg_temp.person(1), pg_temp.id('usuals'),
   jsonb_build_object('expense_id', gen_random_uuid())),
  (pg_temp.person(2), 'balance_nudge', pg_temp.person(1), pg_temp.id('usuals'),
   jsonb_build_object('expense_id', pg_temp.id('cost')));
set local role authenticated;
select pg_temp.act_as(2);
select throws_ok($$ select public.unsplit_pass_cost(pg_temp.charge_id('T1-1')) $$,
  'RD106', 'pass_cost_not_found', 'Jordan can''t undo it');
select is(pg_temp.who_told(), array[2, 2, 3, 4], 'and every row stays');
select pg_temp.act_as(1);
select lives_ok($$ select public.unsplit_pass_cost(pg_temp.charge_id('T1-1')) $$, 'Sam undoes the split');
select is(
  (select count(*)::int from pg_temp.told() t where t.data ->> 'expense_id' = current_setting('test.cost')),
  0, 'its rows are gone, seen or not, pushed or not');
select is(pg_temp.who_told(), array[2], 'a row about another split stays');
reset role;
select is((select count(*)::int from public.notifications where kind = 'balance_nudge'), 1,
  'and so does a row of another kind');
delete from public.notifications where kind in ('pass_split', 'balance_nudge');
set local role authenticated;

select pg_temp.act_as(1);
select set_config('test.cost', (public.split_pass_cost(pg_temp.charge_id('T1-1'),
  jsonb_build_array(pg_temp.share(2, 1250), pg_temp.share(3, 1249)))).id::text, true) is not null as split;
select results_eq(
  $$ select t.user_id, (t.data ->> 'people_count')::int, (t.data ->> 'share_cents')::int
       from pg_temp.told() t order by t.user_id $$,
  $$ values (pg_temp.person(2), 2, 1250), (pg_temp.person(3), 2, 1249) $$,
  'split again another way, Sam and Riley out: the two in it are told, among 2');


-- A refund takes away the row of a share it removes --------------------------------------

select pg_temp.act_as(2);
select is(
  (public.mark_paid(pg_temp.person(1), 'i_owe', pg_temp.id('usuals'), with_group_costs => true)
    ->> 'amount_cents')::int, 1250, 'Jordan pays Sam back');
select is(pg_temp.who_told(), array[2, 3], 'which leaves the rows alone');
select is(pg_temp.yearly('T1-1', interval '365 days', interval '0'), 'recorded', 'Apple refunds it');
select is(pg_temp.who_told(), array[2],
  'Alex''s unpaid share is gone, and the row asking for it; Jordan, who paid, keeps theirs');


-- Who shared it last time -------------------------------------------------------------

select pg_temp.act_as(1);
select is(pg_temp.yearly('T1-2', interval '730 days'), 'recorded', 'the year renews');
select results_eq(
  $$ select renewal, last_user_ids, last_people_count from public.pass_split_asks() $$,
  $$ values (true, '{}'::uuid[], 0) $$,
  'the charge before was refunded: nobody to start from');
select set_config('test.cost', (public.split_pass_cost(pg_temp.charge_id('T1-2'),
  jsonb_build_array(pg_temp.share(1, 625), pg_temp.share(2, 625), pg_temp.share(3, 625),
                    pg_temp.share(4, 624)))).id::text, true) is not null as split;
select is(pg_temp.yearly('T1-3', interval '1095 days'), 'recorded', 'and renews again');
select results_eq(
  $$ select group_name, renewal, last_user_ids, last_people_count from public.pass_split_asks() $$,
  $$ values ('The Usuals'::text, true,
             array[pg_temp.person(1), pg_temp.person(2), pg_temp.person(3), pg_temp.person(4)], 4) $$,
  'Done when: a renewal''s ask names last time''s people');
select pg_temp.act_as(3);
select lives_ok($$ select public.leave_group(pg_temp.id('usuals')) $$, 'Alex leaves');
select is((select count(*)::int from public.pass_split_asks()), 0, 'and has no ask');
select pg_temp.act_as(1);
select results_eq(
  $$ select last_user_ids, last_people_count from public.pass_split_asks() $$,
  $$ values (array[pg_temp.person(1), pg_temp.person(2), pg_temp.person(4)], 4) $$,
  'four of them shared it, and the three still here can be in the next');


-- A yearly pass asks once at each renewal ----------------------------------------------

select lives_ok($$ select public.close_pass_split_ask(pg_temp.charge_id('T1-3')) $$,
  'Sam says "Not this time" to the year''s renewal');
select is((select count(*)::int from public.pass_split_asks()), 0, 'and isn''t asked about it again');
select is(pg_temp.yearly('T1-4', interval '1460 days'), 'recorded', 'the next year');
select results_eq(
  $$ select renewal, last_user_ids, last_people_count from public.pass_split_asks() $$,
  $$ values (true, '{}'::uuid[], 0) $$,
  'Done when: a yearly pass asks again; last time wasn''t split, so nobody to start from');
select lives_ok($$ select public.close_pass_split_ask(pg_temp.charge_id('T1-4')) $$, 'closed, for what follows');


-- A monthly pass stops asking after one "Not this time" ----------------------------------

select is(pg_temp.monthly('T2-1', interval '30 days'), 'recorded', 'Sam buys a month for Book Club');
select results_eq(
  $$ select plan, renewal, last_user_ids, last_people_count from public.pass_split_asks() $$,
  $$ values ('monthly'::text, false, '{}'::uuid[], 0) $$, 'the first charge: nobody shared it before');
select lives_ok(
  $$ select public.split_pass_cost(pg_temp.charge_id('T2-1'),
       jsonb_build_array(pg_temp.share(7, 150), pg_temp.share(1, 149))) $$,
  'Sam splits it with Taylor');
select lives_ok($$ select public.close_pass_split_ask(pg_temp.charge_id('T2-1')) $$,
  'closing an ask a split already answered');
select is((pg_temp.charge('T2-1')).ask_declined_at, null, 'isn''t a "Not this time"');
select is(pg_temp.monthly('T2-2', interval '60 days'), 'recorded', 'the month renews');
select results_eq(
  $$ select renewal, last_user_ids, last_people_count from public.pass_split_asks() $$,
  $$ values (true, array[pg_temp.person(7), pg_temp.person(1)], 2) $$,
  'and asks, with Taylor and Sam');
select pg_temp.act_as(7);
select throws_ok($$ select public.close_pass_split_ask(pg_temp.charge_id('T2-2')) $$,
  'RD106', 'pass_cost_not_found', 'Taylor can''t answer for Sam');
select pg_temp.act_as(1);
select lives_ok($$ select public.close_pass_split_ask(pg_temp.charge_id('T2-2')) $$, 'Sam says "Not this time"');
select is((pg_temp.charge('T2-2')).ask_declined_at, now(), 'which is kept');
select is(pg_temp.monthly('T2-3', interval '90 days'), 'recorded', 'the next month');
select is((select count(*)::int from public.pass_split_asks()), 0,
  'Done when: a monthly "Not this time" ends the asking');
select is(
  (select jsonb_build_object('state', c -> 'state', 'ask_open', c -> 'ask_open')
     from public.pass_cost(pg_temp.id('book_club')) c),
  '{"state": "open", "ask_open": false}'::jsonb,
  'pass_cost says the same: it can be split, and isn''t asked about');
select lives_ok(
  $$ select public.split_pass_cost(pg_temp.charge_id('T2-3'),
       jsonb_build_array(pg_temp.share(7, 150), pg_temp.share(1, 149))) $$,
  'Sam can still split it from the pass page');
select is(pg_temp.monthly('T2-4', interval '120 days'), 'recorded', 'and the month after that');
select is((select count(*)::int from public.pass_split_asks()), 0, 'still isn''t asked about');
select is(
  pg_temp.apple('T2', 'T2-5', 'com.calebbyers.rounds.plus.2.yearly', pg_temp.id('sam_book_club'),
    interval '485 days', interval '0', 24990),
  'recorded', 'Sam moves Book Club to yearly');
select results_eq(
  $$ select plan, renewal from public.pass_split_asks() $$,
  $$ values ('yearly'::text, true) $$, 'a yearly charge is asked about');


-- A renewal that lands while the card for the month before is still up.
select is(
  pg_temp.apple('T3', 'T3-1', 'com.calebbyers.rounds.plus.3.monthly', pg_temp.id('sam_trip'),
    interval '30 days', interval '0', 2990), 'recorded', 'Sam buys a month for Trip');
select is(
  pg_temp.apple('T3', 'T3-2', 'com.calebbyers.rounds.plus.3.monthly', pg_temp.id('sam_trip'),
    interval '60 days', interval '0', 2990), 'recorded', 'and it renews');
select is((select count(*)::int from public.pass_split_asks() a where a.group_id = pg_temp.id('trip')),
  1, 'the renewal is asked about');
select lives_ok($$ select public.close_pass_split_ask(pg_temp.charge_id('T3-1')) $$,
  'Sam answers "Not this time" on the month before''s card');
select is((select count(*)::int from public.pass_split_asks() a where a.group_id = pg_temp.id('trip')),
  0, 'and the renewal isn''t asked about either');


-- Splitting counts as a cost added ------------------------------------------------------

reset role;
update public.app_config set value = '1' where key = 'rate_expenses_max_count';
delete from public.rate_counts where kind = 'expenses';
delete from public.notifications where kind = 'pass_split';
set local role authenticated;
select lives_ok(
  $$ select public.split_pass_cost(pg_temp.charge_id('T2-5'),
       jsonb_build_array(pg_temp.share(7, 1250), pg_temp.share(1, 1249))) $$, 'a split under the limit');
select lives_ok($$ select public.unsplit_pass_cost(pg_temp.charge_id('T2-5')) $$, 'taken back');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.charge_id('T2-5'),
       jsonb_build_array(pg_temp.share(7, 1250), pg_temp.share(1, 1249))) $$,
  'RD047', 'too_many_writes', 'splitting and undoing over and over runs into the limit on costs');
select is(pg_temp.who_told(), '{}'::int[], 'and tells nobody');

select * from finish();
rollback;
