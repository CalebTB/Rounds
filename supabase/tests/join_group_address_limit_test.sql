-- join_group's miss limit per network address (Sprint 14.5), beside the one
-- per account.
--
-- Sam starts The Usuals, whose code is set to K7Q2XM by hand. Jordan, Alex,
-- Casey, Morgan and Taylor have profiles and no group. The limit is 10
-- misses in 60 minutes per address, from app_config. The address comes from
-- request.headers, as PostgREST sets it: cf-connecting-ip, else the last
-- x-forwarded-for entry, else x-real-ip. Inside one test every now() is the
-- same moment; the window is tested by moving counted_at into the past.
-- Done when: "wrong codes from one address are refused across several
-- accounts."
begin;
create extension if not exists pgtap with schema extensions;
select plan(21);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 5);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform public.group_invite(current_setting('test.usuals')::uuid);
end $$;
reset role;
update public.group_invites set code = 'K7Q2XM'
 where group_id = current_setting('test.usuals')::uuid;

select results_eq(
  $$ select key, value from public.app_config
      where key like 'invite_code_address_misses_%' order by key $$,
  $$ values ('invite_code_address_misses_max_count', '10'::jsonb),
            ('invite_code_address_misses_window_minutes', '60'::jsonb) $$,
  'the limit is 10 misses per address in 60 minutes, in app_config'
);

-- From one address: Jordan, Alex and Casey miss 4, 4 and 2 times ----------------------
-- Each stays under the per-account limit of 10.

set local role authenticated;
set local request.headers to '{"x-forwarded-for": "6.6.6.6, 198.51.100.7"}';

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  for i in 1 .. 4 loop perform public.join_group('ZZZZJ' || i); end loop;
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin
  for i in 1 .. 4 loop perform public.join_group('ZZZZA' || i); end loop;
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select is(public.join_group('ZZZZC1'), null, 'Casey''s first wrong code is answered null');
select is(public.join_group('ZZZZC2'), null,
  'and her second: the address''s 10th miss, at the limit');
reset role;

select is(
  (select count(*)::int from public.rate_counts
    where kind = 'join_misses'
      and address_hash = sha256(convert_to('198.51.100.7', 'UTF8'))),
  10, 'the 10 misses are counted against the gateway''s address, the last x-forwarded-for entry');
select is(
  (select count(*)::int from public.rate_counts where kind = 'join_misses'),
  10, 'and against no other address: the client''s own first entry is ignored');
select is(
  (select count(*)::int from public.rate_counts
    where address_hash is not null and user_id is not null),
  0, 'only a hash of the address is kept, not who missed');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select throws_ok($$ select public.join_group('ZZZZM1') $$,
  'RD014', 'too_many_code_tries',
  'Morgan, who never missed, is refused from the same address');
select throws_ok($$ select public.join_group('K7Q2XM') $$,
  'RD014', 'too_many_code_tries', 'even with the right code');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok($$ select public.join_group('ZZZZJ5') $$,
  'RD014', 'too_many_code_tries', 'Jordan, with 4 misses of his own, is refused too');

-- The address is the gateway's: a new first entry from the client doesn't help.
set local request.headers to '{"x-forwarded-for": "1.2.3.4, 198.51.100.7"}';
select throws_ok($$ select public.join_group('ZZZZJ6') $$,
  'RD014', 'too_many_code_tries',
  'a client naming a new first x-forwarded-for entry is still refused');
reset role;

select is(
  (select count(*)::int from public.rate_counts where kind = 'join_misses'),
  10, 'refusals aren''t counted as misses');
select is(
  (select count(*)::int from public.invite_code_attempts
    where user_id = '00000000-0000-4000-8000-000000000006'),
  0, 'nor against Morgan''s own account');


-- From another address ---------------------------------------------------------------

set local role authenticated;
set local request.headers to '{"cf-connecting-ip": "203.0.113.9", "x-forwarded-for": "198.51.100.7"}';
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is(public.join_group('ZZZZM2'), null,
  'from another address (cf-connecting-ip first), Morgan''s wrong code is a miss, not a refusal');
select is(public.join_group('K7Q2XM'), current_setting('test.usuals')::uuid,
  'and the right code lets him in');
reset role;


-- With no address header ---------------------------------------------------------------

set local role authenticated;
set local request.headers to '{}';
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is(public.join_group('ZZZZT1'), null,
  'a call with no address header (never through the API) isn''t refused by address');
reset role;
select is(
  (select count(*)::int from public.rate_counts where kind = 'join_misses'),
  11, 'and isn''t counted by address: only Morgan''s miss from the other address was added');
select is(
  (select count(*)::int from public.invite_code_attempts
    where user_id = '00000000-0000-4000-8000-000000000007'),
  1, 'the per-account limit still counts it');


-- The window ------------------------------------------------------------------------------

update public.rate_counts set counted_at = now() - interval '61 minutes'
 where kind = 'join_misses'
   and address_hash = sha256(convert_to('198.51.100.7', 'UTF8'));

set local role authenticated;
set local request.headers to '{"x-forwarded-for": "198.51.100.7"}';
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is(public.join_group('ZZZZT2'), null,
  'once the address''s misses are over an hour old, a wrong code is a miss again');
reset role;
select is(
  (select count(*)::int from public.rate_counts
    where kind = 'join_misses'
      and address_hash = sha256(convert_to('198.51.100.7', 'UTF8'))),
  1, 'and the old misses were pruned as the new one was written');

-- Since Sprint 16 someone already in a group is refused by address like
-- anyone; only their own group's code skips the limit.
update public.app_config set value = '1' where key = 'invite_code_address_misses_max_count';
set local role authenticated;
set local request.headers to '{"x-forwarded-for": "198.51.100.7"}';
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok($$ select public.join_group('ZZZZS1') $$,
  'RD014', 'too_many_code_tries',
  'Sam, in a group, is refused by a full address, as anyone is (Sprint 16)');
select is(public.join_group('K7Q2XM'), current_setting('test.usuals')::uuid,
  'and his own group''s code still returns it');
reset role;

select * from finish();
rollback;
