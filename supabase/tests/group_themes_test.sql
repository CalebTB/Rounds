-- Themes piece 1 · Part C: who reads a group's theme and who may pick it, as
-- each of the seven test people and signed out
-- (docs/sprints/themes-plan.md, Builds 4 and 5 and Done when 6).
--
-- set_group_theme refuses, in this order: RD001 signed out, RD006 not in
-- the group, RD021 not its owner, RD105 no Rounds+, then a theme that isn't
-- one of the five.
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley.  Book Club: Taylor
--   (owner), Casey, Alex.  Morgan: no group.
-- The Usuals has Rounds+ and Book Club doesn't, until a test says so. now()
-- stands still in this transaction, so a pass's dates are written as so
-- long before or after it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(47);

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

create function pg_temp.keep(name text, value text)
returns void
language sql
as $$ select set_config('test.' || name, value, true) $$;

-- Gives a group its one pass, a test pass bought by person n: ended (or
-- ending) at so long from now, with grace days and a refund if given.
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

-- What person n's picking a theme comes to, as the phone's role: picked, or
-- the error's code and words.
create function pg_temp.pick(n integer, grp text, theme text)
returns text
language plpgsql
as $$
declare
  answer text := 'picked';
begin
  perform pg_temp.act_as(n);
  set local role authenticated;
  begin
    perform public.set_group_theme(pg_temp.id(grp), theme);
  exception when others then
    answer := sqlstate || ' ' || sqlerrm;
  end;
  reset role;
  return answer;
end;
$$;

-- The same for each of the seven test people, in order.
create function pg_temp.picks(grp text, theme text)
returns text
language sql
as $$
  select string_agg(n || ' ' || pg_temp.pick(n, grp, theme), ', ' order by n)
    from generate_series(1, 7) n
$$;

-- The themes person n's phone reads, in the groups' order of name.
create function pg_temp.reads(n integer)
returns text
language plpgsql
as $$
declare
  answer text;
begin
  perform pg_temp.act_as(n);
  set local role authenticated;
  select coalesce(string_agg(t.theme, ', ' order by t.theme), 'none') into answer
    from public.group_themes t;
  reset role;
  return answer;
end;
$$;

-- What a group is kept as: its theme, and whose pick it was.
create function pg_temp.kept(grp text)
returns text
language sql
as $$
  select coalesce(
    (select t.theme || ' by ' || coalesce(p.display_name, 'nobody')
       from public.group_themes t
       left join public.profiles p on p.id = t.picked_by
      where t.group_id = pg_temp.id(grp)), 'no row')
$$;

-- A statement run straight at the table by person n's phone: done, or the
-- error's code.
create function pg_temp.straight(n integer, statement text)
returns text
language plpgsql
as $$
declare
  answer text := 'done';
begin
  perform pg_temp.act_as(n);
  set local role authenticated;
  begin
    execute statement;
  exception when others then
    answer := sqlstate;
  end;
  reset role;
  return answer;
end;
$$;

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

-- What the phone may touch ------------------------------------------------------

select ok((select relrowsecurity from pg_class where oid = 'public.group_themes'::regclass),
  'group_themes has row-level security on');
select policies_are('public', 'group_themes', array['Members read their group''s theme'],
  'group_themes has one policy: members read');
select table_privs_are('public', 'group_themes', 'authenticated', array['SELECT'],
  'signed in: may only read group_themes');
select table_privs_are('public', 'group_themes', 'anon', array[]::text[],
  'signed out: may not touch group_themes');
select function_privs_are('public', 'set_group_theme', array['uuid', 'text'], 'authenticated', array['EXECUTE'],
  'signed in: may call set_group_theme');
select function_privs_are('public', 'set_group_theme', array['uuid', 'text'], 'anon', array[]::text[],
  'signed out: may not call set_group_theme');
select is(
  (select p.proconfig::text from pg_proc p
    where p.oid = 'public.set_group_theme(uuid, text)'::regprocedure),
  '{"search_path=pg_catalog, pg_temp"}',
  'set_group_theme looks names up in pg_catalog, and in the caller''s temp schema last');
select is(
  (select count(*)::int from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'group_themes'),
  1, 'group_themes is sent live, so a member''s phone hears a pick');

-- Who may pick, with Rounds+ ---------------------------------------------------

select is(pg_temp.kept('usuals'), 'no row', 'a group nobody has picked for has no row');
select is(pg_temp.picks('usuals', 'ocean'),
  '1 picked, 2 RD021 not_owner, 3 RD021 not_owner, 4 RD021 not_owner, 5 RD006 not_a_member, 6 RD006 not_a_member, 7 RD006 not_a_member',
  'only the owner picks: a member is refused, and someone outside learns nothing');
select is(pg_temp.kept('usuals'), 'ocean by Sam', 'the pick is kept, with whose it was');
select is(pg_temp.pick(1, 'nowhere', 'ocean'), 'RD006 not_a_member', 'no such group reads as not in it');
select set_config('request.jwt.claims', '', true);
select throws_ok($$ select public.set_group_theme(pg_temp.id('usuals'), 'forest') $$,
  'RD001', 'not_signed_in', 'with nobody signed in it is refused');

-- Who reads it ------------------------------------------------------------------

select is(pg_temp.reads(1), 'ocean', 'Sam, the owner, reads it');
select is(pg_temp.reads(2), 'ocean', 'Jordan, a member, reads it');
select is(pg_temp.reads(3), 'ocean', 'Alex, in both groups, reads it');
select is(pg_temp.reads(4), 'ocean', 'Riley, a member, reads it');
select is(pg_temp.reads(5), 'none', 'Casey, in another group, reads nothing');
select is(pg_temp.reads(6), 'none', 'Morgan, in no group, reads nothing');
select is(pg_temp.reads(7), 'none', 'Taylor, another group''s owner, reads nothing');

-- Nobody writes it but through the function --------------------------------------

select is(pg_temp.straight(1, format(
    'insert into public.group_themes (group_id, theme) values (%L, ''mono'')', pg_temp.id('book_club'))),
  '42501', 'no one inserts a row from the phone');
select is(pg_temp.straight(1, 'update public.group_themes set theme = ''mono'''),
  '42501', 'the owner can''t change the row straight');
select is(pg_temp.straight(1, 'delete from public.group_themes'),
  '42501', 'the owner can''t delete the row straight');

-- What can be picked --------------------------------------------------------------

select is(pg_temp.pick(1, 'usuals', 'forest'), 'picked', 'Forest can be picked');
select is(pg_temp.pick(1, 'usuals', 'sunset'), 'picked', 'Sunset can be picked');
select is(pg_temp.pick(1, 'usuals', 'mono'), 'picked', 'Mono can be picked');
select is(pg_temp.pick(1, 'usuals', 'original'), 'picked', 'the original look can be picked');
select is(pg_temp.kept('usuals'), 'original by Sam',
  'picking the original look keeps the row, so other phones hear it');
select matches(pg_temp.pick(1, 'usuals', 'christmas'), '^23514 .*group_themes_theme_known',
  'a theme that isn''t one of the five is refused');
select matches(pg_temp.pick(1, 'usuals', 'Ocean'), '^23514 ', 'a theme is its id, not its name');
select matches(pg_temp.pick(1, 'usuals', null), '^23502 ', 'no theme is refused');
select is(pg_temp.kept('usuals'), 'original by Sam', 'a refused pick changes nothing');

-- Picking the one on now writes nothing: the row is the same version.
select pg_temp.pick(1, 'usuals', 'ocean');
update public.group_themes set picked_at = now() - interval '3 days'
 where group_id = pg_temp.id('usuals');
select is(pg_temp.pick(1, 'usuals', 'ocean'), 'picked', 'picking the one on now succeeds');
select is((select picked_at from public.group_themes where group_id = pg_temp.id('usuals')),
  now() - interval '3 days', 'and writes nothing, so no phone hears of it');

-- Without Rounds+ ------------------------------------------------------------------

select is(pg_temp.picks('book_club', 'ocean'),
  '1 RD006 not_a_member, 2 RD006 not_a_member, 3 RD021 not_owner, 4 RD006 not_a_member, 5 RD021 not_owner, 6 RD006 not_a_member, 7 RD105 plus_only',
  'Done when 6: a free group can''t set a theme, and its owner is told why');
select is(pg_temp.kept('book_club'), 'no row', 'and nothing is kept for it');
select is(pg_temp.pick(7, 'book_club', 'original'), 'RD105 plus_only',
  'not even the original look');
select pg_temp.pass('usuals', 1, interval '-1 minute');
select is(pg_temp.pick(1, 'usuals', 'forest'), 'RD105 plus_only', 'once Rounds+ has ended the owner can''t change it');
select is(pg_temp.kept('usuals'), 'ocean by Sam', 'and the pick is kept');
select pg_temp.pass('usuals', 1, interval '30 days', null, interval '-1 minute');
select is(pg_temp.pick(1, 'usuals', 'forest'), 'RD105 plus_only', 'nor after a refund');
select pg_temp.pass('usuals', 1, interval '-1 day', interval '5 days');
select is(pg_temp.pick(1, 'usuals', 'forest'), 'picked', 'in Apple''s days of grace the owner can');

-- When the group changes hands, and goes ---------------------------------------------

select pg_temp.pass('usuals', 1, interval '30 days');
select pg_temp.act_as(1);
select lives_ok(format('select public.transfer_ownership(%L, %L)', pg_temp.id('usuals'), pg_temp.person(2)),
  'Sam hands the group to Jordan');
select is(pg_temp.pick(1, 'usuals', 'mono') || ', ' || pg_temp.pick(2, 'usuals', 'mono'),
  'RD021 not_owner, picked', 'then Jordan picks, and Sam can''t');
select is(pg_temp.kept('usuals'), 'mono by Jordan', 'and the pick is Jordan''s');
select pg_temp.act_as(4);
select lives_ok(format('select public.leave_group(%L)', pg_temp.id('usuals')), 'Riley leaves');
select is(pg_temp.reads(4), 'none', 'and no longer reads the theme');
delete from public.groups where id = pg_temp.id('usuals');
select is(pg_temp.kept('usuals'), 'no row', 'a deleted group''s theme goes with it');

select * from finish();
rollback;
