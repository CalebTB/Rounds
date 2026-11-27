-- The seed gives the local stack the seven test people that every other
-- database test signs in as.
begin;
create extension if not exists pgtap with schema extensions;
select plan(2);

select results_eq(
  $$ select count(*)::int from auth.users where email like '%@example.test' $$,
  array[7],
  'the seed makes seven test people'
);

select results_eq(
  $$ select count(*)::int from auth.identities i
     join auth.users u on u.id = i.user_id
     where u.email like '%@example.test' and i.provider = 'email' $$,
  array[7],
  'each test person can sign in with email and password'
);

select * from finish();
rollback;
