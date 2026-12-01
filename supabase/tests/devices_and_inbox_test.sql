-- register_device and forget_device, the bell's seen time, the settings row
-- every profile gets, and waking send-push.
--
-- Jordan and Alex share a phone: Jordan registers it, then Alex signs in on
-- it and registers the same token, which moves to Alex. Sam is in The
-- Usuals with them.
-- kick_send_push is tried with no Vault secrets (as locally and on live
-- today), with only one, and with both. Any send_push secrets already in
-- this database's Vault are deleted first, inside this test's transaction;
-- the transaction rolls back, so pg_net never sends what is queued here.
begin;
create extension if not exists pgtap with schema extensions;
select plan(42);

delete from vault.secrets where name in ('send_push_url', 'send_push_secret');

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30);

-- Settings ---------------------------------------------------------------------------

select results_eq(
  $$ select user_id, event_reminders, rsvp_nudges, chat_messages, balance_reminders, lead_times
       from public.notification_prefs order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, true, true, true, true, '{week,day,hours}'::text[]),
            ('00000000-0000-4000-8000-000000000002'::uuid, true, true, true, true, '{week,day,hours}'::text[]),
            ('00000000-0000-4000-8000-000000000003'::uuid, true, true, true, true, '{week,day,hours}'::text[]) $$,
  'every new profile gets a settings row, all on, with all three lead times'
);
select is(
  (select count(*)::int from public.profiles p
    where not exists (select 1 from public.notification_prefs n where n.user_id = p.id)),
  0,
  'no profile is without one'
);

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

-- register_device ------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select lives_ok(
  $$ select public.register_device('shared-phone-token', 'ios', 'America/Chicago') $$,
  'Jordan registers the phone, on Central time'
);
select results_eq(
  $$ select token, user_id, platform, time_zone from public.device_tokens $$,
  $$ values ('shared-phone-token'::text, '00000000-0000-4000-8000-000000000002'::uuid,
             'ios'::text, 'America/Chicago'::text) $$,
  'Jordan reads it back as theirs'
);
select lives_ok(
  $$ select public.register_device('shared-phone-token', 'ios', 'America/New_York') $$,
  'opening the app on Eastern time registers again'
);
select results_eq(
  $$ select time_zone, updated_at = now() from public.device_tokens $$,
  $$ values ('America/New_York'::text, true) $$,
  'which refreshes the zone and the time, in the same row'
);
select lives_ok(
  $$ select public.register_device('jordan-ipad-token', 'ios', 'America/New_York') $$,
  'a second phone is a second row'
);
select is((select count(*)::int from public.device_tokens), 2,
  'Jordan has two phones');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ select public.register_device('shared-phone-token', 'android', 'America/Denver') $$,
  'Alex signs in on the shared phone and registers the same token'
);
select results_eq(
  $$ select token, user_id, platform, time_zone from public.device_tokens $$,
  $$ values ('shared-phone-token'::text, '00000000-0000-4000-8000-000000000003'::uuid,
             'android'::text, 'America/Denver'::text) $$,
  'the token moves to Alex, with Alex''s zone'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select token from public.device_tokens $$,
  $$ values ('jordan-ipad-token'::text) $$,
  'Jordan keeps only the other phone, so the shared one no longer gets Jordan''s pushes'
);
reset role;
select is(
  (select count(*)::int from public.device_tokens where token = 'shared-phone-token'),
  1,
  'one phone, one row'
);
set local role authenticated;

select throws_ok($$ select public.register_device('t1', 'ios', 'CST') $$,
  '23514', 'time_zone is not a known time zone name', 'an abbreviation is not a zone name');
select throws_ok($$ select public.register_device('t1', 'ios', 'Mars/Olympus_Mons') $$,
  '23514', 'time_zone is not a known time zone name', 'nor is a made-up one');
select throws_ok($$ select public.register_device('t1', 'ios', null) $$,
  '23514', 'time_zone is not a known time zone name', 'a phone must send its zone');
select throws_ok($$ select public.register_device('t1', 'web', 'UTC') $$,
  '23514', null, 'a platform that isn''t ios or android is refused');
select throws_ok($$ select public.register_device('', 'ios', 'UTC') $$,
  '23514', null, 'an empty token is refused');
select throws_ok($$ select public.register_device('two words', 'ios', 'UTC') $$,
  '23514', null, 'a token with a space is refused');
select throws_ok($$ select public.register_device(repeat('x', 4097), 'ios', 'UTC') $$,
  '23514', null, 'a token over 4096 characters is refused');
select throws_ok($$ select public.register_device(null, 'ios', 'UTC') $$,
  '23502', null, 'a token is required');

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.register_device('t1', 'ios', 'UTC') $$,
  'RD001', 'not_signed_in', 'register_device needs a signed-in caller');
select throws_ok($$ select public.forget_device('t1') $$,
  'RD001', 'not_signed_in', 'so does forget_device');
select throws_ok($$ select public.inbox_seen_at() $$,
  'RD001', 'not_signed_in', 'and inbox_seen_at');
select throws_ok($$ select public.mark_inbox_seen() $$,
  'RD001', 'not_signed_in', 'and mark_inbox_seen');

-- forget_device ------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok($$ select public.forget_device('shared-phone-token') $$,
  'Jordan forgetting the shared phone, now Alex''s, succeeds');
reset role;
select is(
  (select user_id from public.device_tokens where token = 'shared-phone-token'),
  '00000000-0000-4000-8000-000000000003'::uuid,
  'but changes nothing: it is Alex''s'
);
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok($$ select public.forget_device('shared-phone-token') $$,
  'Alex signs out on the shared phone');
select is((select count(*)::int from public.device_tokens), 0,
  'and it is gone');
select lives_ok($$ select public.forget_device('shared-phone-token') $$,
  'forgetting it again changes nothing and succeeds');

-- The bell's seen time --------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(public.inbox_seen_at(), null::timestamptz,
  'Jordan has never opened Notifications');
select is(public.mark_inbox_seen(), null::timestamptz,
  'opening it the first time returns the time before: never, so every row is New');
select is(public.inbox_seen_at(), now(),
  'and the seen time is now, which clears the dot');

reset role;
update public.profiles set inbox_seen_at = '2026-11-01 12:00+00'
 where id = '00000000-0000-4000-8000-000000000002';
set local role authenticated;
select is(public.mark_inbox_seen(), '2026-11-01 12:00+00'::timestamptz,
  'opening it again returns the previous seen time, which splits New from Earlier');
select is(public.inbox_seen_at(), now(),
  'and moves the seen time to now');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is(public.inbox_seen_at(), null::timestamptz,
  'Alex''s seen time is Alex''s own: still never');
reset role;

-- Waking send-push -------------------------------------------------------------------------------

select is(public.kick_send_push(), false,
  'with no Vault secrets, kick_send_push does nothing');
select is((select count(*)::int from net.http_request_queue), 0,
  'and queues no request');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.create_event(current_setting('test.usuals')::uuid, 'Game night',
    event_starts_at => '2030-01-15 20:00 America/Chicago', event_time_zone => 'America/Chicago');
end $$;
reset role;
select results_eq(
  $$ select (select count(*)::int from public.notifications where pushed_at is null),
            (select count(*)::int from net.http_request_queue) $$,
  $$ values (2, 0) $$,
  'with no secrets, a new event still fills Jordan''s and Alex''s lists, and nothing is posted'
);

do $$ begin perform vault.create_secret('http://127.0.0.1:54321/functions/v1/send-push', 'send_push_url'); end $$;
select is(public.kick_send_push(), false,
  'with only the URL, still nothing');

do $$ begin perform vault.create_secret('local-test-secret', 'send_push_secret'); end $$;
set local role authenticated;
do $$ begin
  perform public.create_event(current_setting('test.usuals')::uuid, 'Movie night',
    event_starts_at => '2030-01-16 20:00 America/Chicago', event_time_zone => 'America/Chicago');
end $$;
reset role;
select results_eq(
  $$ select method::text, url, headers ->> 'x-send-push-secret', headers ->> 'Content-Type',
            convert_from(body, 'UTF8')::jsonb
       from net.http_request_queue $$,
  $$ values ('POST'::text, 'http://127.0.0.1:54321/functions/v1/send-push'::text,
             'local-test-secret'::text, 'application/json'::text, '{}'::jsonb) $$,
  'with both secrets, writing notifications posts to send-push with the shared secret'
);

set local role authenticated;
do $$ begin
  perform public.create_event(current_setting('test.usuals')::uuid, 'Brunch',
    event_starts_on => '2030-01-20', event_time_zone => 'America/Chicago');
end $$;
reset role;
select is(public.kick_send_push(), true,
  'kick_send_push says send-push is woken');
select is((select count(*)::int from net.http_request_queue), 1,
  'once per transaction: more rows and another kick post nothing more, since one wake sends them all');

select * from finish();
rollback;
