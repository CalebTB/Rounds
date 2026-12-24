-- At most photo_folder_max_count photos in one folder (Sprint 14.5), in
-- profile-photos (<user id>/<file>) and group-photos (<group id>/<file>).
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner) and Jordan.
--   Book Club:  Riley (owner).
-- Done when: "a sixth photo in one folder is refused."
begin;
create extension if not exists pgtap with schema extensions;
select plan(23);
-- Storage says which call it is making; the app opens a photo with a signed link.
set local "storage.operation" to 'storage.object.sign';

-- Storage refuses a direct delete unless this is set; the policies still apply.
select set_config('storage.allow_delete_query', 'true', true);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9);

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
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform set_config('test.book_club', public.start_group('Book Club')::text, true); end $$;
reset role;

select is(
  (select value from public.app_config where key = 'photo_folder_max_count'),
  '5'::jsonb, 'the cap is 5 photos per folder, in app_config');


-- Profile photos: Sam's folder ---------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     select 'profile-photos', '00000000-0000-4000-8000-000000000001/' || i || '.jpg', auth.uid()
       from generate_series(1, 5) i $$,
  'profile: Sam uploads 5 photos to his folder');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', '00000000-0000-4000-8000-000000000001/6.jpg', auth.uid()) $$,
  '42501', null, 'profile: a 6th photo in his folder is refused');
select lives_ok(
  $$ delete from storage.objects
      where bucket_id = 'profile-photos'
        and name = '00000000-0000-4000-8000-000000000001/1.jpg' $$,
  'profile: Sam deletes one');
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', '00000000-0000-4000-8000-000000000001/6.jpg', auth.uid()) $$,
  'profile: then a new one fits');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', '00000000-0000-4000-8000-000000000001/7.jpg', auth.uid()) $$,
  '42501', null, 'profile: and the next is refused again');

-- Jordan's folder has its own count.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', '00000000-0000-4000-8000-000000000002/1.jpg', auth.uid()) $$,
  'profile: Jordan''s folder has its own count');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     select 'profile-photos', '00000000-0000-4000-8000-000000000002/b' || i || '.jpg', auth.uid()
       from generate_series(1, 5) i $$,
  '42501', null, 'profile: 5 more at once, which would make 6, are refused together');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('profile-photos', '00000000-0000-4000-8000-000000000001/8.jpg', auth.uid()) $$,
  '42501', null, 'profile: Jordan still can''t upload to Sam''s folder');
select is(
  public.photo_folder_has_room('profile-photos', '00000000-0000-4000-8000-000000000004/x.jpg'),
  false, 'profile: the folder check answers false for someone else''s folder, telling nothing');
reset role;

select is(
  (select count(*)::int from storage.objects
    where bucket_id = 'profile-photos'
      and name like '00000000-0000-4000-8000-000000000001/%'),
  5, 'profile: Sam''s folder holds 5');

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ insert into storage.objects (bucket_id, name)
     values ('profile-photos', '00000000-0000-4000-8000-000000000002/2.jpg') $$,
  '42501', null, 'profile: signed out, nothing is uploaded');
select throws_ok(
  $$ select public.photo_folder_has_room('profile-photos', '00000000-0000-4000-8000-000000000002/2.jpg') $$,
  '42501', null, 'signed out: can''t run the folder check');
reset role;


-- Group photos: The Usuals' folder ------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     select 'group-photos', current_setting('test.usuals') || '/' || i || '.jpg', auth.uid()
       from generate_series(1, 5) i $$,
  'group: Sam, the owner, uploads 5 photos to The Usuals'' folder');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.usuals') || '/6.jpg', auth.uid()) $$,
  '42501', null, 'group: a 6th photo in the group''s folder is refused');
select lives_ok(
  $$ delete from storage.objects
      where bucket_id = 'group-photos'
        and name = current_setting('test.usuals') || '/1.jpg' $$,
  'group: Sam deletes one');
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.usuals') || '/6.jpg', auth.uid()) $$,
  'group: then a new one fits');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.usuals') || '/7.jpg', auth.uid()) $$,
  '42501', null, 'group: and the next is refused again');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.usuals') || '/8.jpg', auth.uid()) $$,
  '42501', null, 'group: Jordan, a member but not the owner, still can''t upload');
select is(
  public.photo_folder_has_room('group-photos', current_setting('test.usuals') || '/x.jpg'),
  false, 'group: the folder check answers false for a group the caller doesn''t own');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('group-photos', current_setting('test.book_club') || '/1.jpg', auth.uid()) $$,
  'group: Book Club''s folder has its own count');
reset role;

select is(
  (select count(*)::int from storage.objects
    where bucket_id = 'group-photos'
      and name like current_setting('test.usuals') || '/%'),
  5, 'group: The Usuals'' folder holds 5');

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ insert into storage.objects (bucket_id, name)
     values ('group-photos', current_setting('test.book_club') || '/2.jpg') $$,
  '42501', null, 'group: signed out, nothing is uploaded');
reset role;

select * from finish();
rollback;
