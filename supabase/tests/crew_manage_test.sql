-- Manage group (Sprint 8): rename_group, replace_group_invite,
-- transfer_ownership, leave_group and remove_member, and coming back.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner), Jordan, Alex and Morgan. Sam hosts Game night
--     (8 PM Central, Jan 15 2030); Alex and Morgan reply Going.
--   Book Club:  Riley (owner) and Casey.
--   Taylor has no profile.
-- Each function is tried as the owner, a member, someone in another group,
-- someone who has gone, a caller with no user, and signed out.
-- Done when:
--   "An owner can't leave until ownership is transferred, and is a member
--    afterwards."
--   "A removed member loses the group's events at once on their own phone,
--    and can rejoin with a new code."
--   "After Make a new code, the old code is refused."
begin;
create extension if not exists pgtap with schema extensions;
select plan(84);

set local timezone to 'Asia/Tokyo';

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day, birth_year) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14, 1994),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2, 1995),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30, null),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9, 1993),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29, 1996),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25, 1992);

set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.first_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;

do $$
declare
  i integer;
begin
  foreach i in array array[2, 3, 6] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.first_code'));
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select i.code from public.group_invite(current_setting('test.book_club')::uuid) i), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.book_club_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.game', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_at => '2030-01-15 20:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.game')::uuid, auth.uid(), 'going');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.game')::uuid, auth.uid(), 'going');

reset role;

-- Alex joined long ago, so coming back can be told apart from the first time.
update public.memberships set joined_at = '2026-01-01 12:00 UTC'
 where user_id = '00000000-0000-4000-8000-000000000003';


-- rename_group ------------------------------------------------------------------

set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, 'Jordan''s') $$,
  'RD021', 'not_owner', 'rename: a member who isn''t the owner is refused');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, 'Taken') $$,
  'RD006', 'not_a_member', 'rename: another group''s owner is refused as not a member');
select throws_ok(
  $$ select public.rename_group('00000000-0000-4000-8000-0000000000ff', 'Nowhere') $$,
  'RD006', 'not_a_member', 'rename: no such group reads the same as not a member');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, 'Taken') $$,
  'RD006', 'not_a_member', 'rename: someone with no profile is refused as not a member');

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, 'Taken') $$,
  'RD001', 'not_signed_in', 'rename: no user is refused');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, '  Friday Crew  ') $$,
  'rename: the owner renames the group');
select is(
  (select name from public.groups where id = current_setting('test.usuals')::uuid),
  'Friday Crew', 'rename: the name is trimmed');
select throws_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, '   ') $$,
  '23514', null, 'rename: a blank name is refused');
select throws_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, null) $$,
  '23514', null, 'rename: no name is refused');
select throws_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, repeat('x', 41)) $$,
  '23514', null, 'rename: a name longer than group_name_max_length is refused');
select throws_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, E'Two\nlines') $$,
  '23514', null, 'rename: a name on two lines is refused');
select lives_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, repeat('x', 40)) $$,
  'rename: a name of exactly group_name_max_length is fine');
select lives_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, 'The Usuals') $$,
  'rename: and back');
select throws_ok(
  $$ update public.groups set name = 'Direct' $$,
  '42501', null, 'rename: the owner still can''t write groups directly');

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, 'Crashers') $$,
  '42501', null, 'rename: signed out can''t run it');
reset role;
select is(
  (select name from public.groups where id = current_setting('test.usuals')::uuid),
  'The Usuals', 'rename: only the owner''s renames landed');


-- replace_group_invite: Make a new code -----------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform set_config('test.second_code',
    (select r.code from public.replace_group_invite(current_setting('test.usuals')::uuid) r), true);
end $$;

select isnt(current_setting('test.second_code'), current_setting('test.first_code'),
  'new code: a member who isn''t the owner makes a new code, and it is a different one');
select ok(current_setting('test.second_code') ~ '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$',
  'new code: eight characters from the invite alphabet');
select results_eq(
  $$ select r.expires_at = now() + interval '7 days'
       from public.replace_group_invite(current_setting('test.usuals')::uuid) r $$,
  $$ values (true) $$,
  'new code: it is good for 7 days');
do $$ begin
  perform set_config('test.second_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
select results_eq(
  $$ select code from public.group_invites where revoked_at is null
        and group_id = current_setting('test.usuals')::uuid $$,
  $$ values (current_setting('test.second_code')) $$,
  'new code: it is the one live invite, and group_invite hands it out');
select is(
  (select count(*)::int from public.group_invites
    where group_id = current_setting('test.usuals')::uuid and revoked_at is not null),
  2, 'new code: each code it replaced is revoked');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select * from public.replace_group_invite(current_setting('test.usuals')::uuid) $$,
  'RD006', 'not_a_member', 'new code: someone in another group is refused');
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select * from public.replace_group_invite(current_setting('test.usuals')::uuid) $$,
  'RD001', 'not_signed_in', 'new code: no user is refused');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select * from public.replace_group_invite(current_setting('test.usuals')::uuid) $$,
  '42501', null, 'new code: signed out can''t run it');
reset role;

-- Casey leaves Book Club, so she can try The Usuals' codes.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select lives_ok($$ select public.leave_group(current_setting('test.book_club')::uuid) $$,
  'leave: Casey leaves Book Club');
select throws_ok(
  $$ select public.join_group(current_setting('test.first_code')) $$,
  'RD005', 'invite_code_expired',
  'Done when: after Make a new code, the old code is refused');
select is(
  public.join_group(current_setting('test.second_code')),
  current_setting('test.usuals')::uuid,
  'and the new code works');


-- transfer_ownership, and an owner leaving ----------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.leave_group(current_setting('test.usuals')::uuid) $$,
  'RD022', 'owner_must_transfer', 'Done when: the owner can''t leave before transferring');
select ok(public.is_group_member(current_setting('test.usuals')::uuid),
  'and is still a member');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.transfer_ownership(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000002') $$,
  'RD021', 'not_owner', 'transfer: a member can''t take the group');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.transfer_ownership(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000004') $$,
  'RD006', 'not_a_member', 'transfer: someone in another group is refused');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.transfer_ownership(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000001') $$,
  'RD023', 'member_not_found', 'transfer: not to yourself');
select throws_ok(
  $$ select public.transfer_ownership(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000004') $$,
  'RD023', 'member_not_found', 'transfer: not to someone in another group');
select throws_ok(
  $$ select public.transfer_ownership(current_setting('test.usuals')::uuid, null) $$,
  'RD023', 'member_not_found', 'transfer: not to nobody');
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.transfer_ownership(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000002') $$,
  'RD001', 'not_signed_in', 'transfer: no user is refused');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select public.transfer_ownership(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000002') $$,
  '42501', null, 'transfer: signed out can''t run it');
reset role;

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.transfer_ownership(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000002') $$,
  'transfer: Sam hands The Usuals to Jordan');
select results_eq(
  $$ select g.owner_id, m.user_id, m.role, m.left_at is null
       from public.groups g
       join public.memberships m on m.group_id = g.id
      where g.id = current_setting('test.usuals')::uuid
        and m.user_id in ('00000000-0000-4000-8000-000000000001',
                          '00000000-0000-4000-8000-000000000002')
      order by m.user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, '00000000-0000-4000-8000-000000000001'::uuid, 'member'::text, true),
            ('00000000-0000-4000-8000-000000000002'::uuid, '00000000-0000-4000-8000-000000000002'::uuid, 'owner'::text, true) $$,
  'Done when: the owner and both roles move together, and Sam is a member afterwards');
select is(
  (select count(*)::int from public.memberships
    where group_id = current_setting('test.usuals')::uuid and role = 'owner'),
  1, 'transfer: one owner');
select throws_ok(
  $$ select public.transfer_ownership(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000003') $$,
  'RD021', 'not_owner', 'transfer: a second transfer by the old owner is refused');
select throws_ok(
  $$ select public.rename_group(current_setting('test.usuals')::uuid, 'Sam''s') $$,
  'RD021', 'not_owner', 'transfer: the old owner can''t rename any more');
select results_eq(
  $$ select count(*)::int from public.events where group_id = current_setting('test.usuals')::uuid $$,
  $$ values (1) $$, 'transfer: Sam still reads the group''s events');


-- remove_member ---------------------------------------------------------------------

-- What Alex reads while a member.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select (select count(*)::int from public.groups),
            (select count(*)::int from public.events),
            (select count(*)::int from public.rsvps),
            (select count(*)::int from public.group_invites),
            (select count(*)::int from public.profiles),
            (select count(*)::int from public.reminders) $$,
  $$ values (1, 1, 3, 3, 5, 3) $$,
  'remove: before, Alex reads the group, Game night, its three replies (Sam''s Going as its host), the invites, five profiles and his three reminders');

select throws_ok(
  $$ select public.remove_member(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000006') $$,
  'RD021', 'not_owner', 'remove: a member can''t remove anyone');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.remove_member(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000003') $$,
  'RD006', 'not_a_member', 'remove: someone in another group is refused');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.remove_member(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000002') $$,
  'RD023', 'member_not_found', 'remove: the owner can''t remove themselves');
select throws_ok(
  $$ select public.remove_member(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000004') $$,
  'RD023', 'member_not_found', 'remove: not someone in another group');
select throws_ok(
  $$ select public.remove_member(current_setting('test.usuals')::uuid, null) $$,
  'RD023', 'member_not_found', 'remove: not nobody');
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.remove_member(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000003') $$,
  'RD001', 'not_signed_in', 'remove: no user is refused');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select public.remove_member(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000003') $$,
  '42501', null, 'remove: signed out can''t run it');
reset role;

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.remove_member(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000003') $$,
  'remove: Jordan, now the owner, removes Alex');
select throws_ok(
  $$ select public.remove_member(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000003') $$,
  'RD023', 'member_not_found', 'remove: someone already gone can''t be removed again');

-- What Alex reads now.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select (select count(*)::int from public.groups),
            (select count(*)::int from public.events),
            (select count(*)::int from public.rsvps),
            (select count(*)::int from public.group_invites),
            (select count(*)::int from public.reminders) $$,
  $$ values (0, 0, 0, 0, 0) $$,
  'Done when: once removed, Alex reads no group, event, reply, invite or reminder, at once');
select results_eq(
  $$ select id from public.profiles $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid) $$,
  'remove: Alex reads only his own profile');
select results_eq(
  $$ select user_id, group_id, role, left_at is not null from public.memberships $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid, current_setting('test.usuals')::uuid,
             'member'::text, true) $$,
  'remove: Alex reads his own membership, now with left_at, and nobody else''s: the row Realtime sends his phone');
select ok(not public.is_group_member(current_setting('test.usuals')::uuid),
  'remove: is_group_member is false for Alex');
select throws_ok(
  $$ select * from public.group_invite(current_setting('test.usuals')::uuid) $$,
  'RD006', 'not_a_member', 'remove: Alex can''t get an invite');
select throws_ok(
  $$ select public.leave_group(current_setting('test.usuals')::uuid) $$,
  'RD006', 'not_a_member', 'remove: Alex can''t leave again');
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.game')::uuid, auth.uid(), 'maybe')
     on conflict (event_id, user_id) do update set response = excluded.response $$,
  '42501', null, 'remove: Alex can''t change his reply');
select throws_ok(
  $$ select public.join_group(current_setting('test.second_code')) $$,
  'RD005', 'invite_code_expired',
  'remove: the code Alex saw while a member no longer lets him back in');

reset role;
select results_eq(
  $$ select (select count(*)::int from public.reminders
              where user_id = '00000000-0000-4000-8000-000000000003'),
            (select count(*)::int from public.rsvps
              where user_id = '00000000-0000-4000-8000-000000000003'),
            (select count(*)::int from public.group_invites
              where group_id = current_setting('test.usuals')::uuid and revoked_at is null) $$,
  $$ values (0, 1, 0) $$,
  'remove: Alex''s reminders are gone, his past reply stays, and the live invite is revoked');


-- Rejoining with a new code ---------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform set_config('test.third_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
select isnt(current_setting('test.third_code'), current_setting('test.second_code'),
  'rejoin: the next invite is a new code');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is(public.join_group(current_setting('test.third_code')),
  current_setting('test.usuals')::uuid,
  'Done when: Alex rejoins with the new code');
select results_eq(
  $$ select role, left_at is null, joined_at = now() from public.memberships
      where user_id = auth.uid() $$,
  $$ values ('member'::text, true, true) $$,
  'rejoin: his one row is back, as a member, with a fresh joined_at, so he sorts last in join order');
select results_eq(
  $$ select (select count(*)::int from public.events),
            (select count(*)::int from public.rsvps),
            (select count(*)::int from public.reminders) $$,
  $$ values (1, 3, 3) $$,
  'rejoin: Alex reads Game night and its three replies again, and his reminders are back');


-- leave_group --------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select lives_ok($$ select public.leave_group(current_setting('test.usuals')::uuid) $$,
  'leave: Morgan leaves');
select results_eq(
  $$ select (select count(*)::int from public.groups),
            (select count(*)::int from public.events),
            (select count(*)::int from public.rsvps),
            (select count(*)::int from public.reminders),
            (select count(*)::int from public.profiles) $$,
  $$ values (0, 0, 0, 0, 1) $$,
  'leave: Morgan reads nothing of the group at once, and only her own profile');
select throws_ok($$ select public.leave_group(current_setting('test.usuals')::uuid) $$,
  'RD006', 'not_a_member', 'leave: twice is refused');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok($$ select public.leave_group(current_setting('test.usuals')::uuid) $$,
  'RD006', 'not_a_member', 'leave: someone in another group can''t leave it');
select throws_ok($$ select public.leave_group(current_setting('test.book_club')::uuid) $$,
  'RD022', 'owner_must_transfer', 'leave: Riley, alone in Book Club as its owner, can''t leave');

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.leave_group(current_setting('test.usuals')::uuid) $$,
  'RD001', 'not_signed_in', 'leave: no user is refused');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select public.leave_group(current_setting('test.usuals')::uuid) $$,
  '42501', null, 'leave: signed out can''t run it');
reset role;

select results_eq(
  $$ select (select count(*)::int from public.reminders
              where user_id = '00000000-0000-4000-8000-000000000006'),
            (select count(*)::int from public.rsvps
              where user_id = '00000000-0000-4000-8000-000000000006'),
            (select count(*)::int from public.group_invites
              where group_id = current_setting('test.usuals')::uuid and revoked_at is null) $$,
  $$ values (0, 1, 1) $$,
  'leave: Morgan''s reminders are gone, her past reply stays, and leaving leaves the live invite alone');

-- The old owner, now a member, can leave.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok($$ select public.leave_group(current_setting('test.usuals')::uuid) $$,
  'Done when: once ownership is transferred, Sam can leave');
select is((select count(*)::int from public.events), 0,
  'and then reads no event');

-- Jordan, the owner, sees who is still in.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select user_id, role from public.memberships where left_at is null order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'owner'::text),
            ('00000000-0000-4000-8000-000000000003'::uuid, 'member'::text),
            ('00000000-0000-4000-8000-000000000005'::uuid, 'member'::text) $$,
  'the owner reads the group''s active members: himself, Alex back, and Casey');
select results_eq(
  $$ select user_id from public.memberships where left_at is not null order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid),
            ('00000000-0000-4000-8000-000000000006'::uuid) $$,
  'and those who have gone, as before');

-- Notifications after going: nobody gone is told ----------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.create_event(
    current_setting('test.usuals')::uuid, 'Movie night',
    event_starts_at => '2030-02-01 20:00 America/Chicago',
    event_time_zone => 'America/Chicago');
end $$;
reset role;
select results_eq(
  $$ select user_id from public.notifications
      where kind = 'event_new' and data ->> 'title' = 'Movie night' order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid),
            ('00000000-0000-4000-8000-000000000005'::uuid) $$,
  'a new event is told to the active members only: not Sam or Morgan, who left');
select results_eq(
  $$ select array_agg(distinct user_id order by user_id) from public.reminders
      where event_id = current_setting('test.game')::uuid $$,
  $$ values (array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003',
                   '00000000-0000-4000-8000-000000000005']::uuid[]) $$,
  'Game night''s reminders are for the active members only: not Sam or Morgan');
select is(
  public.queue_due_reminders('2030-01-14 20:00 America/Chicago'),
  6,
  'when the week and day reminders come due, six are told: two each for Jordan, Alex and Casey');
select results_eq(
  $$ select distinct user_id from public.notifications where kind = 'reminder' order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid),
            ('00000000-0000-4000-8000-000000000003'::uuid),
            ('00000000-0000-4000-8000-000000000005'::uuid) $$,
  'and nobody who has gone gets one');

-- Direct writes stay closed ---------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ update public.memberships set left_at = now()
      where user_id = '00000000-0000-4000-8000-000000000003' $$,
  '42501', null, 'the owner still can''t write memberships directly');
select throws_ok(
  $$ update public.groups set owner_id = '00000000-0000-4000-8000-000000000003' $$,
  '42501', null, 'nor groups');
select throws_ok(
  $$ update public.group_invites set revoked_at = now() $$,
  '42501', null, 'nor group_invites');
reset role;

select * from finish();
rollback;
