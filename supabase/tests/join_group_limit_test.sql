-- join_group's limit on wrong codes (Sprint 4, decision 5).
--
-- Sam starts The Usuals, whose code is set to K7Q2XM by hand. Riley starts
-- Book Club. Jordan, Alex, Casey and Morgan have profiles and no group.
-- Taylor has no profile. The limit is 10 misses in 60 minutes, from
-- app_config. The window is tested by moving attempted_at into the past,
-- never by waiting: inside one test every now() is the same moment.
--
-- What one test can't show: that a miss outlives its call. Here every call
-- shares one transaction. The miss is kept because a wrong code returns
-- null instead of raising, so the call commits; an error would roll it back.
begin;
create extension if not exists pgtap with schema extensions;
select plan(39);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform public.group_invite(current_setting('test.usuals')::uuid);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;

reset role;
update public.group_invites set code = 'K7Q2XM'
 where group_id = current_setting('test.usuals')::uuid;

select results_eq(
  $$ select key, value from public.app_config
      where key like 'invite_code_misses_%' order by key $$,
  $$ values ('invite_code_misses_max_count', '10'::jsonb),
            ('invite_code_misses_window_minutes', '60'::jsonb) $$,
  'the limit is 10 misses in 60 minutes, in app_config'
);

-- Below the limit: Jordan misses 9 times, then types the right code ----------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

do $$
declare
  outcomes text[] := '{}';
begin
  for i in 1 .. 9 loop
    outcomes := outcomes || coalesce(public.join_group('ZZZZZ' || i)::text, 'null');
  end loop;
  perform set_config('test.jordan_misses',
    array_to_string(array(select distinct o from unnest(outcomes) o), ', '), true);
end $$;
select is(current_setting('test.jordan_misses'), 'null',
  'each of Jordan''s 9 wrong codes is answered null');

reset role;
select is(
  (select count(*)::int from public.invite_code_attempts
    where user_id = '00000000-0000-4000-8000-000000000002'),
  9,
  'each of the 9 was recorded as a miss'
);
set local role authenticated;

select is(
  public.join_group('K7Q2XM'),
  current_setting('test.usuals')::uuid,
  'with 9 misses, one under the limit, Jordan joins with the right code'
);
reset role;
select results_eq(
  $$ select role, left_at is null from public.memberships
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('member', true) $$,
  'Jordan is an active member'
);
select is(
  (select count(*)::int from public.invite_code_attempts
    where user_id = '00000000-0000-4000-8000-000000000002'),
  9,
  'joining counted nothing and cleared nothing'
);
set local role authenticated;

-- At the limit: Casey misses 10 times ---------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin
  for i in 1 .. 9 loop
    perform public.join_group('YYYYY' || i);
  end loop;
end $$;
select is(public.join_group('K7Q2XN'), null,
  'Casey''s 10th wrong code is still answered null, and counted');

select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD014', 'too_many_code_tries',
  'after 10 misses in the hour, the right code is refused');
select throws_ok($$ select public.join_group(' k7q-2xm ') $$, 'RD014', 'too_many_code_tries',
  'the right code typed another way is refused too');
select throws_ok($$ select public.join_group('K7Q2XP') $$, 'RD014', 'too_many_code_tries',
  'a wrong code is refused');
select throws_ok($$ select public.join_group('') $$, 'RD014', 'too_many_code_tries',
  'an empty code is refused');
select throws_ok($$ select public.join_group(null) $$, 'RD014', 'too_many_code_tries',
  'no code is refused');

do $$
declare
  error_state text;
  error_message text;
  error_detail text;
  error_hint text;
begin
  perform public.join_group('K7Q2XM');
exception when others then
  get stacked diagnostics
    error_state = returned_sqlstate,
    error_message = message_text,
    error_detail = pg_exception_detail,
    error_hint = pg_exception_hint;
  perform set_config('test.too_many',
    concat_ws('|', error_state, error_message, error_detail, error_hint), true);
end $$;
select is(
  current_setting('test.too_many', true),
  'RD014|too_many_code_tries||',
  'the refusal has no detail or hint, so it says nothing about the code'
);

reset role;
select is(
  (select count(*)::int from public.invite_code_attempts
    where user_id = '00000000-0000-4000-8000-000000000005'),
  10,
  'the refused calls were not counted: Casey has exactly 10 misses'
);
select is(
  (select count(*)::int from public.memberships
    where user_id = '00000000-0000-4000-8000-000000000005'),
  0,
  'Casey is in no group'
);
set local role authenticated;

-- One person's misses are theirs alone: Alex -------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is(
  public.join_group('K7Q2XM'),
  current_setting('test.usuals')::uuid,
  'with Casey refused, Alex still joins at the first try'
);

-- The window: Casey's misses age -------------------------------------------------------

-- Jordan's 9 are moved back two hours, to show a prune only touches the
-- caller's own rows.
reset role;
update public.invite_code_attempts
   set attempted_at = now() - interval '2 hours'
 where user_id = '00000000-0000-4000-8000-000000000002';
-- Casey's oldest miss is 59 minutes old.
update public.invite_code_attempts
   set attempted_at = now() - interval '59 minutes'
 where id = (select id from public.invite_code_attempts
              where user_id = '00000000-0000-4000-8000-000000000005'
              order by id limit 1);
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';

select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD014', 'too_many_code_tries',
  'a miss 59 minutes old still counts');

reset role;
update public.invite_code_attempts
   set attempted_at = now() - interval '60 minutes'
 where user_id = '00000000-0000-4000-8000-000000000005'
   and attempted_at < now();
set local role authenticated;

select is(public.join_group('K7Q2XQ'), null,
  'once that miss is exactly 60 minutes old, it no longer counts: a 10th wrong code is answered again');

reset role;
select results_eq(
  $$ select count(*)::int,
            count(*) filter (where attempted_at <= now() - interval '60 minutes')::int
       from public.invite_code_attempts
      where user_id = '00000000-0000-4000-8000-000000000005' $$,
  $$ values (10, 0) $$,
  'the new miss pruned Casey''s one that had left the window: 9 old ones and the new one'
);
select is(
  (select count(*)::int from public.invite_code_attempts
    where user_id = '00000000-0000-4000-8000-000000000002'),
  9,
  'Casey''s miss left Jordan''s old rows alone'
);
set local role authenticated;

select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD014', 'too_many_code_tries',
  'that miss made 10 in the hour again: refused');

reset role;
update public.invite_code_attempts
   set attempted_at = now() - interval '61 minutes'
 where user_id = '00000000-0000-4000-8000-000000000005';
set local role authenticated;

select is(
  public.join_group('K7Q2XM'),
  current_setting('test.usuals')::uuid,
  'an hour after the last miss, Casey joins with the right code'
);

-- An expired or revoked code is not a miss: Morgan ---------------------------------------

reset role;
update public.group_invites
   set created_at = now() - interval '8 days', expires_at = now() - interval '1 day'
 where code = 'K7Q2XM';
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';

do $$
declare
  outcomes text[] := '{}';
begin
  for i in 1 .. 12 loop
    begin
      perform public.join_group('K7Q2XM');
      outcomes := outcomes || 'answered'::text;
    exception when others then
      outcomes := outcomes || (sqlstate || ' ' || sqlerrm);
    end;
  end loop;
  perform set_config('test.morgan_expired',
    array_to_string(array(select distinct o from unnest(outcomes) o), ', '), true);
end $$;
select is(current_setting('test.morgan_expired'), 'RD005 invite_code_expired',
  'an expired code typed 12 times is expired every time, never too many tries');

reset role;
update public.group_invites
   set expires_at = now() + interval '6 days', revoked_at = now()
 where code = 'K7Q2XM';
set local role authenticated;
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD005', 'invite_code_expired',
  'a revoked code is expired, too');

reset role;
select is(
  (select count(*)::int from public.invite_code_attempts
    where user_id = '00000000-0000-4000-8000-000000000006'),
  0,
  'none of Morgan''s expired or revoked tries was counted'
);
update public.group_invites set revoked_at = null where code = 'K7Q2XM';

-- The numbers come from app_config: 3 misses in 5 minutes ---------------------------------

update public.app_config set value = '3' where key = 'invite_code_misses_max_count';
update public.app_config set value = '5' where key = 'invite_code_misses_window_minutes';
set local role authenticated;

do $$ begin
  for i in 1 .. 3 loop
    perform public.join_group('XXXXX' || i);
  end loop;
end $$;
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD014', 'too_many_code_tries',
  'with the limit set to 3, Morgan is refused after 3 misses');

reset role;
update public.invite_code_attempts
   set attempted_at = now() - interval '5 minutes'
 where user_id = '00000000-0000-4000-8000-000000000006';
set local role authenticated;
select is(public.join_group('XXXXX4'), null,
  'with the window set to 5 minutes, misses 5 minutes old no longer count');

reset role;
select is(
  (select count(*)::int from public.invite_code_attempts
    where user_id = '00000000-0000-4000-8000-000000000006'),
  1,
  'and they were pruned by the 5-minute window'
);

-- A missing value is an error, never a missing limit.
delete from public.app_config where key = 'invite_code_misses_window_minutes';
set local role authenticated;
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'P0001',
  'app_config has no value for an invite code miss limit',
  'with no window in app_config, join_group refuses rather than letting every guess through');
reset role;
insert into public.app_config (key, value) values ('invite_code_misses_window_minutes', '60');
delete from public.app_config where key = 'invite_code_misses_max_count';
set local role authenticated;
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'P0001',
  'app_config has no value for an invite code miss limit',
  'with no count in app_config, the same');
reset role;
insert into public.app_config (key, value) values ('invite_code_misses_max_count', '10');

-- In a group, misses count too (Sprint 16): Riley, who owns Book Club ------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$
declare
  outcomes text[] := '{}';
begin
  for i in 1 .. 12 loop
    begin
      perform public.join_group('WWWWW' || i);
      outcomes := outcomes || 'answered'::text;
    exception when others then
      outcomes := outcomes || (sqlstate || ' ' || sqlerrm);
    end;
  end loop;
  perform set_config('test.riley_tries',
    array_to_string(array(select distinct o from unnest(outcomes) o), ', '), true);
end $$;
select is(current_setting('test.riley_tries'), 'answered, RD014 too_many_code_tries',
  'in a group, 12 made-up codes: the first are answered as misses, then too many tries, as for anyone (Sprint 16)');
reset role;
select is(
  (select count(*)::int from public.invite_code_attempts
    where user_id = '00000000-0000-4000-8000-000000000004'),
  10,
  'and the 10 misses were counted: wrong codes count against everyone (Sprint 16)'
);

-- At the limit, then starting a group: Morgan ------------------------------------------------

delete from public.invite_code_attempts where user_id = '00000000-0000-4000-8000-000000000006';
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  for i in 1 .. 10 loop
    perform public.join_group('VVVVV' || i);
  end loop;
end $$;
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD014', 'too_many_code_tries',
  'Morgan reaches the limit');

do $$ begin
  perform set_config('test.morgans', public.start_group('Morgan''s Lot')::text, true);
  perform set_config('test.morgans_code',
    (select i.code from public.group_invite(current_setting('test.morgans')::uuid) i), true);
end $$;
select isnt(current_setting('test.morgans', true), null,
  'the limit is on joining only: Morgan can still start a group');
select is(
  public.join_group(current_setting('test.morgans_code')),
  current_setting('test.morgans')::uuid,
  'in their own group, Morgan''s own code gets the group back, as before the limit'
);
select throws_ok($$ select public.join_group('K7Q2XM') $$, 'RD014', 'too_many_code_tries',
  'but another group''s code is still too many tries: the limit holds in a group too (Sprint 16)');

-- No profile: Taylor --------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok($$ select public.join_group('K7Q2XN') $$, 'RD002', 'no_profile',
  'with no profile, a wrong code is "no profile", and nothing is counted');

-- Who can't touch the misses ------------------------------------------------------------------

reset role;
select is(
  (select count(*)::int from public.invite_code_attempts
    where user_id = '00000000-0000-4000-8000-000000000007'),
  0,
  'Taylor has no misses'
);
select results_eq(
  $$ select count(*)::int from public.memberships where left_at is null $$,
  $$ values (6) $$,
  'six active memberships: Sam, Jordan, Alex and Casey in The Usuals, Riley and Morgan in their own'
);

select * from finish();
rollback;
