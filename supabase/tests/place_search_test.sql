-- Places piece 1 · Part C: who may look up an address, and how often, as
-- each of the seven test people and signed out
-- (docs/sprints/places-plan.md, amendment 1: places-1, Builds 5, Decided 7
-- and 14, and the server side of Done when 4).
--
-- allow_place_search is the one question the Edge Function place-search
-- asks before it asks Geoapify. It refuses, in this order: RD001 signed
-- out, RD006 not in the group, RD105 no Rounds+, RD047 too many.
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley.  Book Club: Taylor
--   (owner), Casey, Alex.  Morgan: no group.
-- The Usuals has Rounds+ throughout, bought by Sam. Book Club's pass
-- changes as the tests say. now() stands still in this transaction, so a
-- pass's dates are written as so long before or after it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(62);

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

-- Something the setup made, by the name it was kept under.
create function pg_temp.id(name text)
returns uuid
language sql
as $$ select current_setting('test.' || name)::uuid $$;

create function pg_temp.keep(name text, value text)
returns void
language sql
as $$ select set_config('test.' || name, value, true) $$;

-- Gives a group its one pass, a test pass with person n as its buyer: ended
-- (or ending) at so long from now, with grace days and a refund if given.
-- Without ends, the group has no pass at all.
create function pg_temp.pass(
  grp text, n integer default null, ends interval default null,
  grace interval default null, refund interval default null)
returns void
language sql
as $$
  delete from public.group_passes where group_id = pg_temp.id(grp);
  insert into public.group_passes
    (group_id, buyer_id, environment, plan, expires_at, grace_until, renews, revoked_at)
  select pg_temp.id(grp), pg_temp.person(n), 'test', 'yearly',
         now() + ends, now() + grace, false, now() + refund
   where ends is not null;
$$;

-- What person n's asking for a group comes to: allowed, or the error's code
-- and words, with its detail when it has one.
create function pg_temp.answer(n integer, grp text)
returns text
language plpgsql
as $$
declare
  detail text;
begin
  perform pg_temp.act_as(n);
  perform public.allow_place_search(pg_temp.id(grp));
  return 'allowed';
exception when others then
  get stacked diagnostics detail = pg_exception_detail;
  return sqlstate || ' ' || sqlerrm || case when detail <> '' then ' (' || detail || ')' else '' end;
end;
$$;

-- The same for each of the seven test people, in order.
create function pg_temp.answers(grp text)
returns text
language sql
as $$
  select string_agg(n || ' ' || pg_temp.answer(n, grp), ', ' order by n)
    from generate_series(1, 7) n
$$;

-- How many lookups person n has counted.
create function pg_temp.counted(n integer)
returns integer
language sql
as $$
  select count(*)::integer from public.rate_counts r
   where r.kind = 'place_searches' and r.user_id = pg_temp.person(n)
$$;

grant execute on all functions in schema pg_temp to anon, authenticated, service_role;

set local role authenticated;
do $$
declare
  i integer;
begin
  perform pg_temp.act_as(1);
  perform pg_temp.keep('usuals', public.start_group('The Usuals')::text);
  perform pg_temp.keep('usuals_code',
    (select g.code from public.group_invite(pg_temp.id('usuals')) g));
  foreach i in array array[2, 3, 4] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.usuals_code'));
  end loop;
  perform pg_temp.act_as(7);
  perform pg_temp.keep('book_club', public.start_group('Book Club')::text);
  perform pg_temp.keep('book_club_code',
    (select g.code from public.group_invite(pg_temp.id('book_club')) g));
  foreach i in array array[5, 3] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.book_club_code'));
  end loop;
  perform pg_temp.keep('nowhere', gen_random_uuid()::text);
end $$;
reset role;

-- The test switch is what lets a test pass count.
update public.app_config set value = 'true' where key = 'plus_test_switch';
select pg_temp.pass('usuals', 1, interval '30 days');
select pg_temp.pass('book_club', 7, interval '30 days');
delete from public.rate_counts;

-- 1 to 8: what the migration made ------------------------------------------------

select is(
  (select value from public.app_config where key = 'rate_place_searches_max_count'),
  '100'::jsonb, 'a person makes 100 lookups');
select is(
  (select value from public.app_config where key = 'rate_window_minutes'),
  '60'::jsonb, 'an hour');
select matches(obj_description('public.app_config'::regclass),
  'rate_place_searches_max_count \(the most address lookups one person makes in rate_window_minutes, places-1\).* Readable without signing in\.$',
  'app_config''s comment lists the new key, before its last sentence');
select matches(obj_description('public.app_config'::regclass),
  'search_results_max_count.*plus_slots.*rate_photos_max_count.*push_buttons_min_app_version',
  'and still lists the keys of the parts before it');
select ok(
  not has_function_privilege('anon', 'public.allow_place_search(uuid)', 'execute')
  and not has_function_privilege('public', 'public.allow_place_search(uuid)', 'execute')
  and has_function_privilege('authenticated', 'public.allow_place_search(uuid)', 'execute'),
  'signed in may call allow_place_search; signed out may not');
select is(
  (select p.prosecdef and p.proconfig = array['search_path=pg_catalog, pg_temp']
     from pg_proc p where p.oid = 'public.allow_place_search(uuid)'::regprocedure),
  true, 'it runs as its owner, and its one setting is its search_path');
select matches(obj_description('public.allow_place_search(uuid)'::regprocedure, 'pg_proc'),
  'RD001 not_signed_in, RD006 not_a_member .*, RD105 plus_only .*, RD047 too_many_writes',
  'its comment lists its refusals in their order');
select ok(
  not has_function_privilege('authenticated', 'public.check_rate(text)', 'execute')
  and not has_function_privilege('anon', 'public.check_rate(text)', 'execute'),
  'check_rate is still nobody''s to call from the app');

-- 9 to 15: who is refused, in order ---------------------------------------------

set local role anon;
select throws_ok(
  $$ select public.allow_place_search(pg_temp.id('usuals')) $$,
  '42501', null, 'signed out: refused outright');
reset role;
set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.allow_place_search(pg_temp.id('usuals')) $$,
  'RD001', 'not_signed_in', 'no signed-in person: RD001');
select throws_ok(
  $$ select public.allow_place_search(pg_temp.id('nowhere')) $$,
  'RD001', 'not_signed_in', 'RD001 comes first, whatever the group');
select is(pg_temp.answer(6, 'usuals'), 'RD006 not_a_member', 'Morgan, in no group: RD006');
select is(pg_temp.answer(5, 'usuals'), 'RD006 not_a_member', 'Casey, in another group: RD006');
select is(pg_temp.answer(1, 'nowhere'), 'RD006 not_a_member', 'no such group: RD006, the same answer');
select throws_ok(
  $$ select set_config('request.jwt.claims',
              '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true),
            public.allow_place_search(null) $$,
  'RD006', 'not_a_member', 'no group named: RD006');

-- 16 to 22: a group with Rounds+ ------------------------------------------------

select is(pg_temp.answers('usuals'),
  '1 allowed, 2 allowed, 3 allowed, 4 allowed, 5 RD006 not_a_member, 6 RD006 not_a_member, '
    || '7 RD006 not_a_member',
  'all seven: The Usuals'' four are allowed, everyone else hears RD006');
select is(pg_temp.answers('book_club'),
  '1 RD006 not_a_member, 2 RD006 not_a_member, 3 allowed, 4 RD006 not_a_member, 5 allowed, '
    || '6 RD006 not_a_member, 7 allowed',
  'and Book Club''s three');
do $$ begin perform pg_temp.act_as(2); end $$;
select is(
  public.allow_place_search(pg_temp.id('usuals')),
  '{"place_name_max_length": 60, "address_max_length": 200}'::jsonb,
  'it answers with the two lengths a result is cut to');
reset role;
select is(
  (select array_agg(value order by key) from public.app_config
    where key in ('address_max_length', 'place_name_max_length')),
  array['200'::jsonb, '60'::jsonb], 'which are app_config''s own');
select is(
  (select array[pg_temp.counted(1), pg_temp.counted(2), pg_temp.counted(3), pg_temp.counted(4),
                pg_temp.counted(5), pg_temp.counted(6), pg_temp.counted(7)]),
  array[1, 2, 2, 1, 1, 0, 1],
  'each allowed lookup is counted once, and a refused one never');
select is(
  (select count(*)::integer from public.rate_counts
    where kind = 'place_searches' and (user_id is null or address_hash is not null)),
  0, 'counted by person, with no address');
select is(
  (select array_agg(a.attname::text order by a.attnum) from pg_attribute a
    where a.attrelid = 'public.rate_counts'::regclass and a.attnum > 0 and not a.attisdropped),
  array['id', 'kind', 'user_id', 'address_hash', 'counted_at'],
  'and a count holds nothing of what was searched: it has nowhere to put it');

-- 23 to 31: a free group --------------------------------------------------------

select pg_temp.pass('book_club');
delete from public.rate_counts;
set local role authenticated;
select is(public.group_has_plus(pg_temp.id('book_club')), false, 'Book Club has no pass now');
select is(pg_temp.answer(7, 'book_club'), 'RD105 plus_only', 'free: Taylor, its owner, is refused with RD105');
select is(pg_temp.answer(5, 'book_club'), 'RD105 plus_only', 'and Casey');
select is(pg_temp.answer(3, 'book_club'), 'RD105 plus_only', 'and Alex, though his other group has Rounds+');
select is(pg_temp.answer(3, 'usuals'), 'allowed', 'Alex still looks up for The Usuals, which has it');
select is(pg_temp.answers('book_club'),
  '1 RD006 not_a_member, 2 RD006 not_a_member, 3 RD105 plus_only, 4 RD006 not_a_member, '
    || '5 RD105 plus_only, 6 RD006 not_a_member, 7 RD105 plus_only',
  'all seven: its members hear RD105, everyone else RD006, so this function tells an outsider nothing of its pass');
select throws_ok(
  $$ select set_config('request.jwt.claims', '{"role": "authenticated"}', true),
            public.allow_place_search(pg_temp.id('book_club')) $$,
  'RD001', 'not_signed_in', 'no signed-in person: RD001 first');
set local role anon;
select throws_ok(
  $$ select public.allow_place_search(pg_temp.id('book_club')) $$,
  '42501', null, 'signed out: refused outright');
reset role;
select is(pg_temp.counted(7) + pg_temp.counted(5), 0, 'a refusal for Rounds+ counts nothing');

-- 32 to 43: when Rounds+ comes and goes ------------------------------------------

select pg_temp.pass('book_club', 5, interval '30 days');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club'), 'allowed', 'Book Club gets Rounds+: allowed at once');
reset role;
select pg_temp.pass('book_club', 5, interval '-1 day', interval '15 days');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club'), 'allowed', 'ended, in Apple''s days of grace: still allowed');
select is(pg_temp.answer(5, 'book_club'), 'allowed', 'for its buyer too');
reset role;
select pg_temp.pass('book_club', 5, interval '-20 days', interval '-4 days');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club'), 'RD105 plus_only', 'past its days of grace: refused');
reset role;
select pg_temp.pass('book_club', 5, interval '-1 day');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club'), 'RD105 plus_only', 'ended a day ago with no grace: refused');
select is(pg_temp.answer(3, 'book_club'), 'RD105 plus_only', 'for every member');
reset role;
select pg_temp.pass('book_club', 5, interval '-1 second');
set local role authenticated;
select is(pg_temp.answer(5, 'book_club'), 'RD105 plus_only', 'a second ago: refused');
reset role;
select pg_temp.pass('book_club', 5, interval '1 second');
set local role authenticated;
select is(pg_temp.answer(5, 'book_club'), 'allowed', 'a second to go: allowed');
reset role;
select pg_temp.pass('book_club', 5, interval '30 days', null, interval '-1 hour');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club'), 'RD105 plus_only', 'refunded: refused, though its date is ahead');
reset role;
select pg_temp.pass('book_club', 5, interval '-1 day', interval '15 days');
update public.group_passes set buyer_id = null where group_id = pg_temp.id('book_club');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club'), 'RD105 plus_only',
  'the buyer''s account is gone in the days of grace: they end, and search with them');
reset role;
select pg_temp.pass('usuals', 1, interval '30 days');
select pg_temp.pass('book_club');
set local role authenticated;
select is(pg_temp.answer(7, 'book_club'), 'RD105 plus_only', 'another group''s pass is never Book Club''s');
select is(pg_temp.answer(2, 'usuals'), 'allowed', 'The Usuals is untouched');
reset role;

-- 44 to 47: someone who left ------------------------------------------------------

select pg_temp.pass('book_club', 7, interval '30 days');
set local role authenticated;
do $$ begin
  perform pg_temp.act_as(4);
  perform public.leave_group(pg_temp.id('usuals'));
  perform pg_temp.act_as(5);
  perform public.leave_group(pg_temp.id('book_club'));
end $$;
select is(pg_temp.answer(4, 'usuals'), 'RD006 not_a_member', 'Riley left The Usuals: RD006');
select is(pg_temp.answer(5, 'book_club'), 'RD006 not_a_member', 'Casey left Book Club: RD006');
select is(pg_temp.answer(1, 'usuals'), 'allowed', 'the others are still allowed');
reset role;
select pg_temp.pass('book_club');
set local role authenticated;
select is(pg_temp.answer(5, 'book_club'), 'RD006 not_a_member',
  'and Casey, gone, hears RD006 whatever Book Club''s pass is');
reset role;

-- 48 to 59: too many -------------------------------------------------------------

select pg_temp.pass('book_club', 7, interval '30 days');
delete from public.rate_counts;
update public.app_config set value = '3' where key = 'rate_place_searches_max_count';
set local role authenticated;
select is(
  pg_temp.answer(3, 'usuals') || ', ' || pg_temp.answer(3, 'book_club') || ', ' || pg_temp.answer(3, 'usuals'),
  'allowed, allowed, allowed', 'Alex''s three lookups, across his two groups');
select is(pg_temp.answer(3, 'usuals'), 'RD047 too_many_writes (place_searches)',
  'the fourth is refused with RD047, and its detail names the kind');
select is(pg_temp.answer(3, 'book_club'), 'RD047 too_many_writes (place_searches)',
  'in his other group too: the limit is the person''s');
select is(pg_temp.answer(1, 'usuals'), 'allowed', 'Sam, in the same group, is untouched');
reset role;
select is(pg_temp.counted(3), 3, 'a refused lookup isn''t counted');
set local role authenticated;
select is(pg_temp.answer(3, 'nowhere'), 'RD006 not_a_member', 'over the limit, a group he isn''t in is still RD006');
reset role;
select pg_temp.pass('book_club');
set local role authenticated;
select is(pg_temp.answer(3, 'book_club'), 'RD105 plus_only', 'and a free group still RD105: RD047 comes last');
do $$ begin
  perform pg_temp.act_as(3);
  perform public.send_group_message(pg_temp.id('usuals'), gen_random_uuid(), 'where are we going');
end $$;
select is(
  (select count(*)::integer from public.group_messages where group_id = pg_temp.id('usuals')),
  1, 'over the lookup limit he can still write: each kind is counted apart');
reset role;
-- The oldest of his three leaves the hour.
update public.rate_counts set counted_at = now() - interval '61 minutes'
 where id = (select id from public.rate_counts
              where kind = 'place_searches' and user_id = pg_temp.person(3)
              order by counted_at, id limit 1);
set local role authenticated;
select is(pg_temp.answer(3, 'usuals'), 'allowed', 'an hour on, he is allowed again');
reset role;
select is(pg_temp.counted(3), 3, 'and the count that left the hour is deleted');
select throws_ok(
  $$ insert into public.rate_counts (kind, user_id) values ('place_search', pg_temp.person(1)) $$,
  '23514', null, 'rate_counts takes only the kinds it knows');
select throws_ok(
  $$ select public.check_rate('place_search') $$,
  'P0001', 'check_rate has no limit for kind place_search', 'and check_rate too');

-- 60 to 62: nothing reaches it through the API -----------------------------------

set local role authenticated;
do $$ begin perform pg_temp.act_as(3); end $$;
select throws_ok(
  $$ select count(*) from public.rate_counts $$,
  '42501', null, 'nobody reads the counts through the API');
select throws_ok(
  $$ select public.check_rate('place_searches') $$,
  '42501', null, 'or counts a lookup without being asked the questions first');
reset role;
set local role service_role;
set local request.jwt.claims to '{"role": "service_role"}';
select throws_ok(
  $$ select public.allow_place_search(pg_temp.id('usuals')) $$,
  'RD001', 'not_signed_in', 'with no person behind the call, even the server''s own key hears RD001');
reset role;

select * from finish();
rollback;
