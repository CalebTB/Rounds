-- Rounds+ piece 3, Part A: the cost of a pass as a cost of the group. What
-- Apple charged, who reads it, who splits it and for how much, and Money,
-- balances, Settle up, Nudge and delete group counting it, as the test
-- people and signed out (docs/sprints/plus-plan.md, piece plus-3, Builds 1
-- to 5 on the server, and the Done when lines a database can check).
--
-- now() stands still inside this transaction, so every date is written as
-- so long before or after it.
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley.  Trivia is its event:
--     Sam paid 3000 for it, split with Jordan, who owes 1500.
--   Book Club: Taylor (owner), Casey, and Sam.
--   Roommates: Riley (owner), Casey: the test switch's group.
--   Morgan: no group.
-- The subscriptions, by Apple's id, each transaction with its own:
--   T1  Sam's, slot 1, yearly, for The Usuals: T1-1 (2499), renewed as T1-2
--   T2  Sam's, slot 2, monthly, for Book Club: T2-1 (299), renewed as T2-2
begin;
create extension if not exists pgtap with schema extensions;
select plan(197);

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
  perform set_config('test.trivia', public.create_event(pg_temp.id('usuals'),
    'Trivia', event_starts_on => current_date + 3)::text, true);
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
  perform pg_temp.act_as(4);
  perform set_config('test.roommates', public.start_group('Roommates')::text, true);
  perform set_config('test.roommates_code',
    (select g.code from public.group_invite(pg_temp.id('roommates')) g), true);
  perform pg_temp.act_as(5);
  perform public.join_group(current_setting('test.roommates_code'));

  perform pg_temp.act_as(1);
  perform set_config('test.trivia_cost', (public.add_expense(gen_random_uuid(), pg_temp.id('trivia'),
    3000, 'Trivia fee', array[pg_temp.person(1), pg_temp.person(2)])).id::text, true);
  perform set_config('test.sam_usuals',
    public.start_plus_purchase(pg_temp.id('usuals')) ->> 'token', true);
  perform set_config('test.sam_book_club',
    public.start_plus_purchase(pg_temp.id('book_club')) ->> 'token', true);
end $$;
reset role;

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

create function pg_temp.charges()
returns integer
language sql
security definer
as $$ select count(*)::int from public.pass_charges $$;

-- How many costs a group has of its own, and how many shares on them.
create function pg_temp.group_costs(group_name text)
returns integer
language sql
security definer
as $$ select count(*)::int from public.expenses x where x.group_id = pg_temp.id(group_name) $$;

create function pg_temp.unpaid_on(cost uuid)
returns integer
language sql
security definer
as $$
  select count(*)::int from public.expense_shares s
   where s.expense_id = cost and s.paid_at is null
$$;

-- The newest bell row of a kind for one person, as the owner reads it.
create function pg_temp.told(n integer, wanted text)
returns jsonb
language sql
security definer
as $$
  select t.data from public.notifications t
   where t.user_id = pg_temp.person(n) and t.kind = wanted
   order by t.created_at desc, t.id desc limit 1
$$;

create function pg_temp.bell_rows()
returns integer
language sql
security definer
as $$ select count(*)::int from public.notifications $$;

-- What the caller reads of their charge in a group.
create function pg_temp.cost(group_name text, field text)
returns text
language sql
as $$ select public.pass_cost(pg_temp.id(group_name)) ->> field $$;


-- What the migration leaves ---------------------------------------------------------

select is(pg_temp.charges(), 0, 'no charge to begin with');
select is(
  (select c.relrowsecurity from pg_class c where c.oid = 'public.pass_charges'::regclass),
  true, 'row-level security is on for pass_charges');
select is(
  (select count(*)::int from pg_policies where schemaname = 'public' and tablename = 'pass_charges'),
  0, 'with no policy: nobody reads or writes it through the API');
select is(
  (select count(*)::int from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'pass_charges'),
  0, 'pass_charges is not heard live');
select table_privs_are('public', 'pass_charges', 'anon', array[]::text[],
  'signed out: nothing on pass_charges');
select table_privs_are('public', 'pass_charges', 'authenticated', array[]::text[],
  'signed in: nothing on pass_charges');
select table_privs_are('public', 'expenses', 'authenticated', array['SELECT'],
  'signed in: still only reads expenses');
select table_privs_are('public', 'expense_shares', 'authenticated', array['SELECT'],
  'signed in: still only reads expense_shares');

select function_privs_are('public', 'record_plus_transaction',
  array['text', 'text', 'text', 'uuid', 'timestamp with time zone', 'timestamp with time zone',
        'timestamp with time zone', 'boolean', 'boolean', 'timestamp with time zone',
        'text', 'timestamp with time zone', 'bigint', 'text'],
  'anon', array[]::text[], 'signed out: cannot run record_plus_transaction');
select function_privs_are('public', 'record_plus_transaction',
  array['text', 'text', 'text', 'uuid', 'timestamp with time zone', 'timestamp with time zone',
        'timestamp with time zone', 'boolean', 'boolean', 'timestamp with time zone',
        'text', 'timestamp with time zone', 'bigint', 'text'],
  'authenticated', array[]::text[], 'signed in: cannot run record_plus_transaction');
select function_privs_are('public', 'record_plus_transaction',
  array['text', 'text', 'text', 'uuid', 'timestamp with time zone', 'timestamp with time zone',
        'timestamp with time zone', 'boolean', 'boolean', 'timestamp with time zone',
        'text', 'timestamp with time zone', 'bigint', 'text'],
  'service_role', array['EXECUTE'], 'the service role runs record_plus_transaction');
select function_privs_are('public', 'drop_refunded_split', array['uuid'], 'authenticated',
  array[]::text[], 'signed in: cannot run drop_refunded_split');
select function_privs_are('public', 'drop_refunded_split', array['uuid'], 'service_role',
  array[]::text[], 'nor can the service role');
select function_privs_are('public', 'pass_charge_state', array['pass_charges'], 'authenticated',
  array[]::text[], 'signed in: cannot run pass_charge_state');
select is(
  (select array_agg(p.proname::text order by p.proname)
     from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.proname in ('pass_cost', 'pass_split_asks', 'split_pass_cost', 'unsplit_pass_cost',
                        'close_pass_split_ask')
      and has_function_privilege('authenticated', p.oid, 'EXECUTE')
      and not has_function_privilege('anon', p.oid, 'EXECUTE')),
  array['close_pass_split_ask', 'pass_cost', 'pass_split_asks', 'split_pass_cost', 'unsplit_pass_cost'],
  'the five the buyer calls: signed in runs them, signed out does not');
select is(
  (select count(*)::int
     from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.proname in ('pass_cost', 'pass_split_asks', 'split_pass_cost', 'unsplit_pass_cost',
                        'close_pass_split_ask', 'record_plus_transaction', 'pass_charge_state',
                        'drop_refunded_split', 'set_test_plus', 'expense_people',
                        'group_has_unpaid_shares', 'delete_group', 'mark_made_from_message')
      and p.proconfig @> array['search_path=pg_catalog, pg_temp']),
  13, 'every function made or made again here pins its search_path');
select is(
  (select count(*)::int
     from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.proname in ('money_balances', 'balance_items', 'money_activity', 'mark_paid',
                        'undo_mark_paid', 'send_balance_nudge')
      and p.proconfig @> array['search_path=pg_catalog, pg_temp']
      and p.prosecdef
      and has_function_privilege('authenticated', p.oid, 'EXECUTE')
      and not has_function_privilege('anon', p.oid, 'EXECUTE')),
  12, 'the six money functions, each with its 1.5 twin: owner-run, path pinned, signed in only');
select is(
  (select count(*)::int
     from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.proname in ('money_balances', 'balance_items', 'money_activity', 'mark_paid',
                        'undo_mark_paid', 'send_balance_nudge')
      and 'with_group_costs' = any (p.proargnames)),
  6, 'one of each takes with_group_costs, so a call without it has one function to land on');

select throws_ok(
  $$ insert into public.expenses (payer_id, amount_cents, note)
     values (pg_temp.person(1), 100, 'Nowhere') $$,
  '23514', null, 'a cost with no event and no group is refused');
select throws_ok(
  $$ insert into public.expenses (event_id, group_id, payer_id, amount_cents, note)
     values (pg_temp.id('trivia'), pg_temp.id('usuals'), pg_temp.person(1), 100, 'Both') $$,
  '23514', null, 'so is one with both');
select throws_ok(
  $$ insert into public.expenses (group_id, payer_id, amount_cents, note)
     values (pg_temp.id('usuals'), pg_temp.person(1), 100, 'No charge') $$,
  '23514', null, 'and a group cost that shares out no charge');


-- Signed out, and no caller ----------------------------------------------------------

set local role anon;
select throws_ok($$ select 1 from public.pass_charges $$, '42501', null,
  'signed out: cannot read pass_charges');
select throws_ok($$ select public.pass_cost(pg_temp.id('usuals')) $$, '42501', null,
  'signed out: cannot ask pass_cost');
select throws_ok($$ select * from public.pass_split_asks() $$, '42501', null,
  'signed out: cannot ask pass_split_asks');
select throws_ok($$ select public.split_pass_cost(gen_random_uuid(), '[]'::jsonb) $$, '42501', null,
  'signed out: cannot split');
select throws_ok($$ select public.unsplit_pass_cost(gen_random_uuid()) $$, '42501', null,
  'signed out: cannot take a split back');
select throws_ok($$ select public.close_pass_split_ask(gen_random_uuid()) $$, '42501', null,
  'signed out: cannot close an ask');

set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.pass_cost(pg_temp.id('usuals')) $$, 'RD001', 'not_signed_in',
  'no caller: pass_cost says not_signed_in');
select throws_ok($$ select * from public.pass_split_asks() $$, 'RD001', 'not_signed_in',
  'no caller: pass_split_asks says not_signed_in');
select throws_ok($$ select public.split_pass_cost(gen_random_uuid(), '[]'::jsonb) $$,
  'RD001', 'not_signed_in', 'no caller: split_pass_cost says not_signed_in');
select throws_ok($$ select public.unsplit_pass_cost(gen_random_uuid()) $$,
  'RD001', 'not_signed_in', 'no caller: unsplit_pass_cost says not_signed_in');
select throws_ok($$ select public.close_pass_split_ask(gen_random_uuid()) $$,
  'RD001', 'not_signed_in', 'no caller: close_pass_split_ask says not_signed_in');


-- Apple charges (Builds 5: the amount is Apple's) ------------------------------------

select pg_temp.act_as(1);
select throws_ok(
  $$ select public.record_plus_transaction('Sandbox', 'T1', 'com.calebbyers.rounds.plus.1.yearly',
       pg_temp.id('sam_usuals'), now() + interval '365 days', null, now(), true, true, null,
       'T1-1', now(), 1, 'USD') $$,
  '42501', null, 'Sam cannot record a charge himself, even with his own token');
select throws_ok($$ select 1 from public.pass_charges $$, '42501', null,
  'nor read the charges');

select is(
  pg_temp.apple('T0', 'T0-1', 'com.calebbyers.rounds.plus.1.yearly', gen_random_uuid(),
    interval '365 days', interval '-1 minute', 24990),
  'unknown_token', 'a purchase with a token nobody was given: unknown_token');
select is(pg_temp.charges(), 0, 'and no charge');
select is(
  pg_temp.apple('T1', 'T1-1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
    interval '365 days', interval '-1 minute', 24990, 'usd'),
  'recorded', 'Sam''s yearly purchase for The Usuals is recorded');
select is(public.group_has_plus(pg_temp.id('usuals')), true, 'The Usuals has Rounds+');
select is(
  (select row(c.amount_cents, c.currency, c.plan, c.buyer_id, c.group_id, c.environment,
              c.period_ends_at, c.charged_at, c.refunded_at, c.ask_closed_at)::text
     from pg_temp.charge('T1-1') c),
  row(2499, 'USD', 'yearly', pg_temp.person(1), pg_temp.id('usuals'), 'sandbox',
      now() + interval '365 days', now() - interval '1 minute', null::timestamptz,
      null::timestamptz)::text,
  'with its charge: 24.99 to the cent, in USD, Sam''s, for The Usuals, to the end of the year');
select is(
  pg_temp.apple('T1', 'T1-1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
    interval '365 days', interval '-1 minute', 24990),
  'recorded', 'sent again, as the phone and Apple both send it');
select is(pg_temp.charges(), 1, 'it is still one charge');

select is(
  pg_temp.apple('T2', 'T2-1', 'com.calebbyers.rounds.plus.2.monthly', pg_temp.id('sam_book_club'),
    interval '30 days', interval '-1 minute', null),
  'recorded', 'a purchase with no price signed is still recorded for Book Club');
select is(pg_temp.charges(), 1, 'with no charge: there is nothing to split');
select is(
  pg_temp.apple('T2', 'T2-1', 'com.calebbyers.rounds.plus.2.monthly', pg_temp.id('sam_book_club'),
    interval '30 days', interval '-1 minute', 4),
  'recorded', 'nor for a price under half a cent');
select is(pg_temp.charges(), 1, 'still none');
select is(
  pg_temp.apple('T2', 'T2-1', 'com.calebbyers.rounds.plus.2.monthly', pg_temp.id('sam_book_club'),
    interval '30 days', interval '-1 minute', 2985, 'US'),
  'recorded', 'nor in a currency that isn''t three letters');
select is(pg_temp.charges(), 1, 'still none');
select is(
  pg_temp.apple('T2', 'T2-1', 'com.calebbyers.rounds.plus.2.monthly', pg_temp.id('sam_book_club'),
    interval '30 days', interval '-1 minute', 10000005),
  'recorded', 'nor for more than any cost can be (expense_amount_max_cents)');
select is(pg_temp.charges(), 1, 'still none');
select is(
  pg_temp.apple('T2', 'T2-1', 'com.calebbyers.rounds.plus.2.monthly', pg_temp.id('sam_book_club'),
    interval '30 days', interval '-1 minute', 2985),
  'recorded', 'the same transaction with its price');
select is((select c.amount_cents from pg_temp.charge('T2-1') c), 299,
  'writes its charge: 2.985 is 2.99, a half rounding up');
select is((select c.plan from pg_temp.charge('T2-1') c), 'monthly', 'a monthly one');


-- The buyer reads it ------------------------------------------------------------------

select is(
  public.pass_cost(pg_temp.id('usuals')),
  jsonb_build_object(
    'charge_id', (select c.id from pg_temp.charge('T1-1') c), 'plan', 'yearly',
    'amount_cents', 2499, 'currency', 'USD',
    'charged_at', now() - interval '1 minute', 'period_ends_at', now() + interval '365 days',
    'renewal', false, 'state', 'open', 'ask_open', true, 'test', false),
  'Sam reads his charge for The Usuals: open, the ask still to make');
select results_eq(
  $$ select group_name, plan, amount_cents, currency, renewal from public.pass_split_asks() $$,
  $$ values ('Book Club'::text, 'monthly'::text, 299, 'USD'::text, false),
            ('The Usuals', 'yearly', 2499, 'USD', false) $$,
  'and both his asks, neither a renewal');
select pg_temp.act_as(2);
select is(public.pass_cost(pg_temp.id('usuals')), null,
  'Jordan, a member who didn''t buy it, reads no charge');
select is((select count(*)::int from public.pass_split_asks()), 0, 'and has no ask');
select pg_temp.act_as(6);
select throws_ok($$ select public.pass_cost(pg_temp.id('usuals')) $$, 'RD006', 'not_a_member',
  'Morgan, in no group: not_a_member');
select throws_ok($$ select public.pass_cost(null) $$, 'RD006', 'not_a_member',
  'no group reads the same');


-- Who splits, and for how much (Builds 2 and 5) ---------------------------------------

select set_config('test.c1', (select c.id::text from pg_temp.charge('T1-1') c), true) is not null as kept;
select set_config('test.c2', (select c.id::text from pg_temp.charge('T2-1') c), true) is not null as kept;

select pg_temp.act_as(2);
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'),
       jsonb_build_array(pg_temp.share(2, 1250), pg_temp.share(3, 1249))) $$,
  'RD106', 'pass_cost_not_found', 'Jordan cannot split the charge Sam paid (Builds 5)');
select throws_ok($$ select public.close_pass_split_ask(pg_temp.id('c1')) $$,
  'RD106', 'pass_cost_not_found', 'nor close its ask');
select pg_temp.act_as(6);
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'), jsonb_build_array(pg_temp.share(2, 2499))) $$,
  'RD106', 'pass_cost_not_found', 'nor can Morgan');
select pg_temp.act_as(1);
select throws_ok(
  $$ select public.split_pass_cost(gen_random_uuid(), jsonb_build_array(pg_temp.share(2, 2499))) $$,
  'RD106', 'pass_cost_not_found', 'a charge that doesn''t exist reads the same');

select throws_ok($$ select public.split_pass_cost(pg_temp.id('c1'), null) $$,
  '23514', 'shares must list each person once with a whole amount above zero', 'no shares');
select throws_ok($$ select public.split_pass_cost(pg_temp.id('c1'), '{}'::jsonb) $$,
  '23514', 'shares must list each person once with a whole amount above zero', 'not a list');
select throws_ok($$ select public.split_pass_cost(pg_temp.id('c1'), '[]'::jsonb) $$,
  '23514', 'shares must list each person once with a whole amount above zero', 'an empty list');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'),
       jsonb_build_array(jsonb_build_object('user_id', pg_temp.person(2)))) $$,
  '23514', 'shares must list each person once with a whole amount above zero', 'no amount');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'), jsonb_build_array(pg_temp.share(2, 0))) $$,
  '23514', 'shares must list each person once with a whole amount above zero', 'a share of nothing');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'), jsonb_build_array(pg_temp.share(2, -5))) $$,
  '23514', 'shares must list each person once with a whole amount above zero', 'a share below zero');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'),
       jsonb_build_array(jsonb_build_object('user_id', pg_temp.person(2), 'amount_cents', 19.5))) $$,
  '23514', 'shares must list each person once with a whole amount above zero', 'half a cent');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'),
       jsonb_build_array(jsonb_build_object('user_id', pg_temp.person(2), 'amount_cents', '2499'))) $$,
  '23514', 'shares must list each person once with a whole amount above zero', 'an amount in words');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'),
       jsonb_build_array(jsonb_build_object('user_id', 'Jordan', 'amount_cents', 2499))) $$,
  '23514', 'shares must list each person once with a whole amount above zero', 'a person who isn''t an id');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'),
       jsonb_build_array(pg_temp.share(2, 1250), pg_temp.share(2, 1249))) $$,
  '23514', 'shares must list each person once with a whole amount above zero', 'a person twice');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'), jsonb_build_array(pg_temp.share(1, 2499))) $$,
  'RD035', 'nobody_to_split_with', 'nobody but the buyer in it');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'),
       jsonb_build_array(pg_temp.share(2, 1250), pg_temp.share(6, 1249))) $$,
  'RD023', 'member_not_found', 'Morgan isn''t in the group');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'),
       jsonb_build_array(pg_temp.share(2, 1250), pg_temp.share(5, 1249))) $$,
  'RD023', 'member_not_found', 'nor is Casey, who shares another group with Sam');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'),
       jsonb_build_array(pg_temp.share(2, 1250), pg_temp.share(3, 1250))) $$,
  '23514', 'the shares must add up to the charge', 'a cent more than Apple charged (Builds 5)');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'),
       jsonb_build_array(pg_temp.share(2, 500), pg_temp.share(3, 500))) $$,
  '23514', 'the shares must add up to the charge', 'far less than Apple charged');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'),
       jsonb_build_array(pg_temp.share(2, 1249), pg_temp.share(3, 1248))) $$,
  '23514', 'the shares must add up to the charge', 'two cents short between two people');
select is(pg_temp.group_costs('usuals'), 0, 'none of that made a cost');

-- Done when: a buyer splits a yearly pass among four people.
select set_config('test.bell_before', pg_temp.bell_rows()::text, true) is not null as kept;
select set_config('test.pass_cost', (public.split_pass_cost(pg_temp.id('c1'),
  jsonb_build_array(pg_temp.share(1, 625), pg_temp.share(2, 625), pg_temp.share(3, 625),
                    pg_temp.share(4, 624)))).id::text, true) is not null as split;
select results_eq(
  $$ select event_id, group_id, pass_charge_id, payer_id, amount_cents, note
       from public.expenses where id = pg_temp.id('pass_cost') $$,
  $$ select null::uuid, pg_temp.id('usuals'), pg_temp.id('c1'), pg_temp.person(1), 2499,
            'Rounds+'::text $$,
  'the split is a cost of the group: no event, the charge''s whole amount, Sam as payer');
select results_eq(
  $$ select user_id, amount_cents, paid_at is not null, marked_by
       from public.expense_shares where expense_id = pg_temp.id('pass_cost') order by user_id $$,
  $$ values (pg_temp.person(1), 625, true, pg_temp.person(1)),
            (pg_temp.person(2), 625, false, null::uuid),
            (pg_temp.person(3), 625, false, null),
            (pg_temp.person(4), 624, false, null) $$,
  'each with the share Sam gave them; Sam''s own is born paid');
select is(pg_temp.bell_rows(), current_setting('test.bell_before')::int + 3,
  'the three others are told, and not Sam (pass_split_notice_test.sql has the rows)');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1'), jsonb_build_array(pg_temp.share(2, 2499))) $$,
  'RD108', 'pass_cost_split', 'a charge is split once');
select is(
  public.pass_cost(pg_temp.id('usuals')) - 'charge_id' - 'charged_at' - 'period_ends_at',
  jsonb_build_object(
    'plan', 'yearly', 'amount_cents', 2499, 'currency', 'USD', 'renewal', false,
    'state', 'split', 'ask_open', false, 'test', false,
    'expense_id', pg_temp.id('pass_cost'), 'people_count', 4, 'unpaid_cents', 1874,
    'can_unsplit', true),
  'Sam reads it as split: four people, 18.74 still owed, and he can take it back');
select results_eq(
  $$ select group_name from public.pass_split_asks() $$,
  $$ values ('Book Club'::text) $$,
  'splitting answered the ask for The Usuals');
select is(public.group_has_plus(pg_temp.id('usuals')), true,
  'The Usuals has Rounds+ with three shares unpaid: paying back unlocks nothing');


-- Money counts it, for a phone that asks (Builds 1 and 3) ------------------------------

select pg_temp.act_as(2);
select results_eq(
  $$ select person_id, i_owe_cents, they_owe_cents
       from public.money_balances(pg_temp.id('usuals')) $$,
  $$ values (pg_temp.person(1), 1500::bigint, 0::bigint) $$,
  'Jordan on a phone that doesn''t ask: he owes Sam 1500 for Trivia, as before');
select results_eq(
  $$ select person_id, display_name, i_owe_cents, they_owe_cents
       from public.money_balances(pg_temp.id('usuals'), with_group_costs => true) $$,
  $$ values (pg_temp.person(1), 'Sam'::text, 2125::bigint, 0::bigint) $$,
  'on one that asks: 2125, his share of the pass counted in his balance with Sam');
select results_eq(
  $$ select i_owe_cents from public.money_balances() $$,
  $$ values (1500::bigint) $$,
  'the 1.5 money_balances never counts it');
select results_eq(
  $$ select i_owe_cents from public.money_balances(null, pg_temp.id('trivia'), true) $$,
  $$ values (1500::bigint) $$,
  'nor does one event''s scope, even asked: a group cost is on no event');
select results_eq(
  $$ select note, kind from public.balance_items(pg_temp.person(1), pg_temp.id('usuals')) $$,
  $$ values ('Trivia fee'::text, 'event'::text) $$,
  'balance_items without asking: Trivia only');
select results_eq(
  $$ select expense_id, event_id, event_title, note, expense_cents, people_count, share_cents,
            direction, kind
       from public.balance_items(pg_temp.person(1), pg_temp.id('usuals'), with_group_costs => true)
      order by kind $$,
  $$ values (pg_temp.id('trivia_cost'), pg_temp.id('trivia'), 'Trivia'::text, 'Trivia fee'::text,
             3000, 2, 1500, 'i_owe'::text, 'event'::text),
            (pg_temp.id('pass_cost'), null, null, 'Rounds+', 2499, 4, 625, 'i_owe', 'pass') $$,
  'asking: the pass too, with no event and kind pass');
select is((select count(*)::int from public.balance_items(pg_temp.person(1))), 1,
  'the 1.5 balance_items never lists it');

select pg_temp.act_as(3);
select is((select count(*)::int from public.money_activity(pg_temp.id('usuals'))), 0,
  'Alex, in the pass only, without asking: no activity');
select results_eq(
  $$ select expense_id, event_id, event_title, payer_id, payer_name, amount_cents, people_count,
            my_share_cents, my_paid_at, owed_to_me_cents, kind
       from public.money_activity(pg_temp.id('usuals'), with_group_costs => true) $$,
  $$ values (pg_temp.id('pass_cost'), null::uuid, null::text, pg_temp.person(1), 'Sam'::text, 2499,
             4, 625, null::timestamptz, 0::bigint, 'pass'::text) $$,
  'asking: the pass, his share 625 of 2499, paid by Sam');
select is((select count(*)::int from public.money_activity()), 0,
  'the 1.5 money_activity never lists it');
select pg_temp.act_as(1);
select results_eq(
  $$ select kind, owed_to_me_cents, unpaid_user_ids
       from public.money_activity(pg_temp.id('usuals'), with_group_costs => true) order by kind $$,
  $$ values ('event'::text, 1500::bigint, array[pg_temp.person(2)]),
            ('pass', 1874, array[pg_temp.person(2), pg_temp.person(3), pg_temp.person(4)]) $$,
  'Sam, asking: Trivia and the pass, with who still owes him on each');

-- Reading the rows themselves.
select pg_temp.act_as(4);
select is((select count(*)::int from public.expenses where id = pg_temp.id('pass_cost')), 1,
  'Riley, a member, reads the group''s cost');
select is(
  (select count(*)::int from public.expense_shares where expense_id = pg_temp.id('pass_cost')), 4,
  'and its four shares');
select results_eq(
  $$ select user_id, display_name, amount_cents from public.expense_people(pg_temp.id('pass_cost')) $$,
  $$ values (pg_temp.person(1), 'Sam'::text, 625), (pg_temp.person(3), 'Alex', 625),
            (pg_temp.person(2), 'Jordan', 625), (pg_temp.person(4), 'Riley', 624) $$,
  'expense_people names everyone in it, the payer first');
select pg_temp.act_as(5);
select is((select count(*)::int from public.expenses where id = pg_temp.id('pass_cost')), 0,
  'Casey, in another of Sam''s groups, reads none of it');
select is(
  (select count(*)::int from public.expense_shares where expense_id = pg_temp.id('pass_cost')), 0,
  'nor its shares');
select throws_ok($$ select * from public.expense_people(pg_temp.id('pass_cost')) $$,
  'RD031', 'expense_not_found', 'nor who is in it');
select throws_ok(
  $$ select * from public.money_balances(pg_temp.id('usuals'), with_group_costs => true) $$,
  'RD006', 'not_a_member', 'and asking for group costs opens no group she isn''t in');

-- The event's own functions leave it alone.
select pg_temp.act_as(1);
select throws_ok(
  $$ select public.update_expense(pg_temp.id('pass_cost'), pg_temp.id('trivia'), 100, 'Mine now',
       array[pg_temp.person(1), pg_temp.person(2)]) $$,
  'RD031', 'expense_not_found', 'update_expense cannot move the pass''s cost onto an event');
select throws_ok($$ select public.delete_expense(pg_temp.id('pass_cost')) $$,
  'RD031', 'expense_not_found', 'nor delete_expense delete it');
select set_config('test.sam_msg',
  (public.send_message(pg_temp.id('trivia'), gen_random_uuid(), 'I got the pass too')).id::text, true)
  is not null as sent;
select throws_ok(
  $$ select public.mark_made_from_message(pg_temp.id('sam_msg'), 'cost', pg_temp.id('pass_cost')) $$,
  'RD076', 'made_not_found', 'the pass''s cost can''t be put in an event''s chat as a cost split from a message');
select lives_ok(
  $$ select public.mark_made_from_message(pg_temp.id('sam_msg'), 'cost', pg_temp.id('trivia_cost')) $$,
  'Trivia''s own cost still can');


-- Nudge (Builds 1) ---------------------------------------------------------------------

select throws_ok($$ select public.send_balance_nudge(pg_temp.person(3), pg_temp.id('usuals')) $$,
  'RD017', 'nothing_to_nudge', 'without asking, Alex owes Sam nothing to nudge about');
select lives_ok(
  $$ select public.send_balance_nudge(pg_temp.person(3), pg_temp.id('usuals'),
       with_group_costs => true) $$,
  'asking, Sam nudges Alex about his share of the pass');
select is(pg_temp.told(3, 'balance_nudge') ->> 'amount_cents', '625',
  'Alex is told he owes 625');
select lives_ok(
  $$ select public.send_balance_nudge(pg_temp.person(2), pg_temp.id('usuals'),
       with_group_costs => true) $$,
  'and Jordan, who owes for Trivia too');
select is(pg_temp.told(2, 'balance_nudge') ->> 'amount_cents', '2125',
  'Jordan is told 2125: both together');
select throws_ok(
  $$ select public.send_balance_nudge(pg_temp.person(2), pg_temp.id('usuals'),
       with_group_costs => true) $$,
  'RD016', 'nudge_too_soon', 'once in 24 hours, as for any balance');


-- Settle up (Done when: marking a share paid settles it as an event cost does) ---------

select pg_temp.act_as(2);
select is(
  public.mark_paid(pg_temp.person(1), 'i_owe', pg_temp.id('usuals'))
    - 'paid_at',
  jsonb_build_object('person_id', pg_temp.person(1), 'direction', 'i_owe', 'amount_cents', 1500,
    'share_count', 1, 'event_titles', jsonb_build_array('Trivia')),
  'Jordan marks paid on a phone that doesn''t ask: Trivia''s 1500 only, the answer as it always was');
select is(pg_temp.unpaid_on(pg_temp.id('pass_cost')), 3, 'the pass''s shares are untouched');
select is(
  public.undo_mark_paid(pg_temp.person(1), 'i_owe', now(), pg_temp.id('usuals')), 1,
  'and Undo puts that one back');
select is(
  public.mark_paid(pg_temp.person(1), 'i_owe', pg_temp.id('usuals'), with_group_costs => true)
    - 'paid_at',
  jsonb_build_object('person_id', pg_temp.person(1), 'direction', 'i_owe', 'amount_cents', 2125,
    'share_count', 2, 'event_titles', jsonb_build_array('Trivia'), 'pass_count', 1),
  'asking, one mark settles both: 2125, two shares, one of them the pass');
select is(pg_temp.unpaid_on(pg_temp.id('pass_cost')), 2, 'Jordan''s share of the pass is paid');
select is(pg_temp.told(1, 'balance_paid') ? 'expense_id', false,
  'Sam is told, and with two costs marked no one cost is named');
select is(
  public.undo_mark_paid(pg_temp.person(1), 'i_owe', now(), pg_temp.id('usuals'),
    with_group_costs => true), 2,
  'Undo, asking, puts both back');
select is(pg_temp.unpaid_on(pg_temp.id('pass_cost')), 3, 'the pass''s three are owed again');

select pg_temp.act_as(3);
select is(
  public.mark_paid(pg_temp.person(1), 'i_owe', pg_temp.id('usuals'), with_group_costs => true)
    - 'paid_at',
  jsonb_build_object('person_id', pg_temp.person(1), 'direction', 'i_owe', 'amount_cents', 625,
    'share_count', 1, 'event_titles', '[]'::jsonb, 'pass_count', 1),
  'Alex marks his share of the pass paid: no event, one pass');
select is(
  pg_temp.told(1, 'balance_paid') - 'actor_name' - 'paid_at',
  jsonb_build_object('side', 'debtor', 'debtor_id', pg_temp.person(3),
    'creditor_id', pg_temp.person(1), 'amount_cents', 625, 'share_count', 1,
    'expense_id', pg_temp.id('pass_cost'), 'group_cost', 'pass'),
  'Sam is told with the cost named as the group''s pass, and no event''s words');
select pg_temp.act_as(1);
select is(
  (public.mark_paid(pg_temp.person(4), 'they_owe', pg_temp.id('usuals'), with_group_costs => true)
    ->> 'amount_cents')::int, 624,
  'Sam, owed, marks Riley''s 624 paid himself');
select is(public.pass_cost(pg_temp.id('usuals')) -> 'unpaid_cents', '625'::jsonb,
  'the pass has Jordan''s 625 left');
select is(public.pass_cost(pg_temp.id('usuals')) -> 'can_unsplit', 'false'::jsonb,
  'and can''t be taken back now someone has paid');
select throws_ok($$ select public.unsplit_pass_cost(pg_temp.id('c1')) $$,
  'RD034', 'share_paid', 'unsplit_pass_cost says so');
select throws_ok(
  $$ select public.mark_paid(pg_temp.person(4), 'they_owe', pg_temp.id('usuals'),
       with_group_costs => true) $$,
  'RD036', 'nothing_to_mark', 'a second mark of Riley''s finds nothing');


-- Taking a split back, and the buyer out of it (Builds 2) ------------------------------

select pg_temp.act_as(1);
select throws_ok($$ select public.unsplit_pass_cost(pg_temp.id('c2')) $$,
  'RD109', 'pass_cost_not_split', 'Book Club''s charge isn''t split yet');
select lives_ok(
  $$ select public.split_pass_cost(pg_temp.id('c2'),
       jsonb_build_array(pg_temp.share(7, 149), pg_temp.share(5, 149))) $$,
  'Sam splits 299 between Taylor and Casey, himself out: 149 each, a cent left over');
select is(
  (select count(*)::int from public.expense_shares s
     join public.expenses x on x.id = s.expense_id
    where x.pass_charge_id = pg_temp.id('c2')), 2,
  'two shares, and none for Sam');
select pg_temp.act_as(5);
select throws_ok($$ select public.unsplit_pass_cost(pg_temp.id('c2')) $$,
  'RD106', 'pass_cost_not_found', 'Casey cannot take Sam''s split back');
select pg_temp.act_as(1);
select lives_ok($$ select public.unsplit_pass_cost(pg_temp.id('c2')) $$,
  'Sam takes it back while nobody has paid');
select is(pg_temp.group_costs('book_club'), 0, 'the cost and its shares are gone');
select is(pg_temp.cost('book_club', 'state'), 'open', 'the charge is open again');
select is(pg_temp.cost('book_club', 'ask_open'), 'false', 'and isn''t asked about a second time');
select throws_ok($$ select public.unsplit_pass_cost(pg_temp.id('c2')) $$,
  'RD109', 'pass_cost_not_split', 'a second take-back finds no split');
select lives_ok(
  $$ select public.split_pass_cost(pg_temp.id('c2'),
       jsonb_build_array(pg_temp.share(1, 49), pg_temp.share(7, 150), pg_temp.share(5, 100))) $$,
  'and splits it again his own way: uneven shares that add up (Builds 2)');
select set_config('test.club_cost',
  (select x.id::text from public.expenses x where x.pass_charge_id = pg_temp.id('c2')), true)
  is not null as kept;


-- A renewal: one new ask (Builds 4) ----------------------------------------------------

select is(
  pg_temp.apple('T1', 'T1-2', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
    interval '730 days', interval '0', 24990),
  'recorded', 'The Usuals'' pass renews');
select is(pg_temp.charges(), 3, 'with a charge of its own');
select is(
  public.pass_cost(pg_temp.id('usuals')) - 'charge_id' - 'charged_at',
  jsonb_build_object('plan', 'yearly', 'amount_cents', 2499, 'currency', 'USD',
    'period_ends_at', now() + interval '730 days', 'renewal', true, 'state', 'open',
    'ask_open', true, 'test', false),
  'Sam now reads the renewal''s: open, a renewal, the ask still to make');
select results_eq(
  $$ select group_name, renewal from public.pass_split_asks() $$,
  $$ values ('The Usuals'::text, true) $$,
  'and is asked about it, once');
select is(pg_temp.unpaid_on(pg_temp.id('pass_cost')), 1,
  'nothing was split for him: last year''s split is as it was');
select set_config('test.c1b', (select c.id::text from pg_temp.charge('T1-2') c), true) is not null as kept;
select pg_temp.act_as(2);
select throws_ok($$ select public.close_pass_split_ask(pg_temp.id('c1b')) $$,
  'RD106', 'pass_cost_not_found', 'Jordan cannot answer Sam''s ask');
select pg_temp.act_as(1);
select lives_ok($$ select public.close_pass_split_ask(pg_temp.id('c1b')) $$, 'Sam says not now');
select is((select count(*)::int from public.pass_split_asks()), 0, 'and isn''t asked again');
select lives_ok($$ select public.close_pass_split_ask(pg_temp.id('c1b')) $$,
  'saying it twice changes nothing');
select is(pg_temp.cost('usuals', 'state'), 'open',
  'it can still be split from the pass in Group settings');

select is(
  pg_temp.apple('T2', 'T2-2', 'com.calebbyers.rounds.plus.2.monthly', pg_temp.id('sam_book_club'),
    interval '60 days', interval '0', 2990),
  'recorded', 'Book Club''s renews too');
select lives_ok($$ select public.unsplit_pass_cost(pg_temp.id('c2')) $$,
  'Sam takes last month''s split back');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c2'), jsonb_build_array(pg_temp.share(7, 299))) $$,
  'RD107', 'pass_cost_closed', 'and can''t split last month''s charge again: its period isn''t the one the group has');
select set_config('test.c2b', (select c.id::text from pg_temp.charge('T2-2') c), true) is not null as kept;
select lives_ok(
  $$ select public.split_pass_cost(pg_temp.id('c2b'),
       jsonb_build_array(pg_temp.share(7, 150), pg_temp.share(5, 149))) $$,
  'this month''s he can');
select set_config('test.club_cost',
  (select x.id::text from public.expenses x where x.pass_charge_id = pg_temp.id('c2b')), true)
  is not null as kept;


-- Leaving, and delete group's "Settle up first" (Done when) ----------------------------

select lives_ok($$ select public.leave_group(pg_temp.id('book_club')) $$, 'Sam leaves Book Club');
select throws_ok($$ select public.pass_cost(pg_temp.id('book_club')) $$, 'RD006', 'not_a_member',
  'he no longer reads the charge');
select throws_ok($$ select public.unsplit_pass_cost(pg_temp.id('c2b')) $$,
  'RD106', 'pass_cost_not_found', 'nor takes the split back');
select pg_temp.act_as(7);
select results_eq(
  $$ select person_id, display_name, i_owe_cents
       from public.money_balances(pg_temp.id('book_club'), with_group_costs => true) $$,
  $$ values (pg_temp.person(1), 'Sam'::text, 150::bigint) $$,
  'Taylor still owes Sam, who left: the shares stay on the books');
select is(public.group_has_unpaid_shares(pg_temp.id('book_club')), true,
  'Taylor, the owner, is told the group has unpaid shares');
select throws_ok($$ select public.delete_group(pg_temp.id('book_club')) $$,
  'RD038', 'unpaid_shares', 'and can''t delete it: Settle up first counts the pass''s shares');
select lives_ok(
  $$ select public.mark_paid(pg_temp.person(1), 'i_owe', pg_temp.id('book_club'),
       with_group_costs => true) $$,
  'Taylor marks hers paid');
select throws_ok($$ select public.delete_group(pg_temp.id('book_club')) $$,
  'RD038', 'unpaid_shares', 'Casey''s is still owed');
select pg_temp.act_as(5);
select lives_ok(
  $$ select public.mark_paid(pg_temp.person(1), 'i_owe', pg_temp.id('book_club'),
       with_group_costs => true) $$,
  'Casey marks hers paid');
select pg_temp.act_as(7);
select is(public.group_has_unpaid_shares(pg_temp.id('book_club')), false, 'nothing is owed now');
select lives_ok($$ select public.delete_group(pg_temp.id('book_club')) $$,
  'and the group can be deleted');
select is(pg_temp.charges(), 2, 'its charges go with it');
select is((select count(*)::int from public.expenses where id = pg_temp.id('club_cost')), 0,
  'and its cost');


-- A refund ------------------------------------------------------------------------------

-- Last year's, split four ways, with Alex's and Riley's shares paid and
-- Jordan's not.
select is(
  pg_temp.apple('T1', 'T1-1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
    interval '365 days', interval '1 minute', 24990, 'USD', interval '0'),
  'stale', 'Apple refunds last year''s period: nothing changes for the pass');
select is((select c.refunded_at from pg_temp.charge('T1-1') c), now(), 'the charge is refunded');
select pg_temp.act_as(4);
select results_eq(
  $$ select user_id, paid_at is not null from public.expense_shares
      where expense_id = pg_temp.id('pass_cost') order by user_id $$,
  $$ values (pg_temp.person(1), true), (pg_temp.person(3), true), (pg_temp.person(4), true) $$,
  'Jordan no longer owes for it; what Alex and Riley paid stays');
select pg_temp.act_as(1);
select throws_ok(
  $$ select public.undo_mark_paid(pg_temp.person(4), 'they_owe', now(), pg_temp.id('usuals'),
       with_group_costs => true) $$,
  'RD037', 'nothing_to_undo', 'Sam can''t undo his mark of Riley''s share now: nobody is put back as owing on a refunded charge');
select pg_temp.act_as(3);
select throws_ok(
  $$ select public.undo_mark_paid(pg_temp.person(1), 'i_owe', now(), pg_temp.id('usuals'),
       with_group_costs => true) $$,
  'RD037', 'nothing_to_undo', 'nor can Alex undo his own');
select is(pg_temp.unpaid_on(pg_temp.id('pass_cost')), 0, 'nothing is owed on it');
select is(
  pg_temp.apple('T1', 'T1-1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
    interval '365 days', interval '-1 minute', 24990),
  'stale', 'the purchase sent again, signed before the refund');
select is((select c.refunded_at from pg_temp.charge('T1-1') c), now(), 'doesn''t undo it');
select is(
  pg_temp.apple('T1', 'T1-1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
    interval '365 days', interval '2 minutes', 24990),
  'stale', 'Apple undoing the refund, signed after it');
select is((select c.refunded_at from pg_temp.charge('T1-1') c), null, 'does');

-- This year's, split with Jordan alone, nobody paid.
select pg_temp.act_as(1);
select lives_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1b'), jsonb_build_array(pg_temp.share(2, 2499))) $$,
  'Sam splits the renewal after all: Jordan takes it');
select is(pg_temp.group_costs('usuals'), 2, 'The Usuals has two costs of its own');
select is(
  pg_temp.apple('T1', 'T1-2', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
    interval '730 days', interval '3 minutes', 24990, 'USD', interval '0'),
  'recorded', 'Apple refunds this year''s');
select is(public.group_has_plus(pg_temp.id('usuals')), false, 'the pass ends');
select is(pg_temp.group_costs('usuals'), 1, 'and with nobody having paid, its split goes altogether');
select is(pg_temp.cost('usuals', 'state'), 'closed', 'Sam reads the charge as closed');
select throws_ok(
  $$ select public.split_pass_cost(pg_temp.id('c1b'), jsonb_build_array(pg_temp.share(2, 2499))) $$,
  'RD107', 'pass_cost_closed', 'a refunded charge can''t be split');
select is((select count(*)::int from public.pass_split_asks()), 0, 'and is asked about no more');


-- The test switch (plus-1 Builds 8) ------------------------------------------------------

reset role;
update public.app_config set value = 'true' where key = 'plus_test_switch';
set local role authenticated;
select pg_temp.act_as(4);
select is(public.set_test_plus(pg_temp.id('roommates'), 'active') ->> 'state', 'active',
  'Riley turns a test pass on for Roommates');
select is(
  public.pass_cost(pg_temp.id('roommates')) - 'charge_id',
  jsonb_build_object('plan', 'yearly', 'amount_cents', 2499, 'currency', 'USD',
    'charged_at', now(), 'period_ends_at', now() + interval '30 days', 'renewal', false,
    'state', 'open', 'ask_open', true, 'test', true),
  'it carries a test charge of 2499, open to split');
select lives_ok(
  $$ select public.split_pass_cost((public.pass_cost(pg_temp.id('roommates')) ->> 'charge_id')::uuid,
       jsonb_build_array(pg_temp.share(4, 1250), pg_temp.share(5, 1249))) $$,
  'Riley splits it with Casey');
select is(public.set_test_plus(pg_temp.id('roommates'), 'active') ->> 'until',
  to_jsonb(now() + interval '60 days') #>> '{}',
  'active again is a renewal: the same pass, thirty days more');
select is(
  public.pass_cost(pg_temp.id('roommates')) - 'charge_id',
  jsonb_build_object('plan', 'yearly', 'amount_cents', 2499, 'currency', 'USD',
    'charged_at', now(), 'period_ends_at', now() + interval '60 days', 'renewal', true,
    'state', 'open', 'ask_open', true, 'test', true),
  'with a new charge to ask about');
select is(pg_temp.group_costs('roommates'), 1, 'the first one''s split is as it was');
select pg_temp.act_as(5);
select is(public.pass_cost(pg_temp.id('roommates')), null, 'Casey reads no charge');
select results_eq(
  $$ select i_owe_cents from public.money_balances(pg_temp.id('roommates'), with_group_costs => true) $$,
  $$ values (1249::bigint) $$, 'but owes Riley her share');
reset role;
update public.app_config set value = 'false' where key = 'plus_test_switch';
set local role authenticated;
select pg_temp.act_as(4);
select is(pg_temp.cost('roommates', 'state'), 'closed',
  'with the switch off the test charge is closed');
select throws_ok(
  $$ select public.split_pass_cost((public.pass_cost(pg_temp.id('roommates')) ->> 'charge_id')::uuid,
       jsonb_build_array(pg_temp.share(5, 2499))) $$,
  'RD107', 'pass_cost_closed', 'and can''t be split');
reset role;
update public.app_config set value = 'true' where key = 'plus_test_switch';
set local role authenticated;
select pg_temp.act_as(4);
select is(public.set_test_plus(pg_temp.id('roommates'), 'off') ->> 'state', 'none',
  'Riley turns the test pass off');
select is(pg_temp.group_costs('roommates'), 0, 'its charges and their split go with it');
select is(public.pass_cost(pg_temp.id('roommates')), null, 'and there is no charge to read');

select * from finish();
rollback;
