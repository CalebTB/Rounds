-- The group album's read (photos-1, Part A): photo_album gives each member
-- the events they can open, newest first, with the photos they see
-- (docs/sprints/photos-plan.md, photos-1 Builds 6, Done when 2 and 4).
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley. Sam is in Book Club too.
--     Dinner  last week, 8 photos: 7 of Jordan's, 1 of Sam's
--     Cabin   next month, 1 photo of Sam's
--     Hike    a day with no time, tomorrow, for the circle Alex and Riley,
--             1 of Alex's
--     Poll    its day still being picked, 1 of Jordan's, today
--     Quiet   no photos, bar one still uploading
--   Book Club: Taylor, Sam.  Chapter one, 1 of Taylor's
begin;
create extension if not exists pgtap with schema extensions;
select plan(24);

insert into public.profiles (id, display_name, birth_month, birth_day)
select format('00000000-0000-4000-8000-%s', lpad(p.n::text, 12, '0'))::uuid, p.name, 7, p.n
  from (values (1, 'Sam'), (2, 'Jordan'), (3, 'Alex'), (4, 'Riley'), (7, 'Taylor')) as p(n, name);

create function pg_temp.person(n integer) returns uuid language sql immutable
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.photo(n integer) returns uuid language sql immutable
as $$ select format('10000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.id(name text) returns uuid language sql
as $$ select current_setting('test.' || name)::uuid $$;
create function pg_temp.act_as(n integer) returns void language sql
as $$
  select set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.person(n)), true);
$$;
create function pg_temp.titles() returns text language sql
as $$
  select coalesce(string_agg(a.title || ' ' || a.photo_count, ', ' order by a.place), '')
    from (select title, photo_count, row_number() over () as place
            from public.photo_album(pg_temp.id('usuals'))) a;
$$;

set local role authenticated;
do $$
declare
  i integer;
begin
  perform pg_temp.act_as(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select g.code from public.group_invite(pg_temp.id('usuals')) g), true);
  foreach i in array array[2, 3, 4] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.code'));
  end loop;
  perform pg_temp.act_as(3);
  perform set_config('test.climbers', public.create_circle(
    pg_temp.id('usuals'), 'Climbers', array[pg_temp.person(4)])::text, true);
  perform pg_temp.act_as(7);
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.code',
    (select g.code from public.group_invite(pg_temp.id('book_club')) g), true);
  perform pg_temp.act_as(1);
  perform public.join_group(current_setting('test.code'));
end;
$$;
reset role;

do $$
begin
  perform set_config('test.' || e.name, gen_random_uuid()::text, true)
     from (values ('dinner'), ('cabin'), ('hike'), ('poll'), ('quiet'), ('chapter_one')) as e(name);
end;
$$;
insert into public.events (id, group_id, creator_id, title, starts_at) values
  (pg_temp.id('dinner'), pg_temp.id('usuals'), pg_temp.person(2), 'Dinner', now() - interval '7 days'),
  (pg_temp.id('cabin'), pg_temp.id('usuals'), pg_temp.person(1), 'Cabin', now() + interval '30 days'),
  (pg_temp.id('quiet'), pg_temp.id('usuals'), pg_temp.person(1), 'Quiet', now() - interval '1 day'),
  (pg_temp.id('chapter_one'), pg_temp.id('book_club'), pg_temp.person(7), 'Chapter one', now());
insert into public.events (id, group_id, creator_id, title, starts_on, circle_id) values
  (pg_temp.id('hike'), pg_temp.id('usuals'), pg_temp.person(3), 'Hike', current_date + 2, pg_temp.id('climbers'));
insert into public.events (id, group_id, creator_id, title, status) values
  (pg_temp.id('poll'), pg_temp.id('usuals'), pg_temp.person(2), 'Poll', 'polling');

insert into public.event_photos (id, event_id, user_id, width, height, uploaded_at)
select pg_temp.photo(n), pg_temp.id('dinner'), pg_temp.person(case n when 8 then 1 else 2 end),
       2048, 1536, now() - make_interval(hours => 20 - n)
  from generate_series(1, 8) as n;
insert into public.event_photos (id, event_id, user_id, width, height, uploaded_at) values
  (pg_temp.photo(9), pg_temp.id('cabin'), pg_temp.person(1), 1536, 2048, now()),
  (pg_temp.photo(10), pg_temp.id('hike'), pg_temp.person(3), 2048, 1536, now()),
  (pg_temp.photo(11), pg_temp.id('poll'), pg_temp.person(2), 2048, 1536, now()),
  (pg_temp.photo(12), pg_temp.id('quiet'), pg_temp.person(1), 2048, 1536, null),
  (pg_temp.photo(13), pg_temp.id('chapter_one'), pg_temp.person(7), 2048, 1536, now());

select ok(has_function_privilege('authenticated', 'public.photo_album(uuid)', 'execute')
      and not has_function_privilege('anon', 'public.photo_album(uuid)', 'execute'),
  'photo_album runs for anyone signed in and nobody signed out');
select ok((select not prosecdef and proconfig = array['search_path=pg_catalog, pg_temp']
             from pg_proc where oid = 'public.photo_album(uuid)'::regprocedure),
  'as the caller, with its search_path set');

set local role authenticated;
select pg_temp.act_as(4);
select is(pg_temp.titles(), 'Cabin 1, Hike 1, Poll 1, Dinner 8',
  'newest event first; a poll by its newest photo; nothing for an event with no photos');
select is((select starts_on from public.photo_album(pg_temp.id('usuals')) where title = 'Hike'),
  current_date + 2, 'a day with no time comes as a day');
select is((select starts_at from public.photo_album(pg_temp.id('usuals')) where title = 'Poll'),
  null::timestamptz, 'a poll has no date');
select is(
  (select array_agg((p ->> 'id')::uuid order by o)
     from public.photo_album(pg_temp.id('usuals')) a,
          jsonb_array_elements(a.photos) with ordinality as j(p, o)
    where a.title = 'Dinner'),
  array[pg_temp.photo(8), pg_temp.photo(7), pg_temp.photo(6), pg_temp.photo(5), pg_temp.photo(4), pg_temp.photo(3)],
  'the six newest of an event, newest first');
select is(
  (select a.photos -> 0 from public.photo_album(pg_temp.id('usuals')) a where a.title = 'Cabin') - 'uploaded_at',
  jsonb_build_object('id', pg_temp.photo(9), 'user_id', pg_temp.person(1),
                     'width', 1536, 'height', 2048, 'is_cover', false),
  'each with what a tile needs');

select pg_temp.act_as(1);
select is(pg_temp.titles(), 'Cabin 1, Poll 1, Dinner 8',
  'someone outside a circle doesn''t find its event; nor their own photo still uploading');
select is((select string_agg(title, ',') from public.photo_album(pg_temp.id('book_club'))), 'Chapter one',
  'and each group has its own album');

select pg_temp.act_as(4);
do $$ begin perform public.report_event_photo(pg_temp.photo(8)); end $$;
do $$ begin perform public.report_event_photo(pg_temp.photo(9)); end $$;
select is(pg_temp.titles(), 'Hike 1, Poll 1, Dinner 7',
  'a reported photo leaves the reporter''s album, and an event with it when it was the only one');
select is(
  (select a.photos -> 0 ->> 'id' from public.photo_album(pg_temp.id('usuals')) a where a.title = 'Dinner'),
  pg_temp.photo(7)::text, 'the next one takes its place');
select pg_temp.act_as(3);
select is(pg_temp.titles(), 'Cabin 1, Hike 1, Poll 1, Dinner 8', 'nobody else''s');

insert into public.blocks (blocker_id, blocked_id) values (pg_temp.person(3), pg_temp.person(2));
select is(pg_temp.titles(), 'Cabin 1, Hike 1, Dinner 1', 'nor a blocked person''s photos, for who blocked them');

select pg_temp.act_as(7);
select is(pg_temp.titles(), '', 'nobody outside the group gets any of it');
select set_config('request.jwt.claims', '', true);
select is(pg_temp.titles(), '', 'nor does a call with nobody signed in');

select pg_temp.act_as(2);
do $$ begin perform public.leave_group(pg_temp.id('usuals')); end $$;
select is(pg_temp.titles(), '', 'nor someone who left');
select pg_temp.act_as(1);
select is(pg_temp.titles(), 'Cabin 1, Poll 1, Dinner 8', 'whose photos stay (Decided 5)');
reset role;

update public.events set status = 'cancelled', cancelled_at = now() where id = pg_temp.id('cabin');
set local role authenticated;
select is(pg_temp.titles(), 'Cabin 1, Poll 1, Dinner 8', 'a cancelled event keeps its photos');
select is((select count(*)::int from public.photo_album(null)), 0, 'no group is no album');
reset role;

-- A cover added without Rounds+ is no album (photos-2, Part C; Decided 10 and 16).
insert into public.event_photos (id, event_id, user_id, width, height, uploaded_at, for_cover, free, is_cover) values
  (pg_temp.photo(20), pg_temp.id('quiet'), pg_temp.person(1), 2048, 1536, now(), true, true, true);
update public.app_config set value = 'true' where key = 'plus_test_switch';
set local role authenticated;
select is(pg_temp.titles(), 'Cabin 1, Poll 1, Dinner 8', 'a free group''s cover gives it no album');
select is((select count(*)::int from public.event_photos where id = pg_temp.photo(20)), 1,
  'though everyone on the event sees the cover itself');
do $$ begin perform public.set_test_plus(pg_temp.id('usuals'), 'active'); end $$;
select is(pg_temp.titles(), 'Cabin 1, Poll 1, Quiet 1, Dinner 8', 'with Rounds+ it is the event''s first photo');
do $$ begin perform public.set_test_plus(pg_temp.id('usuals'), 'lapsed'); end $$;
select is(pg_temp.titles(), 'Cabin 1, Poll 1, Dinner 8',
  'and once the pass lapses it is out again, while the photos the group added stay');
select is((select string_agg(title, ',') from public.photo_album(pg_temp.id('book_club'))), 'Chapter one',
  'the other group''s album is as it was');
reset role;

select * from finish();
rollback;
