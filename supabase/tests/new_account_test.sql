-- A brand-new account made by an emailed code (Sprint 4).
--
-- signInWithOtp makes an auth user with no password, and verifying the
-- code confirms the address and signs them in. Nothing makes a profile:
-- no trigger on auth.users, by design. The app's setup flow (Your profile)
-- makes it. So until then a real new account is a signed-in caller with no
-- profile, no group and a token as Supabase Auth issues it.
--
-- Quinn is that account here, made the way Supabase Auth makes one, with
-- a fixed id. Sam, Jordan and Alex are in The Usuals with a drawn swap,
-- RSVPs and wish lists, so there is something to leak. As Quinn, before
-- the profile exists:
--   every table in public is read, found by the catalogue so a later
--   table is covered without changing this test, and none shows a row
--   (app_config aside, which anyone may read);
--   every server function an app can call answers with its usual refusal,
--   and none crashes;
--   every direct write is refused.
-- Then Quinn makes a profile, as Your profile does, reads only that, joins
-- with the code, and reads the group, but no pair and no wish list, since
-- the swap was drawn without them.
begin;
create extension if not exists pgtap with schema extensions;
select plan(37);

select setseed(0.5);

-- Setup: a group with a drawn swap ---------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.swap', public.create_event(
    current_setting('test.usuals')::uuid, 'Holiday swap',
    event_starts_on => '2026-12-19', secret_santa_on => true)::text, true);
end $$;

do $$
begin
  for i in 1 .. 3 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    if i > 1 then
      perform public.join_group(current_setting('test.code'));
    end if;
    insert into public.rsvps (event_id, user_id, response)
    values (current_setting('test.swap')::uuid, auth.uid(), 'going')
    on conflict (event_id, user_id) do update set response = excluded.response;
    insert into public.ss_participants (event_id, user_id, joined)
    values (current_setting('test.swap')::uuid, auth.uid(), true);
    insert into public.ss_wishes (event_id, user_id, note, links)
    values (current_setting('test.swap')::uuid, auth.uid(), 'Wish list ' || i, '[]'::jsonb);
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin perform public.draw_secret_santa(current_setting('test.swap')::uuid); end $$;
reset role;

-- Quinn, as Supabase Auth makes a new account from an emailed code: no
-- password, the address confirmed by the code, an email identity.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  last_sign_in_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, email_change, email_change_token_new, recovery_token
) values (
  '00000000-0000-0000-0000-000000000000', '00000000-0000-4000-8000-000000000101',
  'authenticated', 'authenticated', 'quinn@example.test', '', now(), now(),
  '{"provider": "email", "providers": ["email"]}', '{}', now(), now(), '', '', '', ''
);
insert into auth.identities (
  id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
) values (
  gen_random_uuid(), '00000000-0000-4000-8000-000000000101',
  '00000000-0000-4000-8000-000000000101',
  '{"sub": "00000000-0000-4000-8000-000000000101", "email": "quinn@example.test", "email_verified": true, "phone_verified": false}',
  'email', now(), now(), now()
);

select results_eq(
  $$ select (select count(*)::int from public.ss_assignments),
            (select count(*)::int from public.profiles
              where id = '00000000-0000-4000-8000-000000000101') $$,
  $$ values (3, 0) $$,
  'setup: the swap is drawn, and Quinn has an account but no profile'
);

select set_config('test.public_tables', (
  select count(*)::text from pg_class
   where relnamespace = 'public'::regnamespace and relkind in ('r', 'p')
), true);

-- The token Supabase Auth gives after the code is verified.
set local role authenticated;
set local request.jwt.claims to '{
  "aud": "authenticated", "role": "authenticated",
  "sub": "00000000-0000-4000-8000-000000000101",
  "email": "quinn@example.test", "phone": "",
  "app_metadata": {"provider": "email", "providers": ["email"]},
  "user_metadata": {}, "aal": "aal1",
  "amr": [{"method": "otp", "timestamp": 1796000000}],
  "session_id": "00000000-0000-4000-8000-0000000001a1", "is_anonymous": false
}';

-- Reading, with no profile -------------------------------------------------------------

-- Every table in public, read as Quinn. A refusal (42501) is as good as no
-- rows. The outcome lists any table that shows a row, and how many.
create function pg_temp.what_quinn_reads() returns text
language plpgsql as $$
declare
  t record;
  n bigint;
  seen text[] := '{}';
  visited integer := 0;
begin
  for t in
    select c.relname from pg_catalog.pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p')
       and c.relname <> 'app_config'
     order by c.relname
  loop
    visited := visited + 1;
    begin
      execute format('select count(*) from public.%I', t.relname) into n;
      if n > 0 then
        seen := seen || format('%s %s', t.relname, n);
      end if;
    exception when insufficient_privilege then
      null;
    end;
  end loop;
  return format('%s tables; shows %s', visited + 1,
    coalesce(nullif(array_to_string(seen, ', '), ''), 'nothing'));
end $$;

select is(
  pg_temp.what_quinn_reads(),
  current_setting('test.public_tables') || ' tables; shows nothing',
  'with no profile, every table in public but app_config shows Quinn nothing'
);
select cmp_ok((select count(*)::int from public.app_config), '>', 0,
  'app_config reads, as it does signed out');
select is((select count(*)::int from public.profiles where id = auth.uid()), 0,
  'Quinn has no profile, which sends the app to Your profile');
select is(public.is_group_member(current_setting('test.usuals')::uuid), false,
  'the membership helper says Quinn is in no group');

-- Every server function, with no profile ---------------------------------------------------

select throws_ok($$ select public.start_group('Quinn''s') $$, 'RD002', 'no_profile',
  'start_group: no profile');
select throws_ok($$ select public.join_group(current_setting('test.code')) $$, 'RD002', 'no_profile',
  'join_group with the right code: no profile');
select throws_ok($$ select public.join_group('ZZZZZZ') $$, 'RD002', 'no_profile',
  'join_group with a wrong code: no profile, and nothing to count it against');
select throws_ok($$ select * from public.group_invite(current_setting('test.usuals')::uuid) $$,
  'RD006', 'not_a_member', 'group_invite: not a member');
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Crash test',
       event_starts_on => '2026-12-24') $$,
  'RD006', 'not_a_member', 'create_event: not a member');
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Taken over',
       null, '2026-12-24'::date, null, null, null, true) $$,
  'RD007', 'event_not_found', 'update_event: not found');
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 2000) $$,
  'RD007', 'event_not_found', 'set_secret_santa_budget: not found');
select throws_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002') $$,
  'RD007', 'event_not_found', 'add_ss_exclusion: not found');
select throws_ok(
  $$ select public.remove_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002') $$,
  'RD007', 'event_not_found', 'remove_ss_exclusion: not found');
select throws_ok($$ select public.draw_secret_santa(current_setting('test.swap')::uuid) $$,
  'RD007', 'event_not_found', 'draw_secret_santa: not found');
select throws_ok(
  $$ select public.register_device('quinn-phone-token', 'ios', 'America/Chicago') $$,
  'RD002', 'no_profile', 'register_device: no profile');
select lives_ok($$ select public.forget_device('quinn-phone-token') $$,
  'forget_device: nothing of Quinn''s to forget, so nothing changes');
select is(public.inbox_seen_at(), null::timestamptz,
  'inbox_seen_at: never seen');
select throws_ok($$ select public.mark_inbox_seen() $$, 'RD002', 'no_profile',
  'mark_inbox_seen: no profile');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000002', 'rsvp') $$,
  'RD007', 'event_not_found', 'send_nudge: not found');

-- Writing directly, with no profile ----------------------------------------------------------

select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Sneaky', '2026-12-24') $$,
  '42501', null, 'cannot add an event to the group');
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, auth.uid(), 'going') $$,
  '42501', null, 'cannot answer the swap');
select throws_ok(
  $$ insert into public.ss_wishes (event_id, user_id, note, links)
     values (current_setting('test.swap')::uuid, auth.uid(), 'Hi', '[]'::jsonb) $$,
  '42501', null, 'cannot write a wish list for the swap');
select throws_ok(
  $$ insert into public.secret_santa (event_id) values (current_setting('test.swap')::uuid) $$,
  '42501', null, 'cannot turn Secret Santa on for an event');
select throws_ok(
  $$ insert into public.profiles (id, display_name, birth_month, birth_day)
     values ('00000000-0000-4000-8000-000000000002', 'Not Jordan', 1, 1) $$,
  '42501', null, 'cannot make a profile with someone else''s id');

update public.profiles set display_name = 'Hacked'
 where id = '00000000-0000-4000-8000-000000000001';
reset role;
select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-8000-000000000001'),
  'Sam',
  'an update of someone else''s profile changes nothing'
);
set local role authenticated;

-- The setup flow: Your profile, then the code ------------------------------------------------

select lives_ok(
  $$ insert into public.profiles (id, display_name, birth_month, birth_day)
     values (auth.uid(), 'Quinn', 5, 5) $$,
  'Quinn makes their own profile, as Your profile does'
);
select results_eq(
  $$ select id, display_name from public.profiles $$,
  $$ values ('00000000-0000-4000-8000-000000000101'::uuid, 'Quinn') $$,
  'with a profile and no group, Quinn reads only their own profile'
);
select is(
  pg_temp.what_quinn_reads(),
  current_setting('test.public_tables') || ' tables; shows notification_prefs 1, profiles 1',
  'and every other table shows nothing but the notification settings made with the profile (Sprint 6)'
);

select is(
  public.join_group(current_setting('test.code')),
  current_setting('test.usuals')::uuid,
  'Quinn joins The Usuals with the code'
);
select is((select count(*)::int from public.memberships where left_at is null), 4,
  'Quinn reads the four memberships');
select is((select count(*)::int from public.profiles), 4,
  'and the four profiles');
select is((select count(*)::int from public.events), 1,
  'and the swap');
select is((select count(*)::int from public.rsvps), 3,
  'and the three answers');
select is((select count(*)::int from public.ss_assignments), 0,
  'but no pair: the swap was drawn without Quinn');
select is((select count(*)::int from public.ss_wishes), 0,
  'and no wish list: Quinn is nobody''s Santa');
select throws_ok($$ select public.draw_secret_santa(current_setting('test.swap')::uuid) $$,
  'RD007', 'event_not_found', 'and Quinn can''t run the host''s draw');

select * from finish();
rollback;
