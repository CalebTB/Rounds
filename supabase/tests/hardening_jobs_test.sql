-- Hardening (Sprint 14.5): the scheduled jobs, the new indexes, and one open
-- report per reporter and person.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner), Jordan and Alex.
-- chat_lines_and_clear_test proves clear_old_chats still clears what it
-- cleared before; birthday_pushes_test proves the birthday job still tells
-- who it told before. This file proves what is new about them.
begin;
create extension if not exists pgtap with schema extensions;
select plan(24);

set local timezone to 'UTC';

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
  perform set_config('test.party', public.create_event(
    current_setting('test.usuals')::uuid, 'Party', '2030-06-01 20:00+00')::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.send_message(current_setting('test.party')::uuid,
    'c0000000-0000-4000-8000-000000000001', 'First');
  perform public.send_message(current_setting('test.party')::uuid,
    'c0000000-0000-4000-8000-000000000002', 'Second');
end $$;
reset role;


-- clear_old_cron_runs ----------------------------------------------------------------------

select results_eq(
  $$ select schedule, command from cron.job where jobname = 'clear_old_cron_runs' $$,
  $$ values ('17 3 * * *'::text, 'select public.clear_old_cron_runs()'::text) $$,
  'clear_old_cron_runs is scheduled daily with pg_cron');
select is(
  (select value from public.app_config where key = 'cron_runs_keep_days'),
  '7'::jsonb, 'cron runs are kept 7 days, in app_config');

delete from cron.job_run_details;
insert into cron.job_run_details (jobid, runid, command, status, start_time, end_time) values
  (1, 900001, 'old', 'succeeded', '2030-01-01 00:00+00', '2030-01-01 00:00:05+00'),
  (1, 900002, 'week', 'succeeded', '2030-01-02 23:59+00', '2030-01-03 00:00+00'),
  (1, 900003, 'recent', 'succeeded', '2030-01-09 00:00+00', '2030-01-09 00:00:05+00'),
  (1, 900004, 'never ended', 'running', '2029-12-01 00:00+00', null);

select is(public.clear_old_cron_runs('2030-01-10 00:00+00'), 3,
  'it deletes the runs that ended 7 days or more ago, and an old one that never ended');
select results_eq(
  $$ select command from cron.job_run_details order by runid $$,
  $$ values ('recent'::text) $$,
  'the run of the last week stays');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok($$ select public.clear_old_cron_runs() $$, '42501', null,
  'signed in: can''t run clear_old_cron_runs');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select public.clear_old_cron_runs() $$, '42501', null,
  'signed out: can''t run clear_old_cron_runs');
reset role;


-- clear_old_chats looks back only chat_clear_lookback_days ---------------------------------

select is(
  (select value from public.app_config where key = 'chat_clear_lookback_days'),
  '3'::jsonb, 'clear_old_chats looks back 3 days past the clear time, in app_config');

-- Party ends at 00:00 local (UTC) on Jun 2, 2030: it clears from Jun 9.
select is(
  (select ends_at from public.events where id = current_setting('test.party')::uuid),
  '2030-06-02 00:00+00'::timestamptz, 'the party ends at midnight on Jun 2');
select is(public.clear_old_chats('2030-06-12 00:00:01+00'), 0,
  'run first more than 3 days after the clear time, the party is out of the window and is not looked at');
select is(public.clear_old_chats('2030-06-08 23:59:59+00'), 0,
  'a second before 7 days, nothing is cleared');
select is(public.clear_old_chats('2030-06-09 00:00+00'), 2,
  'at 7 days the party''s 2 messages go, as before');

select is(
  (select indpred is null from pg_index where indexrelid = 'public.events_ends_at_idx'::regclass),
  true, 'events_ends_at_idx is on every event, not only repeats');

-- The plan for clear_old_chats' lookup uses the index (sequential scans off,
-- since a test database is too small for the planner to prefer an index).
-- Statistics are gathered first: on a freshly reset database the planner has
-- none yet and may answer `ends_at is null` from events_ends_at_idx, so the
-- plan would depend on whether autovacuum had run.
analyze public.events;
analyze public.profiles;
set local enable_seqscan to off;
do $$
declare
  line text;
  plan text := '';
begin
  for line in
    explain select e.id from public.events e
     where (e.ends_at <= now() and e.ends_at > now() - interval '3 days')
        or (e.ends_at is null and e.cancelled_at <= now()
            and e.cancelled_at > now() - interval '3 days')
  loop
    plan := plan || line || E'\n';
  end loop;
  perform set_config('test.chat_plan', plan, true);
end $$;
select matches(current_setting('test.chat_plan'), 'events_ends_at_idx',
  'the lookup by end uses events_ends_at_idx');
-- Events with no end (cancelled polls) are found through an index too, never
-- a scan of every event. Which index the planner picks depends on the
-- statistics: events_ends_at_idx also holds the nulls, and on a small table
-- it is cheaper than events_cancelled_at_no_end_idx.
select matches(current_setting('test.chat_plan'),
  'events_cancelled_at_no_end_idx|Index Cond: \(ends_at IS NULL\)',
  'and the events with no end are found through an index');


-- The birthday job's index -------------------------------------------------------------------

do $$
declare
  line text;
  plan text := '';
begin
  for line in
    explain select bp.id
      from (values (7::smallint, 2::smallint), (2::smallint, 29::smallint)) o (birth_month, birth_day)
      join public.profiles bp
        on bp.birth_month = o.birth_month
       and bp.birth_day = o.birth_day
  loop
    plan := plan || line || E'\n';
  end loop;
  perform set_config('test.birthday_plan', plan, true);
end $$;
select matches(current_setting('test.birthday_plan'), 'profiles_birth_month_day_idx',
  'the birthday people are found by profiles_birth_month_day_idx');
reset enable_seqscan;

select is(
  (select pg_get_indexdef(indexrelid) from pg_index
    where indexrelid = 'public.group_invites_created_by_idx'::regclass),
  'CREATE INDEX group_invites_created_by_idx ON public.group_invites USING btree (created_by)',
  'group_invites.created_by has an index');


-- One open report per reporter and person ------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000002') $$,
  'reports: Alex reports Jordan');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000002') $$,
  '23505', null, 'reports: a second open report of Jordan by Alex is refused');
select lives_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000001') $$,
  'reports: Alex can still report someone else');
reset role;

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002') $$,
  'reports: and Sam can report Jordan too');
reset role;

-- Caleb dismisses Alex's report of Jordan.
select public.resolve_report(
  (select id from public.reports
    where reporter_id = '00000000-0000-4000-8000-000000000003'
      and reported_user_id = '00000000-0000-4000-8000-000000000002'),
  'dismiss');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000002') $$,
  'reports: once the first is resolved, Alex can report Jordan again');

-- Message reports are one per message, as before: two of Jordan's messages
-- can each be reported, and each hides on Alex's phone. (The clear above
-- took the first two; Jordan posts two more.)
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.send_message(current_setting('test.party')::uuid,
    'c0000000-0000-4000-8000-000000000003', 'Third');
  perform public.send_message(current_setting('test.party')::uuid,
    'c0000000-0000-4000-8000-000000000004', 'Fourth');
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ select public.report_message((select id from public.event_messages where body = 'Third')) $$,
  'reports: Alex reports Jordan''s third message, with a member report of Jordan open');
select lives_ok(
  $$ select public.report_message((select id from public.event_messages where body = 'Fourth')) $$,
  'reports: and his fourth');
select is(
  (select count(*)::int from public.reports
    where reporter_id = '00000000-0000-4000-8000-000000000003'
      and reported_user_id = '00000000-0000-4000-8000-000000000002'
      and message_id is not null),
  2, 'reports: Alex reads both message reports');
reset role;

select * from finish();
rollback;
