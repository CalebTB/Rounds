-- invite_preview: what an invite link shows before anyone signs in (Sprint 13).
--
-- Sam starts The Usuals; Jordan, Alex and Casey join, in that order, and
-- Morgan joined and left. Jordan made the invite, code K7Q2XM, set by hand,
-- and has a photo. Riley starts Book Club, whose event is sooner than any of
-- The Usuals'. Taylor has a profile and no group. Every call carries its own
-- network address, so the miss limit (invite_preview_misses_test.sql) never
-- gets in the way. Inside one test every now() is the same moment.
begin;
create extension if not exists pgtap with schema extensions;
select plan(27);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 6, 6);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform public.group_invite(current_setting('test.usuals')::uuid);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform set_config('test.book', public.start_group('Book Club')::text, true); end $$;

reset role;
update public.group_invites
   set code = 'K7Q2XM', created_by = '00000000-0000-4000-8000-000000000002'
 where group_id = current_setting('test.usuals')::uuid;

insert into public.memberships (group_id, user_id, role, joined_at, left_at) values
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000002', 'member', now() - interval '20 days', null),
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000003', 'member', now() - interval '10 days', null),
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000005', 'member', now() - interval '5 days', null),
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000006', 'member', now() - interval '25 days', now() - interval '1 day');
update public.memberships set joined_at = now() - interval '30 days'
 where group_id = current_setting('test.usuals')::uuid
   and user_id = '00000000-0000-4000-8000-000000000001';

update public.profiles set avatar_url = '00000000-0000-4000-8000-000000000002/me.jpg'
 where id = '00000000-0000-4000-8000-000000000002';
update public.groups set photo_url = current_setting('test.usuals') || '/usuals.jpg'
 where id = current_setting('test.usuals')::uuid;

insert into public.events (group_id, creator_id, title, status, cancelled_at, starts_at, place_name, address) values
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
   'Last night', 'scheduled', null, now() - interval '1 day', 'Sam''s', null),
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
   'Brunch', 'cancelled', now(), now() + interval '1 hour', 'Cafe', null),
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000002',
   'Friendsgiving', 'scheduled', null, now() + interval '2 days', 'Jordan''s', '1 Elm Street'),
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
   'Later', 'scheduled', null, now() + interval '5 days', null, null),
  (current_setting('test.book')::uuid, '00000000-0000-4000-8000-000000000004',
   'Book night', 'scheduled', null, now() + interval '30 minutes', 'Library', null);
insert into public.events (group_id, creator_id, title, status) values
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001', 'When?', 'polling');


-- Who can call it -------------------------------------------------------------

select ok(
  has_function_privilege('anon', 'public.invite_preview(text)', 'execute')
  and has_function_privilege('authenticated', 'public.invite_preview(text)', 'execute'),
  'anon and authenticated can call invite_preview'
);
select ok(
  not exists (
    select 1 from pg_catalog.pg_proc p, aclexplode(p.proacl) a
     where p.oid = 'public.invite_preview(text)'::regprocedure
       and a.grantee = 0),
  'PUBLIC has no grant on invite_preview'
);
select ok(
  (select prosecdef and proconfig = array['search_path=pg_catalog, pg_temp']
     from pg_catalog.pg_proc where oid = 'public.invite_preview(text)'::regprocedure),
  'invite_preview is security definer with search_path pg_catalog, pg_temp'
);


-- Live, signed out ------------------------------------------------------------

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
set local request.headers to '{"x-forwarded-for": "203.0.113.1"}';

select results_eq(
  $$ select status, group_id, group_name, group_photo_path, inviter_first_name,
            inviter_photo_path, member_count, faces
       from public.invite_preview('K7Q2XM') $$,
  $$ values ('live'::text, current_setting('test.usuals')::uuid, 'The Usuals'::text,
             current_setting('test.usuals') || '/usuals.jpg',
             'Jordan'::text, '00000000-0000-4000-8000-000000000002/me.jpg'::text, 4,
             '[{"first_name": "Jordan", "photo_path": "00000000-0000-4000-8000-000000000002/me.jpg"},
               {"first_name": "Sam", "photo_path": null},
               {"first_name": "Alex", "photo_path": null}]'::jsonb) $$,
  'signed out, a live code shows the group, the inviter, 4 active members and 3 faces, the inviter first'
);

select results_eq(
  $$ select next_event_title, next_event_starts_at, next_event_starts_on,
            next_event_time_zone, next_event_place_name
       from public.invite_preview('K7Q2XM') $$,
  $$ values ('Friendsgiving'::text, now() + interval '2 days', null::date, 'UTC'::text, 'Jordan''s'::text) $$,
  'up next is the soonest scheduled event to come: not the past one, the cancelled one, the poll or Book Club''s'
);

select is(
  (select status from public.invite_preview(' k7q-2x m ')),
  'live',
  'the code is read in any case, with spaces and hyphens ignored'
);

select ok(
  (select to_jsonb(p)::text from public.invite_preview('K7Q2XM') p)
    !~* ('@|1 Elm Street|Riley|Book|Morgan|Casey|Taylor|'
         || current_setting('test.book')
         || '|00000000-0000-4000-8000-00000000000[134567]'),
  'nothing from another group, no address, no email, no left member, no fourth face, no id but in the photo paths'
);

select is(
  (select count(*) from public.invite_preview('K7Q2XM')),
  1::bigint,
  'one row'
);


-- Live, signed in --------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is(
  (select group_name from public.invite_preview('K7Q2XM')),
  'The Usuals',
  'signed in with no group (Taylor), the preview shows'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is(
  (select next_event_title from public.invite_preview('K7Q2XM')),
  'Friendsgiving',
  'signed in to another group (Riley), the preview is still The Usuals'' alone'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is(
  (select member_count from public.invite_preview('K7Q2XM')),
  4,
  'a member (Alex) sees the same preview'
);


-- All-day events ----------------------------------------------------------------

reset role;
insert into public.events (group_id, creator_id, title, starts_on, time_zone) values
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
   'Yesterday all day', (now() at time zone 'UTC')::date - 1, 'UTC'),
  (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
   'Today all day', (now() at time zone 'UTC')::date, 'UTC');
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select results_eq(
  $$ select next_event_title, next_event_starts_at, next_event_starts_on, next_event_time_zone
       from public.invite_preview('K7Q2XM') $$,
  $$ values ('Today all day'::text, null::timestamptz, (now() at time zone 'UTC')::date, 'UTC'::text) $$,
  'an all-day event counts all its day, and comes back with starts_on and no starts_at'
);


-- No event to come ----------------------------------------------------------------

reset role;
update public.events set status = 'cancelled', cancelled_at = now()
 where group_id = current_setting('test.usuals')::uuid and status = 'scheduled'
   and title in ('Friendsgiving', 'Later', 'Today all day');
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select results_eq(
  $$ select status, next_event_title, next_event_starts_at, next_event_starts_on,
            next_event_time_zone, next_event_place_name
       from public.invite_preview('K7Q2XM') $$,
  $$ values ('live'::text, null::text, null::timestamptz, null::date, null::text, null::text) $$,
  'with only past, cancelled and polling events, nothing is up next'
);


-- Unknown --------------------------------------------------------------------------

select results_eq(
  $$ select * from public.invite_preview('ZZZZZZ') $$,
  $$ values ('unknown'::text, null::uuid, null::text, null::text, null::text, null::text,
             null::integer, null::jsonb, null::text, null::timestamptz, null::date,
             null::text, null::text) $$,
  'an unknown code returns status unknown and nothing else'
);
select is(
  (select status from public.invite_preview(null)),
  'unknown',
  'no code at all reads as unknown'
);


-- Replaced, then expired -------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.replace_group_invite(current_setting('test.usuals')::uuid); end $$;

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select results_eq(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  $$ values ('expired'::text, null::uuid, null::text, null::text, 'Jordan'::text, null::text,
             null::integer, null::jsonb, null::text, null::timestamptz, null::date,
             null::text, null::text) $$,
  'a replaced (revoked) code returns expired and the first name of who made it, nothing else'
);
select is(
  (select count(*) from public.invite_preview('k7q2xm') p,
          jsonb_each(to_jsonb(p) - 'status' - 'inviter_first_name') j
    where j.value <> 'null'::jsonb),
  0::bigint,
  'a revoked code leaks no other column'
);

reset role;
select set_config('test.new_code',
  (select gi.code from public.group_invites gi
    where gi.group_id = current_setting('test.usuals')::uuid and gi.revoked_at is null), true);
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select results_eq(
  $$ select status, inviter_first_name, inviter_photo_path, group_name
       from public.invite_preview(current_setting('test.new_code')) $$,
  $$ values ('live'::text, 'Alex'::text, null::text, 'The Usuals'::text) $$,
  'the new code is live, from Alex, who replaced it'
);

reset role;
update public.group_invites
   set created_at = now() - interval '8 days', expires_at = now() - interval '1 day'
 where code = current_setting('test.new_code');
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';

select results_eq(
  $$ select * from public.invite_preview(current_setting('test.new_code')) $$,
  $$ values ('expired'::text, null::uuid, null::text, null::text, 'Alex'::text, null::text,
             null::integer, null::jsonb, null::text, null::timestamptz, null::date,
             null::text, null::text) $$,
  'an expired code returns expired and the inviter''s first name only, signed in too'
);
select is(
  (select count(*) from public.invite_preview(current_setting('test.new_code')) p,
          jsonb_each(to_jsonb(p) - 'status' - 'inviter_first_name') j
    where j.value <> 'null'::jsonb),
  0::bigint,
  'an expired code leaks no other column'
);


-- Faces: fewer than three, and the inviter gone ------------------------------------

reset role;
insert into public.group_invites (group_id, code, created_by, expires_at)
values (current_setting('test.book')::uuid, 'BKQ2XM', '00000000-0000-4000-8000-000000000004',
        now() + interval '7 days')
on conflict do nothing;
update public.group_invites set code = 'BKQ2XM'
 where group_id = current_setting('test.book')::uuid and revoked_at is null;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select results_eq(
  $$ select status, group_name, member_count, faces, next_event_title, next_event_place_name
       from public.invite_preview('BKQ2XM') $$,
  $$ values ('live'::text, 'Book Club'::text, 1,
             '[{"first_name": "Riley", "photo_path": null}]'::jsonb,
             'Book night'::text, 'Library'::text) $$,
  'a group of one shows one face, and its own next event'
);

reset role;
update public.memberships set left_at = now()
 where group_id = current_setting('test.usuals')::uuid
   and user_id = '00000000-0000-4000-8000-000000000003';
update public.group_invites
   set created_at = now(), expires_at = now() + interval '7 days'
 where code = current_setting('test.new_code');
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select results_eq(
  $$ select inviter_first_name, member_count, faces
       from public.invite_preview(current_setting('test.new_code')) $$,
  $$ values ('Alex'::text, 3,
             '[{"first_name": "Sam", "photo_path": null},
               {"first_name": "Jordan", "photo_path": "00000000-0000-4000-8000-000000000002/me.jpg"},
               {"first_name": "Casey", "photo_path": null}]'::jsonb) $$,
  'an inviter who has left is still named, but isn''t a face; the rest come by joined_at'
);


-- Nothing is counted for a live or expired code ---------------------------------------

reset role;
select is(
  (select count(*) from public.invite_preview_misses
    where address_hash = sha256(convert_to('203.0.113.1', 'UTF8'))),
  2::bigint,
  'only the two unknown codes were counted as misses'
);
select is(
  (select count(*) from public.invite_preview_misses
    where address_hash = convert_to('203.0.113.1', 'UTF8')),
  0::bigint,
  'the raw address is never stored'
);

-- The rows written by the calls above are rolled back with the test.
select is(
  (select value from public.app_config where key = 'invite_preview_misses_max_count'),
  '10'::jsonb,
  'the miss limit is 10, in app_config'
);
select is(
  (select value from public.app_config where key = 'invite_preview_misses_window_minutes'),
  '60'::jsonb,
  'the miss window is 60 minutes, in app_config'
);
select ok(
  obj_description('public.app_config'::regclass) ~ 'invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes',
  'app_config''s comment lists the new keys'
);

select * from finish();
rollback;
