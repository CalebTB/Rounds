-- Birthday piece 3, Part C: the chip-in's mark on a wish, as each of the
-- seven test people and signed out (docs/sprints/bday-3-plan.md, Builds 8,
-- Done when 6, Decided 8).
--
-- A wish whose link is the plan's chip-in's link reads chip_in to every
-- friend in the plan, whoever had claimed it, and can't be claimed. The
-- links are compared without the scheme, a leading "www." or a trailing
-- slash, trimmed and lower-cased. Only the same plan's chip-in counts.
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley.  Book Club: Taylor
--   (owner), Casey, Alex.  Morgan: no group.
-- The plans, both Alex's, his birthday in 5 days:
--   A  in The Usuals. Riley claims the Stand mixer, then Jordan starts the
--      chip-in for it
--   B  in Book Club. Casey starts a chip-in for the Trail shoes
begin;
create extension if not exists pgtap with schema extensions;
select plan(31);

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
  foreach i in array array[5, 3] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.book_club_code'));
  end loop;

  -- Alex's wishlist, its links written the many ways people paste them.
  perform pg_temp.act_as(3);
  insert into public.wishlist_items (name, url) values ('Stand mixer', 'https://www.example.com/stand-mixer/');
  insert into public.wishlist_items (name, url) values ('Trail shoes', 'https://example.com/trail-shoes');
  insert into public.wishlist_items (name, url) values ('Cookbook', 'http://example.com/Cookbook');
  insert into public.wishlist_items (name, url) values ('Film camera', 'https://example.com/film-camera');
end $$;
reset role;

-- A plan for person n in a group, its day `day` days from today in UTC.
create function pg_temp.plan(n integer, group_id uuid, day integer)
returns uuid
language sql
as $$
  insert into public.birthday_plans
    (group_id, person_id, birthday, time_zone, opens_at, sends_at, closes_at)
  select plan.group_id, pg_temp.person(n), d, 'UTC',
         (d - 14)::timestamp at time zone 'UTC', d::timestamp at time zone 'UTC',
         (d + 7)::timestamp at time zone 'UTC'
    from (select (now() at time zone 'UTC')::date + day as d) x
  returning id
$$;

do $$ begin
  perform set_config('test.a', pg_temp.plan(3, current_setting('test.usuals')::uuid, 5)::text, true);
  perform set_config('test.b', pg_temp.plan(3, current_setting('test.book_club')::uuid, 5)::text, true);
end $$;

create function pg_temp.id(plan text)
returns uuid
language sql
as $$ select current_setting('test.' || plan)::uuid $$;

-- A wish of Alex's by name, read as the owner whoever calls it.
create function pg_temp.wish(wish_name text)
returns uuid
language sql
security definer
as $$
  select i.id from public.wishlist_items i
   where i.user_id = '00000000-0000-4000-8000-000000000003' and i.name = wish_name
$$;

-- A plan's chip-in, read as the owner whoever calls it.
create function pg_temp.chip(plan text)
returns uuid
language sql
security definer
as $$ select c.id from public.birthday_chip_ins c where c.plan_id = pg_temp.id(plan) $$;

-- Each wish on a plan with its state, as the caller reads it.
create function pg_temp.states(plan text)
returns text
language sql
as $$
  select string_agg(w.name || ':' || w.state, ', ')
    from public.plan_wishlist(pg_temp.id(plan)) w
$$;

set local role authenticated;


-- Before the chip-in ----------------------------------------------------------

select pg_temp.act_as(4);
select lives_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Stand mixer')) $$,
  'Riley claims the Stand mixer before anyone starts a chip-in');
select pg_temp.act_as(2);
select lives_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Film camera')) $$,
  'Jordan claims the Film camera');
select is(pg_temp.states('a'),
  'Stand mixer:taken, Trail shoes:open, Cookbook:open, Film camera:yours',
  'Jordan, no chip-in yet: no wish reads chip_in');


-- The chip-in starts ------------------------------------------------------------

select isnt(
  public.start_chip_in(pg_temp.id('a'), 'Stand mixer', ' Example.com/stand-mixer ', 22000),
  null,
  'Jordan starts the chip-in with the mixer''s link, typed without https or www');
select is(pg_temp.states('a'),
  'Stand mixer:chip_in, Trail shoes:open, Cookbook:open, Film camera:yours',
  'Jordan: the Stand mixer reads chip_in (Decided 8: no scheme, www, trailing slash or case)');
select pg_temp.act_as(4);
select is(pg_temp.states('a'),
  'Stand mixer:chip_in, Trail shoes:open, Cookbook:open, Film camera:taken',
  'Riley: the mixer she had claimed reads chip_in too');
select pg_temp.act_as(1);
select is(pg_temp.states('a'),
  'Stand mixer:chip_in, Trail shoes:open, Cookbook:open, Film camera:taken',
  'Sam: the same');

select throws_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Stand mixer')) $$,
  'RD089', 'wish_taken', 'Sam cannot claim the chip-in''s gift');
select pg_temp.act_as(4);
select throws_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Stand mixer')) $$,
  'RD089', 'wish_taken', 'nor can Riley, who had claimed it');
select pg_temp.act_as(2);
select throws_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Stand mixer')) $$,
  'RD089', 'wish_taken', 'nor can the organiser');
select pg_temp.act_as(1);
select lives_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Trail shoes')) $$,
  'Sam still claims another wish');
select is(pg_temp.states('a'),
  'Stand mixer:chip_in, Trail shoes:yours, Cookbook:open, Film camera:taken',
  'and it reads yours to him');
reset role;
select is(
  (select count(*)::int from public.wishlist_claims
    where plan_id = pg_temp.id('a') and item_id = pg_temp.wish('Stand mixer')),
  1, 'Riley''s claim on the mixer is kept, unseen');
set local role authenticated;


-- Who never sees it -------------------------------------------------------------

select pg_temp.act_as(3);
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('a')) $$,
  'RD086', 'birthday_plan_not_found', 'Alex never reads his own plan''s wishlist');
select throws_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Stand mixer')) $$,
  'RD086', 'birthday_plan_not_found', 'or claims on it');
select pg_temp.act_as(6);
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('a')) $$,
  'RD086', 'birthday_plan_not_found', 'Morgan, in no group, can''t read it');
select pg_temp.act_as(5);
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('a')) $$,
  'RD086', 'birthday_plan_not_found', 'Casey, in another group, can''t read The Usuals'' plan');
reset role;
set local role anon;
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('a')) $$,
  '42501', null, 'signed out: cannot call plan_wishlist');
select throws_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Trail shoes')) $$,
  '42501', null, 'signed out: cannot call claim_wish');
reset role;
set local role authenticated;


-- Another group's chip-in ------------------------------------------------------

select pg_temp.act_as(5);
select isnt(
  public.start_chip_in(pg_temp.id('b'), 'Trail shoes', 'https://example.com/trail-shoes', 12000),
  null,
  'Casey starts Book Club''s chip-in, for the Trail shoes');
select is(pg_temp.states('b'),
  'Stand mixer:open, Trail shoes:chip_in, Cookbook:open, Film camera:open',
  'Casey: on Book Club''s plan the Trail shoes are the chip-in, and The Usuals'' claims and chip-in don''t count');
select pg_temp.act_as(7);
select is(pg_temp.states('b'),
  'Stand mixer:open, Trail shoes:chip_in, Cookbook:open, Film camera:open',
  'Taylor: the same');
select pg_temp.act_as(1);
select is(pg_temp.states('a'),
  'Stand mixer:chip_in, Trail shoes:yours, Cookbook:open, Film camera:taken',
  'Sam: Book Club''s chip-in doesn''t mark a wish on The Usuals'' plan');


-- The organiser changes the link, then takes it off, then cancels ----------------

select pg_temp.act_as(2);
select lives_ok(
  $$ select public.change_chip_in(pg_temp.chip('a'), 'Cookbook', 'https://www.example.com/cookbook/', 4000) $$,
  'Jordan changes the chip-in to the cookbook''s link');
select is(pg_temp.states('a'),
  'Stand mixer:taken, Trail shoes:taken, Cookbook:chip_in, Film camera:yours',
  'Jordan: the Cookbook reads chip_in, and the mixer reads taken again (Riley''s claim)');
select pg_temp.act_as(4);
select is(pg_temp.states('a'),
  'Stand mixer:yours, Trail shoes:taken, Cookbook:chip_in, Film camera:taken',
  'Riley: the mixer is hers again');
select pg_temp.act_as(2);
select lives_ok(
  $$ select public.change_chip_in(pg_temp.chip('a'), 'Cookbook', null, 4000) $$,
  'Jordan takes the link off');
select is(pg_temp.states('a'),
  'Stand mixer:taken, Trail shoes:taken, Cookbook:open, Film camera:yours',
  'no link, no match: nothing reads chip_in');
select lives_ok(
  $$ select public.change_chip_in(pg_temp.chip('a'), 'Stand mixer', 'example.com/stand-mixer', 22000) $$,
  'Jordan puts the mixer''s link back');
select lives_ok($$ select public.cancel_chip_in(pg_temp.chip('a')) $$,
  'and cancels the chip-in');
select is(pg_temp.states('a'),
  'Stand mixer:taken, Trail shoes:taken, Cookbook:open, Film camera:yours',
  'once cancelled, the mixer reads taken (Riley''s) again');
reset role;

select * from finish();
rollback;
