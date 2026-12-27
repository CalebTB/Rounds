-- Rounds+ piece 1: one person holds a pass for nine groups at once, and a
-- tenth has no slot (20261227190000_plus_nine_groups.sql; Caleb, Dec 27,
-- 2026). The pass's own rules are in rounds_plus_pass_test.sql.
--
--   Sam starts ten groups, One to Ten. Jordan joins Ten.
--   N1 to N9   Sam's subscriptions, slot n for group n, yearly on the odd
--              slots and monthly on the even ones
--   N4         refunded, which frees slot 4
--   N10        Sam's, slot 4 again, for Ten
begin;
create extension if not exists pgtap with schema extensions;
select plan(49);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 7, 2),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 9, 1);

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

-- Group n's id.
create function pg_temp.grp(n integer)
returns uuid
language sql
as $$ select current_setting('test.group_' || n::text)::uuid $$;

set local role authenticated;
do $$
declare
  n integer;
begin
  perform pg_temp.act_as(1);
  for n in 1..10 loop
    perform set_config('test.group_' || n::text, public.start_group('Group ' || n::text)::text, true);
  end loop;
  perform set_config('test.ten_code', (select g.code from public.group_invite(pg_temp.grp(10)) g), true);
  perform pg_temp.act_as(2);
  perform public.join_group(current_setting('test.ten_code'));
  perform pg_temp.act_as(1);
end $$;
reset role;

-- One of Apple's signed transactions, as apple-notices hands it over. Runs
-- as the owner, whoever calls it.
create function pg_temp.notice(
  txn text, product text, token uuid, expires interval, signed interval,
  revoked interval default null)
returns text
language sql
security definer
as $$
  select public.record_plus_notice(
    'Sandbox', txn, product, token, now() + expires, now() + revoked, now() + signed,
    true, true, null);
$$;

-- The slot of a subscription's pass, as the owner reads it.
create function pg_temp.slot_of(txn text)
returns integer
language sql
security definer
as $$ select p.slot from public.group_passes p where p.original_transaction_id = txn $$;

-- The token Sam was given for group n.
create function pg_temp.sam_token(n integer)
returns uuid
language sql
security definer
as $$
  select t.id from public.pass_tokens t
   where t.group_id = pg_temp.grp(n) and t.buyer_id = pg_temp.person(1)
$$;

-- The caller buys for group n and is expected to be given this slot: the
-- purchase starts, and Apple's notice for that slot's product is recorded.
create function pg_temp.buys(n integer, slot integer, txn text)
returns setof text
language plpgsql
as $$
declare
  plan constant text := case when slot % 2 = 1 then 'yearly' else 'monthly' end;
  started constant jsonb := public.start_plus_purchase(pg_temp.grp(n));
begin
  return next is(started - 'token',
    jsonb_build_object('slot', slot,
      'yearly', 'com.calebbyers.rounds.plus.' || slot::text || '.yearly',
      'monthly', 'com.calebbyers.rounds.plus.' || slot::text || '.monthly'),
    format('buying for group %s, the caller is given slot %s and its two products', n, slot));
  return next is(
    pg_temp.notice(txn, started ->> plan, (started ->> 'token')::uuid, '300 days', '-1 hour'),
    'recorded', format('Apple''s notice for slot %s''s %s product is recorded', slot, plan));
  return next is(pg_temp.slot_of(txn), slot, format('as slot %s', slot));
  return next is(public.group_has_plus(pg_temp.grp(n)), true, format('and group %s has Rounds+', n));
end;
$$;


-- What the migration leaves ---------------------------------------------------

select is((select value #>> '{}' from public.app_config where key = 'plus_slots'), '9',
  'one person can hold nine passes');


-- Nine groups, one buyer --------------------------------------------------------

set local role authenticated;
select pg_temp.act_as(1);
select pg_temp.buys(n, n, 'N' || n::text) from generate_series(1, 9) as n;

select is((select count(*)::int from public.group_passes where buyer_id = pg_temp.person(1)), 9,
  'Sam reads nine passes, one for each group');


-- The tenth -------------------------------------------------------------------

select throws_ok($$ select public.start_plus_purchase(pg_temp.grp(10)) $$,
  'RD095', 'plus_no_slot', 'paying for nine groups, Sam has no slot for a tenth');
select is(public.group_has_plus(pg_temp.grp(10)), false, 'so Ten has no Rounds+');

select pg_temp.act_as(2);
select is((public.start_plus_purchase(pg_temp.grp(10)) ->> 'slot')::int, 1,
  'Jordan, who holds none, can still buy for Ten, with slot 1');

-- A slot comes free when Apple stops charging for it.
select pg_temp.act_as(1);
select is(
  pg_temp.notice('N4', 'com.calebbyers.rounds.plus.4.monthly', pg_temp.sam_token(4),
    '300 days', '-30 minutes', revoked => '-30 minutes'),
  'recorded', 'Apple refunds Sam''s pass for group 4');
select is(public.group_has_plus(pg_temp.grp(4)), false, 'group 4 loses Rounds+');
select pg_temp.buys(10, 4, 'N10');
select throws_ok($$ select public.start_plus_purchase(pg_temp.grp(4)) $$,
  'RD095', 'plus_no_slot', 'and with nine held again, group 4 has to wait');

-- There is no slot 10.
select is(
  pg_temp.notice('N11', 'com.calebbyers.rounds.plus.10.yearly', null, '300 days', '-10 minutes'),
  'unknown_product', 'a product for a slot past nine isn''t one of Rounds+''s');
reset role;

select * from finish();
rollback;
