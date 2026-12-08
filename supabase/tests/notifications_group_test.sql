-- notifications.group_id (Sprint 16): notify_people puts every row in one
-- group, and its owner reads it only while an active member of that group.
--
-- The people, set up inside this test's own transaction:
--   The Usuals (Sam's):     Sam, Jordan and Alex.
--   Work Friends (Jordan's): Jordan and Alex. Alex joined Work Friends a
--                            month before The Usuals; Jordan joined The
--                            Usuals first.
-- Jordan's birthday is told a week ahead: queue_birthday_pushes runs at a
-- fixed moment, so the clock is the test's.
-- balance_paid and balance_nudge, which take their group from the caller,
-- are in money_per_group_test.sql.
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 6, 8),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.usuals_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.join_group(current_setting('test.usuals_code'));
  perform set_config('test.work', public.start_group('Work Friends')::text, true);
  perform set_config('test.work_code',
    (select i.code from public.group_invite(current_setting('test.work')::uuid) i), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin
  perform public.join_group(current_setting('test.work_code'));
  perform public.join_group(current_setting('test.usuals_code'));
end $$;

reset role;
update public.memberships m set joined_at = now() - x.ago
  from (values
    (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001'::uuid, interval '90 days'),
    (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000002'::uuid, interval '80 days'),
    (current_setting('test.work')::uuid,   '00000000-0000-4000-8000-000000000002'::uuid, interval '70 days'),
    (current_setting('test.work')::uuid,   '00000000-0000-4000-8000-000000000003'::uuid, interval '60 days'),
    (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000003'::uuid, interval '30 days')
  ) x(group_id, user_id, ago)
 where m.group_id = x.group_id and m.user_id = x.user_id;
delete from public.notifications;
set local role authenticated;

-- Rows with an event: the event's group ---------------------------------------------------------

-- Alex mutes Work Friends: the bell still gets its rows.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.set_group_muted(current_setting('test.work')::uuid, true); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform set_config('test.standup', public.create_event(current_setting('test.work')::uuid,
    'Standup drinks', event_starts_on => current_date + 5)::text, true);
  perform public.add_expense(gen_random_uuid(), current_setting('test.standup')::uuid, 2000, 'Round',
    array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003']::uuid[]);
  perform public.send_message(current_setting('test.standup')::uuid, gen_random_uuid(), 'Who''s in?');
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.trivia', public.create_event(current_setting('test.usuals')::uuid,
    'Trivia', event_starts_on => current_date + 6)::text, true);
end $$;

reset role;
select results_eq(
  $$ select kind, user_id, group_id from public.notifications
      where event_id = current_setting('test.standup')::uuid order by kind $$,
  $$ values
       ('chat_message'::text, '00000000-0000-4000-8000-000000000003'::uuid, current_setting('test.work')::uuid),
       ('event_new', '00000000-0000-4000-8000-000000000003'::uuid, current_setting('test.work')::uuid),
       ('expense_new', '00000000-0000-4000-8000-000000000003'::uuid, current_setting('test.work')::uuid) $$,
  'event_new, expense_new and chat_message carry the event''s group, Work Friends, and Alex has muted it yet gets every row'
);
select results_eq(
  $$ select user_id, group_id from public.notifications
      where event_id = current_setting('test.trivia')::uuid order by user_id $$,
  $$ values
       ('00000000-0000-4000-8000-000000000002'::uuid, current_setting('test.usuals')::uuid),
       ('00000000-0000-4000-8000-000000000003'::uuid, current_setting('test.usuals')::uuid) $$,
  'Trivia''s event_new carries The Usuals'
);
select is((select count(*)::int from public.notifications where group_id is null), 0,
  'no row is written without a group');

-- birthday: the oldest group shared, by the recipient's joined_at ----------------------------------

select is(public.queue_birthday_pushes('2026-06-01 10:00+00'), 2,
  'Jordan''s birthday is told to Sam and Alex, once each');
select results_eq(
  $$ select user_id, group_id from public.notifications where kind = 'birthday' order by user_id $$,
  $$ values
       ('00000000-0000-4000-8000-000000000001'::uuid, current_setting('test.usuals')::uuid),
       ('00000000-0000-4000-8000-000000000003'::uuid, current_setting('test.work')::uuid) $$,
  'Sam''s is in The Usuals, the one group he shares; Alex''s in Work Friends, the one he joined first, though Jordan joined The Usuals first'
);
select is(public.queue_birthday_pushes('2026-06-01 11:00+00'), 0,
  'a later run tells nobody again');

-- Reading: the owner, while an active member of the row's group -----------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is((select count(*)::int from public.notifications), 5,
  'Alex reads his five rows: three in Work Friends, Trivia and the birthday');
select lives_ok(
  $$ select public.leave_group(current_setting('test.work')::uuid) $$,
  'Alex leaves Work Friends');
select results_eq(
  $$ select kind, group_id from public.notifications $$,
  $$ values ('event_new'::text, current_setting('test.usuals')::uuid) $$,
  'now he reads only The Usuals'' row: Work Friends'' rows and its birthday row are gone from his bell'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is((select count(*)::int from public.notifications), 1,
  'Sam reads only his own row');

-- No group left to share: nothing is written ------------------------------------------------------

reset role;
delete from public.notifications where kind = 'birthday';
select is(
  public.notify_people(array['00000000-0000-4000-8000-000000000003']::uuid[], 'birthday', null,
    '00000000-0000-4000-8000-000000000001', '{"year": 2026, "days_before": 7}'::jsonb),
  1,
  'a birthday of Sam''s reaches Alex through The Usuals'
);
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000003'
   and group_id = current_setting('test.usuals')::uuid;
select is(
  public.notify_people(array['00000000-0000-4000-8000-000000000003']::uuid[], 'birthday', null,
    '00000000-0000-4000-8000-000000000002', '{"year": 2027, "days_before": 7}'::jsonb),
  0,
  'with no active group shared with Jordan, Alex is told nothing of his birthday'
);
select is(
  public.notify_people(array['00000000-0000-4000-8000-000000000001']::uuid[], 'balance_nudge', null,
    '00000000-0000-4000-8000-000000000002', '{"amount_cents": 5}'::jsonb,
    current_setting('test.work')::uuid),
  0,
  'a row for a given group is not written to someone outside it: Sam isn''t in Work Friends'
);

select * from finish();
rollback;
