-- Rounds+ piece 1, Part A: which group has Rounds+, who reads its pass, who
-- can start a purchase, what Apple's signed notices do to it, and the test
-- switch, as the test people and signed out (docs/sprints/plus-plan.md,
-- Builds 1, 2, 7 and 8; Done when 4, 5 and 7 on the server; Decided 1 to 4).
--
-- A pass goes by now(), which stands still inside this transaction, so
-- every date here is written as so long before or after it.
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley.
--   Book Club: Taylor (owner), Casey, and Sam.
--   Roommates: Sam (owner), Riley.  Fourth: Sam alone.  Climbers: Riley
--   alone.  Morgan: no group.  Later, Taylor's Hikers and Runners (with
--   Jordan) and Chess (with Alex).
-- The subscriptions, by Apple's id:
--   T1  Sam's, slot 1, yearly, for The Usuals
--   T2  Sam's, slot 2, monthly, for Book Club; later bought again for a
--       fourth group
--   T5  Riley's, slot 1, monthly, for Roommates: Riley leaves and comes back
--   T6  Casey's, slot 1, monthly, for Book Club: Casey deletes the account
--   T7  one subscription used from two accounts: Jordan's for Hikers, then
--       Alex's for Chess
--   T8  Jordan's, slot 2, monthly, for Runners, in its grace days
--   T9  Alex's, slot 2, yearly, for Chess: refunded after Alex left
begin;
create extension if not exists pgtap with schema extensions;
select plan(209);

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
  perform set_config('test.roommates', public.start_group('Roommates')::text, true);
  perform set_config('test.roommates_code',
    (select g.code from public.group_invite(pg_temp.id('roommates')) g), true);
  perform set_config('test.fourth', public.start_group('Fourth')::text, true);
  perform pg_temp.act_as(4);
  perform public.join_group(current_setting('test.roommates_code'));
  perform set_config('test.climbers', public.start_group('Climbers')::text, true);
end $$;
reset role;

-- One of Apple's signed transactions, as apple-notices hands it over. Runs
-- as the owner, whoever calls it: the tests of who may run
-- record_plus_notice call it directly.
create function pg_temp.notice(
  txn text, product text, token uuid, expires interval, signed interval,
  revoked interval default null, has_renewal boolean default true,
  renews boolean default true, grace interval default null,
  environment text default 'Sandbox')
returns text
language sql
security definer
as $$
  select public.record_plus_notice(
    environment, txn, product, token, now() + expires, now() + revoked, now() + signed,
    has_renewal, renews, now() + grace);
$$;

-- A pass as the owner reads it, whoever calls: every column.
create function pg_temp.pass(txn text, group_name text)
returns public.group_passes
language sql
security definer
as $$
  select p.* from public.group_passes p
   where p.original_transaction_id = txn and p.group_id = pg_temp.id(group_name)
$$;

create function pg_temp.passes()
returns integer
language sql
security definer
as $$ select count(*)::int from public.group_passes $$;

-- What the caller reads of a group's pass.
create function pg_temp.plus(group_name text, field text)
returns text
language sql
as $$ select public.group_plus(pg_temp.id(group_name)) ->> field $$;


-- What the migration leaves ---------------------------------------------------------

select is((select value #>> '{}' from public.app_config where key = 'plus_test_switch'), 'false',
  'the test switch is off from the migration');
select is((select value #>> '{}' from public.app_config where key = 'plus_slots'), '3',
  'one person can hold three passes');
select is(pg_temp.passes(), 0, 'no group has a pass to begin with');
select is(
  (select array_agg(c.relname::text order by c.relname) from pg_class c
    where c.oid in ('public.group_passes'::regclass, 'public.pass_tokens'::regclass)
      and c.relrowsecurity),
  array['group_passes', 'pass_tokens'],
  'row-level security is on for both tables');
select is(
  (select count(*)::int from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'group_passes'),
  1, 'group_passes is heard live');
select is(
  (select count(*)::int from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'pass_tokens'),
  0, 'pass_tokens is not');


-- Who may run what (Done when 5) -----------------------------------------------------

select table_privs_are('public', 'group_passes', 'anon', array[]::text[],
  'signed out: nothing on group_passes');
select table_privs_are('public', 'pass_tokens', 'anon', array[]::text[],
  'signed out: nothing on pass_tokens');
select table_privs_are('public', 'group_passes', 'authenticated', array[]::text[],
  'signed in: no whole-table privilege on group_passes, so no insert, update or delete');
select table_privs_are('public', 'pass_tokens', 'authenticated', array[]::text[],
  'signed in: nothing on pass_tokens');
select column_privs_are('public', 'group_passes', 'expires_at', 'authenticated', array['SELECT'],
  'signed in: reads a pass''s expires_at, and only reads');
select column_privs_are('public', 'group_passes', 'original_transaction_id', 'authenticated',
  array[]::text[], 'signed in: never Apple''s id');
select column_privs_are('public', 'group_passes', 'apple_expires_at', 'authenticated',
  array[]::text[], 'signed in: never Apple''s own dates');
select column_privs_are('public', 'group_passes', 'slot', 'authenticated',
  array[]::text[], 'signed in: never the slot');

select function_privs_are('public', 'group_has_plus', array['uuid'], 'anon', array[]::text[],
  'signed out: cannot run group_has_plus');
select function_privs_are('public', 'group_plus', array['uuid'], 'anon', array[]::text[],
  'signed out: cannot run group_plus');
select function_privs_are('public', 'start_plus_purchase', array['uuid'], 'anon', array[]::text[],
  'signed out: cannot run start_plus_purchase');
select function_privs_are('public', 'set_test_plus', array['uuid', 'text'], 'anon', array[]::text[],
  'signed out: cannot run set_test_plus');
select function_privs_are('public', 'record_plus_notice',
  array['text', 'text', 'text', 'uuid', 'timestamptz', 'timestamptz', 'timestamptz', 'boolean',
        'boolean', 'timestamptz'],
  'anon', array[]::text[], 'signed out: cannot run record_plus_notice');
select function_privs_are('public', 'record_plus_notice',
  array['text', 'text', 'text', 'uuid', 'timestamptz', 'timestamptz', 'timestamptz', 'boolean',
        'boolean', 'timestamptz'],
  'authenticated', array[]::text[], 'signed in: cannot run record_plus_notice');
select function_privs_are('public', 'record_plus_notice',
  array['text', 'text', 'text', 'uuid', 'timestamptz', 'timestamptz', 'timestamptz', 'boolean',
        'boolean', 'timestamptz'],
  'service_role', array['EXECUTE'], 'the service role runs record_plus_notice');
select function_privs_are('public', 'plus_product_id', array['integer', 'text'], 'authenticated',
  array[]::text[], 'signed in: cannot run plus_product_id');
select function_privs_are('public', 'group_has_plus', array['uuid'], 'authenticated',
  array['EXECUTE'], 'signed in: can ask group_has_plus');
select function_privs_are('public', 'group_has_plus', array['uuid'], 'service_role',
  array['EXECUTE'], 'the service role can ask group_has_plus');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('group_has_plus', 'group_plus', 'start_plus_purchase', 'record_plus_notice',
                      'set_test_plus', 'plus_product_id')
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  6, 'all six functions pin search_path to pg_catalog, with pg_temp searched last');

set local role anon;
select throws_ok($$ select 1 from public.group_passes $$, '42501', null,
  'signed out: cannot read group_passes');
select throws_ok($$ select public.group_has_plus(pg_temp.id('usuals')) $$, '42501', null,
  'signed out: cannot ask group_has_plus');
select throws_ok($$ select public.start_plus_purchase(pg_temp.id('usuals')) $$, '42501', null,
  'signed out: cannot start a purchase');
select throws_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'active') $$, '42501', null,
  'signed out: cannot use the test switch');

set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.group_plus(pg_temp.id('usuals')) $$, 'RD001', 'not_signed_in',
  'no caller: group_plus says not_signed_in');
select throws_ok($$ select public.start_plus_purchase(pg_temp.id('usuals')) $$, 'RD001', 'not_signed_in',
  'no caller: start_plus_purchase says not_signed_in');
select throws_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'active') $$, 'RD001', 'not_signed_in',
  'no caller: set_test_plus says not_signed_in');


-- Before Apple's sheet (Decided 2) ----------------------------------------------------

select pg_temp.act_as(6);
select throws_ok($$ select public.start_plus_purchase(pg_temp.id('usuals')) $$, 'RD006', 'not_a_member',
  'Morgan, in no group, cannot start a purchase for The Usuals');
select throws_ok($$ select public.group_plus(pg_temp.id('usuals')) $$, 'RD006', 'not_a_member',
  'nor read its pass');
select throws_ok($$ select public.start_plus_purchase(gen_random_uuid()) $$, 'RD006', 'not_a_member',
  'a group that doesn''t exist reads the same');

select pg_temp.act_as(1);
select set_config('test.sam_usuals',
  public.start_plus_purchase(pg_temp.id('usuals')) ->> 'token', true) is not null as started;
select is(public.start_plus_purchase(pg_temp.id('usuals')),
  jsonb_build_object(
    'token', pg_temp.id('sam_usuals'), 'slot', 1,
    'yearly', 'com.calebbyers.rounds.plus.1.yearly',
    'monthly', 'com.calebbyers.rounds.plus.1.monthly'),
  'Sam, the owner, gets the same token each time, slot 1 and its two products');
select pg_temp.act_as(2);
select set_config('test.jordan_usuals',
  public.start_plus_purchase(pg_temp.id('usuals')) ->> 'token', true) is not null as started;
select isnt(pg_temp.id('jordan_usuals'), pg_temp.id('sam_usuals'),
  'Jordan, a member, can start one too (Decided 2), with a token of his own');
select throws_ok($$ select 1 from public.pass_tokens $$, '42501', null,
  'nobody reads the tokens');
select is(public.group_has_plus(pg_temp.id('usuals')), false,
  'starting a purchase turns nothing on');
select is(pg_temp.passes(), 0, 'and writes no pass');
select is(pg_temp.plus('usuals', 'state'), 'none', 'The Usuals has no pass: none');
select is(public.group_plus(pg_temp.id('usuals')),
  jsonb_build_object('state', 'none', 'plan', null, 'buyer_id', null, 'buyer_name', null,
    'is_buyer', false, 'buyer_in_group', false, 'until', null, 'renews', false, 'test', false),
  'with nothing else set');


-- Nobody turns it on from the phone (Done when 5) -------------------------------------

select throws_ok(
  $$ insert into public.group_passes (group_id, buyer_id, environment, plan, expires_at, renews)
     values (pg_temp.id('usuals'), pg_temp.person(2), 'test', 'yearly', now() + interval '1 year', true) $$,
  '42501', null, 'a member cannot write a pass');
select throws_ok(
  $$ select public.record_plus_notice('Sandbox', 'T9', 'com.calebbyers.rounds.plus.1.yearly',
       pg_temp.id('jordan_usuals'), now() + interval '1 year', null, now(), true, true, null) $$,
  '42501', null, 'nor run record_plus_notice, even with his own token');
select throws_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'active') $$,
  'RD096', 'plus_test_off', 'nor use the test switch while it is off');
select throws_ok($$ select public.plus_product_id(1, 'yearly') $$, '42501', null,
  'the product ids are internal');
select throws_ok($$ update public.app_config set value = 'true' where key = 'plus_test_switch' $$,
  '42501', null, 'nor turn the switch on');
select is(public.group_has_plus(pg_temp.id('usuals')), false, 'The Usuals still has no Rounds+');


-- A notice that names nothing known -----------------------------------------------------

select is(pg_temp.notice('T1', 'com.calebbyers.rounds.other', pg_temp.id('sam_usuals'),
  '365 days', '-1 minute'), 'unknown_product', 'a product that isn''t Rounds+ is left alone');
select is(pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', gen_random_uuid(),
  '365 days', '-1 minute'), 'unknown_token', 'so is a new subscription with a token nobody was given');
select is(pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', null,
  '365 days', '-1 minute'), 'unknown_token', 'and one with no token');
select is(pg_temp.passes(), 0, 'none of them wrote a pass');
select throws_ok(
  $$ select pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
       '365 days', '-1 minute', environment => 'Xcode') $$,
  '23514', 'plus_bad', 'an environment other than production or sandbox is refused');
select throws_ok(
  $$ select pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
       null, '-1 minute') $$,
  '23502', 'plus_bad', 'a transaction with no end is refused');
select throws_ok(
  $$ select pg_temp.notice('', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
       '365 days', '-1 minute') $$,
  '23502', 'plus_bad', 'and one with no id');


-- Sam buys for The Usuals (Builds 1 and 2; Done when 4) ---------------------------------

select is(pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
  '365 days', '-10 minutes'), 'recorded', 'Apple''s notice of Sam''s purchase is recorded');
select is(public.group_has_plus(pg_temp.id('usuals')), true, 'The Usuals has Rounds+');
select is(public.group_has_plus(pg_temp.id('book_club')), false,
  'Book Club, where Sam is too, does not (Done when 4)');
select is(public.group_has_plus(gen_random_uuid()), false, 'a group that doesn''t exist does not');
select is((pg_temp.pass('T1', 'usuals')).environment, 'sandbox', 'the environment is kept in lower case');
select is((pg_temp.pass('T1', 'usuals')).slot, 1, 'the slot comes from the product');

select is(public.group_plus(pg_temp.id('usuals')),
  jsonb_build_object('state', 'active', 'plan', 'yearly', 'buyer_id', pg_temp.person(1),
    'buyer_name', 'Sam', 'is_buyer', false, 'buyer_in_group', true,
    'until', now() + interval '365 days', 'renews', true, 'test', false),
  'Jordan reads it: active, yearly, bought by Sam, renewing in a year');
select is((select count(*)::int from public.group_passes), 1, 'Jordan reads the pass''s row');
select throws_ok($$ select original_transaction_id from public.group_passes $$, '42501', null,
  'but not Apple''s id');
select throws_ok($$ update public.group_passes set expires_at = now() + interval '10 years' $$,
  '42501', null, 'and cannot change it');
select throws_ok($$ delete from public.group_passes $$, '42501', null, 'or delete it');

select pg_temp.act_as(1);
select is(pg_temp.plus('usuals', 'is_buyer'), 'true', 'Sam reads that he bought it');
select is(pg_temp.plus('book_club', 'state'), 'none', 'and that Book Club has none (Done when 4)');
select pg_temp.act_as(7);
select is((select count(*)::int from public.group_passes), 0,
  'Taylor, in Book Club only, reads no pass of The Usuals');
select throws_ok($$ select public.group_plus(pg_temp.id('usuals')) $$, 'RD006', 'not_a_member',
  'and cannot ask for it');
select pg_temp.act_as(6);
select is((select count(*)::int from public.group_passes), 0, 'Morgan reads none');


-- Two members can't both buy (Decided 4) --------------------------------------------------

select pg_temp.act_as(2);
select throws_ok($$ select public.start_plus_purchase(pg_temp.id('usuals')) $$,
  'RD094', 'plus_already_on', 'Jordan cannot start a purchase for a group that has Rounds+');
select pg_temp.act_as(1);
select throws_ok($$ select public.start_plus_purchase(pg_temp.id('usuals')) $$,
  'RD094', 'plus_already_on', 'nor can Sam, who bought it');


-- Older notices never undo newer ones -----------------------------------------------------

select is(pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
  '365 days', '-20 minutes', revoked => '-20 minutes'), 'stale',
  'the same period signed earlier is stale, even as a refund');
select is(pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
  '-1 day', '-1 minute'), 'stale', 'an earlier period is stale, even signed later');
select is(public.group_has_plus(pg_temp.id('usuals')), true, 'The Usuals keeps Rounds+');

-- Auto-renew turned off, then the phone hands over the same transaction.
select is(pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
  '365 days', '-9 minutes', renews => false), 'recorded', 'Sam turns off renewal with Apple');
select is(pg_temp.plus('usuals', 'renews'), 'false', 'the pass reads as not renewing');
select is(pg_temp.plus('usuals', 'state'), 'active', 'and stays on until its date');
select is(pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
  '365 days', '-8 minutes', has_renewal => false), 'recorded',
  'the same transaction from the phone, with no renewal information, is taken');
select is(pg_temp.plus('usuals', 'renews'), 'false', 'and leaves the renewal as Apple last told it');
select is(pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', null,
  '365 days', '-7 minutes'), 'recorded',
  'a notice with no token keeps the group the subscription has');
select is(pg_temp.plus('usuals', 'renews'), 'true', 'renewal is back on');


-- A refund ends it at once, and a reversed refund brings it back ----------------------------

select is(pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
  '365 days', '-6 minutes', revoked => '-6 minutes'), 'recorded', 'Apple refunds Sam');
select is(public.group_has_plus(pg_temp.id('usuals')), false, 'The Usuals loses Rounds+ at once');
select is(pg_temp.plus('usuals', 'state'), 'lapsed', 'the pass reads lapsed');
select is((pg_temp.plus('usuals', 'until'))::timestamptz, now() - interval '6 minutes',
  'as of the refund');
select is(pg_temp.plus('usuals', 'renews'), 'false', 'and not renewing');
select pg_temp.act_as(2);
select lives_ok($$ select public.start_plus_purchase(pg_temp.id('usuals')) $$,
  'someone else could buy now');
select is(pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
  '365 days', '-5 minutes'), 'recorded', 'Apple reverses the refund');
select is(public.group_has_plus(pg_temp.id('usuals')), true, 'The Usuals has Rounds+ again');


-- A renewal ---------------------------------------------------------------------------------

select is(pg_temp.notice('T1', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('sam_usuals'),
  '730 days', '-4 minutes'), 'recorded', 'Sam''s pass renews');
select is((pg_temp.plus('usuals', 'until'))::timestamptz, now() + interval '730 days',
  'and runs a year longer');
select is(pg_temp.passes(), 1, 'still one row for the subscription');


-- Slots: one person, several groups (Decided 1) ---------------------------------------------

select pg_temp.act_as(1);
select set_config('test.sam_book_club',
  public.start_plus_purchase(pg_temp.id('book_club')) ->> 'token', true) is not null as started;
select is(public.start_plus_purchase(pg_temp.id('book_club')) - 'token',
  jsonb_build_object('slot', 2,
    'yearly', 'com.calebbyers.rounds.plus.2.yearly',
    'monthly', 'com.calebbyers.rounds.plus.2.monthly'),
  'Sam, holding slot 1 for The Usuals, is given slot 2 for Book Club');
select pg_temp.act_as(5);
select is((public.start_plus_purchase(pg_temp.id('book_club')) ->> 'slot')::int, 1,
  'Casey, who holds none, is given slot 1 for the same group');

-- Sam's monthly pass for Book Club, already past its date and in Apple's
-- grace days (Builds 7).
select is(pg_temp.notice('T2', 'com.calebbyers.rounds.plus.2.monthly', pg_temp.id('sam_book_club'),
  '-1 hour', '-30 minutes', grace => '16 days'), 'recorded',
  'a pass whose renewal failed, in its grace days, is recorded');
select is(public.group_has_plus(pg_temp.id('book_club')), true, 'grace days count as on');
select pg_temp.act_as(7);
select is(pg_temp.plus('book_club', 'state'), 'grace', 'Taylor reads it as in its grace days');
select is(pg_temp.plus('book_club', 'plan'), 'monthly', 'a monthly pass');
select is((pg_temp.plus('book_club', 'until'))::timestamptz, now() + interval '16 days',
  'until the grace days end');
select throws_ok($$ select public.start_plus_purchase(pg_temp.id('book_club')) $$,
  'RD094', 'plus_already_on', 'and cannot buy over it');

select pg_temp.act_as(1);
reset role;
update public.app_config set value = '2' where key = 'plus_slots';
set local role authenticated;
select is((public.start_plus_purchase(pg_temp.id('roommates')) ->> 'slot')::int, 2,
  'slot 2''s paid period is over, so it is free for another group even in its grace days');
reset role;
update public.app_config set value = '1' where key = 'plus_slots';
set local role authenticated;
select throws_ok($$ select public.start_plus_purchase(pg_temp.id('roommates')) $$,
  'RD095', 'plus_no_slot', 'with one slot, Sam, still paying for The Usuals, has none left');
reset role;
update public.app_config set value = '3' where key = 'plus_slots';
set local role authenticated;

-- The grace days run out: a lapse (Builds 7).
select is(pg_temp.notice('T2', 'com.calebbyers.rounds.plus.2.monthly', pg_temp.id('sam_book_club'),
  '-1 hour', '-20 minutes', renews => false), 'recorded', 'Apple gives up on the renewal');
select is(public.group_has_plus(pg_temp.id('book_club')), false, 'Book Club has lapsed');
select pg_temp.act_as(7);
select is(pg_temp.plus('book_club', 'state'), 'lapsed', 'Taylor reads lapsed');
select is((pg_temp.plus('book_club', 'until'))::timestamptz, now() - interval '1 hour',
  'as of the end of the paid period');
select is(pg_temp.passes(), 2, 'and nothing was deleted');

-- A renewal brings it back.
select is(pg_temp.notice('T2', 'com.calebbyers.rounds.plus.2.monthly', pg_temp.id('sam_book_club'),
  '30 days', '-19 minutes'), 'recorded', 'the payment goes through after all');
select is(pg_temp.plus('book_club', 'state'), 'active', 'Book Club is back on');
select is(pg_temp.plus('book_club', 'renews'), 'true', 'and renewing');
select is((pg_temp.pass('T2', 'book_club')).grace_until, null, 'with no grace days left over');

-- The same subscription, bought again later for another group.
select is(pg_temp.notice('T2', 'com.calebbyers.rounds.plus.2.monthly', pg_temp.id('sam_book_club'),
  '30 days', '-18 minutes', renews => false), 'recorded', 'Sam stops renewing Book Club''s');
select pg_temp.act_as(1);
select set_config('test.sam_fourth',
  public.start_plus_purchase(pg_temp.id('fourth')) ->> 'token', true) is not null as started;
select is(pg_temp.notice('T2', 'com.calebbyers.rounds.plus.2.yearly', pg_temp.id('sam_fourth'),
  '20 days', '-17 minutes'), 'stale',
  'an older period of that subscription under another group''s token changes nothing');
select is(pg_temp.notice('T2', 'com.calebbyers.rounds.plus.2.yearly', pg_temp.id('sam_fourth'),
  '395 days', '-16 minutes'), 'recorded', 'bought again for Fourth, it is recorded for Fourth');
select is(public.group_has_plus(pg_temp.id('fourth')), true, 'Fourth has Rounds+');
select is(public.group_has_plus(pg_temp.id('book_club')), false,
  'and Book Club no longer does: a subscription covers one group at a time');
select is(pg_temp.plus('book_club', 'state'), 'lapsed', 'Book Club keeps its history: lapsed');
select is((pg_temp.pass('T2', 'fourth')).plan, 'yearly', 'the new pass is yearly, from its product');
select is(pg_temp.passes(), 3, 'one row each for The Usuals, Book Club and Fourth');


-- The buyer leaves (Decided 3; Done when 7) ---------------------------------------------------

select pg_temp.act_as(4);
select set_config('test.riley_roommates',
  public.start_plus_purchase(pg_temp.id('roommates')) ->> 'token', true) is not null as started;
select is(pg_temp.notice('T5', 'com.calebbyers.rounds.plus.1.monthly', pg_temp.id('riley_roommates'),
  '10 days', '-15 minutes'), 'recorded', 'Riley buys for Roommates');
select lives_ok($$ select public.leave_group(pg_temp.id('roommates')) $$, 'Riley leaves Roommates');
select is(public.group_has_plus(pg_temp.id('roommates')), true,
  'Roommates keeps Rounds+ for the period Riley paid for');
select pg_temp.act_as(1);
select is(public.group_plus(pg_temp.id('roommates')),
  jsonb_build_object('state', 'active', 'plan', 'monthly', 'buyer_id', pg_temp.person(4),
    'buyer_name', 'Riley', 'is_buyer', false, 'buyer_in_group', false,
    'until', now() + interval '10 days', 'renews', false, 'test', false),
  'Sam reads it: on for ten more days, bought by Riley who has left, and not renewing');

select is(pg_temp.notice('T5', 'com.calebbyers.rounds.plus.1.monthly', pg_temp.id('riley_roommates'),
  '10 days', '-14 minutes', grace => '26 days'), 'recorded',
  'a failed renewal of the period the group has is recorded');
select is((pg_temp.pass('T5', 'roommates')).grace_until, null,
  'but gives no grace days once the buyer has left');
select is(pg_temp.notice('T5', 'com.calebbyers.rounds.plus.1.monthly', pg_temp.id('riley_roommates'),
  '40 days', '-13 minutes'), 'noted', 'a renewal after Riley left is only noted');
select is((pg_temp.pass('T5', 'roommates')).expires_at, now() + interval '10 days',
  'the pass still ends with the period paid before leaving');
select is((pg_temp.pass('T5', 'roommates')).apple_expires_at, now() + interval '40 days',
  'while Apple''s own date moves on');
select pg_temp.act_as(4);
select is((public.start_plus_purchase(pg_temp.id('climbers')) ->> 'slot')::int, 2,
  'so Riley''s slot 1 is still taken, and another group gets slot 2');
select is(pg_temp.notice('T5', 'com.calebbyers.rounds.plus.1.monthly', pg_temp.id('riley_roommates'),
  '40 days', '-12 minutes', revoked => '-12 minutes'), 'noted',
  'a refund of that renewal is only noted too');
select is((pg_temp.pass('T5', 'roommates')).revoked_at, null,
  'and takes nothing from the period the group was given');
select is((pg_temp.pass('T5', 'roommates')).apple_expires_at, now() + interval '10 days',
  'Apple''s date goes back to it');
select is(public.group_has_plus(pg_temp.id('roommates')), true, 'Roommates still has Rounds+');

-- Riley comes back: the next renewal counts again.
select lives_ok($$ select public.join_group(current_setting('test.roommates_code')) $$,
  'Riley joins Roommates again');
select is(pg_temp.notice('T5', 'com.calebbyers.rounds.plus.1.monthly', pg_temp.id('riley_roommates'),
  '40 days', '-11 minutes'), 'recorded', 'the next renewal is recorded');
select is((pg_temp.plus('roommates', 'until'))::timestamptz, now() + interval '40 days',
  'and the pass runs on');
select is(pg_temp.plus('roommates', 'renews'), 'true', 'renewing, with its buyer back');


-- The buyer deletes their account (Done when 7) ------------------------------------------------

select pg_temp.act_as(5);
select set_config('test.casey_book_club',
  public.start_plus_purchase(pg_temp.id('book_club')) ->> 'token', true) is not null as started;
select is(pg_temp.notice('T6', 'com.calebbyers.rounds.plus.1.monthly', pg_temp.id('casey_book_club'),
  '12 days', '-10 minutes'), 'recorded', 'Casey buys for Book Club, lapsed since Sam''s moved on');
select is(pg_temp.plus('book_club', 'state'), 'active', 'Book Club reads the pass that is on');
select lives_ok($$ select public.delete_account() $$, 'Casey deletes their account');
select pg_temp.act_as(7);
select is(public.group_has_plus(pg_temp.id('book_club')), true,
  'Book Club keeps Rounds+ for the period Casey paid for');
select is(public.group_plus(pg_temp.id('book_club')),
  jsonb_build_object('state', 'active', 'plan', 'monthly', 'buyer_id', pg_temp.person(5),
    'buyer_name', 'Casey', 'is_buyer', false, 'buyer_in_group', false,
    'until', now() + interval '12 days', 'renews', false, 'test', false),
  'Taylor reads it: on for twelve more days, bought by Casey, not renewing');
select is(pg_temp.notice('T6', 'com.calebbyers.rounds.plus.1.monthly', pg_temp.id('casey_book_club'),
  '42 days', '-9 minutes'), 'noted', 'a renewal after the account is gone is only noted');
select is((pg_temp.plus('book_club', 'until'))::timestamptz, now() + interval '12 days',
  'and the pass still ends with the paid period');


-- The test switch (Builds 8) --------------------------------------------------------------------

select pg_temp.act_as(3);
select throws_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'lapsed') $$,
  'RD096', 'plus_test_off', 'off: Alex cannot use the switch, even in a group with Rounds+');
reset role;
update public.app_config set value = 'true' where key = 'plus_test_switch';
delete from public.group_passes where original_transaction_id = 'T1';
set local role authenticated;

select pg_temp.act_as(6);
select throws_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'active') $$,
  'RD006', 'not_a_member', 'on: Morgan, not a member, still cannot');
select pg_temp.act_as(3);
select throws_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'forever') $$,
  '23514', 'plus_bad', 'a state other than the four is refused');
select is(public.set_test_plus(pg_temp.id('usuals'), 'active'),
  jsonb_build_object('state', 'active', 'plan', 'yearly', 'buyer_id', pg_temp.person(3),
    'buyer_name', 'Alex', 'is_buyer', true, 'buyer_in_group', true,
    'until', now() + interval '30 days', 'renews', true, 'test', true),
  'active: Alex turns a test pass on for The Usuals, and gets the pass back');
select is(public.group_has_plus(pg_temp.id('usuals')), true, 'The Usuals has Rounds+');
select is(public.set_test_plus(pg_temp.id('usuals'), 'grace') ->> 'state', 'grace',
  'grace: in its grace days');
select is(public.group_has_plus(pg_temp.id('usuals')), true, 'still on');
select is(public.set_test_plus(pg_temp.id('usuals'), 'lapsed') ->> 'state', 'lapsed', 'lapsed');
select is(public.group_has_plus(pg_temp.id('usuals')), false, 'off, with the pass kept');
select is(pg_temp.plus('usuals', 'renews'), 'false', 'and not renewing');
select is((select count(*)::int from public.group_passes where environment = 'test'), 1,
  'each change replaces the one test pass');
select is(public.set_test_plus(pg_temp.id('usuals'), 'off') ->> 'state', 'none',
  'off: no pass at all');

-- It never touches a pass Apple signed.
select pg_temp.act_as(1);
select is(public.set_test_plus(pg_temp.id('fourth'), 'off') ->> 'state', 'active',
  'off on Fourth, which Sam bought for, leaves Apple''s pass on');
select is(public.set_test_plus(pg_temp.id('fourth'), 'lapsed') ->> 'state', 'active',
  'a lapsed test pass beside it doesn''t hide it');
select is((pg_temp.pass('T2', 'fourth')).expires_at, now() + interval '395 days',
  'and Apple''s pass is unchanged');


-- One subscription, one group at a time, whatever is sent again ------------------------------
--
-- Three more groups, all Taylor's: Hikers and Runners with Jordan, Chess
-- with Alex. T7 is one Apple subscription used from two Rounds accounts:
-- Jordan's for Hikers, then Alex's for Chess.

do $$
begin
  perform pg_temp.act_as(7);
  perform set_config('test.hikers', public.start_group('Hikers')::text, true);
  perform set_config('test.hikers_code',
    (select g.code from public.group_invite(pg_temp.id('hikers')) g), true);
  perform set_config('test.chess', public.start_group('Chess')::text, true);
  perform set_config('test.chess_code',
    (select g.code from public.group_invite(pg_temp.id('chess')) g), true);
  perform set_config('test.runners', public.start_group('Runners')::text, true);
  perform set_config('test.runners_code',
    (select g.code from public.group_invite(pg_temp.id('runners')) g), true);
  perform pg_temp.act_as(2);
  perform public.join_group(current_setting('test.hikers_code'));
  perform public.join_group(current_setting('test.runners_code'));
  perform set_config('test.jordan_hikers',
    public.start_plus_purchase(pg_temp.id('hikers')) ->> 'token', true);
  perform set_config('test.jordan_runners',
    public.start_plus_purchase(pg_temp.id('runners')) ->> 'token', true);
  perform pg_temp.act_as(3);
  perform public.join_group(current_setting('test.chess_code'));
  perform set_config('test.alex_chess',
    public.start_plus_purchase(pg_temp.id('chess')) ->> 'token', true);
end $$;

select is(pg_temp.notice('T7', 'com.calebbyers.rounds.plus.1.monthly', pg_temp.id('jordan_hikers'),
    '30 days', '-10 minutes'),
  'recorded', 'T7 is bought for Hikers');
select is(pg_temp.notice('T7', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('alex_chess'),
    '365 days', '-5 minutes'),
  'recorded', 'the same subscription is bought again, for Chess');
select is(public.group_has_plus(pg_temp.id('hikers')), false, 'it ends for Hikers');
select is(public.group_has_plus(pg_temp.id('chess')), true, 'and Chess has Rounds+');
select is(pg_temp.notice('T7', 'com.calebbyers.rounds.plus.1.monthly', pg_temp.id('jordan_hikers'),
    '30 days', '-1 minute'),
  'stale', 'the Hikers transaction sent again, signed later, is history');
select is(pg_temp.notice('T7', 'com.calebbyers.rounds.plus.1.monthly', pg_temp.id('jordan_hikers'),
    '30 days', '-1 minute', has_renewal => false),
  'stale', 'from the phone too');
select is(public.group_has_plus(pg_temp.id('hikers')), false, 'Hikers stays off');
select is(public.group_has_plus(pg_temp.id('chess')), true, 'Chess stays on: one subscription never covers two groups');
select is((pg_temp.pass('T7', 'hikers')).expires_at <= now(), true, 'the Hikers row is still ended');
select is(pg_temp.notice('T7', 'com.calebbyers.rounds.plus.1.monthly', pg_temp.id('jordan_hikers'),
    '400 days', '-30 seconds'),
  'recorded', 'a newer period bought for Hikers again is taken');
select is(public.group_has_plus(pg_temp.id('hikers')), true, 'Hikers has Rounds+ again');
select is(public.group_has_plus(pg_temp.id('chess')), false, 'and it ends for Chess');
select is(pg_temp.notice('T7', 'com.calebbyers.rounds.plus.1.yearly', pg_temp.id('alex_chess'),
    '365 days', '0 seconds'),
  'stale', 'the Chess transaction sent again is history now');
select is(public.group_has_plus(pg_temp.id('chess')), false, 'Chess stays off');


-- The buyer leaves during Apple's grace days (Decided 3) ---------------------------------------

select is(pg_temp.notice('T8', 'com.calebbyers.rounds.plus.2.monthly', pg_temp.id('jordan_runners'),
    '-1 day', '-1 minute', grace => '15 days'),
  'recorded', 'T8, Jordan''s for Runners, is in its grace days');
select pg_temp.act_as(7);
select is(pg_temp.plus('runners', 'state'), 'grace', 'Taylor sees Runners in its grace days');
select is(public.group_has_plus(pg_temp.id('runners')), true, 'still on');
select pg_temp.act_as(2);
select lives_ok($$ select public.leave_group(pg_temp.id('runners')) $$, 'Jordan leaves Runners');
select pg_temp.act_as(7);
select is(public.group_has_plus(pg_temp.id('runners')), false,
  'the grace days stop counting at once: nothing was paid for them');
select is(pg_temp.plus('runners', 'state'), 'lapsed', 'Taylor sees it lapsed');
select is((pg_temp.plus('runners', 'until'))::timestamptz, now() - interval '1 day',
  'since the end of the paid period');
select is(pg_temp.plus('runners', 'buyer_in_group'), 'false', 'with its buyer gone');
select pg_temp.act_as(2);
select lives_ok($$ select public.join_group(current_setting('test.runners_code')) $$,
  'Jordan comes back');
select is(public.group_has_plus(pg_temp.id('runners')), true, 'and the grace days count again');
select lives_ok($$ select public.delete_account() $$, 'Jordan deletes their account');
select pg_temp.act_as(7);
select is(public.group_has_plus(pg_temp.id('runners')), false,
  'a deleted buyer''s grace days don''t count either');
select is(pg_temp.plus('runners', 'state'), 'lapsed', 'Taylor sees it lapsed');
select is(pg_temp.plus('runners', 'buyer_in_group'), 'false', 'its buyer no longer in the group');
select is(public.group_has_plus(pg_temp.id('hikers')), true,
  'Hikers, which Jordan paid a period for, keeps it to the end (Done when 7)');


-- A refund after the buyer left and Apple renewed -----------------------------------------------

select is(pg_temp.notice('T9', 'com.calebbyers.rounds.plus.2.yearly', pg_temp.id('alex_chess'),
    '20 days', '-3 minutes'),
  'recorded', 'T9, Alex''s for Chess, with 20 days paid');
select pg_temp.act_as(3);
select lives_ok($$ select public.leave_group(pg_temp.id('chess')) $$, 'Alex leaves Chess');
select is(pg_temp.notice('T9', 'com.calebbyers.rounds.plus.2.yearly', pg_temp.id('alex_chess'),
    '385 days', '-2 minutes'),
  'noted', 'the renewal is only noted');
select is(public.group_has_plus(pg_temp.id('chess')), true, 'Chess keeps the 20 days');
select is(pg_temp.notice('T9', 'com.calebbyers.rounds.plus.2.yearly', pg_temp.id('alex_chess'),
    '20 days', '-1 minute', revoked => '-1 minute'),
  'recorded', 'Apple refunds those 20 days: taken, though a later renewal is held');
select is(public.group_has_plus(pg_temp.id('chess')), false, 'Chess loses Rounds+ at once');
select is((pg_temp.pass('T9', 'chess')).apple_expires_at, now() + interval '385 days',
  'Apple''s side still holds the renewal');
select is(pg_temp.notice('T9', 'com.calebbyers.rounds.plus.2.yearly', pg_temp.id('alex_chess'),
    '20 days', '0 seconds'),
  'stale', 'the refunded period sent again unrefunded changes nothing');
select is(public.group_has_plus(pg_temp.id('chess')), false, 'Chess stays off');


-- A test pass counts only while the switch is on -------------------------------------------------

select pg_temp.act_as(7);
select is(public.set_test_plus(pg_temp.id('chess'), 'active') ->> 'state', 'active',
  'Taylor sets a test pass on Chess');
reset role;
update public.app_config set value = 'false' where key = 'plus_test_switch';
set local role authenticated;
select is(public.group_has_plus(pg_temp.id('chess')), false,
  'with the switch turned off, a test pass left behind no longer counts');
select is(pg_temp.plus('chess', 'state'), 'lapsed', 'and reads as lapsed');
select is(public.group_has_plus(pg_temp.id('hikers')), true, 'a pass Apple signed is untouched by the switch');
reset role;
update public.app_config set value = 'true' where key = 'plus_test_switch';
set local role authenticated;
select is(public.group_has_plus(pg_temp.id('chess')), true, 'back on with the switch');


-- A group that goes takes its passes ---------------------------------------------------------

reset role;
delete from public.groups where id = pg_temp.id('fourth');
select is((select count(*)::int from public.group_passes where group_id = pg_temp.id('fourth')), 0,
  'deleting a group deletes its passes');
select is((select count(*)::int from public.pass_tokens where group_id = pg_temp.id('fourth')), 0,
  'and its tokens');
select is(
  pg_temp.notice('T2', 'com.calebbyers.rounds.plus.2.yearly', pg_temp.id('sam_fourth'),
    '760 days', '-1 minute'),
  'noted', 'a renewal for the deleted group finds Book Club''s old row and only notes it');
select is(public.group_has_plus(pg_temp.id('book_club')), true,
  'Book Club is on from Casey''s pass alone');
select is((pg_temp.pass('T2', 'book_club')).expires_at <= now(), true,
  'Sam''s old Book Club row stays ended');

select * from finish();
rollback;
