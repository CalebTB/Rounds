-- Birthday piece 2, Part A: who reads and writes wishlists and their claims,
-- as each of the seven test people and signed out (docs/sprints/bday-2-plan.md,
-- Done when 2, 4, 1's limit and the server side of 5).
--
-- Who sees a plan goes by now(), so every plan here is written straight to
-- the table around today, in UTC, as birthday_plans_access_test.sql does.
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley.  Book Club: Taylor
--   (owner), Casey, Alex.  Morgan: no group.
-- Alex's plans:
--   A  The Usuals, in 5 days: open
--   G  Book Club, in 5 days: open (the same birthday, another group)
--   C  The Usuals, 10 days ago: closed
--   D  The Usuals, in 20 days: not open yet
--   H  The Usuals, 2 days ago: after the day, still open
-- Alex's wishlist: Stand mixer, Trail shoes, Cookbook, Film camera, Plant pot.
begin;
create extension if not exists pgtap with schema extensions;
select plan(87);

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

  -- Alex's wishlist, added by Alex.
  perform pg_temp.act_as(3);
  insert into public.wishlist_items (name, url) values ('Stand mixer', 'https://example.com/stand-mixer');
  insert into public.wishlist_items (name, url) values ('Trail shoes', 'https://example.com/trail-shoes');
  insert into public.wishlist_items (name, url) values ('Cookbook', 'https://example.com/cookbook');
  insert into public.wishlist_items (name, url) values ('Film camera', 'https://example.com/film-camera');
  insert into public.wishlist_items (name, url) values ('Plant pot', 'https://example.com/plant-pot');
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
  perform set_config('test.g', pg_temp.plan(3, current_setting('test.book_club')::uuid, 5)::text, true);
  perform set_config('test.c', pg_temp.plan(3, current_setting('test.usuals')::uuid, -10)::text, true);
  perform set_config('test.d', pg_temp.plan(3, current_setting('test.usuals')::uuid, 20)::text, true);
  perform set_config('test.h', pg_temp.plan(3, current_setting('test.usuals')::uuid, -2)::text, true);
end $$;

create function pg_temp.id(plan text)
returns uuid
language sql
as $$ select current_setting('test.' || plan)::uuid $$;

-- One of Alex's wishes, by its name.
create function pg_temp.wish(wish_name text)
returns uuid
language sql
security definer
as $$ select i.id from public.wishlist_items i where i.name = wish_name $$;

-- How many rows the caller's rename or removal of a wish touched.
create function pg_temp.renamed(wish uuid)
returns integer
language plpgsql
as $$
declare
  n integer;
begin
  update public.wishlist_items set name = 'Mine now' where id = wish;
  get diagnostics n = row_count;
  return n;
end $$;

create function pg_temp.removed(wish uuid)
returns integer
language plpgsql
as $$
declare
  n integer;
begin
  delete from public.wishlist_items where id = wish;
  get diagnostics n = row_count;
  return n;
end $$;

-- A claim already on the closed plan C, by Sam, written straight in.
insert into public.wishlist_claims (plan_id, item_id, user_id)
values (pg_temp.id('c'), pg_temp.wish('Plant pot'), pg_temp.person(1));

-- How the caller sees a plan's wishlist: name and state, in order.
create function pg_temp.seen(plan text)
returns text
language sql
as $$
  select string_agg(w.name || ':' || w.state, ', ' order by o)
    from public.plan_wishlist(pg_temp.id(plan)) with ordinality w(id, name, url, state, o)
$$;

-- The owner's own list, everything they can read of it.
create function pg_temp.own_list()
returns text
language sql
as $$
  select coalesce(string_agg(to_jsonb(i)::text, '|' order by i.position), '')
    from public.wishlist_items i
$$;


-- Signed out -------------------------------------------------------------------

set local role anon;
select throws_ok($$ select 1 from public.wishlist_items $$, '42501', null,
  'signed out: cannot read wishlist_items');
select throws_ok($$ select 1 from public.wishlist_claims $$, '42501', null,
  'signed out: cannot read wishlist_claims');
select throws_ok($$ insert into public.wishlist_items (name, url) values ('X', 'https://example.com') $$,
  '42501', null, 'signed out: cannot add a wish');
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('a')) $$, '42501', null,
  'signed out: cannot run plan_wishlist');
select throws_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Cookbook')) $$, '42501', null,
  'signed out: cannot run claim_wish');
select throws_ok($$ select public.unclaim_wish(pg_temp.id('a'), pg_temp.wish('Cookbook')) $$, '42501', null,
  'signed out: cannot run unclaim_wish');

set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('a')) $$, 'RD001', 'not_signed_in',
  'no caller: plan_wishlist says not_signed_in');
select throws_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Cookbook')) $$, 'RD001', 'not_signed_in',
  'no caller: claim_wish says not_signed_in');
select throws_ok($$ select public.unclaim_wish(pg_temp.id('a'), pg_temp.wish('Cookbook')) $$, 'RD001', 'not_signed_in',
  'no caller: unclaim_wish says not_signed_in');
select is((select count(*)::int from public.wishlist_items), 0, 'no caller: reads no wish');
select throws_ok($$ insert into public.wishlist_items (name, url) values ('X', 'https://example.com') $$,
  '42501', null, 'no caller: cannot add a wish (no owner)');


-- The owner's own list (Done when 1's limit) ------------------------------------------

select pg_temp.act_as(2);
select lives_ok($$
  insert into public.wishlist_items (name, url)
  select 'Thing ' || n, 'https://example.com/' || n from generate_series(1, 10) n $$,
  'Jordan adds ten links');
select is((select array_agg(position order by position) from public.wishlist_items),
  array[1, 2, 3, 4, 5, 6, 7, 8, 9, 10], 'in his order, newest at the end');
select throws_ok($$ insert into public.wishlist_items (name, url) values ('Eleven', 'https://example.com/11') $$,
  '23514', 'a wishlist has at most 10 links', 'the eleventh is refused');
select lives_ok($$ delete from public.wishlist_items where name = 'Thing 3' $$, 'he removes one');
select lives_ok($$ insert into public.wishlist_items (url) values ('https://www.example.com/socks') $$,
  'then adds one with no name');
select results_eq($$ select name, position from public.wishlist_items order by position desc limit 1 $$,
  $$ values (null::text, 11) $$, 'at the end of his list');
select lives_ok($$ update public.wishlist_items set name = 'Wool socks', url = 'http://example.com/w'
                    where name is null $$, 'he changes a link and its name');
select results_eq($$ select url, position from public.wishlist_items where name = 'Wool socks' $$,
  $$ values ('http://example.com/w'::text, 11) $$, 'it keeps its place');
select throws_ok($$ update public.wishlist_items set position = 1 where name = 'Wool socks' $$,
  '42501', null, 'he cannot move a link: the order is the server''s');
select throws_ok($$ insert into public.wishlist_items (user_id, name, url)
                    values (pg_temp.person(3), 'Sneaky', 'https://example.com') $$,
  '42501', null, 'he cannot add a link to Alex''s list');
select throws_ok($$ update public.wishlist_items set user_id = pg_temp.person(3) $$,
  '42501', null, 'or hand his own to Alex');
select is((select count(*)::int from public.wishlist_items where user_id <> pg_temp.person(2)), 0,
  'he reads only his own list');
select is(pg_temp.renamed(pg_temp.wish('Cookbook')), 0, 'he cannot change a wish of Alex''s');
select is(pg_temp.removed(pg_temp.wish('Cookbook')), 0, 'or remove one');
-- His list is full, so the text rules are checked on a change.
select throws_ok($$ update public.wishlist_items set url = 'ftp://example.com/x' where name = 'Wool socks' $$,
  '23514', null, 'a link that isn''t http or https is refused');
select throws_ok($$ update public.wishlist_items set url = 'https://example.com/a b' where name = 'Wool socks' $$,
  '23514', null, 'a link with a space is refused');
select throws_ok($$ update public.wishlist_items set name = ' X' where name = 'Wool socks' $$,
  '23514', null, 'a name with a space in front is refused');
select throws_ok($$ update public.wishlist_items set name = '' where name = 'Wool socks' $$,
  '23514', null, 'an empty name is refused (no name is null)');
select throws_ok($$ update public.wishlist_items set name = repeat('a', 61) where name = 'Wool socks' $$,
  '23514', 'name is longer than 60 characters', 'a name over wish_link_name_max_length is refused');
select throws_ok($$ update public.wishlist_items set url = 'https://example.com/' || repeat('a', 1981)
                    where name = 'Wool socks' $$,
  '23514', 'url is longer than 2000 characters', 'a link over wish_link_url_max_length is refused');
select lives_ok($$ update public.wishlist_items set name = repeat('a', 60), url = 'https://example.com/' || repeat('a', 1980)
                    where name = 'Wool socks' $$, 'at the limits both go in');
select throws_ok($$ select 1 from public.wishlist_claims for update $$, '42501', null,
  'nobody writes wishlist_claims from the phone');
select throws_ok($$ insert into public.wishlist_claims (plan_id, item_id, user_id)
                    values (pg_temp.id('a'), pg_temp.wish('Cookbook'), pg_temp.person(2)) $$,
  '42501', null, 'not even a claim of their own');

-- Alex's list as Alex reads it, before anyone claims anything.
select pg_temp.act_as(3);
select set_config('test.alex_before', pg_temp.own_list(), true);
select is((select string_agg(name, ', ' order by position) from public.wishlist_items),
  'Stand mixer, Trail shoes, Cookbook, Film camera, Plant pot', 'Alex reads her five wishes');


-- Friends on plan A (Done when 2) -------------------------------------------------------

select pg_temp.act_as(1);
select is(pg_temp.seen('a'),
  'Stand mixer:open, Trail shoes:open, Cookbook:open, Film camera:open, Plant pot:open',
  'Sam sees Alex''s wishlist on her plan, all open');
select is((select count(*)::int from public.wishlist_items), 0,
  'but cannot read her list straight from the table');
select lives_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Film camera')) $$,
  'Sam claims the Film camera');
select is(pg_temp.seen('a'),
  'Stand mixer:open, Trail shoes:open, Cookbook:open, Film camera:yours, Plant pot:open',
  'and it is his');
select lives_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Film camera')) $$,
  'claiming it again does nothing');
select lives_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Cookbook')) $$,
  'a friend can claim more than one (Decided 5)');
select is((select count(*)::int from public.wishlist_claims), 2,
  'Sam reads his two claims on the open plan, not his one on the closed plan');

select pg_temp.act_as(2);
select is(pg_temp.seen('a'),
  'Stand mixer:open, Trail shoes:open, Cookbook:taken, Film camera:taken, Plant pot:open',
  'Jordan sees them taken');
select is((select array_agg(c) from (
             select jsonb_object_keys(to_jsonb(w)) c from public.plan_wishlist(pg_temp.id('a')) w limit 4) k),
  array['id', 'url', 'name', 'state'], 'and nothing in a row says who took one');
select is((select count(*)::int from public.wishlist_claims), 0, 'nor can he read Sam''s claims');
select throws_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Film camera')) $$,
  'RD089', 'wish_taken', 'Jordan cannot claim one Sam has');
select lives_ok($$ select public.unclaim_wish(pg_temp.id('a'), pg_temp.wish('Film camera')) $$,
  'Undo on Sam''s claim goes through');
select is(pg_temp.seen('a'),
  'Stand mixer:open, Trail shoes:open, Cookbook:taken, Film camera:taken, Plant pot:open',
  'and says nothing: the Film camera is still taken');
select lives_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Stand mixer')) $$,
  'Jordan claims the Stand mixer');
select throws_ok($$ select public.claim_wish(pg_temp.id('a'), gen_random_uuid()) $$,
  'RD088', 'wish_not_found', 'no such wish: wish_not_found');
select throws_ok($$ select public.claim_wish(pg_temp.id('a'),
                      (select id from public.wishlist_items where name = 'Thing 1')) $$,
  'RD088', 'wish_not_found', 'a wish not on Alex''s list: wish_not_found, his own included');
select is((select count(*)::int from public.wishlist_claims where user_id = pg_temp.person(2)), 1,
  'Jordan reads his one claim');

select pg_temp.act_as(1);
select is(pg_temp.seen('a'),
  'Stand mixer:taken, Trail shoes:open, Cookbook:yours, Film camera:yours, Plant pot:open',
  'Jordan''s Undo left Sam''s claim alone (Done when 2: only its claimer undoes it)');
select lives_ok($$ select public.unclaim_wish(pg_temp.id('a'), pg_temp.wish('Cookbook')) $$,
  'Sam undoes the Cookbook');
select is(pg_temp.seen('a'),
  'Stand mixer:taken, Trail shoes:open, Cookbook:open, Film camera:yours, Plant pot:open',
  'and it reads open again');
select lives_ok($$ select public.unclaim_wish(pg_temp.id('a'), pg_temp.wish('Cookbook')) $$,
  'undoing a claim he no longer has does nothing');

select pg_temp.act_as(4);
select is(pg_temp.seen('a'),
  'Stand mixer:taken, Trail shoes:open, Cookbook:open, Film camera:taken, Plant pot:open',
  'Riley sees the two taken');
select is((select count(*)::int from public.wishlist_claims), 0, 'and reads no claim');


-- The birthday person never reads a claim (Builds 5) ---------------------------------------

select pg_temp.act_as(3);
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('a')) $$, 'RD086', 'birthday_plan_not_found',
  'Alex cannot read her own plan''s wishlist');
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('h')) $$, 'RD086', 'birthday_plan_not_found',
  'nor after the day');
select throws_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Trail shoes')) $$,
  'RD086', 'birthday_plan_not_found', 'nor claim on it');
select throws_ok($$ select public.unclaim_wish(pg_temp.id('a'), pg_temp.wish('Film camera')) $$,
  'RD086', 'birthday_plan_not_found', 'nor undo a claim on it');
select is((select count(*)::int from public.wishlist_claims), 0, 'she reads no claim at all');
select is(pg_temp.own_list(), current_setting('test.alex_before'),
  'and her list reads exactly as before anything was claimed (Done when 5)');


-- Outside the group, or outside the plan's days ---------------------------------------------

select pg_temp.act_as(7);
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('a')) $$, 'RD086', 'birthday_plan_not_found',
  'Taylor, not in The Usuals, cannot read plan A''s wishlist');
select throws_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Trail shoes')) $$,
  'RD086', 'birthday_plan_not_found', 'nor claim on it');
select pg_temp.act_as(6);
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('a')) $$, 'RD086', 'birthday_plan_not_found',
  'Morgan, in no group, cannot read it');
select throws_ok($$ select public.claim_wish(pg_temp.id('a'), pg_temp.wish('Trail shoes')) $$,
  'RD086', 'birthday_plan_not_found', 'nor claim on it');

select pg_temp.act_as(1);
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('d')) $$, 'RD086', 'birthday_plan_not_found',
  'a plan not open yet: Sam cannot read its wishlist');
select throws_ok($$ select public.claim_wish(pg_temp.id('d'), pg_temp.wish('Trail shoes')) $$,
  'RD086', 'birthday_plan_not_found', 'nor claim on it');
select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('c')) $$, 'RD086', 'birthday_plan_not_found',
  'a closed plan: nor this');
select throws_ok($$ select public.unclaim_wish(pg_temp.id('c'), pg_temp.wish('Plant pot')) $$,
  'RD086', 'birthday_plan_not_found', 'nor undo his old claim on it');
select is(pg_temp.seen('h'),
  'Stand mixer:open, Trail shoes:open, Cookbook:open, Film camera:open, Plant pot:open',
  'after the day, in its 7 days, Sam still reads it (Decided 6), with only its own claims');
select lives_ok($$ select public.claim_wish(pg_temp.id('h'), pg_temp.wish('Trail shoes')) $$,
  'and can still claim');


-- Another group's plan for the same person (Done when 4) ----------------------------------------

select throws_ok($$ select * from public.plan_wishlist(pg_temp.id('g')) $$, 'RD086', 'birthday_plan_not_found',
  'Sam, not in Book Club, cannot read Alex''s plan there');
select pg_temp.act_as(5);
select is(pg_temp.seen('g'),
  'Stand mixer:open, Trail shoes:open, Cookbook:open, Film camera:open, Plant pot:open',
  'Casey sees every wish open in Book Club''s plan, Sam''s and Jordan''s claims in The Usuals aside');
select lives_ok($$ select public.claim_wish(pg_temp.id('g'), pg_temp.wish('Film camera')) $$,
  'Casey claims the Film camera there too');
select pg_temp.act_as(7);
select is(pg_temp.seen('g'),
  'Stand mixer:open, Trail shoes:open, Cookbook:open, Film camera:taken, Plant pot:open',
  'Taylor sees it taken in Book Club');
select pg_temp.act_as(1);
select is(pg_temp.seen('a'),
  'Stand mixer:taken, Trail shoes:open, Cookbook:open, Film camera:yours, Plant pot:open',
  'and Sam''s claim in The Usuals is still his');


-- Removing, leaving and deleting (Builds 8) -------------------------------------------------------

select pg_temp.act_as(3);
select lives_ok($$ delete from public.wishlist_items where name = 'Film camera' $$,
  'Alex removes the Film camera, claimed in both groups');
reset role;
select is((select count(*)::int from public.wishlist_claims where item_id is not distinct from null
             or not exists (select 1 from public.wishlist_items i where i.id = item_id)), 0,
  'its claims go with it');
set local role authenticated;
select pg_temp.act_as(1);
select is(pg_temp.seen('a'),
  'Stand mixer:taken, Trail shoes:open, Cookbook:open, Plant pot:open',
  'and Sam''s plan shows the four left, with nothing said');

select pg_temp.act_as(2);
select lives_ok($$ select public.leave_group(current_setting('test.usuals')::uuid) $$, 'Jordan leaves The Usuals');
select pg_temp.act_as(1);
select is(pg_temp.seen('a'),
  'Stand mixer:open, Trail shoes:open, Cookbook:open, Plant pot:open',
  'and his claim on the Stand mixer goes: it reads open again');

reset role;
update public.profiles set deleted_at = now() where id = pg_temp.person(1);
select is((select count(*)::int from public.wishlist_claims where user_id = pg_temp.person(1)), 0,
  'a deleted account''s claims go');
update public.profiles set deleted_at = now() where id = pg_temp.person(3);
select is((select count(*)::int from public.wishlist_items where user_id = pg_temp.person(3)), 0,
  'a deleted account''s wishlist goes');
select is((select count(*)::int from public.wishlist_items where user_id = pg_temp.person(2)), 10,
  'and nobody else''s');

select * from finish();
rollback;
