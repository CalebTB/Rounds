-- Writing profiles: a person makes and changes only their own row, only in
-- Sprint 1's columns, and only with a real name and birthday.
--
-- Sam and Jordan share The Usuals, so Sam can see Jordan's row and is the
-- one best placed to try changing it. Taylor has no profile yet.
begin;
create extension if not exists pgtap with schema extensions;
select plan(59);

insert into public.profiles (id, display_name, birth_month, birth_day, birth_year) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14, 1994),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2, 1995);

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

-- Making a profile: Taylor -----------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';

select lives_ok(
  $$ insert into public.profiles (id, display_name, birth_month, birth_day)
     values ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17) $$,
  'a person makes their own profile, with no year'
);
select results_eq(
  $$ select display_name, birth_month::int, birth_day::int from public.profiles
      where id = '00000000-0000-4000-8000-000000000007' $$,
  $$ values ('Taylor', 5, 17) $$,
  'and reads it back'
);
select throws_ok(
  $$ insert into public.profiles (id, display_name, birth_month, birth_day)
     values ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25) $$,
  '42501', 'new row violates row-level security policy for table "profiles"',
  'a person cannot make someone else''s profile'
);
select throws_ok(
  $$ insert into public.profiles (id, display_name, birth_month, birth_day)
     values ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17) $$,
  '23505', null, 'a person has one profile'
);
select throws_ok(
  $$ insert into public.profiles (id, display_name, birth_month, birth_day, created_at)
     values ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17, now() - interval '200 years') $$,
  '42501', null, 'the app cannot set created_at, which the birth year check reads'
);

-- Changing a profile: Sam ------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select lives_ok(
  $$ update public.profiles set display_name = 'Sammy'
      where id = '00000000-0000-4000-8000-000000000001' $$,
  'a person changes their own name'
);
select results_eq(
  $$ select display_name from public.profiles where id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values ('Sammy') $$,
  'and the change is saved'
);
select lives_ok(
  $$ update public.profiles set display_name = 'Not Jordan'
      where id = '00000000-0000-4000-8000-000000000002' $$,
  'changing a crewmate''s profile runs, and touches no row'
);
reset role;
select results_eq(
  $$ select display_name from public.profiles where id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('Jordan') $$,
  'the crewmate''s profile is unchanged'
);
set local role authenticated;

select throws_ok(
  $$ update public.profiles set id = '00000000-0000-4000-8000-000000000006'
      where id = '00000000-0000-4000-8000-000000000001' $$,
  '42501', null, 'a person cannot change their profile''s id'
);
select throws_ok(
  $$ delete from public.profiles where id = '00000000-0000-4000-8000-000000000001' $$,
  '42501', null, 'a person cannot delete their profile from the app'
);

-- A real birthday -----------------------------------------------------------------------

select throws_ok(
  $$ update public.profiles set birth_month = 13 where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_birth_month_range"',
  'month 13 is refused'
);
select throws_ok(
  $$ update public.profiles set birth_month = 0 where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_birth_month_range"',
  'month 0 is refused'
);
select throws_ok(
  $$ update public.profiles set birth_month = 4, birth_day = 31
      where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_birth_day_in_month"',
  'April 31 is refused'
);
select throws_ok(
  $$ update public.profiles set birth_month = 2, birth_day = 30
      where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_birth_day_in_month"',
  'February 30 is refused'
);
select throws_ok(
  $$ update public.profiles set birth_day = 0 where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_birth_day_in_month"',
  'day 0 is refused'
);
select lives_ok(
  $$ update public.profiles set birth_month = 12, birth_day = 31
      where id = '00000000-0000-4000-8000-000000000001' $$,
  'December 31 is accepted'
);
select lives_ok(
  $$ update public.profiles set birth_month = 2, birth_day = 29, birth_year = null
      where id = '00000000-0000-4000-8000-000000000001' $$,
  'February 29 with no year is accepted'
);
select throws_ok(
  $$ update public.profiles set birth_month = 2, birth_day = 29, birth_year = 2001
      where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_birth_feb_29_leap_year"',
  'February 29, 2001 is refused: not a leap year'
);
select throws_ok(
  $$ update public.profiles set birth_month = 2, birth_day = 29, birth_year = 1900
      where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_birth_feb_29_leap_year"',
  'February 29, 1900 is refused: a century that isn''t a leap year'
);
select lives_ok(
  $$ update public.profiles set birth_month = 2, birth_day = 29, birth_year = 2000
      where id = '00000000-0000-4000-8000-000000000001' $$,
  'February 29, 2000 is accepted'
);
select throws_ok(
  $$ update public.profiles set birth_month = 3, birth_day = 14, birth_year = 1899
      where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_birth_year_plausible"',
  'a year before 1900 is refused'
);
select throws_ok(
  $$ update public.profiles
        set birth_month = 3, birth_day = 14,
            birth_year = extract(year from now() at time zone 'UTC')::int + 1
      where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_birth_year_plausible"',
  'a year after the profile was made is refused'
);
select lives_ok(
  $$ update public.profiles
        set birth_month = 1, birth_day = 1,
            birth_year = extract(year from now() at time zone 'UTC')::int
      where id = '00000000-0000-4000-8000-000000000001' $$,
  'the year the profile was made is accepted'
);
select throws_ok(
  $$ update public.profiles set birth_month = null where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', null, 'the month is required (unless the account is deleted: profiles_birthday_unless_deleted)'
);
select throws_ok(
  $$ update public.profiles set birth_day = null where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', null, 'the day is required (unless the account is deleted: profiles_birthday_unless_deleted)'
);
select lives_ok(
  $$ update public.profiles set birth_month = 3, birth_day = 14, birth_year = 1990
      where id = '00000000-0000-4000-8000-000000000001' $$,
  'a person sets their own birth year'
);
reset role;
select results_eq(
  $$ select birth_month::int, birth_day::int, birth_year::int from public.profiles
      where id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values (3, 14, 1990) $$,
  'and it is saved, though they can''t read it back'
);
set local role authenticated;

-- A real name -----------------------------------------------------------------------------

select throws_ok(
  $$ update public.profiles set display_name = '' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_display_name_trimmed"',
  'an empty name is refused'
);
select throws_ok(
  $$ update public.profiles set display_name = '   ' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_display_name_trimmed"',
  'a name of only spaces is refused'
);
select throws_ok(
  $$ update public.profiles set display_name = ' Sam' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_display_name_trimmed"',
  'a leading space is refused; the app trims'
);
select throws_ok(
  $$ update public.profiles set display_name = 'Sam ' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_display_name_trimmed"',
  'a trailing space is refused; the app trims'
);
select throws_ok(
  $$ update public.profiles set display_name = E'Sa\nm' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_display_name_one_line"',
  'a line break in a name is refused'
);
select throws_ok(
  $$ update public.profiles set display_name = U&'Sa\0085m' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_display_name_one_line"',
  'a next-line character (U+0085) in a name is refused'
);
select throws_ok(
  $$ update public.profiles set display_name = U&'Sa\2028m' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_display_name_one_line"',
  'a line separator (U+2028) in a name is refused'
);
select throws_ok(
  $$ update public.profiles set display_name = U&'Sa\2029m' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_display_name_one_line"',
  'a paragraph separator (U+2029) in a name is refused'
);
select throws_ok(
  $$ update public.profiles set display_name = U&'Sam\202Egnp.exe' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_display_name_no_direction_override"',
  'a right-to-left override (U+202E) in a name is refused'
);
select throws_ok(
  $$ update public.profiles set display_name = U&'Sam\2067x' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_display_name_no_direction_override"',
  'a right-to-left isolate (U+2067) in a name is refused'
);
select throws_ok(
  $$ update public.profiles set display_name = U&'\200B' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'new row for relation "profiles" violates check constraint "profiles_display_name_visible"',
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
    U&'\200B\200B\200B',   -- zero-width spaces
    U&'\200B \200B',       -- zero-width spaces around a space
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
      update public.profiles set display_name = blank
       where id = '00000000-0000-4000-8000-000000000001';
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
  'every name with nothing that shows is refused (any listed here was accepted)');
select is(current_setting('test.blank_refused_by'), 'profiles_display_name_visible',
  'and each is refused by the visible rule');

-- Real names in other scripts still pass.
select lives_ok(
  $$ update public.profiles set display_name = U&'Jos\00E9' where id = '00000000-0000-4000-8000-000000000001' $$,
  'a name with an accent is accepted');
select lives_ok(
  $$ update public.profiles set display_name = U&'Jose\0301' where id = '00000000-0000-4000-8000-000000000001' $$,
  'a name with a combining accent after a letter is accepted');
select lives_ok(
  $$ update public.profiles set display_name = U&'\5C0F\660E' where id = '00000000-0000-4000-8000-000000000001' $$,
  'a Chinese name is accepted');
select lives_ok(
  $$ update public.profiles set display_name = U&'\0645\06CC\200C\062E\0648\0627\0647\0645' where id = '00000000-0000-4000-8000-000000000001' $$,
  'a Persian name with a zero-width non-joiner inside is accepted');
select lives_ok(
  $$ update public.profiles set display_name = U&'Sam \+01F468\200D\+01F469\200D\+01F467' where id = '00000000-0000-4000-8000-000000000001' $$,
  'a name with a family emoji, joined by zero-width joiners, is accepted');
select lives_ok(
  $$ update public.profiles set display_name = U&'\+01F389' where id = '00000000-0000-4000-8000-000000000001' $$,
  'a name that is one emoji is accepted');
select throws_ok(
  $$ update public.profiles set display_name = null where id = '00000000-0000-4000-8000-000000000001' $$,
  '23502', null, 'the name is required'
);
select throws_ok(
  $$ update public.profiles set display_name = repeat('x', 41) where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'display_name is longer than 40 characters',
  'a name longer than display_name_max_length (40) is refused'
);
select lives_ok(
  $$ update public.profiles set display_name = repeat('x', 40) where id = '00000000-0000-4000-8000-000000000001' $$,
  'a name of exactly 40 characters is accepted'
);

-- The limit is read from app_config, so the app and the server share it.
reset role;
update public.app_config set value = '10' where key = 'display_name_max_length';
set local role authenticated;

select throws_ok(
  $$ update public.profiles set display_name = 'Samantha J.' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'display_name is longer than 10 characters',
  'the limit follows app_config: 11 characters refused at 10'
);
select lives_ok(
  $$ update public.profiles set display_name = 'Samantha J' where id = '00000000-0000-4000-8000-000000000001' $$,
  'the limit follows app_config: 10 characters accepted at 10'
);
-- Lowering the limit later doesn't lock a longer name out of other changes,
-- whether or not the form sends the name along with them.
reset role;
update public.app_config set value = '5' where key = 'display_name_max_length';
set local role authenticated;

select lives_ok(
  $$ update public.profiles set birth_month = 4 where id = '00000000-0000-4000-8000-000000000001' $$,
  'under a lowered limit, an update that leaves the name out is accepted'
);
select lives_ok(
  $$ update public.profiles set display_name = 'Samantha J', birth_month = 5, birth_day = 6
      where id = '00000000-0000-4000-8000-000000000001' $$,
  'under a lowered limit, saving the same longer name with a new birthday is accepted'
);
select results_eq(
  $$ select display_name, birth_month::int, birth_day::int from public.profiles
      where id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values ('Samantha J', 5, 6) $$,
  'and the new birthday is saved'
);
select throws_ok(
  $$ update public.profiles set display_name = 'Samantha K' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', 'display_name is longer than 5 characters',
  'under a lowered limit, a changed name is still checked'
);

-- Signed out ---------------------------------------------------------------------------------

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select throws_ok(
  $$ insert into public.profiles (id, display_name, birth_month, birth_day)
     values ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25) $$,
  '42501', null, 'signed out: cannot make a profile'
);
select throws_ok(
  $$ update public.profiles set display_name = 'X' where id = '00000000-0000-4000-8000-000000000001' $$,
  '42501', null, 'signed out: cannot change a profile'
);
select throws_ok(
  $$ delete from public.profiles $$,
  '42501', null, 'signed out: cannot delete a profile'
);

select * from finish();
rollback;
