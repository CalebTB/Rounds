-- Nobody reads a birth year: "A birth year or age is never shown to other
-- people" (build notes, Crew). The Sprint 1 app never reads it back, so the
-- column has no select privilege at all, for its owner too.
--
-- Sam and Jordan share The Usuals, so Jordan is the person best placed to
-- see Sam's row. Every test person, and a signed-out caller, tries.
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

insert into public.profiles (id, display_name, birth_month, birth_day, birth_year) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14, 1994),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2, 1995),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30, 1990),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9, 1993),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29, 1996),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25, 1992);
-- Taylor (007) has no profile.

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

-- Every test person ---------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok($$ select birth_year from public.profiles $$, '42501', null,
  'Sam cannot read a birth year, his own included');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok($$ select birth_year from public.profiles $$, '42501', null,
  'Jordan cannot read a birth year, his crewmate Sam''s included');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select throws_ok($$ select birth_year from public.profiles $$, '42501', null,
  'Alex cannot read a birth year');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok($$ select birth_year from public.profiles $$, '42501', null,
  'Riley cannot read a birth year');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select throws_ok($$ select birth_year from public.profiles $$, '42501', null,
  'Casey cannot read a birth year');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select throws_ok($$ select birth_year from public.profiles $$, '42501', null,
  'Morgan cannot read a birth year');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok($$ select birth_year from public.profiles $$, '42501', null,
  'Taylor cannot read a birth year');

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select birth_year from public.profiles $$, '42501', null,
  'signed out: cannot read a birth year');

-- The side doors, as Jordan ---------------------------------------------------------

reset role;
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select results_eq(
  $$ select display_name, birth_month::int, birth_day::int from public.profiles
      where id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values ('Sam', 3, 14) $$,
  'a crewmate reads Sam''s birthday month and day, without the year'
);
select throws_ok(
  $$ select id from public.profiles where birth_year = 1994 $$,
  '42501', null, 'cannot find a birth year by filtering on it');
select throws_ok(
  $$ select id from public.profiles order by birth_year $$,
  '42501', null, 'cannot learn birth years by sorting on them');
select throws_ok(
  $$ select * from public.profiles $$,
  '42501', null, 'select * is refused, so the app names its columns');
select throws_ok(
  $$ update public.profiles set display_name = 'Jordan'
      where id = '00000000-0000-4000-8000-000000000002'
      returning birth_year $$,
  '42501', null, 'cannot read a birth year back from an update');
select throws_ok(
  $$ update public.profiles set birth_month = birth_month
      where id = '00000000-0000-4000-8000-000000000002' and birth_year > 1990 $$,
  '42501', null, 'cannot probe a birth year through an update''s filter');

reset role;

-- Sprint 11 decided two may: my_birth_year hands the caller their own (and
-- nobody else's), and delete_account clears it.
select is(
  (select array_agg(proname::text order by proname) from pg_proc
    where pronamespace = 'public'::regnamespace and prosrc like '%birth_year%'),
  array['delete_account', 'my_birth_year'],
  'no function in public touches birth_year but my_birth_year, the caller''s own, and delete_account, which clears it'
);

select * from finish();
rollback;
