-- Invite codes grow to eight characters (Sprint 16). A six-character code
-- made before keeps working until it expires.
--
-- Sam starts The Usuals and Riley starts Book Club. Jordan and Alex have
-- profiles and no group. Codes are set by hand where the test needs to know
-- them, so nothing depends on a random draw.
begin;
create extension if not exists pgtap with schema extensions;
select plan(12);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.usuals_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform public.group_invite(current_setting('test.book_club')::uuid);
end $$;

select matches(current_setting('test.usuals_code'), '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$',
  'a new code is eight characters from the invite alphabet');

reset role;
select is(
  (select count(*)::int from generate_series(1, 500)
    where public.new_invite_code() !~ '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$'),
  0,
  '500 fresh codes are all eight characters from the alphabet'
);

-- The format, held by the table -------------------------------------------------------------

select lives_ok(
  $$ update public.group_invites set code = 'K7Q2XM'
      where group_id = current_setting('test.book_club')::uuid $$,
  'a six-character code is still allowed, for invites made before'
);
select throws_ok(
  $$ update public.group_invites set code = 'K7Q2XMA'
      where group_id = current_setting('test.book_club')::uuid $$,
  '23514', null,
  'seven characters are refused'
);
select throws_ok(
  $$ update public.group_invites set code = 'K7Q2XMABC'
      where group_id = current_setting('test.book_club')::uuid $$,
  '23514', null,
  'nine characters are refused'
);
select throws_ok(
  $$ update public.group_invites set code = 'K7Q2XMA0'
      where group_id = current_setting('test.book_club')::uuid $$,
  '23514', null,
  'eight characters with one outside the alphabet (0) are refused'
);

-- Joining -----------------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(
  public.join_group(lower(substr(current_setting('test.usuals_code'), 1, 4)) || '-'
                    || substr(current_setting('test.usuals_code'), 5) || ' '),
  current_setting('test.usuals')::uuid,
  'Jordan joins with the eight-character code, in lower case with a hyphen and a space'
);
select is(public.join_group('K7Q2XM'), current_setting('test.book_club')::uuid,
  'and joins Book Club with its unexpired six-character code'
);
select is(public.join_group('K7Q2X'), null::uuid,
  'five characters match no invite: a miss'
);

reset role;
update public.group_invites set created_at = now() - interval '8 days', expires_at = now()
 where group_id = current_setting('test.book_club')::uuid;
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD005', 'invite_code_expired',
  'an expired six-character code is expired'
);
select is(
  (select count(*)::int from public.memberships where user_id = auth.uid()),
  0,
  'and Alex joined nothing'
);

-- A fresh invite replaces the expired six-character one with eight characters.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select matches(
  (select i.code from public.group_invite(current_setting('test.book_club')::uuid) i),
  '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$',
  'once it has expired, Book Club''s fresh invite has eight characters'
);

select * from finish();
rollback;
