-- Event photos (photos-1, Part A): who adds, sees, removes and reports a
-- photo, its row and its two files, as the test people and signed out; the
-- cover; what takes a photo away; and what becomes of its files
-- (docs/sprints/photos-plan.md, photos-1 Done when 1, 2, 3 and 5 on the
-- server; photos-1 Builds 1, 3, 8 and 9; Decided 1, 3, 5, 6 and 9), and the
-- cover any group's host adds without Rounds+ (photos-2 Part C, Decided 10).
--
-- The storage API runs each request as the signed-in role with the
-- caller's claims, and says which call it is making, so writing and
-- reading storage.objects here as each person meets the same policies.
--
--   The Usuals (Rounds+): Sam (owner), Jordan, Alex, Riley.
--     Dinner    Jordan's, last week. Taylor claimed a guest row on it.
--     Bowling   Alex's, on now
--     Cabin     Jordan's, next month
--     Hike      Alex's, next week, for the circle Climbers: Alex and Riley.
--               Jordan, not in it, has a guest row on it
--     Poll      Jordan's, its day still being picked
--     Called off  Jordan's, cancelled
--   Book Club (free): Taylor (owner), Casey.
--     Chapter one  Taylor's
--   Sam's one-off, with no group. Morgan is in no group.
-- Photos are numbered: pg_temp.photo(n).
begin;
create extension if not exists pgtap with schema extensions;
select plan(250);

select set_config('storage.allow_delete_query', 'true', true);
delete from vault.secrets where name in ('send_push_url', 'send_push_secret');

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 7, 2),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 9, 1),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 11),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17);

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
create function pg_temp.file(event text, n integer, small boolean) returns text language sql
as $$ select public.event_photo_path(pg_temp.id(event), pg_temp.photo(n), small) $$;

-- As the storage API does it: an upload, and opening a file.
create function pg_temp.upload(event text, n integer, small boolean) returns void language plpgsql
as $$
begin
  perform set_config('storage.operation', 'storage.object.upload', true);
  insert into storage.objects (bucket_id, name, owner)
  values ('event-photos', pg_temp.file(event, n, small), auth.uid());
  perform set_config('storage.operation', '', true);
end;
$$;
create function pg_temp.opens(operation text default 'storage.object.sign') returns integer language plpgsql
as $$
declare
  found_files integer;
begin
  perform set_config('storage.operation', operation, true);
  select count(*) into found_files from storage.objects where bucket_id = 'event-photos';
  perform set_config('storage.operation', '', true);
  return found_files;
end;
$$;
create function pg_temp.sees(event text) returns integer language sql
as $$ select count(*)::integer from public.event_photos where event_id = pg_temp.id(event) $$;
create function pg_temp.start(event text, n integer) returns void language sql
as $$ select public.start_event_photo(pg_temp.id(event), pg_temp.photo(n), 2048, 1536) $$;
-- The whole of it, as the caller.
create function pg_temp.add(event text, n integer) returns void language plpgsql
as $$
begin
  perform pg_temp.start(event, n);
  perform pg_temp.upload(event, n, false);
  perform pg_temp.upload(event, n, true);
  perform public.finish_event_photo(pg_temp.photo(n));
end;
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
  perform pg_temp.act_as(5);
  perform public.join_group(current_setting('test.code'));
end;
$$;
reset role;

do $$
begin
  perform set_config('test.' || e.name, gen_random_uuid()::text, true)
     from (values ('dinner'), ('bowling'), ('cabin'), ('hike'), ('poll'), ('called_off'),
                  ('chapter_one'), ('one_off')) as e(name);
end;
$$;
insert into public.events (id, group_id, creator_id, title, starts_at) values
  (pg_temp.id('dinner'), pg_temp.id('usuals'), pg_temp.person(2), 'Dinner', now() - interval '7 days'),
  (pg_temp.id('bowling'), pg_temp.id('usuals'), pg_temp.person(3), 'Bowling', now() - interval '1 hour'),
  (pg_temp.id('cabin'), pg_temp.id('usuals'), pg_temp.person(2), 'Cabin', now() + interval '30 days'),
  (pg_temp.id('called_off'), pg_temp.id('usuals'), pg_temp.person(2), 'Called off', now() + interval '9 days'),
  (pg_temp.id('chapter_one'), pg_temp.id('book_club'), pg_temp.person(7), 'Chapter one', now() - interval '2 days');
insert into public.events (id, group_id, creator_id, title, starts_at, circle_id) values
  (pg_temp.id('hike'), pg_temp.id('usuals'), pg_temp.person(3), 'Hike', now() + interval '7 days',
   pg_temp.id('climbers'));
insert into public.events (id, group_id, creator_id, title, status) values
  (pg_temp.id('poll'), pg_temp.id('usuals'), pg_temp.person(2), 'Poll', 'polling');
insert into public.events (id, group_id, creator_id, title, starts_at, guests_on) values
  (pg_temp.id('one_off'), null, pg_temp.person(1), 'One-off', now() + interval '3 days', true);
insert into public.event_guests (event_id, name, user_id) values
  (pg_temp.id('dinner'), 'Taylor', pg_temp.person(7)),
  (pg_temp.id('hike'), 'Jordan', pg_temp.person(2));

update public.app_config set value = 'true' where key = 'plus_test_switch';
set local role authenticated;
select pg_temp.act_as(1);
do $$ begin perform public.set_test_plus(pg_temp.id('usuals'), 'active'); end $$;
select pg_temp.act_as(2);
do $$ begin perform public.cancel_event(pg_temp.id('called_off')); end $$;
reset role;

-- Who may touch what ------------------------------------------------------------

select ok((select relrowsecurity from pg_class where oid = 'public.event_photos'::regclass),
  'event_photos: row-level security is on');
select ok((select relrowsecurity from pg_class where oid = 'public.event_photo_trash'::regclass),
  'event_photo_trash: row-level security is on');
select policies_are('public', 'event_photos',
  array['Members see their events'' photos, less the people they blocked'],
  'event_photos: one policy, to read');
select policies_are('public', 'event_photo_trash', array[]::text[], 'event_photo_trash: no policy');
select table_privs_are('public', 'event_photos', 'authenticated', array['SELECT'],
  'signed in: reads event_photos and never writes it');
select table_privs_are('public', 'event_photos', 'anon', array[]::text[],
  'signed out: nothing on event_photos');
select table_privs_are('public', 'event_photo_trash', 'authenticated', array[]::text[],
  'signed in: nothing on event_photo_trash');
select table_privs_are('public', 'event_photo_trash', 'anon', array[]::text[],
  'signed out: nothing on event_photo_trash');
select is(
  (select count(*)::int
     from (values ('my_photo_event_ids()'), ('event_photo_path(uuid,uuid,boolean)'), ('event_photo_id(text)'),
                  ('event_photo_may_upload(text)'), ('start_event_photo(uuid,uuid,integer,integer,boolean)'),
                  ('finish_event_photo(uuid)'), ('remove_event_photo(uuid)'), ('set_event_cover(uuid,uuid)'),
                  ('report_event_photo(uuid)')) as f(name)
    where has_function_privilege('authenticated', 'public.' || f.name, 'execute')
      and not has_function_privilege('anon', 'public.' || f.name, 'execute')),
  9, 'the nine functions of the phone run for anyone signed in and nobody signed out');
select is(
  (select count(*)::int
     from (values ('event_photo_files_due()'), ('event_photo_files_cleared(text[])')) as f(name)
    where has_function_privilege('service_role', 'public.' || f.name, 'execute')
      and not has_function_privilege('authenticated', 'public.' || f.name, 'execute')
      and not has_function_privilege('anon', 'public.' || f.name, 'execute')),
  2, 'clear-photos'' two functions run for the service role alone');
select is(
  (select count(*)::int
     from (values ('kick_clear_photos()'), ('clear_event_photos()'), ('event_photos_to_trash()'),
                  ('event_photos_follow_profile()')) as f(name)
     cross join (values ('anon'), ('authenticated'), ('service_role')) as r(name)
    where has_function_privilege(r.name, 'public.' || f.name, 'execute')),
  0, 'the database''s own four run for nobody else');
select results_eq(
  $$ select public, file_size_limit, allowed_mime_types from storage.buckets where id = 'event-photos' $$,
  $$ values (false, 5242880::bigint, array['image/jpeg']) $$,
  'event-photos is private, at most 5 MiB a file, JPEG only');
select results_eq(
  $$ select policyname::text collate "default", cmd::text collate "default", roles::text collate "default"
       from pg_policies
      where schemaname = 'storage' and tablename = 'objects'
        and coalesce(qual, '') || coalesce(with_check, '') ~ 'bucket_id = ''event-photos''::text'
      order by policyname $$,
  $$ values ('Whoever kept a place for an event photo adds its files', 'INSERT', '{authenticated}'),
            ('Whoever sees an event photo opens its files', 'SELECT', '{authenticated}') $$,
  'its files are opened and added, never changed or deleted, from the phone');

-- The files' names ----------------------------------------------------------------

select is(pg_temp.file('dinner', 1, false),
  current_setting('test.dinner') || '/10000000-0000-4000-8000-000000000001.jpg', 'a photo''s file');
select is(pg_temp.file('dinner', 1, true),
  current_setting('test.dinner') || '/10000000-0000-4000-8000-000000000001.small.jpg', 'its small copy');
select is(public.event_photo_id(pg_temp.file('dinner', 1, false)), pg_temp.photo(1), 'a file name names its photo');
select is(public.event_photo_id(pg_temp.file('dinner', 1, true)), pg_temp.photo(1), 'and the small copy''s does');
select is(
  (select count(public.event_photo_id(bad.name))::int
     from (values (''), ('a.jpg'), (upper(pg_temp.file('dinner', 1, false))),
                  (pg_temp.file('dinner', 1, false) || '.jpg'), ('x/' || pg_temp.file('dinner', 1, false)),
                  (current_setting('test.dinner') || '/'), (current_setting('test.dinner') || '/a.jpg'),
                  (replace(pg_temp.file('dinner', 1, false), '.jpg', '.png')),
                  (pg_temp.file('dinner', 1, false) || E'\n')) as bad(name)),
  0, 'any other name is no photo, and no error');
select is(public.event_photo_id(null), null::uuid, 'nor is no name');

-- Adding ----------------------------------------------------------------------------

set local role authenticated;
select pg_temp.act_as(3);
select lives_ok($$ select pg_temp.start('dinner', 1) $$, 'a member keeps a place on a past event');
select results_eq(
  $$ select event_id, user_id, width, height, is_cover, uploaded_at from public.event_photos
      where id = pg_temp.photo(1) $$,
  $$ values (pg_temp.id('dinner'), pg_temp.person(3), 2048, 1536, false, null::timestamptz) $$,
  'as theirs, with its size, still uploading');
select lives_ok($$ select pg_temp.start('dinner', 1) $$, 'sent again it changes nothing');
select is(pg_temp.sees('dinner'), 1, 'still one place');
select throws_ok($$ select public.finish_event_photo(pg_temp.photo(1)) $$, 'RD103', 'photo_files_missing',
  'not finished with no file up');
select lives_ok($$ select pg_temp.upload('dinner', 1, false) $$, 'its adder uploads the photo');
select is(pg_temp.opens('storage.object.upload'), 1, 'and Storage reads the file back for them, as an upload does');
select throws_ok($$ select public.finish_event_photo(pg_temp.photo(1)) $$, 'RD103', 'photo_files_missing',
  'not finished with the small copy missing');

select pg_temp.act_as(2);
select is(pg_temp.sees('dinner'), 0, 'nobody else sees a photo still uploading');
select is(pg_temp.opens(), 0, 'nor opens its file');
select throws_ok($$ select pg_temp.upload('dinner', 1, true) $$, '42501', null,
  'nor uploads into someone else''s place');
select throws_ok($$ select public.finish_event_photo(pg_temp.photo(1)) $$, 'RD102', 'photo_not_found',
  'nor finishes it');
select throws_ok($$ select public.remove_event_photo(pg_temp.photo(1)) $$, 'RD102', 'photo_not_found',
  'nor, as the event''s host, removes it');
select throws_ok($$ select pg_temp.start('dinner', 1) $$, '23505', null, 'nor takes its id');

select pg_temp.act_as(3);
select lives_ok($$ select pg_temp.upload('dinner', 1, true) $$, 'then the small copy');
select throws_ok($$ select pg_temp.upload('dinner', 1, true) $$, '23505', null, 'a file is uploaded once');
select lives_ok($$ select public.finish_event_photo(pg_temp.photo(1)) $$, 'both up: finished');
select ok((select uploaded_at is not null from public.event_photos where id = pg_temp.photo(1)), 'and marked so');
select lives_ok($$ select public.finish_event_photo(pg_temp.photo(1)) $$, 'sent again it changes nothing');
select lives_ok($$ select pg_temp.start('dinner', 1) $$, 'nor does a start sent late');
select throws_ok(
  $$ insert into public.event_photos (id, event_id, user_id, width, height)
     values (pg_temp.photo(90), pg_temp.id('dinner'), pg_temp.person(3), 1, 1) $$,
  '42501', null, 'a row is never written from the phone');
select throws_ok($$ update public.event_photos set is_cover = true $$, '42501', null, 'nor changed');
select throws_ok($$ delete from public.event_photos $$, '42501', null, 'nor deleted');

select pg_temp.act_as(4);
select lives_ok($$ select pg_temp.add('bowling', 2) $$, 'while the event is on');
select lives_ok($$ select pg_temp.add('cabin', 3) $$, 'before the event');
select lives_ok($$ select pg_temp.add('poll', 4) $$, 'while its day is being picked');
select lives_ok($$ select pg_temp.add('hike', 5) $$, 'on their circle''s event');
select throws_ok($$ select pg_temp.start('called_off', 6) $$, 'RD015', 'event_cancelled', 'not on a cancelled event');
select throws_ok($$ select public.start_event_photo(pg_temp.id('dinner'), pg_temp.photo(6), 0, 10) $$,
  '23514', null, 'not with no width');
select throws_ok($$ select public.start_event_photo(pg_temp.id('dinner'), pg_temp.photo(6), 10, 10001) $$,
  '23514', null, 'nor past 10,000 high');
select throws_ok($$ select public.start_event_photo(gen_random_uuid(), pg_temp.photo(6), 10, 10) $$,
  'RD007', 'event_not_found', 'not on no event');

select pg_temp.act_as(1);
select throws_ok($$ select pg_temp.start('hike', 6) $$, 'RD007', 'event_not_found',
  'the group''s owner, outside the circle, adds nothing to its event');
select throws_ok($$ select pg_temp.start('chapter_one', 6) $$, 'RD007', 'event_not_found',
  'nor to another group''s');
select throws_ok($$ select pg_temp.start('one_off', 6) $$, 'RD100', 'photos_need_plus',
  'nor to their own one-off, which has no group to have Rounds+');

select pg_temp.act_as(7);
select throws_ok($$ select pg_temp.start('chapter_one', 6) $$, 'RD100', 'photos_need_plus',
  'Done when 3: a free group can''t add a photo');
select throws_ok($$ select pg_temp.upload('chapter_one', 6, false) $$, '42501', null,
  'Done when 3: nor upload a file straight to Storage');
select throws_ok($$ select pg_temp.start('dinner', 6) $$, 'RD007', 'event_not_found',
  'a guest who isn''t a member adds nothing');

select pg_temp.act_as(3);
select throws_ok($$ select pg_temp.upload('dinner', 7, false) $$, '42501', null,
  'a Rounds+ member uploads nothing without a place');
select lives_ok($$ select pg_temp.start('dinner', 7) $$, 'with a place');
select throws_ok(
  $$ do $i$ begin
       perform set_config('storage.operation', 'storage.object.sign_upload_url', true);
       insert into storage.objects (bucket_id, name) values ('event-photos', pg_temp.file('dinner', 7, false));
     end $i$ $$, '42501', null, 'a signed upload link is refused: it outlives the check');
select throws_ok(
  $$ do $i$ begin
       perform set_config('storage.operation', 'storage.object.upload', true);
       insert into storage.objects (bucket_id, name) values ('event-photos', pg_temp.file('bowling', 7, false));
     end $i$ $$, '42501', null, 'and a file under another event''s folder');
select throws_ok(
  $$ do $i$ begin
       perform set_config('storage.operation', 'storage.object.upload', true);
       insert into storage.objects (bucket_id, name)
       values ('event-photos', pg_temp.file('dinner', 7, false) || '.jpg');
     end $i$ $$, '42501', null, 'and any other name');
select lives_ok($$ select public.remove_event_photo(pg_temp.photo(7)) $$, 'they give the place up');

set local role anon;
select set_config('request.jwt.claims', '{"role": "anon"}', true);
select throws_ok($$ select public.start_event_photo(gen_random_uuid(), gen_random_uuid(), 1, 1) $$,
  '42501', null, 'signed out: adds nothing');
select throws_ok($$ select count(*) from public.event_photos $$, '42501', null, 'signed out: reads no photo');
select is(pg_temp.opens(), 0, 'signed out: opens no file');
reset role;

-- Seeing ---------------------------------------------------------------------------------

set local role authenticated;
select pg_temp.act_as(2);
select is(pg_temp.sees('dinner'), 1, 'Done when 1: another member sees it');
select is(pg_temp.sees('bowling'), 1, 'and one added while the event is on');
select is(pg_temp.sees('hike'), 1,
  'a member the host also took in as a guest opens the event, and sees its photos');
select is(pg_temp.opens(), 10, 'and opens the two files of each of the five');
select is(pg_temp.opens('storage.object.sign_many'), 10, 'many at once too');
select is(pg_temp.opens('storage.object.list'), 0, 'but lists nothing');
select is(pg_temp.opens(''), 0, 'nor by a call Storage doesn''t name');
select is_empty(
  $$ update storage.objects set name = name || 'x' where bucket_id = 'event-photos' returning 1 $$,
  'changes no file');
select is_empty(
  $$ delete from storage.objects where bucket_id = 'event-photos' returning 1 $$, 'deletes none');

select pg_temp.act_as(1);
select is(pg_temp.sees('hike'), 0, 'Done when 2: outside the event''s circle, the owner sees none of its photos');
select is(pg_temp.opens(), 8, 'Done when 2: nor opens their files, only the other four''s');
select throws_ok($$ select public.remove_event_photo(pg_temp.photo(5)) $$, 'RD102', 'photo_not_found',
  'nor removes them');
select throws_ok($$ select public.report_event_photo(pg_temp.photo(5)) $$, 'RD102', 'photo_not_found',
  'nor reports them');

select pg_temp.act_as(6);
select is((select count(*)::int from public.event_photos), 0, 'in no group: sees no photo');
select is(pg_temp.opens(), 0, 'nor opens a file');
select pg_temp.act_as(5);
select is((select count(*)::int from public.event_photos), 0, 'in another group: sees no photo');
select is(pg_temp.opens(), 0, 'nor opens a file');
select pg_temp.act_as(7);
select is((select count(*)::int from public.event_photos), 0, 'a guest who isn''t a member sees no photo (Decided 6)');
select is(pg_temp.opens(), 0, 'nor opens a file');

select pg_temp.act_as(2);
insert into public.blocks (blocker_id, blocked_id) values (pg_temp.person(2), pg_temp.person(3));
select is(pg_temp.sees('dinner'), 0, 'a photo by someone they blocked is hidden, as in chat');
select is(pg_temp.opens(), 8, 'and its files don''t open');
select throws_ok($$ select public.report_event_photo(pg_temp.photo(1)) $$, 'RD102', 'photo_not_found',
  'nor is it there to report');
delete from public.blocks where blocker_id = pg_temp.person(2);

-- The cover ----------------------------------------------------------------------------------

select lives_ok($$ select public.set_event_cover(pg_temp.id('cabin'), pg_temp.photo(3)) $$,
  'the host picks a cover before the event');
select lives_ok($$ select pg_temp.add('cabin', 8) $$, 'and adds another photo');
select lives_ok($$ select public.set_event_cover(pg_temp.id('cabin'), pg_temp.photo(8)) $$, 'picks that instead');
select results_eq(
  $$ select id from public.event_photos where event_id = pg_temp.id('cabin') and is_cover $$,
  $$ values (pg_temp.photo(8)) $$, 'one cover at a time');
select lives_ok($$ select public.set_event_cover(pg_temp.id('cabin'), pg_temp.photo(8)) $$, 'the same again is fine');
select throws_ok($$ select public.set_event_cover(pg_temp.id('cabin'), pg_temp.photo(1)) $$,
  'RD102', 'photo_not_found', 'not another event''s photo');
select lives_ok($$ select pg_temp.start('cabin', 9) $$, 'a third still uploading');
select throws_ok($$ select public.set_event_cover(pg_temp.id('cabin'), pg_temp.photo(9)) $$,
  'RD102', 'photo_not_found', 'can''t be the cover yet');
select lives_ok($$ select public.remove_event_photo(pg_temp.photo(9)) $$, 'and is given up');
select throws_ok($$ select public.set_event_cover(pg_temp.id('called_off'), pg_temp.photo(8)) $$,
  'RD015', 'event_cancelled', 'not on a cancelled event');
select pg_temp.act_as(1);
select throws_ok($$ select public.set_event_cover(pg_temp.id('cabin'), pg_temp.photo(3)) $$,
  'RD056', 'not_host', 'the group''s owner isn''t the host');
select throws_ok($$ select public.set_event_cover(pg_temp.id('hike'), null) $$,
  'RD007', 'event_not_found', 'outside the circle there is no event');
select pg_temp.act_as(2);
select lives_ok($$ select public.remove_event_photo(pg_temp.photo(8)) $$, 'the cover is removed');
select is((select count(*)::int from public.event_photos where event_id = pg_temp.id('cabin') and is_cover),
  0, 'and the event has none');
select lives_ok($$ select public.set_event_cover(pg_temp.id('cabin'), pg_temp.photo(3)) $$, 'picked again');
select lives_ok($$ select public.set_event_cover(pg_temp.id('cabin'), null) $$, 'and cleared with nothing');
select is((select count(*)::int from public.event_photos where event_id = pg_temp.id('cabin') and is_cover),
  0, 'none again, the photo kept');

-- Reporting --------------------------------------------------------------------------------------

select lives_ok(
  $$ select set_config('test.report', public.report_event_photo(pg_temp.photo(1))::text, true) $$,
  'a member reports a photo');
select is(public.report_event_photo(pg_temp.photo(1)), pg_temp.id('report'), 'again: the same report');
select results_eq($$ select reported_user_id, photo_id, message_id from public.reports $$,
  $$ values (pg_temp.person(3), pg_temp.photo(1), null::uuid) $$,
  'the reporter reads which photo, so the phone can hide it');
select throws_ok($$ select message_body from public.reports $$, '42501', null, 'and not what the team reads');
select lives_ok($$ select pg_temp.add('dinner', 10) $$, 'their own photo');
select throws_ok($$ select public.report_event_photo(pg_temp.photo(10)) $$, 'RD029', 'not_reportable',
  'isn''t reportable');
select lives_ok(
  $$ insert into public.reports (reporter_id, reported_user_id) values (pg_temp.person(2), pg_temp.person(3)) $$,
  'the member themself can still be reported');
reset role;
select is((select message_body from public.reports where id = pg_temp.id('report')),
  pg_temp.file('dinner', 1, false), 'the team reads the file''s name');

-- Removing ---------------------------------------------------------------------------------------

set local role authenticated;
select pg_temp.act_as(4);
select throws_ok($$ select public.remove_event_photo(pg_temp.photo(1)) $$, 'RD104', 'not_your_photo',
  'another member can''t remove someone''s photo');
select pg_temp.act_as(2);
select lives_ok($$ select public.remove_event_photo(pg_temp.photo(1)) $$, 'the event''s host can');
select pg_temp.act_as(3);
select is((select count(*)::int from public.event_photos where id = pg_temp.photo(1)), 0, 'gone for its adder too');
select is(
  (select count(*)::int from storage.objects where bucket_id = 'event-photos'
     and name like '%' || pg_temp.photo(1)::text || '%'),
  0, 'Done when 5: and its files open for nobody from then on');
select throws_ok($$ select public.remove_event_photo(pg_temp.photo(1)) $$, 'RD102', 'photo_not_found',
  'there is nothing left to remove');
select pg_temp.act_as(1);
select lives_ok($$ select public.remove_event_photo(pg_temp.photo(10)) $$, 'the group''s owner can remove any');
select pg_temp.act_as(4);
select lives_ok($$ select public.remove_event_photo(pg_temp.photo(2)) $$, 'and its adder their own');
reset role;
select results_eq(
  $$ select path collate "default" from public.event_photo_trash where clear_after <= now() order by 1 $$,
  $$ select f collate "default" from (values
       (pg_temp.file('dinner', 1, false)), (pg_temp.file('dinner', 1, true)),
       (pg_temp.file('dinner', 10, false)), (pg_temp.file('dinner', 10, true)),
       (pg_temp.file('bowling', 2, false)), (pg_temp.file('bowling', 2, true)),
       (pg_temp.file('cabin', 8, false)), (pg_temp.file('cabin', 8, true))) as t(f) order by 1 $$,
  'Done when 5: both files of every photo removed are listed to be deleted now');
select is(
  (select count(*)::int from public.event_photo_trash where clear_after = now() + interval '1 hour'),
  4, 'and those of the two places given up an hour from now, in case an upload was on its way');
select results_eq(
  $$ select photo_id, message_body, resolved_at from public.reports where id = pg_temp.id('report') $$,
  $$ values (null::uuid, pg_temp.file('dinner', 1, false), null::timestamptz) $$,
  'a report of a removed photo stays open, and apart from the member report');

-- A removed photo's id is used for good (audit, finding 1). Its files are still in Storage here, as before
-- clear-photos has run.

set local role authenticated;
select pg_temp.act_as(4);
select throws_ok($$ select pg_temp.start('dinner', 1) $$, '23505', null,
  'nobody takes a removed photo''s id and puts its files back');
select pg_temp.act_as(3);
select throws_ok($$ select pg_temp.start('dinner', 1) $$, '23505', null, 'not even its adder');
select is((select count(*)::int from public.event_photos where id = pg_temp.photo(1)), 0, 'and no row is left behind');
reset role;
savepoint before_clearing;
do $$ begin perform public.event_photo_files_cleared(array(select public.event_photo_files_due())); end $$;
set local role authenticated;
select pg_temp.act_as(3);
select throws_ok($$ select pg_temp.start('dinner', 1) $$, '23505', null,
  'nor once its files are deleted');
reset role;
rollback to savepoint before_clearing;

-- resolve_report: with two groups shared, the photo's is the one --------------------------------------

set local role authenticated;
select pg_temp.act_as(4);
do $$
begin
  perform set_config('test.roommates', public.start_group('Roommates')::text, true);
  perform set_config('test.code',
    (select g.code from public.group_invite(pg_temp.id('roommates')) g), true);
end;
$$;
select pg_temp.act_as(3);
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
select lives_ok($$ select pg_temp.add('bowling', 11) $$, 'Alex adds one more');
select pg_temp.act_as(4);
select lives_ok(
  $$ select set_config('test.report', public.report_event_photo(pg_temp.photo(11))::text, true) $$,
  'and Riley, who shares two groups with them, reports it');
reset role;
update public.memberships set joined_at = now() - interval '9 days'
 where group_id = pg_temp.id('roommates') and user_id = pg_temp.person(4);
savepoint before_resolve;
select public.resolve_report(pg_temp.id('report'), 'remove_member');
select results_eq(
  $$ select group_id from public.memberships where user_id = pg_temp.person(3) and left_at is null $$,
  $$ values (pg_temp.id('roommates')) $$,
  'removing the adder takes them out of the photo''s group, not the one joined first');
select is((select count(*)::int from public.event_photos where user_id = pg_temp.person(3)), 1,
  'and someone who has left keeps their photos in the group (Decided 5)');
set local role authenticated;
select pg_temp.act_as(3);
select is((select count(*)::int from public.event_photos), 0, 'though they no longer see one');
select throws_ok($$ select public.remove_event_photo(pg_temp.photo(11)) $$, 'RD102', 'photo_not_found',
  'nor remove their own');
reset role;
rollback to savepoint before_resolve;

-- The same once the photo is gone (audit, finding 3).
select ok(not has_column_privilege('authenticated', 'public.reports', 'photo_group_id', 'select'),
  'a reporter doesn''t read the group kept on the report');
set local role authenticated;
select pg_temp.act_as(3);
do $$ begin perform public.remove_event_photo(pg_temp.photo(11)); end $$;
reset role;
select public.resolve_report(pg_temp.id('report'), 'remove_member');
select results_eq(
  $$ select group_id from public.memberships where user_id = pg_temp.person(3) and left_at is null $$,
  $$ values (pg_temp.id('roommates')) $$,
  'an adder who removes the photo first still leaves the photo''s group');
rollback to savepoint before_resolve;
update public.memberships set left_at = now()
 where group_id = pg_temp.id('usuals') and user_id = pg_temp.person(3);
select throws_ok($$ select public.resolve_report(pg_temp.id('report'), 'remove_member') $$,
  'RD023', 'member_not_found', 'and one who has left it already isn''t taken out of another');
rollback to savepoint before_resolve;

-- A lapsed pass ---------------------------------------------------------------------------------------------

set local role authenticated;
select pg_temp.act_as(4);
select lives_ok($$ select pg_temp.start('cabin', 12) $$, 'a place kept before the pass lapses');
select lives_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'lapsed') $$, 'the pass lapses');
select throws_ok($$ select pg_temp.start('cabin', 13) $$, 'RD100', 'photos_need_plus',
  'lapsed: no photo is added');
select throws_ok($$ select pg_temp.upload('cabin', 12, false) $$, '42501', null,
  'not even into a place already kept');
select is(pg_temp.sees('cabin'), 2, 'but photos are still seen');
select is(pg_temp.opens(), 8, 'and opened, so they can be saved');
select pg_temp.act_as(2);
select lives_ok($$ select public.set_event_cover(pg_temp.id('cabin'), pg_temp.photo(3)) $$,
  'a cover is still picked: covers are free for everyone (Caleb, Dec 25)');
select lives_ok($$ select public.set_event_cover(pg_temp.id('cabin'), null) $$, 'one can be cleared');
select is((select count(*)::int from public.event_photos where id = pg_temp.photo(3) and not is_cover), 1,
  'which keeps a photo added with Rounds+');
select lives_ok($$ select public.remove_event_photo(pg_temp.photo(4)) $$, 'and photos removed');
select lives_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'active') $$, 'the pass comes back');

-- The 300 -----------------------------------------------------------------------------------------------------------

reset role;
select is((select value #>> '{}' from public.app_config where key = 'event_photos_max_count'), '300',
  'an event holds 300 photos (Decided 3)');
insert into public.event_photos (id, event_id, user_id, width, height, uploaded_at)
select pg_temp.photo(1000 + n), pg_temp.id('dinner'), pg_temp.person(3), 10, 10,
       case when n > 9 then now() end
  from generate_series(1, 299) n;
set local role authenticated;
select pg_temp.act_as(2);
select lives_ok($$ select pg_temp.start('dinner', 14) $$, 'the 300th goes in');
select throws_ok($$ select pg_temp.start('dinner', 15) $$, 'RD101', 'photos_full',
  'the 301st doesn''t, those still uploading counted');
select lives_ok($$ select pg_temp.start('dinner', 14) $$, 'the 300th sent again is still in');
select lives_ok($$ select pg_temp.start('cabin', 15) $$, 'another event has its own 300');

-- How many one person starts (audit, finding 2) ------------------------------------------------------------------------

reset role;
select results_eq(
  $$ select key collate "default", value #>> '{}' from public.app_config
      where key in ('event_photos_uploading_max_count', 'rate_photos_max_count') order by 1 $$,
  $$ values ('event_photos_uploading_max_count', '20'), ('rate_photos_max_count', '300') $$,
  'one person has 20 uploading to an event, and starts 300 in an hour');
savepoint before_limits;
set local role authenticated;
select pg_temp.act_as(2);
select lives_ok($$ select pg_temp.start('bowling', 2000 + n) from generate_series(1, 20) n $$,
  'twenty places at once');
select throws_ok($$ select pg_temp.start('bowling', 2021) $$, 'RD047', 'too_many_writes',
  'but not a twenty-first: nobody fills an event with nothing');
select lives_ok($$ select pg_temp.start('bowling', 2020) $$, 'one of the twenty can be sent again');
select lives_ok($$ select pg_temp.start('cabin', 2021) $$, 'another event has its own twenty');
select pg_temp.act_as(1);
select lives_ok($$ select pg_temp.start('bowling', 2022) $$, 'and so does everyone else');
select pg_temp.act_as(2);
select lives_ok(
  $$ select pg_temp.upload('bowling', 2001, false), pg_temp.upload('bowling', 2001, true) $$, 'one of them arrives');
do $$ begin perform public.finish_event_photo(pg_temp.photo(2001)); end $$;
select lives_ok($$ select pg_temp.start('bowling', 2023) $$, 'and its place is free for the next');
reset role;
update public.app_config
   set value = to_jsonb((select count(*) from public.rate_counts
                          where kind = 'photos' and user_id = pg_temp.person(2)) + 1)
 where key = 'rate_photos_max_count';
set local role authenticated;
select pg_temp.act_as(2);
select lives_ok($$ select pg_temp.start('cabin', 2024) $$, 'the last one the hour holds');
select throws_ok($$ select pg_temp.start('cabin', 2025) $$, 'RD047', 'too_many_writes', 'the next is refused');
select lives_ok($$ select pg_temp.start('cabin', 2024) $$, 'the last one can be sent again');
reset role;
rollback to savepoint before_limits;

-- A cover without Rounds+ (Caleb, Dec 25: "covers free for everyone"; photos-plan.md Decided 10) -------------------------------

reset role;
savepoint before_free_covers;
create function pg_temp.start_cover(event text, n integer) returns void language sql
as $$ select public.start_event_photo(pg_temp.id(event), pg_temp.photo(n), 2048, 1536, true) $$;
create function pg_temp.add_cover(event text, n integer) returns void language plpgsql
as $$
begin
  perform pg_temp.start_cover(event, n);
  perform pg_temp.upload(event, n, false);
  perform pg_temp.upload(event, n, true);
  perform public.finish_event_photo(pg_temp.photo(n));
end;
$$;
create function pg_temp.cover(event text) returns uuid language sql
as $$ select id from public.event_photos where event_id = pg_temp.id(event) and is_cover $$;
create function pg_temp.trashed(n integer) returns integer language sql
as $$ select count(*)::integer from public.event_photo_trash where path like '%' || pg_temp.photo(n)::text || '%' $$;
update public.app_config set value = '1000' where key = 'event_photos_max_count';

set local role authenticated;
select pg_temp.act_as(5);
select throws_ok($$ select pg_temp.start_cover('chapter_one', 3001) $$, 'RD056', 'not_host',
  'a free group: a member who isn''t the host adds no cover');
select pg_temp.act_as(7);
select throws_ok($$ select pg_temp.start('chapter_one', 3001) $$, 'RD100', 'photos_need_plus',
  'nor does the host add a photo that isn''t for the cover');
select lives_ok($$ select pg_temp.add_cover('chapter_one', 3001) $$, 'but the host adds a cover');
select is(pg_temp.cover('chapter_one'), pg_temp.photo(3001), 'which is the cover once it is up');
select results_eq(
  $$ select for_cover, free from public.event_photos where id = pg_temp.photo(3001) $$,
  $$ values (true, true) $$, 'marked as added for the cover, without Rounds+');
select pg_temp.act_as(5);
select is(pg_temp.cover('chapter_one'), pg_temp.photo(3001), 'and every member sees it');
select is(pg_temp.opens(), 2, 'and opens its two files');
select pg_temp.act_as(4);
select is(pg_temp.sees('chapter_one'), 0, 'nobody outside the group does');
select pg_temp.act_as(7);
select lives_ok($$ select pg_temp.start_cover('chapter_one', 3002) $$, 'the host picks another');
select is(pg_temp.cover('chapter_one'), pg_temp.photo(3001), 'the first stays until the new one is up');
select lives_ok(
  $$ select pg_temp.upload('chapter_one', 3002, false), pg_temp.upload('chapter_one', 3002, true) $$, 'it uploads');
select lives_ok($$ select public.finish_event_photo(pg_temp.photo(3002)) $$, 'and is finished');
select results_eq(
  $$ select id, is_cover from public.event_photos where event_id = pg_temp.id('chapter_one') $$,
  $$ values (pg_temp.photo(3002), true) $$,
  'then it is the only picture the event holds');
select lives_ok($$ select public.finish_event_photo(pg_temp.photo(3002)) $$, 'finishing again changes nothing');
select is(pg_temp.cover('chapter_one'), pg_temp.photo(3002), 'it is still the cover');
select throws_ok($$ select pg_temp.start_cover('one_off', 3003) $$, 'RD007', 'event_not_found',
  'someone else''s one-off isn''t there');
select pg_temp.act_as(1);
select throws_ok($$ select pg_temp.start_cover('one_off', 3003) $$, 'RD100', 'photos_need_plus',
  'and a one-off has no cover');
select throws_ok($$ select pg_temp.start_cover('called_off', 3003) $$, 'RD056', 'not_host',
  'the group''s owner isn''t the host');
reset role;
select is(pg_temp.trashed(3001), 2, 'the first one''s files are listed to be deleted');

-- Who changes a free group's cover: its host, and nobody else.
set local role authenticated;
select pg_temp.act_as(5);
select throws_ok($$ select public.set_event_cover(pg_temp.id('chapter_one'), null) $$, 'RD056', 'not_host',
  'a member who isn''t the host doesn''t clear the cover');
select throws_ok($$ select public.set_event_cover(pg_temp.id('chapter_one'), pg_temp.photo(3002)) $$,
  'RD056', 'not_host', 'or pick one');
select pg_temp.act_as(4);
select throws_ok($$ select public.set_event_cover(pg_temp.id('chapter_one'), null) $$, 'RD007', 'event_not_found',
  'someone outside the group finds no event to clear a cover on');
select throws_ok($$ select public.set_event_cover(pg_temp.id('chapter_one'), pg_temp.photo(3002)) $$,
  'RD007', 'event_not_found', 'or to pick one on');
select throws_ok($$ select pg_temp.start_cover('chapter_one', 3003) $$, 'RD007', 'event_not_found',
  'or to add one to');
select pg_temp.act_as(6);
select throws_ok($$ select public.set_event_cover(pg_temp.id('chapter_one'), null) $$, 'RD007', 'event_not_found',
  'nor does someone in no group');
select set_config('request.jwt.claims', '{"role": "authenticated"}', true);
select throws_ok($$ select pg_temp.start_cover('chapter_one', 3003) $$, 'RD001', 'not_signed_in',
  'with no signed-in caller no cover is added');
select throws_ok($$ select public.set_event_cover(pg_temp.id('chapter_one'), null) $$, 'RD001', 'not_signed_in',
  'and none is cleared');
set local role anon;
select set_config('request.jwt.claims', '{"role": "anon"}', true);
select throws_ok(
  $$ select public.start_event_photo(pg_temp.id('chapter_one'), pg_temp.photo(3003), 1, 1, true) $$,
  '42501', null, 'signed out: adds no cover');
select throws_ok($$ select public.set_event_cover(pg_temp.id('chapter_one'), null) $$,
  '42501', null, 'signed out: clears no cover');
set local role authenticated;
select pg_temp.act_as(7);
select is(pg_temp.cover('chapter_one'), pg_temp.photo(3002), 'after all of them the cover is as it was');

-- In a free group the cover is the only picture: clearing it deletes the picture.
select lives_ok($$ select public.set_event_cover(pg_temp.id('chapter_one'), pg_temp.photo(3002)) $$,
  'the host picks the cover it has, without Rounds+');
select is(pg_temp.cover('chapter_one'), pg_temp.photo(3002), 'which changes nothing');
select lives_ok($$ select pg_temp.start_cover('chapter_one', 3004) $$, 'a next cover is started and not finished');
select lives_ok($$ select public.set_event_cover(pg_temp.id('chapter_one'), null) $$, 'the host clears the cover');
select is((select count(*)::int from public.event_photos where id = pg_temp.photo(3002)), 0,
  'and the picture is gone with it');
select results_eq(
  $$ select id, uploaded_at is null, is_cover from public.event_photos where event_id = pg_temp.id('chapter_one') $$,
  $$ values (pg_temp.photo(3004), true, false) $$,
  'the one still uploading is left alone');
select pg_temp.act_as(5);
select is(pg_temp.sees('chapter_one'), 0, 'the other member sees no picture on the event');
select is(pg_temp.opens(), 0, 'and opens no file');
reset role;
select is(pg_temp.trashed(3002), 2, 'its two files are listed to be deleted');
select is(pg_temp.trashed(3004), 0, 'and none of the one still uploading');
set local role authenticated;
select pg_temp.act_as(7);
select lives_ok(
  $$ select pg_temp.upload('chapter_one', 3004, false), pg_temp.upload('chapter_one', 3004, true),
            public.finish_event_photo(pg_temp.photo(3004)) $$, 'which is finished');
select is(pg_temp.cover('chapter_one'), pg_temp.photo(3004), 'and is the cover');

-- With Rounds+, and after it ends.
select pg_temp.act_as(2);
select set_config('test.cabin_photos', pg_temp.sees('cabin')::text, true);
select lives_ok($$ select pg_temp.add_cover('cabin', 3010) $$, 'with Rounds+ a cover is added the same way');
select is(pg_temp.cover('cabin'), pg_temp.photo(3010), 'and is the cover');
select results_eq(
  $$ select for_cover, free from public.event_photos where id = pg_temp.photo(3010) $$,
  $$ values (true, false) $$, 'as an ordinary photo of the event');
select lives_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'lapsed') $$, 'the pass lapses');
select lives_ok($$ select pg_temp.add_cover('cabin', 3011) $$, 'the host still changes the cover');
select lives_ok($$ select pg_temp.add_cover('cabin', 3012) $$, 'and changes it again');
select is(pg_temp.cover('cabin'), pg_temp.photo(3012), 'to the last one');
select is(pg_temp.sees('cabin'), current_setting('test.cabin_photos')::integer + 2,
  'the photos from when it had Rounds+ all stay, and one free cover');
select lives_ok($$ select public.set_event_cover(pg_temp.id('cabin'), pg_temp.photo(3010)) $$,
  'an earlier photo can be the cover again');
select is(pg_temp.cover('cabin'), pg_temp.photo(3010), 'and is');
select is((select count(*)::int from public.event_photos where id = pg_temp.photo(3012)), 0,
  'the free cover it took the place of is deleted');
select is(pg_temp.sees('cabin'), current_setting('test.cabin_photos')::integer + 1,
  'and the photos from when it had Rounds+ all stay');
reset role;
select is(pg_temp.trashed(3012), 2, 'the free cover''s files are listed to be deleted');
select is(pg_temp.trashed(3010), 0, 'and none of a photo added with Rounds+');

-- Rounds+ comes back while a free cover is on: it counts as a photo from then.
set local role authenticated;
select pg_temp.act_as(2);
select lives_ok($$ select pg_temp.add_cover('cabin', 3013) $$, 'lapsed still, a free cover is added');
select lives_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'active') $$, 'and the pass comes back');
select results_eq(
  $$ select is_cover, free from public.event_photos where id = pg_temp.photo(3013) $$,
  $$ values (true, true) $$, 'nothing changes while it is the cover');
select lives_ok($$ select public.set_event_cover(pg_temp.id('cabin'), null) $$, 'the host clears the cover');
select results_eq(
  $$ select is_cover, free, uploaded_at is not null from public.event_photos where id = pg_temp.photo(3013) $$,
  $$ values (false, false, true) $$, 'with Rounds+ the photo stays, as an ordinary one');
select is(pg_temp.sees('cabin'), current_setting('test.cabin_photos')::integer + 2, 'and no other photo went');
select lives_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'lapsed') $$, 'the pass lapses again');
select lives_ok($$ select pg_temp.add_cover('cabin', 3014) $$, 'and another free cover is added');
select is((select count(*)::int from public.event_photos where id = pg_temp.photo(3013)), 1,
  'the one that became an ordinary photo stays');
select lives_ok($$ select public.set_test_plus(pg_temp.id('usuals'), 'active') $$, 'the pass comes back once more');
select lives_ok($$ select pg_temp.add_cover('cabin', 3015) $$, 'and a new cover is finished with Rounds+');
select is(pg_temp.cover('cabin'), pg_temp.photo(3015), 'it is the cover');
select results_eq(
  $$ select id, is_cover, free from public.event_photos
      where id in (pg_temp.photo(3014), pg_temp.photo(3015)) order by id $$,
  $$ values (pg_temp.photo(3014), false, false), (pg_temp.photo(3015), true, false) $$,
  'and the free one before it stays as a photo');
select is(pg_temp.sees('cabin'), current_setting('test.cabin_photos')::integer + 4,
  'so the event holds them all');
reset role;
select is(pg_temp.trashed(3013) + pg_temp.trashed(3014), 0, 'none of their files are listed to be deleted');
rollback to savepoint before_free_covers;

-- What takes photos away, and waking clear-photos ---------------------------------------------------------------------

reset role;
delete from public.event_photo_trash;
delete from net.http_request_queue;
select is(public.kick_clear_photos(), false, 'with no Vault secret nothing is woken');
do $$
begin
  perform vault.create_secret('https://p.supabase.co/functions/v1/send-push', 'send_push_url');
  perform vault.create_secret('shared', 'send_push_secret');
end;
$$;
update public.event_photos set created_at = now() - interval '25 hours'
 where event_id = pg_temp.id('dinner') and uploaded_at is null and user_id = pg_temp.person(3);
select lives_ok($$ select public.clear_event_photos() $$, 'the 15-minute job');
select is((select count(*)::int from public.event_photos where event_id = pg_temp.id('dinner')), 291,
  'drops the nine places older than a day and keeps the one just made');
select is((select count(*)::int from net.http_request_queue), 0, 'with nothing due yet, nobody is woken');
select results_eq($$ select schedule, command from cron.job where jobname = 'clear_event_photos' $$,
  $$ values ('*/15 * * * *', 'select public.clear_event_photos()') $$, 'it runs every 15 minutes');

update public.event_photo_trash set clear_after = now();
select lives_ok($$ select public.clear_event_photos() $$, 'once they are due');
select results_eq($$ select url, headers ->> 'x-send-push-secret' from net.http_request_queue $$,
  $$ values ('https://p.supabase.co/functions/v1/clear-photos', 'shared') $$,
  'clear-photos is woken, beside send-push and with its secret');
set local role service_role;
select is((select count(*)::int from public.event_photo_files_due()), 18, 'it reads the files due');
select lives_ok($$ select public.event_photo_files_cleared(array(select public.event_photo_files_due())) $$,
  'and crosses them off');
select is((select count(*)::int from public.event_photo_files_due()), 0, 'none left');
reset role;

delete from public.events where id = pg_temp.id('dinner');
select is((select count(*)::int from public.event_photo_trash where cleared_at is not null), 18,
  'their names stay, used');
select is((select count(*)::int from public.event_photo_trash where cleared_at is null), 582,
  'a deleted event''s photos go, two files each');
select is((select count(*)::int from net.http_request_queue), 1, 'one wake a transaction, however many go');
delete from public.event_photo_trash;

set local role authenticated;
select pg_temp.act_as(4);
do $$ begin perform public.delete_group(pg_temp.id('roommates')); end $$;
do $$ begin perform public.delete_account(); end $$;
reset role;
select is((select count(*)::int from public.event_photos where user_id = pg_temp.person(4)), 0,
  'a deleted account''s photos go (Decided 5)');
select is((select count(*)::int from public.event_photo_trash), 6, 'with their files');
delete from public.event_photo_trash;

set local role authenticated;
select pg_temp.act_as(1);
do $$ begin perform public.delete_group(pg_temp.id('usuals')); end $$;
reset role;
select is((select count(*)::int from public.event_photos), 0, 'a deleted group''s photos go');
select is((select count(*)::int from public.event_photo_trash), 4, 'with their files');

select * from finish();
rollback;
