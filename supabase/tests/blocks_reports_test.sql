-- Block and Report (Sprint 8): blocks, reports and resolve_report.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner), Jordan and Alex. Morgan joined, then left.
--   Book Club:  Riley (owner) and Casey.
--   Taylor has no profile.
-- Done when: "Only the person who blocked can read that block, and the
-- blocked person can't tell."
begin;
create extension if not exists pgtap with schema extensions;
select plan(63);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
do $$
declare
  i integer;
begin
  foreach i in array array[2, 3, 6] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.leave_group(current_setting('test.usuals')::uuid); end $$;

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
reset role;


-- Blocks ------------------------------------------------------------------------

set local role authenticated;

-- What Alex sees of blocks before anyone blocks him.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select (select count(*)::int from public.blocks),
            (select count(*)::int from public.blocks where blocked_id = auth.uid()),
            public.shares_group_with('00000000-0000-4000-8000-000000000002') $$,
  $$ values (0, 0, true) $$,
  'before: Alex reads no block, and Jordan shares his group');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.blocks (blocker_id, blocked_id)
     values (auth.uid(), '00000000-0000-4000-8000-000000000003') $$,
  'Jordan blocks Alex');
select results_eq(
  $$ select blocker_id, blocked_id, created_at = now() from public.blocks $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, '00000000-0000-4000-8000-000000000003'::uuid, true) $$,
  'Done when: Jordan reads his block, stamped by the server');
select throws_ok(
  $$ insert into public.blocks (blocker_id, blocked_id)
     values (auth.uid(), '00000000-0000-4000-8000-000000000003') $$,
  '23505', null, 'Jordan blocking Alex twice is a duplicate, which only Jordan can try');
select throws_ok(
  $$ insert into public.blocks (blocker_id, blocked_id)
     values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003') $$,
  '42501', null, 'Jordan can''t block on Sam''s behalf');
select throws_ok(
  $$ insert into public.blocks (blocker_id, blocked_id) values (auth.uid(), auth.uid()) $$,
  '42501', null, 'Jordan can''t block himself');
select throws_ok(
  $$ insert into public.blocks (blocker_id, blocked_id)
     values (auth.uid(), '00000000-0000-4000-8000-000000000004') $$,
  '42501', null, 'Jordan can''t block Riley, who is in another group');
select throws_ok(
  $$ insert into public.blocks (blocker_id, blocked_id)
     values (auth.uid(), '00000000-0000-4000-8000-000000000006') $$,
  '42501', null, 'Jordan can''t block Morgan, who has left');
select throws_ok(
  $$ insert into public.blocks (blocker_id, blocked_id)
     values (auth.uid(), '00000000-0000-4000-8000-000000000007') $$,
  '42501', null, 'Jordan can''t block Taylor, who has no profile');
select throws_ok(
  $$ insert into public.blocks (blocker_id, blocked_id, created_at)
     values (auth.uid(), '00000000-0000-4000-8000-000000000001', '2020-01-01') $$,
  '42501', null, 'Jordan can''t set when he blocked');
select throws_ok(
  $$ update public.blocks set created_at = now() $$,
  '42501', null, 'a block is never changed, by its blocker either');

-- The blocked person: Alex.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select (select count(*)::int from public.blocks),
            (select count(*)::int from public.blocks where blocked_id = auth.uid()),
            public.shares_group_with('00000000-0000-4000-8000-000000000002') $$,
  $$ values (0, 0, true) $$,
  'Done when: Alex reads exactly what he read before Jordan blocked him');
select is(
  (select count(*)::int from public.blocks
    where blocker_id = '00000000-0000-4000-8000-000000000002'
      and blocked_id = '00000000-0000-4000-8000-000000000003'),
  0, 'Alex can''t find the block by asking for it');
select lives_ok(
  $$ delete from public.blocks where blocker_id = '00000000-0000-4000-8000-000000000002' $$,
  'Alex deleting Jordan''s block raises nothing, as for a block that isn''t there');
select throws_ok(
  $$ update public.blocks set created_at = now() $$,
  '42501', null, 'Alex can''t update blocks: the same refusal everyone gets');
select lives_ok(
  $$ insert into public.blocks (blocker_id, blocked_id)
     values (auth.uid(), '00000000-0000-4000-8000-000000000002') $$,
  'Alex can block Jordan back, with no clash with Jordan''s block');
select results_eq(
  $$ select blocker_id, blocked_id from public.blocks $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid, '00000000-0000-4000-8000-000000000002'::uuid) $$,
  'Alex reads his own block only');

-- Everyone else.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is((select count(*)::int from public.blocks), 0,
  'Sam, the group''s owner, reads no block');
select lives_ok(
  $$ delete from public.blocks $$, 'Sam deleting every block deletes nothing he can''t see');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is((select count(*)::int from public.blocks), 0, 'Riley, in another group, reads no block');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is((select count(*)::int from public.blocks), 0, 'Morgan, who left, reads no block');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is((select count(*)::int from public.blocks), 0, 'Taylor, with no profile, reads no block');

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select blocker_id from public.blocks $$, '42501', null,
  'signed out: can''t read blocks');
select throws_ok(
  $$ insert into public.blocks (blocker_id, blocked_id)
     values ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003') $$,
  '42501', null, 'signed out: can''t add a block');
select throws_ok($$ delete from public.blocks $$, '42501', null,
  'signed out: can''t delete a block');
reset role;

select is((select count(*)::int from public.blocks), 2,
  'nothing anyone else tried removed a block: Jordan''s and Alex''s are both there');

-- Unblock.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ delete from public.blocks where blocked_id = '00000000-0000-4000-8000-000000000003' $$,
  'Jordan unblocks Alex');
select is((select count(*)::int from public.blocks), 0, 'and reads no block now');
reset role;
select results_eq(
  $$ select blocker_id from public.blocks $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid) $$,
  'Jordan''s unblock left Alex''s own block alone');


-- Reports ----------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values (auth.uid(), '00000000-0000-4000-8000-000000000003') $$,
  'Jordan reports Alex');
select results_eq(
  $$ select reporter_id, reported_user_id, message_id from public.reports $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, '00000000-0000-4000-8000-000000000003'::uuid, null::uuid) $$,
  'Jordan reads his own report');
select throws_ok($$ select message_body from public.reports $$, '42501', null,
  'Jordan can''t read message_body');
select throws_ok($$ select resolved_at from public.reports $$, '42501', null,
  'Jordan can''t read whether it was resolved');
select throws_ok($$ select resolution from public.reports $$, '42501', null,
  'Jordan can''t read how it was resolved');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003') $$,
  '42501', null, 'Jordan can''t report on Sam''s behalf');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id) values (auth.uid(), auth.uid()) $$,
  '42501', null, 'Jordan can''t report himself');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values (auth.uid(), '00000000-0000-4000-8000-000000000004') $$,
  '42501', null, 'Jordan can''t report Riley, who is in another group');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values (auth.uid(), '00000000-0000-4000-8000-000000000006') $$,
  '42501', null, 'Jordan can''t report Morgan, who has left');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id, message_id, message_body)
     values (auth.uid(), '00000000-0000-4000-8000-000000000003',
             '00000000-0000-4000-8000-0000000000aa', 'hi') $$,
  '42501', null, 'a message can''t be reported until chat (Sprint 9)');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id, resolved_at, resolution)
     values (auth.uid(), '00000000-0000-4000-8000-000000000003', now(), 'dismissed') $$,
  '42501', null, 'a reporter can''t resolve their own report');
select throws_ok($$ update public.reports set reported_user_id = auth.uid() $$, '42501', null,
  'a report can''t be changed');
select throws_ok($$ delete from public.reports $$, '42501', null,
  'a report can''t be deleted from the app');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is((select count(*)::int from public.reports), 0,
  'Alex, who was reported, reads no report');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is((select count(*)::int from public.reports), 0,
  'Sam, the group''s owner, reads no report');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is((select count(*)::int from public.reports), 0, 'Riley reads no report');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is((select count(*)::int from public.reports), 0, 'Morgan reads no report');

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select id from public.reports $$, '42501', null,
  'signed out: can''t read reports');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003') $$,
  '42501', null, 'signed out: can''t add a report');
reset role;


-- resolve_report -----------------------------------------------------------------

-- Reports to resolve, written as the database's owner as the dashboard would see them.
-- Jordan's second report of Alex (...0b) is written once his first is
-- dismissed, below: one open report per reporter and person (Sprint 14.5).
insert into public.reports (id, reporter_id, reported_user_id) values
  ('00000000-0000-4000-8000-00000000000a', '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001'),
  ('00000000-0000-4000-8000-00000000000c', '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000004');
select set_config('test.dismiss',
  (select id::text from public.reports
    where reported_user_id = '00000000-0000-4000-8000-000000000003'
      and id not in ('00000000-0000-4000-8000-00000000000b')), true);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.resolve_report(current_setting('test.dismiss')::uuid, 'dismiss') $$,
  '42501', null, 'resolve: the group''s owner can''t run it from the app');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select public.resolve_report(current_setting('test.dismiss')::uuid, 'dismiss') $$,
  '42501', null, 'resolve: signed out can''t run it');
reset role;
set local role service_role;
select throws_ok(
  $$ select public.resolve_report(current_setting('test.dismiss')::uuid, 'dismiss') $$,
  '42501', null, 'resolve: nor the service role');
reset role;

select throws_ok(
  $$ select public.resolve_report(current_setting('test.dismiss')::uuid, 'ban') $$,
  '23514', null, 'resolve: an action that isn''t dismiss or remove_member is refused');
select throws_ok(
  $$ select public.resolve_report('00000000-0000-4000-8000-0000000000ff', 'dismiss') $$,
  'RD025', 'report_not_found', 'resolve: no such report');
select lives_ok(
  $$ select public.resolve_report(current_setting('test.dismiss')::uuid, 'dismiss') $$,
  'resolve: Caleb dismisses Jordan''s first report');
select results_eq(
  $$ select resolved_at = now(), resolution from public.reports
      where id = current_setting('test.dismiss')::uuid $$,
  $$ values (true, 'dismissed'::text) $$,
  'resolve: it is resolved, as dismissed');
select throws_ok(
  $$ select public.resolve_report(current_setting('test.dismiss')::uuid, 'remove_member') $$,
  'RD026', 'report_resolved', 'resolve: a resolved report can''t be resolved again');

insert into public.reports (id, reporter_id, reported_user_id) values
  ('00000000-0000-4000-8000-00000000000b', '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003');

select throws_ok(
  $$ select public.resolve_report('00000000-0000-4000-8000-00000000000a', 'remove_member') $$,
  'RD022', 'owner_must_transfer', 'resolve: the reported owner can''t be removed until ownership moves');
select throws_ok(
  $$ select public.resolve_report('00000000-0000-4000-8000-00000000000c', 'remove_member') $$,
  'RD023', 'member_not_found', 'resolve: someone not in a group the reporter is in can''t be removed');
select results_eq(
  $$ select count(*)::int from public.reports
      where id in ('00000000-0000-4000-8000-00000000000a', '00000000-0000-4000-8000-00000000000c')
        and resolved_at is null $$,
  $$ values (2) $$,
  'resolve: the refused ones stay open');

select lives_ok(
  $$ select public.resolve_report('00000000-0000-4000-8000-00000000000b', 'remove_member') $$,
  'resolve: Caleb removes Alex from The Usuals');
select results_eq(
  $$ select (select resolution from public.reports where id = '00000000-0000-4000-8000-00000000000b'),
            (select left_at is not null from public.memberships
              where user_id = '00000000-0000-4000-8000-000000000003'),
            (select count(*)::int from public.group_invites
              where group_id = current_setting('test.usuals')::uuid and revoked_at is null) $$,
  $$ values ('member_removed'::text, true, 0) $$,
  'resolve: the report reads member_removed, Alex is gone, and the live invite is revoked');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select (select count(*)::int from public.groups),
            public.is_group_member(current_setting('test.usuals')::uuid) $$,
  $$ values (0, false) $$,
  'resolve: Alex reads nothing of the group at once');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is((select count(*)::int from public.reports), 4,
  'Jordan still reads every report he made, the resolved ones included');
reset role;

select * from finish();
rollback;
