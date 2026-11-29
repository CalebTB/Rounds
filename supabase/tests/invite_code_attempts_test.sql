-- invite_code_attempts: nobody reads or writes it through the API.
--
-- The usual three callers are covered: a member (Sam, who owns The Usuals,
-- and Jordan, who joined it), a non-member (Casey, whose own misses these
-- are) and the signed-out caller. None of them can read it, the person who
-- missed included: only join_group, running as its owner, touches it. So
-- here "a member can read" becomes "not even a member, or the person the
-- rows are about, can read".
begin;
create extension if not exists pgtap with schema extensions;
select plan(26);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29);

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
do $$ begin
  -- Two misses before getting the code right.
  perform public.join_group('ZZZZZ1');
  perform public.join_group('ZZZZZ2');
  perform public.join_group(current_setting('test.code'));
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin
  perform public.join_group('ZZZZZ3');
  perform public.join_group('ZZZZZ4');
  perform public.join_group('ZZZZZ5');
end $$;
reset role;

select results_eq(
  $$ select user_id, count(*)::int from public.invite_code_attempts
      group by user_id order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 2),
            ('00000000-0000-4000-8000-000000000005'::uuid, 3) $$,
  'setup: Jordan has 2 misses, Casey 3'
);

-- The rules themselves ---------------------------------------------------------------

select ok(
  (select relrowsecurity from pg_class where oid = 'public.invite_code_attempts'::regclass),
  'row-level security is on'
);
select policies_are('public', 'invite_code_attempts',
  array['Nobody reads or writes code attempts from the app'],
  'one policy, which refuses everything');
select table_privs_are('public', 'invite_code_attempts', 'anon', array[]::text[],
  'signed out: no privilege at all');
select table_privs_are('public', 'invite_code_attempts', 'authenticated', array[]::text[],
  'signed in: no privilege at all');
select is(
  (select count(*)::int from information_schema.column_privileges
    where table_schema = 'public' and table_name = 'invite_code_attempts'
      and grantee in ('anon', 'authenticated', 'PUBLIC')),
  0,
  'and no column privilege either'
);
select function_privs_are('public', 'join_group', array['text'], 'authenticated', array['EXECUTE'],
  'signed in: can still run join_group, the one way in');
select function_privs_are('public', 'join_group', array['text'], 'anon', array[]::text[],
  'signed out: still cannot run join_group');

-- A member: Sam, the owner --------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok($$ select count(*) from public.invite_code_attempts $$, '42501', null,
  'Sam, the owner, cannot read anyone''s misses');
select throws_ok(
  $$ delete from public.invite_code_attempts
      where user_id = '00000000-0000-4000-8000-000000000005' $$,
  '42501', null,
  'Sam cannot clear a friend''s misses');

-- A member who missed: Jordan -------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok($$ select count(*) from public.invite_code_attempts $$, '42501', null,
  'Jordan, a member, cannot read misses, their own included');
select throws_ok($$ select user_id from public.invite_code_attempts $$, '42501', null,
  'not even one column');

-- A non-member whose misses these are: Casey ----------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select throws_ok($$ select count(*) from public.invite_code_attempts $$, '42501', null,
  'Casey, in no group, cannot read their own misses');
select throws_ok(
  $$ delete from public.invite_code_attempts
      where user_id = '00000000-0000-4000-8000-000000000005' $$,
  '42501', null,
  'Casey cannot clear their own misses to get round the limit');
select throws_ok(
  $$ update public.invite_code_attempts set attempted_at = now() - interval '1 day'
      where user_id = '00000000-0000-4000-8000-000000000005' $$,
  '42501', null,
  'Casey cannot age their own misses out of the window');
select throws_ok(
  $$ insert into public.invite_code_attempts (user_id)
     values ('00000000-0000-4000-8000-000000000001') $$,
  '42501', null,
  'Casey cannot add misses to someone else, to lock them out');
select throws_ok(
  $$ insert into public.invite_code_attempts (user_id)
     values ('00000000-0000-4000-8000-000000000005') $$,
  '42501', null,
  'Casey cannot add a row for themselves either');
select throws_ok($$ truncate public.invite_code_attempts $$, '42501', null,
  'Casey cannot empty the table');

-- Signed out -------------------------------------------------------------------------------

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select count(*) from public.invite_code_attempts $$, '42501', null,
  'signed out: cannot read misses');
select throws_ok(
  $$ insert into public.invite_code_attempts (user_id)
     values ('00000000-0000-4000-8000-000000000005') $$,
  '42501', null,
  'signed out: cannot add a miss');
select throws_ok($$ delete from public.invite_code_attempts $$, '42501', null,
  'signed out: cannot clear misses');
select throws_ok($$ select public.join_group('ZZZZZ6') $$, '42501', null,
  'signed out: cannot guess a code at all');

-- The policy refuses on its own, too ----------------------------------------------------------

-- Should a grant ever be added by mistake, the policy still shows and
-- takes nothing. Granted here inside the test's transaction only.
reset role;
grant select, insert, update, delete on public.invite_code_attempts to authenticated;
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select is((select count(*)::int from public.invite_code_attempts), 0,
  'with a stray grant, the policy still shows Casey no row');
select throws_ok(
  $$ insert into public.invite_code_attempts (user_id)
     values ('00000000-0000-4000-8000-000000000001') $$,
  '42501', null,
  'with a stray grant, the policy still refuses a new row');
select lives_ok(
  $$ delete from public.invite_code_attempts
      where user_id = '00000000-0000-4000-8000-000000000005' $$,
  'with a stray grant, a delete runs but the policy gives it no row to take');
reset role;

select is(
  (select count(*)::int from public.invite_code_attempts),
  5,
  'every refused or empty write left the 5 misses as they were'
);

select * from finish();
rollback;
