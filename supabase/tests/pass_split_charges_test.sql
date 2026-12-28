-- Rounds+ piece 3, Part M: the plan and the day behind each split of a
-- pass, as every member reads them (docs/sprints/plus-plan.md, plus-3 M).
--
-- now() stands still inside this transaction, so every date is written as
-- so long before or after it.
--
--   The Usuals: Sam (owner), Jordan, Alex, and Riley, who leaves.
--   Book Club: Taylor (owner), and Sam.
--   Morgan: no group.
-- Sam pays for both: yearly for The Usuals (T1-1, renewed as T1-2), monthly
-- for Book Club (T2-1).
begin;
create extension if not exists pgtap with schema extensions;
select plan(17);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 7, 2),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 9, 1),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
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
  perform pg_temp.act_as(1);
  perform public.join_group(current_setting('test.book_club_code'));
  perform set_config('test.sam_usuals',
    public.start_plus_purchase(pg_temp.id('usuals')) ->> 'token', true);
  perform set_config('test.sam_book_club',
    public.start_plus_purchase(pg_temp.id('book_club')) ->> 'token', true);
end $$;
reset role;

-- One of Apple's signed transactions, as apple-notices hands it over, bought
-- [bought] ago.
create function pg_temp.apple(
  txn text, one text, product text, token uuid, expires interval, bought interval,
  price bigint, signed interval)
returns text
language sql
security definer
as $$
  select public.record_plus_transaction(
    'Sandbox', txn, product, token, now() + expires, null, now() + signed,
    true, true, null, one, now() - bought, price, 'USD');
$$;

create function pg_temp.charge_id(one text)
returns uuid
language sql
security definer
as $$ select c.id from public.pass_charges c where c.transaction_id = one $$;

select pg_temp.apple('T1', 'T1-1', 'com.calebbyers.rounds.plus.1.yearly',
  pg_temp.id('sam_usuals'), interval '1 day', interval '364 days', 24990, interval '-3 hours');
select pg_temp.apple('T2', 'T2-1', 'com.calebbyers.rounds.plus.2.monthly',
  pg_temp.id('sam_book_club'), interval '20 days', interval '10 days', 2990, interval '-3 hours');


-- Before a split --------------------------------------------------------------

set local role authenticated;
select pg_temp.act_as(2);
select is_empty(
  $$ select * from public.pass_split_charges(pg_temp.id('usuals')) $$,
  'a member reads nothing of a charge nobody has split');
select pg_temp.act_as(1);
select is_empty(
  $$ select * from public.pass_split_charges(pg_temp.id('usuals')) $$,
  'and nor does its buyer here');


-- Split -----------------------------------------------------------------------

select set_config('test.first', (public.split_pass_cost(pg_temp.charge_id('T1-1'),
  jsonb_build_array(pg_temp.share(1, 625), pg_temp.share(2, 625),
                    pg_temp.share(3, 625), pg_temp.share(4, 624)))).id::text, true);
select set_config('test.monthly', (public.split_pass_cost(pg_temp.charge_id('T2-1'),
  jsonb_build_array(pg_temp.share(1, 150), pg_temp.share(7, 149)))).id::text, true);

select results_eq(
  $$ select * from public.pass_split_charges(pg_temp.id('usuals')) $$,
  $$ values (pg_temp.id('first'), 'yearly', now() - interval '364 days') $$,
  'the buyer reads the plan and the day Apple charged, not the day it was split');
select pg_temp.act_as(2);
select results_eq(
  $$ select * from public.pass_split_charges(pg_temp.id('usuals')) $$,
  $$ values (pg_temp.id('first'), 'yearly', now() - interval '364 days') $$,
  'and so does a member in the split');
select pg_temp.act_as(7);
select results_eq(
  $$ select * from public.pass_split_charges(pg_temp.id('book_club')) $$,
  $$ values (pg_temp.id('monthly'), 'monthly', now() - interval '10 days') $$,
  'a monthly pass says monthly');


-- A renewal -------------------------------------------------------------------

reset role;
select pg_temp.apple('T1', 'T1-2', 'com.calebbyers.rounds.plus.1.yearly',
  pg_temp.id('sam_usuals'), interval '366 days', interval '1 hour', 24990, interval '-1 hour');
set local role authenticated;
select pg_temp.act_as(2);
select results_eq(
  $$ select expense_id from public.pass_split_charges(pg_temp.id('usuals')) $$,
  $$ values (pg_temp.id('first')) $$,
  'a renewal not split yet isn''t told');
select pg_temp.act_as(1);
select set_config('test.second', (public.split_pass_cost(pg_temp.charge_id('T1-2'),
  jsonb_build_array(pg_temp.share(1, 1250), pg_temp.share(2, 1249)))).id::text, true);
select pg_temp.act_as(3);
select results_eq(
  $$ select * from public.pass_split_charges(pg_temp.id('usuals')) $$,
  $$ values (pg_temp.id('second'), 'yearly', now() - interval '1 hour'),
            (pg_temp.id('first'), 'yearly', now() - interval '364 days') $$,
  'each split keeps its own charge''s day, the newest first, for a member left out too');
select pg_temp.act_as(1);
select lives_ok(
  $$ select public.unsplit_pass_cost(pg_temp.charge_id('T1-2')) $$,
  'the buyer takes the second split back');
select results_eq(
  $$ select expense_id from public.pass_split_charges(pg_temp.id('usuals')) $$,
  $$ values (pg_temp.id('first')) $$,
  'and it is gone from here');


-- Who can't -------------------------------------------------------------------

select pg_temp.act_as(6);
select throws_ok(
  $$ select * from public.pass_split_charges(pg_temp.id('usuals')) $$,
  'RD006', 'not_a_member', 'someone in no group can''t read it');
select pg_temp.act_as(7);
select throws_ok(
  $$ select * from public.pass_split_charges(pg_temp.id('usuals')) $$,
  'RD006', 'not_a_member', 'nor someone from another group');
reset role;
update public.memberships set left_at = now()
 where group_id = pg_temp.id('usuals') and user_id = pg_temp.person(4);
set local role authenticated;
select pg_temp.act_as(4);
select throws_ok(
  $$ select * from public.pass_split_charges(pg_temp.id('usuals')) $$,
  'RD006', 'not_a_member', 'nor someone who left, though they still owe a share');
select pg_temp.act_as(1);
select public.remove_member(pg_temp.id('usuals'), pg_temp.person(2));
select pg_temp.act_as(2);
select throws_ok(
  $$ select * from public.pass_split_charges(pg_temp.id('usuals')) $$,
  'RD006', 'not_a_member', 'nor someone the owner removed');
select pg_temp.act_as(1);
select throws_ok(
  $$ select * from public.pass_split_charges(null) $$,
  'RD006', 'not_a_member', 'no group is not a member');
select set_config('request.jwt.claims', '', true);
select throws_ok(
  $$ select * from public.pass_split_charges(pg_temp.id('usuals')) $$,
  'RD001', 'not_signed_in', 'a caller with no person is refused');
reset role;
set local role anon;
select throws_ok(
  $$ select * from public.pass_split_charges(pg_temp.id('usuals')) $$,
  '42501', null, 'signed out, it can''t be called at all');
reset role;
set local role authenticated;
select pg_temp.act_as(1);
select throws_ok(
  $$ select plan from public.pass_charges $$,
  '42501', null, 'and the charges themselves stay unread');
reset role;

select * from finish();
rollback;
