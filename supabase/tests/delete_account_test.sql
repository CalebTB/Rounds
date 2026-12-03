-- Deleting an account (Sprint 11): delete_account, refuse_deleted_account and
-- the money reads that still name the person afterwards.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner), Jordan and Alex. Sam hosts Friendsgiving, with
--     Secret Santa, and a date poll, Game night.
--   Jordan answers going, votes, writes in the chat and a wish list, has a
--     phone, pay links, a photo and a calendar link, blocks Alex, pays $36
--     for Sam, Jordan and Alex ($12 each), owes Sam $12 of a $24 cost, is
--     nudged by Sam and nudges Alex. Then Jordan deletes his account.
--   Casey has an account and no profile.
-- Done when: "Delete account removes you and your data; friends still see
-- what was owed."
begin;
create extension if not exists pgtap with schema extensions;
select plan(36);

insert into public.profiles (id, display_name, birth_month, birth_day, birth_year) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14, 1994),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2, 1995),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30, null);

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
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.event', public.create_event(
    event_group_id => current_setting('test.usuals')::uuid,
    event_title => 'Friendsgiving',
    event_starts_at => now() + interval '10 days',
    secret_santa_on => true)::text, true);
  perform set_config('test.poll', public.create_poll(
    gen_random_uuid(), 'Game night',
    array[current_date + 20, current_date + 21], poll_time_zone => 'UTC')::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  insert into public.rsvps (event_id, user_id, response)
  values (current_setting('test.event')::uuid, auth.uid(), 'going');
  perform public.vote_on_poll(
    (select o.id from public.date_poll_options o
      where o.event_id = current_setting('test.poll')::uuid
      order by o.id limit 1), true);
  perform public.send_message(current_setting('test.event')::uuid, gen_random_uuid(), 'Bringing pie');
  perform public.register_device('jordan-iphone', 'ios', 'America/Chicago');
  perform public.set_pay_links('jordan-v', 'jordan-c', 'jordan@example.test');
  insert into storage.objects (bucket_id, name, owner)
  values ('profile-photos', auth.uid()::text || '/me.jpg', auth.uid());
  perform public.set_profile_photo(auth.uid()::text || '/me.jpg');
  perform public.set_calendar_birthdays(true);
  perform set_config('test.old_token', public.replace_calendar_link(), true);
  insert into public.blocks (blocker_id, blocked_id)
  values (auth.uid(), '00000000-0000-4000-8000-000000000003');
  perform public.add_expense(gen_random_uuid(), current_setting('test.event')::uuid, 3600, 'Turkey',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
          '00000000-0000-4000-8000-000000000003']::uuid[]);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.add_expense(gen_random_uuid(), current_setting('test.event')::uuid, 2400, 'Wine',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]);
  perform public.send_balance_nudge('00000000-0000-4000-8000-000000000002');
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.send_balance_nudge('00000000-0000-4000-8000-000000000003');
end $$;
reset role;

-- The wish list, written as the owner: delete_account is what is tested.
insert into public.ss_wishes (event_id, user_id, note)
values (current_setting('test.event')::uuid, '00000000-0000-4000-8000-000000000002', 'Socks');

-- Jordan's rows in every table delete_account empties, as table:count.
create function pg_temp.jordans_rows()
returns text[]
language sql
as $$
  select array[
    'rsvps:' || (select count(*) from public.rsvps where user_id = '00000000-0000-4000-8000-000000000002'),
    'date_poll_votes:' || (select count(*) from public.date_poll_votes where user_id = '00000000-0000-4000-8000-000000000002'),
    'event_messages:' || (select count(*) from public.event_messages where user_id = '00000000-0000-4000-8000-000000000002'),
    'ss_wishes:' || (select count(*) from public.ss_wishes where user_id = '00000000-0000-4000-8000-000000000002'),
    'device_tokens:' || (select count(*) from public.device_tokens where user_id = '00000000-0000-4000-8000-000000000002'),
    'reminders:' || (select count(*) from public.reminders where user_id = '00000000-0000-4000-8000-000000000002'),
    'notifications:' || (select count(*) from public.notifications where user_id = '00000000-0000-4000-8000-000000000002'),
    'notification_prefs:' || (select count(*) from public.notification_prefs where user_id = '00000000-0000-4000-8000-000000000002'),
    'blocks:' || (select count(*) from public.blocks where blocker_id = '00000000-0000-4000-8000-000000000002'),
    'nudges_sent:' || (select count(*) from public.nudges where from_user = '00000000-0000-4000-8000-000000000002'),
    'nudges_got:' || (select count(*) from public.nudges where to_user = '00000000-0000-4000-8000-000000000002'),
    'event_chat_state:' || (select count(*) from public.event_chat_state where user_id = '00000000-0000-4000-8000-000000000002')]
$$;

select ok(
  (select bool_and(split_part(t, ':', 2)::int > 0) from unnest(pg_temp.jordans_rows()) t
    where t not like 'event_chat_state:%'),
  'before: Jordan has rows in every table delete_account empties');

-- What must not move, as it is now.
select set_config('test.money_before', (
  select concat_ws('|',
    (select string_agg(concat_ws(',', id, event_id, payer_id, amount_cents, note), ';' order by id)
       from public.expenses),
    (select string_agg(concat_ws(',', expense_id, user_id, amount_cents, paid_at, marked_by), ';'
                       order by expense_id, user_id)
       from public.expense_shares))), true);
select set_config('test.invites_before', (
  select string_agg(concat_ws(',', id, code, revoked_at), ';' order by id)
    from public.group_invites), true);


-- Refusals -----------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok($$ select public.delete_account() $$, 'RD022', 'owner_must_transfer',
  'the owner is refused: he transfers the group first, as for leave_group');
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.delete_account() $$, 'RD001', 'not_signed_in',
  'no user is refused');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select public.delete_account() $$, '42501', null,
  'signed out: can''t run it');
reset role;

select ok(
  exists (select 1 from auth.users where id = '00000000-0000-4000-8000-000000000001')
  and (select deleted_at is null and birth_month = 3 from public.profiles
        where id = '00000000-0000-4000-8000-000000000001'),
  'the refused owner keeps his account and profile');


-- Jordan deletes his account ---------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok($$ select public.delete_account() $$, 'Jordan deletes his account');
reset role;

select is(pg_temp.jordans_rows(),
  array['rsvps:0', 'date_poll_votes:0', 'event_messages:0', 'ss_wishes:0', 'device_tokens:0',
        'reminders:0', 'notifications:0', 'notification_prefs:0', 'blocks:0', 'nudges_sent:0',
        'nudges_got:0', 'event_chat_state:0'],
  'his RSVPs, votes, chat messages and chat state, wish list, phones, reminders, notifications, settings, blocks and nudges sent and got are gone');
select is(
  (select count(*)::int from public.memberships
    where user_id = '00000000-0000-4000-8000-000000000002' and left_at is null),
  0, 'he has left the group, as leave_group does');
select is(
  (select count(*)::int from public.memberships
    where user_id = '00000000-0000-4000-8000-000000000002' and left_at is not null),
  1, 'his membership row stays, with left_at');
select is(
  (select string_agg(concat_ws(',', id, code, revoked_at), ';' order by id) from public.group_invites),
  current_setting('test.invites_before'),
  'the live invite stays, as leave_group leaves it');
select results_eq(
  $$ select display_name, birth_month, birth_day, birth_year, birthday_reminders,
            venmo, cashapp, zelle, avatar_url, ics_birthdays, inbox_seen_at, deleted_at is not null
       from public.profiles where id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('Jordan'::text, null::smallint, null::smallint, null::smallint, false,
             null::text, null::text, null::text, null::text, false, null::timestamptz, true) $$,
  'the profile is scrubbed to its id and first name, with deleted_at set');
select ok(
  (select ics_token <> current_setting('test.old_token') and ics_token ~ '^[0-9a-f]{48}$'
     from public.profiles where id = '00000000-0000-4000-8000-000000000002'),
  'and a fresh calendar token nobody was told');
select is(
  (select count(*)::int from auth.users where id = '00000000-0000-4000-8000-000000000002'),
  0, 'his auth.users row is gone');
select is(
  (select count(*)::int from auth.identities where user_id = '00000000-0000-4000-8000-000000000002'),
  0, 'and Auth''s own rows for him with it');
select is(
  (select count(*)::int from storage.objects where name like '00000000-0000-4000-8000-000000000002/%'),
  1, 'storage isn''t touched: the app deletes the photo object before calling');
select is(
  (select concat_ws('|',
    (select string_agg(concat_ws(',', id, event_id, payer_id, amount_cents, note), ';' order by id)
       from public.expenses),
    (select string_agg(concat_ws(',', expense_id, user_id, amount_cents, paid_at, marked_by), ';'
                       order by expense_id, user_id)
       from public.expense_shares))),
  current_setting('test.money_before'),
  'his costs and shares are untouched');
select is(
  (select count(*)::int from public.events where id = current_setting('test.event')::uuid),
  1, 'the event stays');

set local role service_role;
select is(public.calendar_feed(current_setting('test.old_token')), null::jsonb,
  'his old calendar link reads nothing');
select is(
  public.calendar_feed((select ics_token from public.profiles
                         where id = '00000000-0000-4000-8000-000000000002')),
  null::jsonb, 'nor does the fresh token: a deleted account has no feed');
reset role;


-- What friends read afterwards --------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select person_id, display_name, i_owe_cents, they_owe_cents from public.money_balances() $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'Jordan'::text, 1200::bigint, 1200::bigint) $$,
  'Sam still reads what he owes Jordan and what Jordan owes him, by name');
select is(
  (select array_agg(direction || ':' || share_cents order by direction)
     from public.balance_items('00000000-0000-4000-8000-000000000002')),
  array['i_owe:1200', 'they_owe:1200'],
  'and what is behind it');
select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-4000-8000-000000000002'),
  0, 'Sam no longer reads Jordan''s profile: they share no group');
select is(
  (select count(*)::int from public.event_messages where user_id = '00000000-0000-4000-8000-000000000002'),
  0, 'nor any message of his');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select person_id, display_name, i_owe_cents, they_owe_cents from public.money_balances() $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'Jordan'::text, 1200::bigint, 0::bigint) $$,
  'Done when: Alex still reads "You owe Jordan $12"');
select is(
  (select count(*)::int from public.memberships
    where user_id = '00000000-0000-4000-8000-000000000002' and left_at is null),
  0, 'and sees Jordan in the group no more');


-- A token still alive changes nothing -------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok($$ select public.join_group(current_setting('test.code')) $$, 'RD002', 'no_profile',
  'Jordan''s last token can''t bring him back into the group');
select throws_ok(
  $$ update public.profiles set display_name = 'Back', birth_month = 1, birth_day = 1
      where id = auth.uid() $$,
  'RD002', 'no_profile', 'nor change the scrubbed profile');
select throws_ok($$ select public.set_pay_links('again', null, null) $$, 'RD002', 'no_profile',
  'nor put pay links back');
select throws_ok($$ select public.set_calendar_birthdays(true) $$, 'RD002', 'no_profile',
  'nor turn calendar birthdays on');
select throws_ok($$ select public.replace_calendar_link() $$, 'RD002', 'no_profile',
  'nor make a calendar link');
select throws_ok($$ select public.my_calendar_feed() $$, 'RD002', 'no_profile',
  'nor read one');
select lives_ok($$ select public.delete_account() $$,
  'deleting again raises nothing');
reset role;
select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-8000-000000000002'),
  'Jordan', 'and the scrubbed row is as it was');


-- No profile, and the trigger ----------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select lives_ok($$ select public.delete_account() $$,
  'Casey, with an account and no profile, deletes it');
reset role;
select is(
  (select count(*)::int from auth.users where id = '00000000-0000-4000-8000-000000000005'),
  0, 'and her auth.users row is gone');

select function_privs_are('public', 'refuse_deleted_account', array[]::text[], 'authenticated',
  array[]::text[], 'signed in: can''t run refuse_deleted_account; it only runs as a trigger');

select * from finish();
rollback;
