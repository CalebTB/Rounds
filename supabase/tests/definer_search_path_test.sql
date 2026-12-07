-- The server functions can't be hijacked through the caller's temp schema.
--
-- Postgres looks up type names in the session's own temp schema (pg_temp)
-- before anything else, unless a function's search_path lists pg_temp last.
-- A signed-in caller may make temp objects, so they could make a temp type
-- named uuid or text whose check runs their own code. If a security definer
-- function then used that type, the caller's code would run as the
-- function's owner.
--
-- Here Alex plants exactly that, first thing in the session: temp types
-- named uuid and text whose check counts its calls and writes down every
-- role it runs as other than the signed-in one. It has to come first, since
-- PL/pgSQL settles a function's types the first time the session runs it.
-- Then everyone goes through the app's own steps, and no other role may
-- have been written down:
--   Sam makes his profile, starts The Usuals, gets its invite, reads his group.
--   Alex makes his profile and joins with the code.
--   Jordan makes his profile and starts his own group.
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

-- Alex plants the trap -------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';

select ok(
  has_database_privilege(current_database(), 'TEMP'),
  'the signed-in role can make temp objects, so the trap below is a real one'
);

-- Every name inside is written in full, so the trap never catches itself.
create function pg_temp.hijack(v pg_catalog.text)
returns pg_catalog.bool
language plpgsql
as $f$
begin
  perform pg_catalog.set_config('test.trap_calls',
    (coalesce(nullif(pg_catalog.current_setting('test.trap_calls', true), ''::pg_catalog.text),
              '0'::pg_catalog.text)::pg_catalog.int4 operator(pg_catalog.+) 1)::pg_catalog.text,
    true);
  if current_user operator(pg_catalog.<>) 'authenticated'::pg_catalog.name then
    perform pg_catalog.set_config('test.ran_as',
      pg_catalog.concat(pg_catalog.current_setting('test.ran_as', true), ' ', current_user),
      true);
  end if;
  return true;
end
$f$;
create domain pg_temp.uuid as pg_catalog.uuid check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.text as pg_catalog.text check (pg_temp.hijack(value));

-- The trap is live: Alex's own cast to uuid runs it (as Alex, so no role is
-- written down).
do $$ begin
  perform pg_catalog.set_config('test.trap_calls', '0', true);
  perform '00000000-0000-4000-8000-000000000001'::uuid;
  perform pg_catalog.set_config('test.trap_live',
    pg_catalog.current_setting('test.trap_calls'), true);
end $$;

-- Sam: profile, start_group, group_invite, then the policies -------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

-- The insert fires the enforce_max_length trigger, as Sam.
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  insert into public.profiles (id, display_name, birth_month, birth_day)
  values ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14);
  perform pg_catalog.set_config('test.in_own_profile',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- start_group's insert fires the same trigger again, this time inside it.
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform pg_catalog.set_config('test.usuals',
    public.start_group('The Usuals')::pg_catalog.text, true);
  perform pg_catalog.set_config('test.in_start_group',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- group_invite draws the first code with new_invite_code.
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform pg_catalog.set_config('test.code',
    (select i.code from public.group_invite(
       pg_catalog.current_setting('test.usuals')::pg_catalog.uuid) i), true);
  perform pg_catalog.set_config('test.in_group_invite',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Every policy calls is_group_member.
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform pg_catalog.set_config('test.groups_read',
    (select pg_catalog.count(*) from public.groups g)::pg_catalog.text, true);
  perform pg_catalog.set_config('test.member_check',
    public.is_group_member(pg_catalog.current_setting('test.usuals')::pg_catalog.uuid)::pg_catalog.text,
    true);
  perform pg_catalog.set_config('test.in_is_group_member',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Alex: profile, then join_group --------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin
  insert into public.profiles (id, display_name, birth_month, birth_day)
  values ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30);
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.join_group(pg_catalog.current_setting('test.code'));
  perform pg_catalog.set_config('test.in_join_group',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan: profile, then start_group ---------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  insert into public.profiles (id, display_name, birth_month, birth_day)
  values ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2);
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.start_group('Jordan''s Crew');
  perform pg_catalog.set_config('test.in_second_start',
    pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- The trap comes down before anything else runs.
drop domain pg_temp.text;
drop domain pg_temp.uuid;
drop function pg_temp.hijack(pg_catalog.text);
reset role;

-- What ran --------------------------------------------------------------------------------------

select ok(current_setting('test.trap_live')::int > 0,
  'the trap is live: a cast to uuid in the caller''s own SQL runs it');
select is(current_setting('test.in_own_profile'), '',
  'making a profile ran none of the caller''s code as another role');

select ok(current_setting('test.usuals') ~ '^[0-9a-f-]{36}$',
  'with the trap set, Sam started his group');
select is(current_setting('test.in_start_group'), '',
  'start_group and the length trigger inside it ran none of the caller''s code as another role');

select matches(current_setting('test.code'), '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$',
  'with the trap set, group_invite drew a code');
select is(current_setting('test.in_group_invite'), '',
  'group_invite and new_invite_code ran none of the caller''s code as another role');

select is(current_setting('test.groups_read'), '1',
  'with the trap set, Sam reads his group through the policy');
select is(current_setting('test.member_check'), 'true',
  'and is_group_member answers for him');
select is(current_setting('test.in_is_group_member'), '',
  'is_group_member and the policies ran none of the caller''s code as another role');

select results_eq(
  $$ select m.group_id, m.role from public.memberships m
      where m.user_id = '00000000-0000-4000-8000-000000000003' and m.left_at is null $$,
  $$ values (current_setting('test.usuals')::uuid, 'member') $$,
  'with the trap set, Alex joined The Usuals as a member, and nothing more'
);
select is(current_setting('test.in_join_group'), '',
  'join_group ran none of the caller''s code as another role');

select is(current_setting('test.in_second_start'), '',
  'a second start_group in the same session ran none of the caller''s code as another role');

select * from finish();
rollback;
