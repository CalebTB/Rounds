-- join_group: a person joins by typing a friend's code.
--
-- Sam starts The Usuals and gets its invite. The code is then set to
-- K7Q2XM by hand, so the test never depends on a random draw. Riley starts
-- Book Club. Jordan, Alex, Casey and Morgan have profiles and no group.
-- Taylor has no profile. Expiry is tested by moving expires_at into the
-- past, never by waiting.
begin;
create extension if not exists pgtap with schema extensions;
select plan(36);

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
  perform public.group_invite(current_setting('test.usuals')::uuid);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;

reset role;
update public.group_invites set code = 'K7Q2XM'
 where group_id = current_setting('test.usuals')::uuid;
set local role authenticated;

-- A good code ------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(
  public.join_group('K7Q2XM'),
  current_setting('test.usuals')::uuid,
  'Jordan joins with a good code and gets the group''s id'
);
select results_eq(
  $$ select role, left_at is null from public.memberships
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('member', true) $$,
  'Jordan is an active member, not an owner'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is(
  public.join_group(' k7q 2xm '),
  current_setting('test.usuals')::uuid,
  'Alex joins with the code in lower case, with spaces'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is(
  public.join_group(E'\tK7Q-2xm\n'),
  current_setting('test.usuals')::uuid,
  'Morgan joins with a hyphen, a tab and a line break around the code'
);

reset role;
select results_eq(
  $$ select count(*)::int, count(*) filter (where revoked_at is null)::int
       from public.group_invites where group_id = current_setting('test.usuals')::uuid $$,
  $$ values (1, 1) $$,
  'joining uses nothing up: the one invite is still live for the next friend'
);
set local role authenticated;

-- A mistyped code: Casey, in no group -------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';

select throws_ok($$ select public.join_group('K7Q2XN') $$, 'RD004', 'invite_code_not_found',
  'a mistyped code: not found');
select throws_ok($$ select public.join_group('K7Q2X') $$, 'RD004', 'invite_code_not_found',
  'a code one character short: not found');
select throws_ok($$ select public.join_group('K7Q2XMM') $$, 'RD004', 'invite_code_not_found',
  'a code one character long: not found');
select throws_ok($$ select public.join_group('K7Q2X0') $$, 'RD004', 'invite_code_not_found',
  'a character outside the alphabet: not found');
select throws_ok($$ select public.join_group('') $$, 'RD004', 'invite_code_not_found',
  'an empty code: not found');
select throws_ok($$ select public.join_group(null) $$, 'RD004', 'invite_code_not_found',
  'no code: not found');

do $$
declare
  error_state text;
  error_message text;
  error_detail text;
  error_hint text;
begin
  perform public.join_group('K7Q2XN');
exception when others then
  get stacked diagnostics
    error_state = returned_sqlstate,
    error_message = message_text,
    error_detail = pg_exception_detail,
    error_hint = pg_exception_hint;
  perform set_config('test.not_found',
    concat_ws('|', error_state, error_message, error_detail, error_hint), true);
end $$;
select is(
  current_setting('test.not_found', true),
  'RD004|invite_code_not_found||',
  'the not-found error has no detail or hint, so it says nothing about any group'
);

-- An expired code ----------------------------------------------------------------------

reset role;
update public.group_invites
   set created_at = now() - interval '8 days', expires_at = now() - interval '1 day'
 where code = 'K7Q2XM';
set local role authenticated;

select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD005', 'invite_code_expired',
  'an expired code: expired');

reset role;
update public.group_invites set expires_at = now() where code = 'K7Q2XM';
set local role authenticated;

select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD005', 'invite_code_expired',
  'a code at the very moment it expires: expired');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(
  public.join_group('k7q2xm'),
  current_setting('test.usuals')::uuid,
  'a member typing their own group''s expired code just gets the group back'
);

-- A revoked code -------------------------------------------------------------------------

reset role;
update public.group_invites
   set expires_at = now() + interval '6 days', revoked_at = now()
 where code = 'K7Q2XM';
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD005', 'invite_code_expired',
  'a revoked code, though not yet expired: the expired error');

reset role;
update public.group_invites set revoked_at = null where code = 'K7Q2XM';
select is(
  (select count(*)::int from public.memberships
    where user_id = '00000000-0000-4000-8000-000000000005'),
  0,
  'the refused tries left Casey in no group'
);
set local role authenticated;

-- In another group: Riley, who owns Book Club --------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD003', 'already_in_a_group',
  'joining while in another group is refused');
select throws_ok($$ select public.join_group('K7Q2XN') $$, 'RD003', 'already_in_a_group',
  'in another group, a code that doesn''t exist gets the same refusal, not "not found"');

-- Someone in a group can't tell a live code from an expired or a made-up
-- one: all three fail the same way, with no detail or hint.
reset role;
update public.group_invites set expires_at = now() where code = 'K7Q2XM';
set local role authenticated;
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD003', 'already_in_a_group',
  'in another group, an expired code gets the same refusal, not "expired"');
reset role;
update public.group_invites set expires_at = now() + interval '6 days' where code = 'K7Q2XM';
set local role authenticated;

do $$
declare
  attempt text;
  outcome text;
  outcomes text[] := '{}';
  error_state text;
  error_message text;
  error_detail text;
  error_hint text;
begin
  foreach attempt in array array['K7Q2XM', 'K7Q2XN', 'ZZZZZZ', ''] loop
    begin
      perform public.join_group(attempt);
      outcome := 'joined';
    exception when others then
      get stacked diagnostics
        error_state = returned_sqlstate,
        error_message = message_text,
        error_detail = pg_exception_detail,
        error_hint = pg_exception_hint;
      outcome := concat_ws('|', error_state, error_message, error_detail, error_hint);
    end;
    outcomes := outcomes || outcome;
  end loop;
  perform set_config('test.in_group_outcomes',
    array_to_string(array(select distinct o from unnest(outcomes) o), ', '), true);
end $$;
select is(
  current_setting('test.in_group_outcomes'),
  'RD003|already_in_a_group||',
  'in another group, a live code, a mistyped one, a made-up one and none all fail alike'
);
reset role;
select results_eq(
  $$ select g.name, m.role from public.memberships m join public.groups g on g.id = m.group_id
      where m.user_id = '00000000-0000-4000-8000-000000000004' $$,
  $$ values ('Book Club', 'owner') $$,
  'Riley is still only in Book Club'
);
set local role authenticated;

-- Joining your own group again -------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(
  public.join_group('K7Q2XM'),
  current_setting('test.usuals')::uuid,
  'Jordan joining again gets the group''s id'
);

select throws_ok($$ select public.join_group('K7Q2XN') $$, 'RD003', 'already_in_a_group',
  'a member mistyping their own group''s code gets the already-in-a-group refusal');

reset role;
update public.group_invites set revoked_at = now() where code = 'K7Q2XM';
set local role authenticated;
select is(
  public.join_group('K7Q2XM'),
  current_setting('test.usuals')::uuid,
  'a member typing their own group''s revoked code just gets the group back'
);
reset role;
update public.group_invites set revoked_at = null where code = 'K7Q2XM';
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(
  public.join_group('K7Q2XM'),
  current_setting('test.usuals')::uuid,
  'Sam, the owner, typing his own code gets the group''s id'
);

reset role;
select results_eq(
  $$ select user_id, role from public.memberships
      where group_id = current_setting('test.usuals')::uuid
      order by user_id $$,
  $$ values
       ('00000000-0000-4000-8000-000000000001'::uuid, 'owner'),
       ('00000000-0000-4000-8000-000000000002'::uuid, 'member'),
       ('00000000-0000-4000-8000-000000000003'::uuid, 'member'),
       ('00000000-0000-4000-8000-000000000006'::uuid, 'member') $$,
  'joining again added no row, and Sam is still the owner'
);
set local role authenticated;

-- Coming back after leaving: Morgan ----------------------------------------------------------

-- Leaving is a later sprint's server function, so it is set by hand.
reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is(
  public.join_group('K7Q2XM'),
  current_setting('test.usuals')::uuid,
  'a past member joins again with a good code'
);
reset role;
select results_eq(
  $$ select role, left_at is null from public.memberships
      where user_id = '00000000-0000-4000-8000-000000000006' $$,
  $$ values ('member', true) $$,
  'their one row is active again'
);
set local role authenticated;

-- A past member and an expired code: Morgan leaves again -----------------------------------

reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';
update public.group_invites set expires_at = now() where code = 'K7Q2XM';
set local role authenticated;

select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD005', 'invite_code_expired',
  'a past member typing an expired code: expired, since they are not in the group');

reset role;
update public.group_invites set expires_at = now() + interval '6 days' where code = 'K7Q2XM';
set local role authenticated;

-- No profile: Taylor ----------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD002', 'no_profile',
  'a person with no profile cannot join');
select throws_ok($$ select public.join_group('K7Q2XN') $$, 'RD002', 'no_profile',
  'the profile is checked before the code');

-- No signed-in caller, and signed out ------------------------------------------------------------

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD001', 'not_signed_in',
  'no caller in the token: refused');

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select public.join_group('K7Q2XM') $$, '42501', null,
  'signed out: cannot run join_group');

-- Nothing a refused join tried was written ------------------------------------------------------

reset role;
select is(
  (select count(*)::int from public.memberships where user_id in (
     '00000000-0000-4000-8000-000000000005',
     '00000000-0000-4000-8000-000000000007')),
  0,
  'Casey and Taylor have no membership'
);
select is(
  (select count(*)::int from public.memberships where left_at is null), 4,
  'four active memberships: Sam, Jordan and Alex in The Usuals, Riley in Book Club'
);

select * from finish();
rollback;
