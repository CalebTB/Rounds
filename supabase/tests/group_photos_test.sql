-- The group photo (Sprint 8): the private bucket group-photos, its policies
-- on storage.objects, groups.photo_url and set_group_photo.
--
-- The storage API runs each request as the signed-in role with the
-- caller's claims, so writing storage.objects here as each person meets
-- the same policies an upload, a download or a signed URL does.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner) and Jordan. Morgan joined, then left.
--   Book Club:  Riley (owner).
--   Alex has a profile and no group.
-- Done when: "A group photo set on one phone shows on another, everywhere
-- the letter tile did." The phones are a real-phone step; this proves the
-- second phone may read the path and the object.
begin;
create extension if not exists pgtap with schema extensions;
select plan(43);
-- Storage says which call it is making; the app opens a photo with a signed link.
set local "storage.operation" to 'storage.object.sign';

-- Deleting through SQL is guarded by Storage's own trigger; let it through,
-- so the policies are what decide.
select set_config('storage.allow_delete_query', 'true', true);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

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
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
end $$;
reset role;

select set_config('test.photo', current_setting('test.usuals') || '/first.jpg', true);
select set_config('test.photo2', current_setting('test.usuals') || '/second.jpg', true);

-- The bucket -------------------------------------------------------------------

select results_eq(
  $$ select public, file_size_limit, allowed_mime_types from storage.buckets
      where id = 'group-photos' $$,
  $$ values (false, 5242880::bigint, array['image/jpeg', 'image/png', 'image/webp', 'image/heic']) $$,
  'group-photos is private, at most 5 MiB, images only');
select results_eq(
  $$ select policyname::text collate "default", cmd::text collate "default",
            roles::text collate "default" from pg_policies
      where schemaname = 'storage' and tablename = 'objects'
        and coalesce(qual, '') || coalesce(with_check, '') ~ 'bucket_id = ''group-photos''::text'
      order by policyname $$,
  $$ values ('Members read their group''s photos', 'SELECT', '{authenticated}'),
            ('Owners add their group''s photo', 'INSERT', '{authenticated}'),
            ('Owners delete their group''s photo', 'DELETE', '{authenticated}'),
            ('Owners replace their group''s photo', 'UPDATE', '{authenticated}') $$,
  'storage.objects has exactly the four group-photo policies, for signed-in callers only');
-- Sprint 11 adds profile-photos' four and photos-1 event-photos' two;
-- profile_photos_test.sql lists all ten.
select is(
  (select count(*)::int from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and (coalesce(qual, '') || coalesce(with_check, '') ~ 'bucket_id = ''group-photos''::text')::int
        + (coalesce(qual, '') || coalesce(with_check, '') ~ 'bucket_id = ''profile-photos''::text')::int
        + (coalesce(qual, '') || coalesce(with_check, '') ~ 'bucket_id = ''event-photos''::text')::int <> 1),
  0, 'each storage policy is for one bucket alone: group-photos, profile-photos or event-photos');

-- group_photo_group_id ---------------------------------------------------------------

select is(public.group_photo_group_id(current_setting('test.photo')),
  current_setting('test.usuals')::uuid, 'a path''s group is its first segment');
select is(public.group_photo_group_id(upper(current_setting('test.photo'))), null::uuid,
  'an upper-case id is no group');
select is(public.group_photo_group_id(current_setting('test.usuals') || '/a/b.jpg'), null::uuid,
  'a deeper folder is no group');
select is(public.group_photo_group_id(current_setting('test.usuals') || '/'), null::uuid,
  'a folder with no file is no group');
select is(public.group_photo_group_id('not-a-uuid/a.jpg'), null::uuid,
  'a first segment that isn''t an id is no group, and no error');

-- Uploading ---------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.photo'), auth.uid()) $$,
  'the owner uploads a photo under the group''s id');
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.photo2'), auth.uid()) $$,
  'and a second one');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.book_club') || '/x.jpg', auth.uid()) $$,
  '42501', null, 'the owner can''t upload under another group');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.usuals') || '/a/b.jpg', auth.uid()) $$,
  '42501', null, 'nor into a deeper folder');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', 'loose.jpg', auth.uid()) $$,
  '42501', null, 'nor outside any group');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.usuals') || '/jordan.jpg', auth.uid()) $$,
  '42501', null, 'a member who isn''t the owner can''t upload');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.usuals') || '/riley.jpg', auth.uid()) $$,
  '42501', null, 'another group''s owner can''t upload to The Usuals');
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.book_club') || '/riley.jpg', auth.uid()) $$,
  'Riley uploads to her own group');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ insert into storage.objects (bucket_id, name)
     values ('group-photos', current_setting('test.usuals') || '/anon.jpg') $$,
  '42501', null, 'signed out: can''t upload');
reset role;

-- Reading ----------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select name collate "default" from storage.objects order by name $$,
  $$ values (current_setting('test.photo')), (current_setting('test.photo2')) $$,
  'a member reads the group''s photos, and not another group''s');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is((select count(*)::int from storage.objects), 0, 'someone who left reads no photo');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is((select count(*)::int from storage.objects), 0, 'someone in no group reads no photo');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select results_eq(
  $$ select name collate "default" from storage.objects $$,
  $$ values (current_setting('test.book_club') || '/riley.jpg') $$,
  'another group''s owner reads only her own group''s photo');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select is((select count(*)::int from storage.objects), 0, 'signed out: reads no photo');
reset role;

-- Replacing and deleting --------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ update storage.objects set name = current_setting('test.usuals') || '/mine.jpg'
      where name = current_setting('test.photo') $$,
  'a member''s change to a photo raises nothing');
select lives_ok(
  $$ delete from storage.objects where name = current_setting('test.photo') $$,
  'nor does a member''s delete');
reset role;
select is(
  (select count(*)::int from storage.objects where name = current_setting('test.photo')),
  1, 'and the photo is untouched');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ update storage.objects set name = current_setting('test.book_club') || '/moved.jpg'
      where name = current_setting('test.photo2') $$,
  '42501', null, 'the owner can''t move a photo into another group');
select lives_ok(
  $$ update storage.objects set metadata = '{"mimetype": "image/jpeg"}'
      where name = current_setting('test.photo2') $$,
  'the owner replaces a photo''s details');

-- set_group_photo ---------------------------------------------------------------

select lives_ok(
  $$ select public.set_group_photo(current_setting('test.usuals')::uuid, current_setting('test.photo')) $$,
  'the owner sets the group photo');
select throws_ok(
  $$ select public.set_group_photo(current_setting('test.usuals')::uuid,
       current_setting('test.book_club') || '/riley.jpg') $$,
  '23514', null, 'set photo: a path under another group is refused');
select throws_ok(
  $$ select public.set_group_photo(current_setting('test.usuals')::uuid, 'first.jpg') $$,
  '23514', null, 'set photo: a path with no group is refused');
select throws_ok(
  $$ select public.set_group_photo(current_setting('test.usuals')::uuid,
       current_setting('test.usuals') || '/missing.jpg') $$,
  'RD024', 'photo_not_found', 'set photo: a path with nothing uploaded is refused');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.set_group_photo(current_setting('test.usuals')::uuid, current_setting('test.photo2')) $$,
  'RD021', 'not_owner', 'set photo: a member who isn''t the owner is refused');
select is(
  (select photo_url from public.groups where id = current_setting('test.usuals')::uuid),
  current_setting('test.photo'),
  'Done when: another member''s phone reads the photo''s path from the group');
select is(
  (select count(*)::int from storage.objects where name = current_setting('test.photo')),
  1, 'and may read the object it names, so a signed URL can be made for it');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.set_group_photo(current_setting('test.usuals')::uuid, current_setting('test.photo2')) $$,
  'RD006', 'not_a_member', 'set photo: another group''s owner is refused');
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.set_group_photo(current_setting('test.usuals')::uuid, null) $$,
  'RD001', 'not_signed_in', 'set photo: no user is refused');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select public.set_group_photo(current_setting('test.usuals')::uuid, null) $$,
  '42501', null, 'set photo: signed out can''t run it');
reset role;

-- A new photo, then the old one deleted, as the app does it.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.set_group_photo(current_setting('test.usuals')::uuid, current_setting('test.photo2')) $$,
  'the owner sets a new photo');
select lives_ok(
  $$ delete from storage.objects where name = current_setting('test.photo') $$,
  'and deletes the old one');
reset role;
select results_eq(
  $$ select (select photo_url from public.groups where id = current_setting('test.usuals')::uuid),
            (select count(*)::int from storage.objects where name = current_setting('test.photo')) $$,
  $$ values (current_setting('test.photo2'), 0) $$,
  'the group shows the new photo, and the old object is gone');

-- After a transfer the new owner holds the photo.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.transfer_ownership(current_setting('test.usuals')::uuid,
    '00000000-0000-4000-8000-000000000002');
end $$;
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.usuals') || '/sam.jpg', auth.uid()) $$,
  '42501', null, 'after a transfer, the old owner can''t upload');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.set_group_photo(current_setting('test.usuals')::uuid, null) $$,
  'and the new owner clears the photo');
select is(
  (select photo_url from public.groups where id = current_setting('test.usuals')::uuid),
  null, 'null brings the letter tile back');
reset role;

select * from finish();
rollback;
