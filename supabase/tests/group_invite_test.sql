-- group_invite: any active member gets the group's live code; a stale one
-- is revoked and replaced. A code is good for 7 days.
--
-- Sam starts The Usuals; Jordan joins it partway through. Riley starts Book
-- Club. Alex has a profile and no group. Morgan is a past member of The
-- Usuals. Expiry is tested by moving expires_at into the past, never by
-- waiting; now() is fixed for the whole transaction.
begin;
create extension if not exists pgtap with schema extensions;
select plan(29);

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
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;

reset role;
insert into public.memberships (group_id, user_id, role, left_at)
values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000006', 'member', now());
set local role authenticated;

-- Not a member ------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select throws_ok(
  $$ select * from public.group_invite(current_setting('test.usuals')::uuid) $$,
  'RD006', 'not_a_member', 'in no group: refused');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select * from public.group_invite(current_setting('test.usuals')::uuid) $$,
  'RD006', 'not_a_member', 'in another group: refused');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select throws_ok(
  $$ select * from public.group_invite(current_setting('test.usuals')::uuid) $$,
  'RD006', 'not_a_member', 'a past member: refused');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select * from public.group_invite('00000000-0000-4000-8000-0000000000ff') $$,
  'RD006', 'not_a_member', 'a group that doesn''t exist: the same error, so nothing is revealed');
select throws_ok(
  $$ select * from public.group_invite(null) $$,
  'RD006', 'not_a_member', 'no group: refused');

-- The first code: Sam -------------------------------------------------------------------

select lives_ok(
  $$ select set_config('test.first',
       (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true) $$,
  'a member gets a code'
);
select matches(
  current_setting('test.first'),
  '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{6}$',
  'the code is 6 characters from the alphabet'
);
select is(
  (select i.expires_at from public.group_invite(current_setting('test.usuals')::uuid) i),
  now() + interval '7 days',
  'the code is good for 7 days'
);
select is(
  (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i),
  current_setting('test.first'),
  'asking again returns the same code'
);
select results_eq(
  $$ select code, created_by, expires_at - created_at, revoked_at is null
       from public.group_invites $$,
  $$ values (current_setting('test.first'), '00000000-0000-4000-8000-000000000001'::uuid,
             interval '7 days', true) $$,
  'the member reads the one invite, made by them'
);

-- Any member: Jordan -----------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.first')); end $$;

select is(
  (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i),
  current_setting('test.first'),
  'another member gets the same code'
);

reset role;
select is(
  (select count(*)::int from public.group_invites
    where group_id = current_setting('test.usuals')::uuid),
  1,
  'four asks made one invite'
);

-- After expiry ---------------------------------------------------------------------------------

update public.group_invites
   set created_at = now() - interval '8 days', expires_at = now() - interval '1 day'
 where code = current_setting('test.first');
set local role authenticated;

select lives_ok(
  $$ select set_config('test.second',
       (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true) $$,
  'after expiry, a member asks again'
);
select isnt(current_setting('test.second'), current_setting('test.first'),
  'and gets a fresh code');
select matches(
  current_setting('test.second'),
  '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{6}$',
  'the fresh code is 6 characters from the alphabet'
);

reset role;
select results_eq(
  $$ select code, revoked_at, created_by from public.group_invites
      where group_id = current_setting('test.usuals')::uuid
      order by created_at $$,
  $$ values
       (current_setting('test.first'), now(), '00000000-0000-4000-8000-000000000001'::uuid),
       (current_setting('test.second'), null::timestamptz, '00000000-0000-4000-8000-000000000002'::uuid) $$,
  'the expired invite is marked revoked, and the fresh one is made by the asker'
);

-- At the very moment it expires --------------------------------------------------------------

update public.group_invites
   set created_at = now() - interval '7 days', expires_at = now()
 where code = current_setting('test.second');
set local role authenticated;

select lives_ok(
  $$ select set_config('test.third',
       (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true) $$,
  'a member asks at the very moment the code expires'
);
select isnt(current_setting('test.third'), current_setting('test.second'),
  'and gets a fresh code: an invite is live only before expires_at');

-- Revoked, though not yet expired ------------------------------------------------------------

reset role;
update public.group_invites
   set revoked_at = now() - interval '1 hour'
 where code = current_setting('test.third');
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select set_config('test.fourth',
       (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true) $$,
  'with the code revoked, a member asks again'
);
select isnt(current_setting('test.fourth'), current_setting('test.third'),
  'and gets a fresh code');

reset role;
select is(
  (select revoked_at from public.group_invites where code = current_setting('test.third')),
  now() - interval '1 hour',
  'an invite that was already revoked keeps its revoked_at'
);

-- Never two live invites for one group ---------------------------------------------------------

select results_eq(
  $$ select count(*)::int, count(*) filter (where revoked_at is null)::int
       from public.group_invites where group_id = current_setting('test.usuals')::uuid $$,
  $$ values (4, 1) $$,
  'four invites made, one unrevoked'
);
select throws_ok(
  $$ insert into public.group_invites (group_id, code, created_by, expires_at)
     values (current_setting('test.usuals')::uuid, 'K7Q2XM',
             '00000000-0000-4000-8000-000000000001', now() + interval '7 days') $$,
  '23505', 'duplicate key value violates unique constraint "group_invites_one_unrevoked_per_group"',
  'the database refuses a second unrevoked invite for one group'
);
select throws_ok(
  $$ insert into public.group_invites (group_id, code, created_by, expires_at, revoked_at)
     values (current_setting('test.usuals')::uuid, current_setting('test.first'),
             '00000000-0000-4000-8000-000000000001', now() + interval '7 days', now()) $$,
  '23505', 'duplicate key value violates unique constraint "group_invites_code_key"',
  'the database refuses a code that was ever used before'
);

-- The codes themselves ---------------------------------------------------------------------------

select is(
  (select count(*)::int from generate_series(1, 2000)
    where public.new_invite_code() !~ '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{6}$'),
  0,
  '2000 fresh codes are all 6 characters from the alphabet'
);
-- 12,000 characters from 31: the chance any one never shows is about 10^-169.
select is(
  (select count(distinct ch)::int
     from (select public.new_invite_code() as c from generate_series(1, 2000)) codes,
          regexp_split_to_table(codes.c, '') as ch),
  31,
  'every character of the alphabet turns up, so none is impossible'
);

set local role authenticated;
select throws_ok($$ select public.new_invite_code() $$, '42501', null,
  'a member cannot draw a code outside group_invite');

-- No signed-in caller, and signed out ---------------------------------------------------------

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select * from public.group_invite(current_setting('test.usuals')::uuid) $$,
  'RD001', 'not_signed_in', 'no caller in the token: refused');

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select * from public.group_invite(current_setting('test.usuals')::uuid) $$,
  '42501', null, 'signed out: cannot run group_invite');

select * from finish();
rollback;
