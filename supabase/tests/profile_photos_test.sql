-- Your profile (Sprint 11): the private bucket profile-photos, its policies
-- on storage.objects, profiles.avatar_url and set_profile_photo; the birth
-- year read back with my_birth_year; the birthday switch read back; and the
-- new functions' grants and search_path.
--
-- The storage API runs each request as the signed-in role with the caller's
-- claims, so writing storage.objects here as each person meets the same
-- policies an upload, a download or a signed URL does.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner, born 1994) and Jordan (no year). Morgan joined,
--     then left.
--   Book Club:  Riley (owner).
--   Alex has a profile and no group. Casey has an account and no profile.
-- Done when: "Your profile: change your photo, name and birthday, and your
-- crew sees the new photo."
begin;
create extension if not exists pgtap with schema extensions;
select plan(62);
-- Storage says which call it is making; the app opens a photo with a signed link.
set local "storage.operation" to 'storage.object.sign';

select set_config('storage.allow_delete_query', 'true', true);

insert into public.profiles (id, display_name, birth_month, birth_day, birth_year) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14, 1994),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2, null),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30, null),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9, 1993),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25, null);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  perform public.join_group(current_setting('test.code'));
  perform public.leave_group(current_setting('test.usuals')::uuid);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;
reset role;

select set_config('test.sam_photo', '00000000-0000-4000-8000-000000000001/first.jpg', true);
select set_config('test.sam_photo2', '00000000-0000-4000-8000-000000000001/second.jpg', true);
select set_config('test.jordan_photo', '00000000-0000-4000-8000-000000000002/jordan.jpg', true);


-- The bucket -------------------------------------------------------------------------------

select results_eq(
  $$ select public, file_size_limit, allowed_mime_types from storage.buckets
      where id = 'profile-photos' $$,
  $$ values (false, 5242880::bigint, array['image/jpeg', 'image/png', 'image/webp', 'image/heic']) $$,
  'profile-photos is private, at most 5 MiB, JPEG, PNG, WebP or HEIC');
select results_eq(
  $$ select policyname::text collate "default", cmd::text collate "default",
            roles::text collate "default" from pg_policies
      where schemaname = 'storage' and tablename = 'objects'
      order by policyname $$,
  $$ values ('Members of a Rounds+ group add an event photo''s files', 'INSERT', '{authenticated}'),
            ('Members read their group''s photos', 'SELECT', '{authenticated}'),
            ('Owners add their group''s photo', 'INSERT', '{authenticated}'),
            ('Owners delete their group''s photo', 'DELETE', '{authenticated}'),
            ('Owners replace their group''s photo', 'UPDATE', '{authenticated}'),
            ('People add their own photo', 'INSERT', '{authenticated}'),
            ('People delete their own photo', 'DELETE', '{authenticated}'),
            ('People read their own and their crewmates'' photos', 'SELECT', '{authenticated}'),
            ('People replace their own photo', 'UPDATE', '{authenticated}'),
            ('Whoever sees an event photo opens its files', 'SELECT', '{authenticated}') $$,
  'storage.objects has exactly the four group-photo, four profile-photo and two event-photo policies, for signed-in callers only');
select is(
  (select count(*)::int from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and policyname like 'People%'
      and coalesce(qual, '') || coalesce(with_check, '') !~ 'bucket_id = ''profile-photos''::text'),
  0, 'each profile-photo policy is for the profile-photos bucket');


-- profile_photo_user_id ------------------------------------------------------------------

select is(public.profile_photo_user_id(current_setting('test.sam_photo')),
  '00000000-0000-4000-8000-000000000001'::uuid, '<user id>/<file name> gives the user id');
select is(public.profile_photo_user_id('00000000-0000-4000-8000-000000000001/a/b.jpg'), null::uuid,
  'a deeper path gives null');
select is(public.profile_photo_user_id('00000000-0000-4000-8000-000000000001/'), null::uuid,
  'no file name gives null');
select is(public.profile_photo_user_id('00000000-0000-4000-8000-00000000000A/x.jpg'), null::uuid,
  'an upper-case id gives null');
select is(public.profile_photo_user_id('me.jpg'), null::uuid, 'a loose file gives null');


-- Uploading ----------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', current_setting('test.sam_photo'), auth.uid()) $$,
  'Sam uploads a photo into his own folder');
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', current_setting('test.sam_photo2'), auth.uid()) $$,
  'and a second one');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', '00000000-0000-4000-8000-000000000002/sam.jpg', auth.uid()) $$,
  '42501', null, 'Sam can''t upload into Jordan''s folder');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', '00000000-0000-4000-8000-000000000001/a/b.jpg', auth.uid()) $$,
  '42501', null, 'nor into a deeper folder');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', 'loose.jpg', auth.uid()) $$,
  '42501', null, 'nor outside any folder');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', current_setting('test.jordan_photo'), auth.uid()) $$,
  'Jordan uploads into his own folder');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', '00000000-0000-4000-8000-000000000004/riley.jpg', auth.uid()) $$,
  'Riley, in another group, uploads into hers');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', '00000000-0000-4000-8000-000000000003/alex.jpg', auth.uid()) $$,
  'Alex, in no group, uploads into his');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ insert into storage.objects (bucket_id, name)
     values ('profile-photos', '00000000-0000-4000-8000-000000000001/anon.jpg') $$,
  '42501', null, 'signed out: can''t upload');
reset role;


-- Reading ----------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select name collate "default" from storage.objects where bucket_id = 'profile-photos' order by name $$,
  $$ values (current_setting('test.sam_photo')), (current_setting('test.sam_photo2')),
            (current_setting('test.jordan_photo')) $$,
  'Jordan reads his own photo and his crewmate Sam''s, not Riley''s or Alex''s');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(
  (select count(*)::int from storage.objects where bucket_id = 'profile-photos'),
  3, 'Sam reads the same three');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is((select count(*)::int from storage.objects where bucket_id = 'profile-photos'), 0,
  'Morgan, who left, reads no one''s photo');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select results_eq(
  $$ select name collate "default" from storage.objects where bucket_id = 'profile-photos' $$,
  $$ values ('00000000-0000-4000-8000-000000000004/riley.jpg') $$,
  'Riley, in another group, reads only her own');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select name collate "default" from storage.objects where bucket_id = 'profile-photos' $$,
  $$ values ('00000000-0000-4000-8000-000000000003/alex.jpg') $$,
  'Alex, in no group, reads his own');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select is((select count(*)::int from storage.objects), 0, 'signed out: reads no photo');
reset role;


-- Replacing and deleting ---------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ update storage.objects set name = '00000000-0000-4000-8000-000000000002/stolen.jpg'
      where name = current_setting('test.sam_photo') $$,
  'a crewmate''s change to Sam''s photo raises nothing');
select lives_ok(
  $$ delete from storage.objects where name = current_setting('test.sam_photo') $$,
  'nor does a crewmate''s delete');
reset role;
select is(
  (select count(*)::int from storage.objects where name = current_setting('test.sam_photo')),
  1, 'and the photo is untouched');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ update storage.objects set name = '00000000-0000-4000-8000-000000000002/moved.jpg'
      where name = current_setting('test.sam_photo2') $$,
  '42501', null, 'Sam can''t move his photo into Jordan''s folder');
select lives_ok(
  $$ update storage.objects set metadata = '{"mimetype": "image/jpeg"}'
      where name = current_setting('test.sam_photo2') $$,
  'Sam replaces his photo''s details');
reset role;


-- set_profile_photo ----------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok($$ select public.set_profile_photo(current_setting('test.sam_photo')) $$,
  'Sam sets his photo');
select results_eq($$ select avatar_url from public.profiles where id = auth.uid() $$,
  $$ values (current_setting('test.sam_photo')) $$, 'and reads its path back');
select throws_ok($$ select public.set_profile_photo(current_setting('test.jordan_photo')) $$,
  '23514', 'photo_path must be <user_id>/<file name>', 'Sam can''t set Jordan''s photo as his');
select throws_ok(
  $$ select public.set_profile_photo('00000000-0000-4000-8000-000000000001/missing.jpg') $$,
  'RD024', 'photo_not_found', 'nor a photo that was never uploaded');
select throws_ok($$ update public.profiles set avatar_url = null where id = auth.uid() $$,
  '42501', null, 'nobody writes avatar_url directly');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select avatar_url from public.profiles where id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values (current_setting('test.sam_photo')) $$,
  'Done when: his crewmate Jordan reads the new photo''s path');
select lives_ok($$ select public.set_profile_photo(current_setting('test.jordan_photo')) $$,
  'Jordan sets his own');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is(
  (select count(*)::int from public.profiles where avatar_url is not null),
  0, 'Riley, in another group, reads no one''s path');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is(
  (select count(*)::int from public.profiles where avatar_url is not null),
  0, 'nor does Morgan, who left');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok($$ select public.set_profile_photo(null) $$, 'Sam clears his photo');
select results_eq($$ select avatar_url from public.profiles where id = auth.uid() $$,
  $$ values (null::text) $$, 'and it reads null');
reset role;
select is(
  (select count(*)::int from storage.objects where name = current_setting('test.sam_photo')),
  1, 'the old object isn''t touched: the app deletes it');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select throws_ok($$ select public.set_profile_photo(null) $$, 'RD002', 'no_profile',
  'no profile: set_profile_photo is refused');
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.set_profile_photo(null) $$, 'RD001', 'not_signed_in',
  'no user is refused');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select public.set_profile_photo(null) $$, '42501', null,
  'signed out: can''t run it');
select throws_ok($$ select avatar_url from public.profiles $$, '42501', null,
  'signed out: can''t read a photo path');
reset role;


-- my_birth_year --------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(public.my_birth_year(), 1994::smallint, 'Sam reads his own birth year');
select throws_ok($$ select birth_year from public.profiles where id = auth.uid() $$, '42501', null,
  'and still can''t select it directly');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(public.my_birth_year(), null::smallint, 'Jordan gave none: null, never Sam''s');
select lives_ok($$ update public.profiles set birth_year = 1995 where id = auth.uid() $$,
  'Jordan adds his year with the edit form''s update');
select is(public.my_birth_year(), 1995::smallint, 'and reads it back');
select lives_ok(
  $$ update public.profiles set display_name = 'Jordy', birth_month = 8, birth_day = 3
      where id = auth.uid() $$,
  'and changes his name and birthday');
select results_eq(
  $$ select display_name, birth_month, birth_day from public.profiles where id = auth.uid() $$,
  $$ values ('Jordy'::text, 8::smallint, 3::smallint) $$, 'which read back');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(public.my_birth_year(), 1994::smallint, 'Sam''s is still his own');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select is(public.my_birth_year(), null::smallint, 'no profile: null');
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.my_birth_year() $$, 'RD001', 'not_signed_in', 'no user is refused');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select public.my_birth_year() $$, '42501', null, 'signed out: can''t run it');
reset role;


-- The birthday switch, read back ---------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok($$ update public.profiles set birthday_reminders = false where id = auth.uid() $$,
  'Jordan keeps his birthday quiet');
select is(public.birthday_reminders_on(), false, 'birthday_reminders_on reads his own switch back');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(public.birthday_reminders_on(), true, 'and Sam''s is his own, still on');
reset role;


-- Grants and search_path -------------------------------------------------------------------------

select is(
  (select array_agg(proname::text order by proname) from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('my_birth_year', 'set_profile_photo', 'my_notification_prefs',
                      'set_notification_prefs', 'my_calendar_feed', 'set_calendar_birthdays',
                      'replace_calendar_link', 'calendar_feed', 'delete_account',
                      'refuse_deleted_account', 'profile_photo_user_id')
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  array['calendar_feed', 'delete_account', 'my_birth_year', 'my_calendar_feed',
        'my_notification_prefs', 'profile_photo_user_id', 'refuse_deleted_account',
        'replace_calendar_link', 'set_calendar_birthdays', 'set_notification_prefs',
        'set_profile_photo'],
  'every Sprint 11 function sets search_path to pg_catalog, pg_temp');
select is(
  (select array_agg(proname::text order by proname) from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('my_birth_year', 'set_profile_photo', 'my_notification_prefs',
                      'set_notification_prefs', 'my_calendar_feed', 'set_calendar_birthdays',
                      'replace_calendar_link', 'calendar_feed', 'delete_account',
                      'refuse_deleted_account', 'profile_photo_user_id')
      and has_function_privilege('authenticated', oid, 'EXECUTE')),
  array['delete_account', 'my_birth_year', 'my_calendar_feed', 'my_notification_prefs',
        'profile_photo_user_id', 'replace_calendar_link', 'set_calendar_birthdays',
        'set_notification_prefs', 'set_profile_photo'],
  'signed in: runs the app''s nine and the path helper, never calendar_feed or the trigger');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('my_birth_year', 'set_profile_photo', 'my_notification_prefs',
                      'set_notification_prefs', 'my_calendar_feed', 'set_calendar_birthdays',
                      'replace_calendar_link', 'calendar_feed', 'delete_account',
                      'refuse_deleted_account', 'profile_photo_user_id')
      and (has_function_privilege('anon', oid, 'EXECUTE')
           or has_function_privilege('public', oid, 'EXECUTE'))),
  0, 'signed out: runs none of them');
select column_privs_are('public', 'profiles', 'avatar_url', 'authenticated', array['SELECT'],
  'profiles.avatar_url: read, never written directly');

select * from finish();
rollback;
