-- Removes the test people from a project. FOR THE LIVE PROJECT, before
-- friends get a build (Caleb, Dec 9). Never run it on the local stack,
-- where the tests and "Sign in as" need them.
--
-- Run it once in the Supabase dashboard's SQL editor for the live project.
-- It is data, not a migration. All or nothing: any refusal changes nothing.
--
-- Who counts as a test person: an account whose id starts with the seed's
-- 00000000-0000-4000-8000- and whose email ends in @example.test. That is
-- the seven in supabase/seed.sql, and the crew cases if they were loaded.
-- Apple's App Review account and its demo friends (scripts/review/
-- reviewer_demo.sql, ids de3f...) are not test people and are untouched.
--
-- How: first the groups the test people own go, with everything in them,
-- as Delete account does for a group whose owner is its last member:
-- costs first, then the group. (Test people own groups the others are in,
-- so no owner could be deleted while the rest remain.) Then each test
-- person is deleted exactly as Delete account in the app does it, by
-- public.delete_account() run as them: in a group they shared with real
-- people they leave, as the app would.
--
-- The guard: it refuses if a group owned by a test person has an active
-- member who isn't one. Hand that group to its real member in the app
-- first (Manage group, Make owner), then run this again.
--
-- Storage isn't touched: the dashboard won't let SQL delete files. The
-- last result counts the files the test people uploaded; delete them in
-- Storage if it isn't 0.

begin;

do $$
declare
  test_people uuid[];
  stuck text;
  person uuid;
  removed integer := 0;
begin
  select coalesce(array_agg(u.id order by u.id), '{}') into test_people
    from auth.users u
   where u.id::text like '00000000-0000-4000-8000-%'
     and lower(u.email) like '%@example.test';

  if cardinality(test_people) = 0 then
    raise notice 'No test people here: nothing to do.';
    return;
  end if;

  select string_agg(format('%s (owned by %s)', g.name, u.email), ', ')
    into stuck
    from public.groups g
    join auth.users u on u.id = g.owner_id
   where g.owner_id = any(test_people)
     and exists (
           select 1 from public.memberships m
            where m.group_id = g.id
              and m.left_at is null
              and m.user_id <> all(test_people));
  if stuck is not null then
    raise exception 'These groups have real members; make one of them the owner first: %', stuck;
  end if;

  -- Their groups, as delete_account() deletes a group with no one else
  -- in it: costs first, so the unpaid-share guard lets the events go.
  delete from public.expenses x
   using public.events e, public.groups g
   where x.event_id = e.id
     and e.group_id = g.id
     and g.owner_id = any(test_people);
  delete from public.groups g where g.owner_id = any(test_people);

  -- Then each of them, as Delete account does it.
  foreach person in array test_people loop
    perform set_config('request.jwt.claims',
      json_build_object('sub', person, 'role', 'authenticated')::text, true);
    perform public.delete_account();
    removed := removed + 1;
  end loop;

  perform set_config('request.jwt.claims', '', true);

  if removed <> cardinality(test_people) then
    raise exception 'Removed % of % test people; nothing was changed.', removed, cardinality(test_people);
  end if;
  raise notice 'Removed % test people.', removed;
end;
$$;

-- What is left: all three should be 0, except files, which Storage deletes.
select
  (select count(*) from auth.users u
    where u.id::text like '00000000-0000-4000-8000-%'
      and lower(u.email) like '%@example.test') as test_accounts_left,
  (select count(*) from public.groups g
    where g.owner_id::text like '00000000-0000-4000-8000-%') as their_groups_left,
  (select count(*) from public.memberships m
    where m.user_id::text like '00000000-0000-4000-8000-%'
      and m.left_at is null) as their_memberships_left,
  (select count(*) from storage.objects o
    where o.owner::text like '00000000-0000-4000-8000-%'
       or o.owner_id like '00000000-0000-4000-8000-%') as their_files_in_storage;

commit;
