-- start_group: a person with a profile and no group starts one, as its owner.
--
-- Sam and Alex have profiles and no group. Taylor has no profile.
begin;
create extension if not exists pgtap with schema extensions;
select plan(30);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30);

set local role authenticated;

-- Sam starts a group ---------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select lives_ok(
  $$ select set_config('test.usuals', public.start_group('  The Usuals  ')::text, true) $$,
  'a person with a profile and no group starts one'
);
select results_eq(
  $$ select id, name, owner_id from public.groups $$,
  $$ values (current_setting('test.usuals')::uuid, 'The Usuals',
             '00000000-0000-4000-8000-000000000001'::uuid) $$,
  'the group has the trimmed name and the caller as owner, and the caller reads it'
);
select results_eq(
  $$ select user_id, role, left_at is null from public.memberships
      where group_id = current_setting('test.usuals')::uuid $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'owner', true) $$,
  'the caller is the group''s one member, as owner'
);
select lives_ok(
  $$ select public.start_group('Another Group') $$,
  'a second start while in a group makes a second group (Sprint 16)'
);
select results_eq(
  $$ select g.name, m.role, m.left_at is null from public.memberships m
       join public.groups g on g.id = m.group_id
      where m.user_id = '00000000-0000-4000-8000-000000000001'
      order by g.name $$,
  $$ values ('Another Group'::text, 'owner'::text, true), ('The Usuals', 'owner', true) $$,
  'the caller owns both groups, and the first is kept'
);

-- No profile: Taylor ----------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';

select throws_ok(
  $$ select public.start_group('Taylor''s Crew') $$,
  'RD002', 'no_profile',
  'a person with no profile cannot start a group'
);

-- Names: Alex -------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';

select throws_ok(
  $$ select public.start_group('') $$,
  '23514', 'new row for relation "groups" violates check constraint "groups_name_trimmed"',
  'an empty name is refused'
);
select throws_ok(
  $$ select public.start_group(E'  \t ') $$,
  '23514', 'new row for relation "groups" violates check constraint "groups_name_trimmed"',
  'a name of only spaces is refused'
);
select throws_ok(
  $$ select public.start_group(null) $$,
  '23514', 'new row for relation "groups" violates check constraint "groups_name_trimmed"',
  'no name is refused'
);
select throws_ok(
  $$ select public.start_group(E'Book\nClub') $$,
  '23514', 'new row for relation "groups" violates check constraint "groups_name_one_line"',
  'a line break in a name is refused'
);
select throws_ok(
  $$ select public.start_group(U&'Book\2028Club') $$,
  '23514', 'new row for relation "groups" violates check constraint "groups_name_one_line"',
  'a line separator (U+2028) in a name is refused'
);
select throws_ok(
  $$ select public.start_group(U&'Book\2029Club') $$,
  '23514', 'new row for relation "groups" violates check constraint "groups_name_one_line"',
  'a paragraph separator (U+2029) in a name is refused'
);
select throws_ok(
  $$ select public.start_group(U&'Club\202E') $$,
  '23514', 'new row for relation "groups" violates check constraint "groups_name_no_direction_override"',
  'a right-to-left override (U+202E) in a name is refused'
);
select throws_ok(
  $$ select public.start_group(U&'\200B') $$,
  '23514', 'new row for relation "groups" violates check constraint "groups_name_visible"',
  'a name that is one zero-width space is refused'
);

-- Every name with nothing that shows, each tried on its own. Each must be
-- refused, and by the visible rule.
do $$
declare
  blank text;
  refused_by text;
  accepted text[] := '{}';
  refusals text[] := '{}';
begin
  foreach blank in array array[
    U&'\200B\200B',        -- zero-width spaces
    U&' \200B \200B ',     -- zero-width spaces among spaces, which start_group trims
    U&'\200C', U&'\200D',  -- zero-width non-joiner, joiner
    U&'\200E', U&'\200F', U&'\061C',  -- direction marks
    U&'\2060', U&'\2062',  -- word joiner, invisible times
    U&'\FEFF',             -- byte order mark
    U&'\00AD',             -- soft hyphen
    U&'\034F',             -- combining grapheme joiner
    U&'\115F', U&'\1160', U&'\3164', U&'\FFA0',  -- Hangul fillers
    U&'\17B4', U&'\180E',  -- Khmer vowel inherent, Mongolian vowel separator
    U&'\2800',             -- braille blank
    U&'\FE0F',             -- variation selector
    U&'\+0E0041',          -- tag letter
    U&'\0301', U&'\0301\0302\20DD'  -- combining marks on their own
  ] loop
    begin
      perform public.start_group(blank);
      accepted := accepted || array_to_string(
        array(select to_hex(ascii(c)) from regexp_split_to_table(blank, '') c), '+');
      -- Undo the accepted write with this test's own error code.
      raise exception using errcode = 'TU001', message = 'accepted, undone';
    exception
      when check_violation then
        get stacked diagnostics refused_by = constraint_name;
        refusals := refusals || refused_by;
      when sqlstate 'TU001' then
        null;
      when others then
        refusals := refusals || ('error ' || sqlstate);
    end;
  end loop;
  perform set_config('test.blank_accepted', array_to_string(accepted, ', '), true);
  perform set_config('test.blank_refused_by',
    array_to_string(array(select distinct r from unnest(refusals) r), ', '), true);
end $$;
select is(current_setting('test.blank_accepted'), '',
  'every group name with nothing that shows is refused (any listed here was accepted)');
select is(current_setting('test.blank_refused_by'), 'groups_name_visible',
  'and each is refused by the visible rule');
select throws_ok(
  $$ select public.start_group(repeat('x', 41)) $$,
  '23514', 'name is longer than 40 characters',
  'a name longer than group_name_max_length (40) is refused'
);
select lives_ok(
  $$ select public.start_group(repeat('x', 40)) $$,
  'a name of exactly 40 characters is accepted'
);

-- No signed-in caller, and signed out -------------------------------------------------

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.start_group('Ghosts') $$,
  'RD001', 'not_signed_in',
  'no caller in the token: refused'
);

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select public.start_group('Crashers') $$,
  '42501', null,
  'signed out: cannot run start_group'
);

-- What was written ----------------------------------------------------------------------

reset role;

select results_eq(
  $$ select g.owner_id, m.user_id, m.role
       from public.groups g join public.memberships m on m.group_id = g.id
      order by g.owner_id $$,
  $$ values
       ('00000000-0000-4000-8000-000000000001'::uuid, '00000000-0000-4000-8000-000000000001'::uuid, 'owner'),
       ('00000000-0000-4000-8000-000000000001'::uuid, '00000000-0000-4000-8000-000000000001'::uuid, 'owner'),
       ('00000000-0000-4000-8000-000000000003'::uuid, '00000000-0000-4000-8000-000000000003'::uuid, 'owner') $$,
  'three groups, Sam''s two and Alex''s, each with its owner''s membership'
);
select is(
  (select count(*)::int from public.groups), 3,
  'the refused starts left no group behind'
);
select is(
  (select count(*)::int from public.memberships), 3,
  'the refused starts left no membership behind'
);

-- The name rules, on the table itself ----------------------------------------------------
-- Groups are renamed in a later sprint; until then only the database can, so
-- these run as it.

select lives_ok(
  $$ update public.groups set name = U&'Jos\00E9''s Crew \+01F389'
      where owner_id = '00000000-0000-4000-8000-000000000001' $$,
  'a group name with an accent and an emoji is accepted'
);
select lives_ok(
  $$ update public.groups set name = U&'\5C0F\660E\7684\670B\53CB'
      where owner_id = '00000000-0000-4000-8000-000000000001' $$,
  'a Chinese group name is accepted'
);

-- Lowering the limit later doesn't lock a longer name out of other changes.
update public.app_config set value = '5' where key = 'group_name_max_length';
select lives_ok(
  $$ update public.groups set name = name, owner_id = owner_id
      where owner_id = '00000000-0000-4000-8000-000000000003' $$,
  'under a lowered limit, saving a group with its same longer name is accepted'
);
select throws_ok(
  $$ update public.groups set name = repeat('y', 40)
      where owner_id = '00000000-0000-4000-8000-000000000003' $$,
  '23514', 'name is longer than 5 characters',
  'under a lowered limit, a changed name is still checked'
);
update public.app_config set value = '40' where key = 'group_name_max_length';

-- Several groups per person (Sprint 16) ----------------------------------------------------
-- The one-active-group index is gone: a person may be an active member of
-- several groups, and leaving one leaves the others as they are.

select lives_ok(
  $$ insert into public.memberships (group_id, user_id, role)
     select g.id, '00000000-0000-4000-8000-000000000001', 'member'
       from public.groups g where g.owner_id = '00000000-0000-4000-8000-000000000003' $$,
  'the database allows a further active membership for one person'
);
update public.memberships m set left_at = now()
  from public.groups g
 where g.id = m.group_id
   and m.user_id = '00000000-0000-4000-8000-000000000001'
   and g.owner_id = '00000000-0000-4000-8000-000000000003';
select is(
  (select count(*)::int from public.memberships
    where user_id = '00000000-0000-4000-8000-000000000001' and left_at is null),
  2,
  'once that membership has ended, Sam''s own two groups are still active'
);
select results_eq(
  $$ select g.owner_id, m.left_at is null from public.memberships m
       join public.groups g on g.id = m.group_id
      where m.user_id = '00000000-0000-4000-8000-000000000001'
      order by m.left_at nulls first, g.owner_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, true),
            ('00000000-0000-4000-8000-000000000001'::uuid, true),
            ('00000000-0000-4000-8000-000000000003'::uuid, false) $$,
  'Sam has two active memberships and one past one'
);

select * from finish();
rollback;
