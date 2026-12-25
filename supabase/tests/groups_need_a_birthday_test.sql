-- Nobody is in a group without a birthday: a profile made on the website
-- (Sprint 18) can't join, start or come back to a group until it has one,
-- because app 1.5 can't read a group with a member who has none.
--
-- The people (the seed's accounts): Sam owns The Usuals; Jordan made a
-- one-off on the website and has a name and no birthday.
begin;
create extension if not exists pgtap with schema extensions;
select plan(12);

create function pg_temp.act_as(n integer)
returns void
language sql
as $$
  select set_config('request.jwt.claims', format(
    '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}',
    lpad(n::text, 12, '0')), true);
$$;

create function pg_temp.s(key text)
returns text
language sql
stable
as $$ select current_setting('test.' || key) $$;

select is(
  public.web_create_event(
    '00000000-0000-4000-8000-000000000002', 'Jordan', null, null, '192.0.2.10',
    'Board games', '2030-06-06 17:00+00', 'America/Chicago',
    null, null, null, false, gen_random_uuid()) ->> 'status',
  'made', 'Jordan makes a one-off on the website, with a name and no birthday');

set local role authenticated;

select pg_temp.act_as(1);
insert into public.profiles (id, display_name, birth_month, birth_day)
values ('00000000-0000-4000-8000-000000000001', 'Sam', 5, 4);
select set_config('test.group', public.start_group('The Usuals')::text, true);
select set_config('test.code',
  (select code from public.group_invite(pg_temp.s('group')::uuid)), true);

select pg_temp.act_as(2);
select throws_ok(
  $$ select public.join_group(pg_temp.s('code')) $$,
  'RD002', 'no_profile', 'with no birthday, Jordan can''t join The Usuals');
select throws_ok(
  $$ select public.start_group('Jordan''s crew') $$,
  'RD002', 'no_profile', 'nor start a group');
select is(public.join_group('ZZZZ9999'), null,
  'a wrong code is still answered as a wrong code');

select pg_temp.act_as(1);
select is((select count(*) from public.memberships), 1::bigint,
  'The Usuals is still just Sam');

select pg_temp.act_as(2);
update public.profiles set birth_month = 9, birth_day = 17
 where id = '00000000-0000-4000-8000-000000000002';
select is(public.join_group(pg_temp.s('code')), pg_temp.s('group')::uuid,
  'once Your profile has the birthday, the same code lets Jordan in');
select lives_ok($$ select public.leave_group(pg_temp.s('group')::uuid) $$,
  'Jordan can leave');
select is(public.join_group(pg_temp.s('code')), pg_temp.s('group')::uuid,
  'and come back');
select lives_ok($$ select public.start_group('Jordan''s crew') $$,
  'and start a group');

select pg_temp.act_as(1);
select is(
  (select count(*) from public.memberships m
     join public.profiles p on p.id = m.user_id
    where m.left_at is null and p.birth_month is null),
  0::bigint, 'everyone Sam sees in the group has a birthday');

reset role;
select is(
  (select count(*) from public.memberships where left_at is null), 3::bigint,
  'three memberships: Sam''s and Jordan''s in The Usuals, Jordan''s in the crew');
select function_privs_are('public', 'refuse_no_birthday', '{}'::name[], 'authenticated', '{}'::text[],
  'signed in: cannot run refuse_no_birthday');

select * from finish();
rollback;
