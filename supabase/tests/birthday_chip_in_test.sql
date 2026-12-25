-- Birthday piece 3, Part A: who reads, starts, chips in to, changes and
-- cancels a birthday plan's gift chip-in, as each of the seven test people
-- and signed out (docs/sprints/bday-3-plan.md, Done when 1's second start,
-- 3 and 4 on the server; Decided 3, 5, 6 and 9).
--
-- Who reads what goes by now(), so every plan here is written straight to
-- the table around today, in UTC, as birthday_plans_access_test.sql does.
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley.  Book Club: Taylor
--   (owner), Casey.  Morgan: no group.
-- The plans:
--   A  Alex's, in 5 days: open in The Usuals. Jordan starts its chip-in
--   C  Riley's, 10 days ago: closed, with a chip-in written straight in
--   D  Sam's, in 20 days: not open yet
--   E  Casey's, in 3 days: open, in Book Club
--   H  Taylor's, 2 days ago: in its days after, in Book Club
begin;
create extension if not exists pgtap with schema extensions;
select plan(97);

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

set local role authenticated;
do $$
declare
  i integer;
begin
  perform pg_temp.act_as(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.usuals_code',
    (select g.code from public.group_invite(current_setting('test.usuals')::uuid) g), true);
  foreach i in array array[2, 3, 4] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.usuals_code'));
  end loop;
  perform pg_temp.act_as(7);
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select g.code from public.group_invite(current_setting('test.book_club')::uuid) g), true);
  perform pg_temp.act_as(5);
  perform public.join_group(current_setting('test.book_club_code'));
  -- Jordan's pay links, for Chip in (Builds 4).
  perform pg_temp.act_as(2);
  perform public.set_pay_links('jordan-k', 'jordank', 'jordan@example.com');
end $$;
reset role;

-- A plan for person n in a group, its day `day` days from today in UTC.
create function pg_temp.plan(n integer, group_id uuid, day integer, sent boolean)
returns uuid
language sql
as $$
  insert into public.birthday_plans
    (group_id, person_id, birthday, time_zone, opens_at, sends_at, closes_at, sent_at, group_name)
  select plan.group_id, pg_temp.person(n), d, 'UTC',
         (d - 14)::timestamp at time zone 'UTC', d::timestamp at time zone 'UTC',
         (d + 7)::timestamp at time zone 'UTC',
         case when sent then d::timestamp at time zone 'UTC' end,
         case when sent then (select g.name from public.groups g where g.id = plan.group_id) end
    from (select (now() at time zone 'UTC')::date + day as d) x
  returning id
$$;

do $$ begin
  perform set_config('test.a', pg_temp.plan(3, current_setting('test.usuals')::uuid, 5, false)::text, true);
  perform set_config('test.c', pg_temp.plan(4, current_setting('test.usuals')::uuid, -10, true)::text, true);
  perform set_config('test.d', pg_temp.plan(1, current_setting('test.usuals')::uuid, 20, false)::text, true);
  perform set_config('test.e', pg_temp.plan(5, current_setting('test.book_club')::uuid, 3, false)::text, true);
  perform set_config('test.h', pg_temp.plan(7, current_setting('test.book_club')::uuid, -2, true)::text, true);
end $$;

-- Plan C's chip-in, from before it closed.
insert into public.birthday_chip_ins (plan_id, organiser_id, gift, target_cents)
values (current_setting('test.c')::uuid, pg_temp.person(1), 'Cake stand', 5000);
insert into public.birthday_chip_in_shares (chip_in_id, user_id, amount_cents)
select c.id, pg_temp.person(2), 2000
  from public.birthday_chip_ins c where c.plan_id = current_setting('test.c')::uuid;

create function pg_temp.id(plan text)
returns uuid
language sql
as $$ select current_setting('test.' || plan)::uuid $$;

-- The chip-in of a plan, read as the owner whoever calls it.
create function pg_temp.chip(plan text)
returns uuid
language sql
security definer
as $$ select c.id from public.birthday_chip_ins c where c.plan_id = pg_temp.id(plan) $$;

-- The gifts of the chip-ins the caller reads, and how many shares.
create function pg_temp.gifts_seen()
returns text[]
language sql
as $$ select coalesce(array_agg(c.gift order by c.gift), '{}') from public.birthday_chip_ins c $$;

create function pg_temp.shares_seen()
returns integer
language sql
as $$ select count(*)::int from public.birthday_chip_in_shares $$;

-- Who's in on a plan's chip-in as the caller reads it, by name and amount.
create function pg_temp.whos_in(plan text)
returns text
language sql
as $$
  select string_agg((s ->> 'name') || ' ' || (s ->> 'amount_cents'), ', ' order by ord)
    from public.plan_chip_in(pg_temp.id(plan)) c,
         jsonb_array_elements(c.shares) with ordinality as x(s, ord)
$$;


-- Signed out -------------------------------------------------------------------

set local role anon;
select throws_ok($$ select 1 from public.birthday_chip_ins $$, '42501', null,
  'signed out: cannot read birthday_chip_ins');
select throws_ok($$ select 1 from public.birthday_chip_in_shares $$, '42501', null,
  'signed out: cannot read birthday_chip_in_shares');
select throws_ok($$ select * from public.plan_chip_in(pg_temp.id('a')) $$, '42501', null,
  'signed out: cannot run plan_chip_in');
select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), 'Mixer', null, 100) $$, '42501', null,
  'signed out: cannot run start_chip_in');
select throws_ok($$ select public.chip_in(pg_temp.id('a'), 100) $$, '42501', null,
  'signed out: cannot run chip_in');
select throws_ok($$ select public.undo_chip_in(pg_temp.id('a')) $$, '42501', null,
  'signed out: cannot run undo_chip_in');
select throws_ok($$ select public.change_chip_in(pg_temp.id('a'), 'Mixer', null, 100) $$, '42501', null,
  'signed out: cannot run change_chip_in');
select throws_ok($$ select public.cancel_chip_in(pg_temp.id('a')) $$, '42501', null,
  'signed out: cannot run cancel_chip_in');

set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select * from public.plan_chip_in(pg_temp.id('a')) $$, 'RD001', 'not_signed_in',
  'no caller: plan_chip_in says not_signed_in');
select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), 'Mixer', null, 100) $$, 'RD001', 'not_signed_in',
  'no caller: start_chip_in says not_signed_in');
select throws_ok($$ select public.chip_in(gen_random_uuid(), 100) $$, 'RD001', 'not_signed_in',
  'no caller: chip_in says not_signed_in');
select is(pg_temp.gifts_seen(), '{}'::text[], 'no caller: reads no chip-in');

-- The helpers are nobody's to run.
select pg_temp.act_as(1);
select throws_ok($$ select * from public.chip_in_details('Mixer', null, 100) $$, '42501', null,
  'the gift check is internal');
select throws_ok($$ select public.chip_in_seen(gen_random_uuid(), pg_temp.person(1)) $$, '42501', null,
  'the chip-in lookup is internal');


-- Starting (Builds 1, 2; Decided 3) --------------------------------------------------

select pg_temp.act_as(2);
select is((select count(*)::int from public.plan_chip_in(pg_temp.id('a'))), 0,
  'Jordan: plan A has no chip-in yet, so no row');

select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), '   ', null, 22000) $$, '23514', 'chip_in_bad',
  'an empty gift is refused');
select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), repeat('x', 61), null, 22000) $$, '23514', 'chip_in_bad',
  'a gift over event_title_max_length is refused');
select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), 'Mixer', repeat('x', 2001), 22000) $$, '23514', 'chip_in_bad',
  'a link over wish_link_url_max_length is refused');
select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), 'Mixer', null, 0) $$, '23514', 'chip_in_bad',
  'a target of zero is refused');
select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), 'Mixer', null, null) $$, '23514', 'chip_in_bad',
  'no target is refused');
select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), 'Mixer', null, 1000001) $$, '23514', 'chip_in_bad',
  'a target over expense_amount_max_cents is refused');
select lives_ok($$ select public.start_chip_in(pg_temp.id('a'), repeat('x', 60), repeat('y', 2000), 1000000) $$,
  'a gift, link and target right at their limits are taken');
reset role;
delete from public.birthday_chip_ins where plan_id = pg_temp.id('a');
set local role authenticated;

select throws_ok($$ select public.start_chip_in(pg_temp.id('d'), 'Mixer', null, 100) $$, 'RD086', 'birthday_plan_not_found',
  'a plan not open yet takes no chip-in');
select throws_ok($$ select public.start_chip_in(pg_temp.id('c'), 'Mixer', null, 100) $$, 'RD086', 'birthday_plan_not_found',
  'a closed plan takes no chip-in');
select throws_ok($$ select public.start_chip_in(pg_temp.id('e'), 'Mixer', null, 100) $$, 'RD086', 'birthday_plan_not_found',
  'a plan in another group takes no chip-in from Jordan');
select throws_ok($$ select public.start_chip_in(gen_random_uuid(), 'Mixer', null, 100) $$, 'RD086', 'birthday_plan_not_found',
  'no such plan');

select pg_temp.act_as(3);
select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), 'Mixer', null, 100) $$, 'RD086', 'birthday_plan_not_found',
  'Alex can''t start a chip-in for his own birthday');
select pg_temp.act_as(6);
select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), 'Mixer', null, 100) $$, 'RD086', 'birthday_plan_not_found',
  'Morgan, in no group, can''t start one');

select pg_temp.act_as(2);
select isnt(public.start_chip_in(pg_temp.id('a'), '  Stand mixer ', ' https://example.com/stand-mixer  ', 22000), null,
  'Jordan starts plan A''s chip-in');
select is((select c.organiser_id from public.birthday_chip_ins c where c.plan_id = pg_temp.id('a')), pg_temp.person(2),
  'whoever starts it organises it');
select is((select array[c.gift, c.link] from public.birthday_chip_ins c where c.plan_id = pg_temp.id('a')),
  array['Stand mixer', 'https://example.com/stand-mixer'],
  'the gift and link are trimmed');

select pg_temp.act_as(1);
select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), 'Vase', null, 100) $$, 'RD091', 'chip_in_started',
  'Sam''s second start on the same plan is refused (Done when 1)');
select throws_ok($$ select public.start_chip_in(pg_temp.id('a'), '', null, 0) $$, 'RD091', 'chip_in_started',
  'a second start is refused as started even with bad details');


-- Reading (Builds 3, 6; Done when 3) -------------------------------------------------

select pg_temp.act_as(1);
select results_eq(
  $$ select organiser_name, gift, link, target_cents, venmo, cashapp, zelle, you_organise, your_cents, shares
       from public.plan_chip_in(pg_temp.id('a')) $$,
  $$ values ('Jordan'::text, 'Stand mixer'::text, 'https://example.com/stand-mixer'::text, 22000,
             'jordan-k'::text, 'jordank'::text, 'jordan@example.com'::text, false, null::integer, '[]'::jsonb) $$,
  'Sam reads the chip-in with Jordan''s name and pay links, nobody in yet');

select pg_temp.act_as(2);
select is((select you_organise from public.plan_chip_in(pg_temp.id('a'))), true,
  'Jordan reads that he organises it');

select pg_temp.act_as(3);
select throws_ok($$ select * from public.plan_chip_in(pg_temp.id('a')) $$, 'RD086', 'birthday_plan_not_found',
  'Alex can''t read the chip-in for his own birthday');
select pg_temp.act_as(5);
select throws_ok($$ select * from public.plan_chip_in(pg_temp.id('a')) $$, 'RD086', 'birthday_plan_not_found',
  'Casey, in another group, can''t read it');
select pg_temp.act_as(1);
select throws_ok($$ select * from public.plan_chip_in(pg_temp.id('c')) $$, 'RD086', 'birthday_plan_not_found',
  'nobody reads a closed plan''s chip-in');


-- Chipping in (Builds 4, 5; Decided 5) --------------------------------------------------

select pg_temp.act_as(2);
select lives_ok($$ select public.chip_in(pg_temp.chip('a'), 4000) $$, 'the organiser chips in too');
select pg_temp.act_as(1);
select lives_ok($$ select public.chip_in(pg_temp.chip('a'), 3000) $$, 'Sam chips in $30');
select pg_temp.act_as(4);
select lives_ok($$ select public.chip_in(pg_temp.chip('a'), 3000) $$, 'Riley chips in $30');

reset role;
update public.birthday_chip_in_shares s
   set paid_at = now() - make_interval(hours => x.ago)
  from (values (2, 3), (1, 2), (4, 1)) x(n, ago)
 where s.user_id = pg_temp.person(x.n);
set local role authenticated;

select pg_temp.act_as(1);
select is(pg_temp.whos_in('a'), 'Jordan 4000, Sam 3000, Riley 3000',
  'Who''s in lists each person and amount, first marked first');
select is((select your_cents from public.plan_chip_in(pg_temp.id('a'))), 3000,
  'Sam reads his own amount');

select lives_ok($$ select public.chip_in(pg_temp.chip('a'), 5000) $$, 'Sam changes his amount');
select is(pg_temp.whos_in('a'), 'Jordan 4000, Sam 5000, Riley 3000',
  'the change keeps his place in Who''s in');

select throws_ok($$ select public.chip_in(pg_temp.chip('a'), 0) $$, '23514', 'chip_in_bad',
  'an amount of zero is refused');
select throws_ok($$ select public.chip_in(pg_temp.chip('a'), -100) $$, '23514', 'chip_in_bad',
  'a negative amount is refused');
select throws_ok($$ select public.chip_in(pg_temp.chip('a'), 1000001) $$, '23514', 'chip_in_bad',
  'an amount over expense_amount_max_cents is refused');
select throws_ok($$ select public.chip_in(gen_random_uuid(), 100) $$, 'RD090', 'chip_in_not_found',
  'no such chip-in');

select pg_temp.act_as(4);
select lives_ok($$ select public.chip_in(pg_temp.chip('a'), 20000) $$,
  'Riley takes it over the target (Decided 5)');
reset role;
select is((select sum(amount_cents)::int from public.birthday_chip_in_shares s
            where s.chip_in_id = pg_temp.chip('a')), 29000, '$290 of $220 is kept');
set local role authenticated;

select pg_temp.act_as(4);
select lives_ok($$ select public.undo_chip_in(pg_temp.chip('a')) $$, 'Riley takes his share back');
select lives_ok($$ select public.undo_chip_in(pg_temp.chip('a')) $$, 'taking back no share does nothing');
select is(pg_temp.whos_in('a'), 'Jordan 4000, Sam 5000', 'Riley is out');

select pg_temp.act_as(3);
select throws_ok($$ select public.chip_in(pg_temp.chip('a'), 1000) $$, 'RD090', 'chip_in_not_found',
  'Alex can''t chip in to his own gift');
select throws_ok($$ select public.undo_chip_in(pg_temp.chip('a')) $$, 'RD090', 'chip_in_not_found',
  'Alex can''t undo on it');
select pg_temp.act_as(6);
select throws_ok($$ select public.chip_in(pg_temp.chip('a'), 1000) $$, 'RD090', 'chip_in_not_found',
  'Morgan can''t chip in');
select pg_temp.act_as(1);
select throws_ok($$ select public.chip_in(pg_temp.chip('c'), 1000) $$, 'RD090', 'chip_in_not_found',
  'nobody chips in once the plan has closed');


-- Each person reads only what their plans allow (Done when 3) ------------------------------------

select pg_temp.act_as(1);
select is(pg_temp.gifts_seen(), '{Stand mixer}'::text[], 'Sam reads plan A''s chip-in, not closed C''s');
select is(pg_temp.shares_seen(), 2, 'Sam reads its two shares');
select pg_temp.act_as(2);
select is(pg_temp.gifts_seen(), '{Stand mixer}'::text[], 'Jordan reads it');
select pg_temp.act_as(4);
select is(pg_temp.gifts_seen(), '{Stand mixer}'::text[], 'Riley reads it');
select pg_temp.act_as(3);
select is(array[pg_temp.gifts_seen()::text, pg_temp.shares_seen()::text], array['{}', '0'],
  'Alex, the birthday person, reads no chip-in and no share');
select pg_temp.act_as(5);
select is(array[pg_temp.gifts_seen()::text, pg_temp.shares_seen()::text], array['{}', '0'],
  'Casey reads none');
select pg_temp.act_as(7);
select is(array[pg_temp.gifts_seen()::text, pg_temp.shares_seen()::text], array['{}', '0'],
  'Taylor reads none');
select pg_temp.act_as(6);
select is(array[pg_temp.gifts_seen()::text, pg_temp.shares_seen()::text], array['{}', '0'],
  'Morgan reads none');

select pg_temp.act_as(1);
select throws_ok($$ insert into public.birthday_chip_ins (plan_id, organiser_id, gift, target_cents)
                    values (pg_temp.id('d'), pg_temp.person(1), 'Vase', 100) $$, '42501', null,
  'nobody writes birthday_chip_ins straight');
select throws_ok($$ update public.birthday_chip_ins set target_cents = 1 $$, '42501', null,
  'nobody changes birthday_chip_ins straight');
select throws_ok($$ delete from public.birthday_chip_ins $$, '42501', null,
  'nobody deletes from birthday_chip_ins straight');
select throws_ok($$ insert into public.birthday_chip_in_shares (chip_in_id, user_id, amount_cents)
                    values (pg_temp.chip('a'), pg_temp.person(1), 100) $$, '42501', null,
  'nobody writes birthday_chip_in_shares straight');
select throws_ok($$ update public.birthday_chip_in_shares set amount_cents = 1 $$, '42501', null,
  'nobody changes birthday_chip_in_shares straight');


-- The organiser changes and cancels (Decided 6) -----------------------------------------------

select pg_temp.act_as(1);
select throws_ok($$ select public.change_chip_in(pg_temp.chip('a'), 'Vase', null, 100) $$, 'RD092', 'chip_in_not_organiser',
  'Sam can''t change Jordan''s chip-in');
select throws_ok($$ select public.cancel_chip_in(pg_temp.chip('a')) $$, 'RD092', 'chip_in_not_organiser',
  'Sam can''t cancel it');
select pg_temp.act_as(3);
select throws_ok($$ select public.change_chip_in(pg_temp.chip('a'), 'Vase', null, 100) $$, 'RD090', 'chip_in_not_found',
  'Alex can''t change it');

select pg_temp.act_as(2);
select throws_ok($$ select public.change_chip_in(pg_temp.chip('a'), 'Mixer', null, 0) $$, '23514', 'chip_in_bad',
  'a change is checked as a start is');
select lives_ok($$ select public.change_chip_in(pg_temp.chip('a'), ' Mixer ', '  ', 24000) $$,
  'Jordan changes the gift and target and drops the link');
select is((select array[c.gift, coalesce(c.link, 'none'), c.target_cents::text]
             from public.birthday_chip_ins c where c.id = pg_temp.chip('a')),
  array['Mixer', 'none', '24000'], 'the change is kept');
select throws_ok($$ select public.cancel_chip_in(pg_temp.chip('a')) $$, 'RD093', 'chip_in_paid_in',
  'Jordan can''t cancel once Sam has marked paid');

select pg_temp.act_as(1);
select lives_ok($$ select public.undo_chip_in(pg_temp.chip('a')) $$, 'Sam takes his share back');
select pg_temp.act_as(2);
select lives_ok($$ select public.cancel_chip_in(pg_temp.chip('a')) $$,
  'with only his own share in, Jordan cancels');
reset role;
select is((select count(*)::int from public.birthday_chip_ins c where c.plan_id = pg_temp.id('a')), 0,
  'the chip-in is gone');
select is((select count(*)::int from public.birthday_chip_in_shares s
            where s.user_id = pg_temp.person(2) and s.amount_cents = 4000), 0,
  'with Jordan''s own share');
set local role authenticated;

select pg_temp.act_as(1);
select isnt(public.start_chip_in(pg_temp.id('a'), 'Vase', null, 6000), null,
  'once cancelled the plan takes a new chip-in, Sam''s');


-- After the day (Decided 9) ---------------------------------------------------------------

select pg_temp.act_as(5);
select isnt(public.start_chip_in(pg_temp.id('h'), 'Book light', null, 3000), null,
  'Casey starts one in Taylor''s plan in its days after');
select lives_ok($$ select public.chip_in(pg_temp.chip('h'), 3000) $$,
  'and marks paid then');
select pg_temp.act_as(7);
select throws_ok($$ select * from public.plan_chip_in(pg_temp.id('h')) $$, 'RD086', 'birthday_plan_not_found',
  'Taylor never reads hers, after the day either');


-- Leaving, a deleted account, a dropped plan ---------------------------------------------------

select pg_temp.act_as(4);
select lives_ok($$ select public.chip_in(pg_temp.chip('a'), 1500) $$, 'Riley chips in to Sam''s chip-in');
select public.leave_group(current_setting('test.usuals')::uuid);
select throws_ok($$ select public.chip_in(pg_temp.chip('a'), 1000) $$, 'RD090', 'chip_in_not_found',
  'once Riley leaves he can''t chip in');
select is(pg_temp.gifts_seen(), '{}'::text[], 'or read it');
select pg_temp.act_as(1);
select is(pg_temp.whos_in('a'), 'Riley 1500', 'his share stays, with his name');

reset role;
update public.profiles set deleted_at = now() where id = pg_temp.person(4);
select is((select count(*)::int from public.birthday_chip_in_shares s where s.user_id = pg_temp.person(4)), 0,
  'a deleted account''s shares go');
update public.profiles set deleted_at = now() where id = pg_temp.person(5);
select is((select count(*)::int from public.birthday_chip_ins c where c.plan_id = pg_temp.id('h')), 0,
  'a deleted organiser''s chip-in goes, with its shares');

delete from public.birthday_plans where id = pg_temp.id('a');
select is((select count(*)::int from public.birthday_chip_ins c where c.plan_id = pg_temp.id('a')), 0,
  'a dropped plan takes its chip-in with it');


-- Never money (Builds 6, Done when 4) -----------------------------------------------------------

select is((select count(*)::int from public.expenses), 0, 'no chip-in wrote an expense');
select is((select count(*)::int from public.expense_shares), 0, 'or an expense share');
set local role authenticated;
select pg_temp.act_as(2);
select is((select count(*)::int from public.money_balances(current_setting('test.usuals')::uuid)), 0,
  'Jordan, who was paid, owes and is owed nothing on the Money tab');
reset role;
select is((select count(*)::int from public.notifications n where n.kind::text like '%chip%'), 0,
  'and nothing about a chip-in reaches the bell');

select * from finish();
rollback;
