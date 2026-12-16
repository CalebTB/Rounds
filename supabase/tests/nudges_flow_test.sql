-- Nudges piece 1 (nudges-1), Part A: Who hasn't, Nudge all, automatic
-- nudges and turning nudges down, on the server.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner, host of every event here), Jordan, Alex, Casey
--               and Morgan.
--   Book Club:  Riley (owner), outside The Usuals.
-- Sam's events, in America/Chicago, all in March 2027 so the clock is the
-- test's own:
--   Friendsgiving  Mar 20, 6 PM, bring list on: Cranberry sauce, Rolls and
--                  Pie. Groceries, $90 paid by Sam, split with Jordan and
--                  Alex. Jordan Going, claimed nothing; Alex no answer;
--                  Casey Going, claimed Pie; Morgan Maybe, claimed nothing.
--   Brunch         Mar 11, 10 AM. Coffee, $20 paid by Sam, split with
--                  Jordan. Alex never answers.
-- So Friendsgiving waits on Alex (answer, pay), Jordan (pay, bring) and
-- Morgan (bring). Morgan turns nudges down for The Usuals.
-- Done when (docs/sprints/nudges-1-plan.md), the server's half:
--   1. Who hasn't lists exactly the people who haven't answered, paid or
--      claimed, and nobody but the host reads it.
--   2. One tap nudges all of them, one push each, even on two lists.
--   3. A second tap inside 24 hours sends nothing and says when.
--   4. Automatic nudges at 9 AM in the event's zone, at the host's pace,
--      three times at most for one thing, answers and the bring list never
--      after the event starts.
--   5. Nudges turned down: no nudge from the group, by hand or automatic,
--      and the host's view is the same.
--   6. No nudge carries an amount.
-- The push itself, and a phone on 1.5, are send-push's (deno tests).
begin;
create extension if not exists pgtap with schema extensions;
select plan(70);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;

do $$
declare
  i integer;
begin
  foreach i in array array[2, 3, 5, 6] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.party', public.create_event(
    current_setting('test.usuals')::uuid, 'Friendsgiving',
    event_starts_at => '2027-03-20 18:00:00-05', event_time_zone => 'America/Chicago',
    bring_list_on => true)::text, true);
  perform set_config('test.brunch', public.create_event(
    current_setting('test.usuals')::uuid, 'Brunch',
    event_starts_at => '2027-03-11 10:00:00-06', event_time_zone => 'America/Chicago')::text, true);
  perform public.add_slot(current_setting('test.party')::uuid, 'Cranberry sauce');
  perform public.add_slot(current_setting('test.party')::uuid, 'Rolls');
  perform set_config('test.pie', (public.add_slot(current_setting('test.party')::uuid, 'Pie')).id::text, true);
  perform public.add_expense(gen_random_uuid(), current_setting('test.party')::uuid, 9000, 'Groceries',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
          '00000000-0000-4000-8000-000000000003']::uuid[]);
  perform public.add_expense(gen_random_uuid(), current_setting('test.brunch')::uuid, 2000, 'Coffee',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]);
end $$;

reset role;
-- The slots are made one after another in one transaction; space their
-- created_at so "the first two" is fixed.
update public.slots set created_at = created_at - interval '3 minutes' where label = 'Cranberry sauce';
update public.slots set created_at = created_at - interval '2 minutes' where label = 'Rolls';
insert into public.rsvps (event_id, user_id, response) values
  (current_setting('test.party')::uuid, '00000000-0000-4000-8000-000000000001', 'going'),
  (current_setting('test.party')::uuid, '00000000-0000-4000-8000-000000000002', 'going'),
  (current_setting('test.party')::uuid, '00000000-0000-4000-8000-000000000005', 'going'),
  (current_setting('test.party')::uuid, '00000000-0000-4000-8000-000000000006', 'maybe'),
  (current_setting('test.brunch')::uuid, '00000000-0000-4000-8000-000000000002', 'going'),
  (current_setting('test.brunch')::uuid, '00000000-0000-4000-8000-000000000005', 'no'),
  (current_setting('test.brunch')::uuid, '00000000-0000-4000-8000-000000000006', 'no')
on conflict (event_id, user_id) do update set response = excluded.response;
update public.slots set claimed_by = '00000000-0000-4000-8000-000000000005', claimed_at = now()
 where id = current_setting('test.pie')::uuid;
delete from public.notifications;

-- 1. Who hasn't -------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select set_config('test.who', public.event_waiting(current_setting('test.party')::uuid)::text, true);

select is(
  (select array_agg(x ->> 'display_name') from jsonb_array_elements(current_setting('test.who')::jsonb -> 'answer') x),
  array['Alex'],
  'Who hasn''t: No answer yet is Alex alone; the host, who answered, and everyone who answered are out');
select is(
  (select array_agg((x ->> 'display_name') || ' ' || (x ->> 'amount_cents'))
     from jsonb_array_elements(current_setting('test.who')::jsonb -> 'pay') x),
  array['Alex 3000', 'Jordan 3000'],
  'Haven''t paid is Alex and Jordan, each with their unpaid share, for the host; Sam''s own share is born paid');
select is(
  (select array_agg(x ->> 'display_name') from jsonb_array_elements(current_setting('test.who')::jsonb -> 'bring') x),
  array['Jordan', 'Morgan'],
  'Bringing nothing yet is Jordan (Going) and Morgan (Maybe); Casey claimed Pie, Alex hasn''t answered');
select is((current_setting('test.who')::jsonb ->> 'people_count')::int, 3,
  'it is waiting on three people, however many lists they are on');
select is(current_setting('test.who')::jsonb -> 'nudge_all_back_at', 'null'::jsonb,
  'Nudge all is ready');
select is(current_setting('test.who')::jsonb -> 'auto',
  '{"answers": false, "payments": false, "bring": false, "every_days": 2}'::jsonb,
  'automatic nudges are off until the host turns them on, with every 2 days ready');
select ok(
  (select (x ->> 'asked_at')::timestamptz = now() and x -> 'nudged_at' = 'null'::jsonb
     from jsonb_array_elements(current_setting('test.who')::jsonb -> 'answer') x),
  'Alex was asked when the event was made, and hasn''t been nudged');

select is(
  (select jsonb_array_length(public.event_waiting(current_setting('test.brunch')::uuid) -> 'answer')),
  1, 'Brunch waits on Alex''s answer too');

select throws_ok(
  $$ select public.event_waiting('00000000-0000-4000-8000-0000000000ff') $$,
  'RD007', 'event_not_found', 'no such event: event_not_found');

-- Nobody but the host reads it.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  format('select public.event_waiting(%L)', current_setting('test.party')),
  'RD007', 'event_not_found', 'a member who isn''t the host can''t read Who hasn''t');
select throws_ok(
  format('select public.nudge_all(%L)', current_setting('test.party')),
  'RD007', 'event_not_found', 'nor nudge them all');
select throws_ok(
  format('select public.set_auto_nudges(%L, true, true, true, 2)', current_setting('test.party')),
  'RD007', 'event_not_found', 'nor set automatic nudges');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  format('select public.event_waiting(%L)', current_setting('test.party')),
  'RD007', 'event_not_found', 'someone outside the group reads nothing, as if there were no event');

-- 5. Morgan turns nudges down -----------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select lives_ok(
  format('select public.set_group_nudges_off(%L, true)', current_setting('test.usuals')),
  'Morgan turns nudges down for The Usuals');
select is(
  (select g.nudges_off from public.my_groups() g where g.group_id = current_setting('test.usuals')::uuid),
  true, 'my_groups() reads it back to her');
select throws_ok(
  format('select public.set_group_nudges_off(%L, null)', current_setting('test.usuals')),
  '23502', 'off is null', 'off can''t be null');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  format('select public.set_group_nudges_off(%L, true)', current_setting('test.usuals')),
  'RD006', 'not_a_member', 'Riley can''t turn nudges down for a group she isn''t in');

-- 2. Nudge all ---------------------------------------------------------------------------

-- This morning Sam nudged Alex alone, from the guest list.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  format($$ select public.send_nudge(%L, '00000000-0000-4000-8000-000000000003', 'rsvp') $$,
         current_setting('test.party')),
  'Sam nudges Alex alone about answering');

select results_eq(
  format('select nudged, back_at from public.nudge_all(%L)', current_setting('test.party')),
  $$ values (3, now() + interval '24 hours') $$,
  'Nudge all nudges three people and comes back in 24 hours');

reset role;
select results_eq(
  $$ select user_id::text, kind, data -> 'asks', actor_id::text, (data ->> 'automatic')::boolean
       from public.notifications
      where kind in ('event_nudge', 'rsvp_nudge')
      order by user_id, kind $$,
  $$ values
       ('00000000-0000-4000-8000-000000000002', 'event_nudge', '["pay", "bring"]'::jsonb,
        '00000000-0000-4000-8000-000000000001', false),
       ('00000000-0000-4000-8000-000000000003', 'event_nudge', '["pay"]'::jsonb,
        '00000000-0000-4000-8000-000000000001', false),
       ('00000000-0000-4000-8000-000000000003', 'rsvp_nudge', null,
        '00000000-0000-4000-8000-000000000001', null) $$,
  'one event_nudge each: Jordan''s covers both his lists; Alex''s skips the answer he was nudged about this morning; Morgan, who turned nudges down, gets none');
select results_eq(
  $$ select data -> 'note', data -> 'labels', data -> 'open_count', data ->> 'title'
       from public.notifications
      where kind = 'event_nudge' and user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('"Groceries"'::jsonb, '["Cranberry sauce", "Rolls"]'::jsonb, '2'::jsonb, 'Friendsgiving') $$,
  'Jordan''s names the one cost and the first two unclaimed things, for its words');
select is(
  (select count(*)::int from public.notifications n, jsonb_object_keys(n.data) k
    where n.kind = 'event_nudge' and (k ~ 'amount|cents|share')),
  0, '6. no event_nudge carries an amount');
select results_eq(
  $$ select to_user::text, kind, via from public.nudges
      where event_id = current_setting('test.party')::uuid
      order by to_user, via, kind $$,
  $$ values
       ('00000000-0000-4000-8000-000000000002', 'balance', 'all'),
       ('00000000-0000-4000-8000-000000000002', 'bring', 'all'),
       ('00000000-0000-4000-8000-000000000003', 'balance', 'all'),
       ('00000000-0000-4000-8000-000000000003', 'rsvp', 'one'),
       ('00000000-0000-4000-8000-000000000006', 'bring', 'all') $$,
  'a nudges row for each list nudged; Morgan''s is written as anyone''s, so the host is never told');

-- 3. A second tap.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  format('select public.nudge_all(%L)', current_setting('test.party')),
  'RD016', 'nudge_too_soon', 'a second Nudge all inside 24 hours is refused');
select is(
  (select count(*)::int from public.nudges where event_id = current_setting('test.party')::uuid),
  5, 'and wrote nothing');
do $$ begin
  perform public.nudge_all(current_setting('test.party')::uuid);
exception when sqlstate 'RD016' then
  declare d text;
  begin
    get stacked diagnostics d = pg_exception_detail;
    perform set_config('test.detail', d, true);
  end;
end $$;
select is(current_setting('test.detail')::timestamptz, date_trunc('second', now() + interval '24 hours'),
  'its detail says when it comes back');

select set_config('test.who', public.event_waiting(current_setting('test.party')::uuid)::text, true);
select is((current_setting('test.who')::jsonb ->> 'nudge_all_back_at')::timestamptz, now() + interval '24 hours',
  'Who hasn''t reads when Nudge all comes back');
select is(
  (select array_agg((x ->> 'nudged_at')::timestamptz = now()) from jsonb_array_elements(current_setting('test.who')::jsonb -> 'bring') x),
  array[true, true], 'and that both on the bring list were nudged, Morgan as much as Jordan');
select is(
  (select (x ->> 'asked_at')::timestamptz from jsonb_array_elements(current_setting('test.who')::jsonb -> 'answer') x),
  now(), 'Alex was last asked by this morning''s nudge');

-- The per-kind rule holds against Nudge all's rows too.
select throws_ok(
  format($$ select public.send_nudge(%L, '00000000-0000-4000-8000-000000000003', 'rsvp') $$,
         current_setting('test.party')),
  'RD016', 'nudge_too_soon', 'nudging Alex alone again inside 24 hours is still refused');

-- Turning nudges down covers the single Nudge too.
reset role;
delete from public.nudges where to_user = '00000000-0000-4000-8000-000000000006';
delete from public.rsvps where user_id = '00000000-0000-4000-8000-000000000006'
   and event_id = current_setting('test.party')::uuid;
set local role authenticated;
select lives_ok(
  format($$ select public.send_nudge(%L, '00000000-0000-4000-8000-000000000006', 'rsvp') $$,
         current_setting('test.party')),
  'Sam nudges Morgan alone, as he would anyone');
reset role;
select is(
  (select count(*)::int from public.notifications where user_id = '00000000-0000-4000-8000-000000000006'),
  0, 'Morgan is told nothing');
select is(
  (select count(*)::int from public.nudges where to_user = '00000000-0000-4000-8000-000000000006' and kind = 'rsvp'),
  1, 'and the row is written, so Sam''s button reads Nudged');
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.party')::uuid, '00000000-0000-4000-8000-000000000006', 'maybe');
delete from public.nudges;
delete from public.notifications;

-- Nudge all for some lists only (asks; Caleb's change of Dec 14, for Chat's
-- event card). On Brunch Alex hasn't answered and Jordan hasn't paid.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  format($$ select public.nudge_all(%L, '{}') $$, current_setting('test.brunch')),
  '23514', 'bad_asks', 'asks can''t be empty');
select throws_ok(
  format($$ select public.nudge_all(%L, array['answer', 'dance']) $$, current_setting('test.brunch')),
  '23514', 'bad_asks', 'nor ask for anything but answer, pay and bring');
select throws_ok(
  format($$ select public.nudge_all(%L, array[null]::text[]) $$, current_setting('test.brunch')),
  '23514', 'bad_asks', 'nor hold a null');
select throws_ok(
  format($$ select public.nudge_all(%L, array['bring']) $$, current_setting('test.brunch')),
  'RD017', 'nothing_to_nudge', 'nobody waiting on the lists asked for: Brunch has no bring list');
select results_eq(
  format($$ select nudged, back_at from public.nudge_all(%L, array['answer']) $$, current_setting('test.brunch')),
  $$ values (1, now() + interval '24 hours') $$,
  'asking for answers only nudges Alex alone');
reset role;
select results_eq(
  $$ select user_id::text, data -> 'asks' from public.notifications where kind = 'event_nudge' $$,
  $$ values ('00000000-0000-4000-8000-000000000003', '["answer"]'::jsonb) $$,
  'his push asks him to answer, and Jordan, who only owes, gets nothing');
select results_eq(
  $$ select to_user::text, kind, via from public.nudges $$,
  $$ values ('00000000-0000-4000-8000-000000000003', 'rsvp', 'all') $$,
  'one nudges row, for the answer');
set local role authenticated;
select throws_ok(
  format($$ select public.nudge_all(%L, array['pay']) $$, current_setting('test.brunch')),
  'RD016', 'nudge_too_soon', 'the 24 hours count per host and event, whatever was asked: no pay nudge today');
reset role;
delete from public.nudges;
delete from public.notifications;

-- Nobody waiting.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.quiet', public.create_event(
    (select g.group_id from public.my_groups() g), 'Quiet night',
    event_starts_at => '2027-03-20 18:00:00-05')::text, true);
end $$;
select throws_ok(
  format('select public.nudge_all(%L)', current_setting('test.quiet')),
  'RD017', 'nothing_to_nudge', 'Riley, alone in Book Club, has nobody to nudge');

-- 4. Automatic nudges -------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  format('select public.set_auto_nudges(%L, true, true, true, 3)', current_setting('test.party')),
  '23514', 'every_days must be 1, 2 or 7', 'the pace is once a day, every 2 days or once a week');
select throws_ok(
  format('select public.set_auto_nudges(%L, null, true, true, 2)', current_setting('test.party')),
  '23502', null, 'no switch can be null');
select lives_ok(
  format('select public.set_auto_nudges(%L, true, true, true, 2)', current_setting('test.party')),
  'Sam turns on automatic nudges for Friendsgiving: answers, payments and the bring list, every 2 days');
select lives_ok(
  format('select public.set_auto_nudges(%L, true, true, false, 1)', current_setting('test.brunch')),
  'and for Brunch: answers and payments, once a day');
select is(public.event_waiting(current_setting('test.party')::uuid) -> 'auto',
  '{"answers": true, "payments": true, "bring": true, "every_days": 2}'::jsonb,
  'Who hasn''t reads them back');

reset role;
select is(public.send_auto_nudges('2027-03-10 08:00:00 America/Chicago'), 0,
  'at 8 AM in the events'' zone nothing goes');
select is(public.send_auto_nudges('2027-03-10 09:00:00 America/Chicago'), 5,
  'at 9 AM: three people about Friendsgiving, and Alex (answer) and Jordan (coffee) about Brunch');
select results_eq(
  $$ select user_id::text, data -> 'asks', data -> 'days_to_go', actor_id is null, data ? 'actor_name'
       from public.notifications
      where kind = 'event_nudge' and event_id = current_setting('test.party')::uuid
      order by user_id $$,
  $$ values
       ('00000000-0000-4000-8000-000000000002', '["pay", "bring"]'::jsonb, '10'::jsonb, true, false),
       ('00000000-0000-4000-8000-000000000003', '["answer", "pay"]'::jsonb, '10'::jsonb, true, false) $$,
  'one push each, naming nobody, ten days out; Morgan, with nudges down, gets none');
select is(
  (select count(*)::int from public.nudges
    where to_user = '00000000-0000-4000-8000-000000000006' and via = 'auto'),
  1, 'Morgan''s row is written all the same');
select ok(
  (select bool_and(from_user = '00000000-0000-4000-8000-000000000001' and sent_at = '2027-03-10 15:00:00+00')
     from public.nudges where via = 'auto'),
  'every automatic row is from the host, sent at the moment given');

select is(public.send_auto_nudges('2027-03-10 09:00:00 America/Chicago'), 0,
  'run again in the same hour, nothing more goes');
select is(public.send_auto_nudges('2027-03-11 09:00:00 America/Chicago'), 2,
  'the next morning only Brunch, which is once a day and starts at 10; Friendsgiving is every 2 days');
select is(public.send_auto_nudges('2027-03-12 09:00:00 America/Chicago'), 4,
  'two days on: the three about Friendsgiving again, and Jordan about Brunch''s coffee');
select results_eq(
  $$ select data -> 'asks', data -> 'days_to_go'
       from public.notifications
      where kind = 'event_nudge' and event_id = current_setting('test.brunch')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002'
      order by (data ->> 'days_to_go')::int nulls first $$,
  $$ values ('["pay"]'::jsonb, null::jsonb), ('["pay"]', '0'), ('["pay"]', '1') $$,
  'Jordan''s coffee: a day to go, then the day itself, then, once Brunch has started, with no countdown');
select is(
  (select count(*)::int from public.nudges
    where event_id = current_setting('test.brunch')::uuid
      and to_user = '00000000-0000-4000-8000-000000000003'),
  2, 'and Alex''s answer stopped when Brunch started: asked twice');
select is(public.send_auto_nudges('2027-03-13 09:00:00 America/Chicago'), 0,
  'Mar 13: Jordan''s coffee has gone three times, the most; Friendsgiving waits for its pace');
select is(public.send_auto_nudges('2027-03-14 09:00:00 America/Chicago'), 3,
  'Mar 14: the third time for Friendsgiving');
select is(public.send_auto_nudges('2027-03-16 09:00:00 America/Chicago'), 0,
  'Mar 16: nothing, every list has gone three times');
select is(
  (select max(c)::int from (select count(*) as c from public.nudges where via = 'auto'
                             group by event_id, to_user, kind) x),
  3, 'never more than three automatic nudges for one thing, to one person');
select is(
  (select count(*)::int from public.notifications where kind = 'event_nudge' and data ? 'amount_cents'),
  0, '6. no automatic nudge carries an amount either');

-- Picnic, Mar 25, answers once a day. A nudge by hand at 8 PM the night
-- before holds Alex's answer back at 9 AM: one of a kind in 24 hours.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.picnic', public.create_event(
    current_setting('test.usuals')::uuid, 'Picnic',
    event_starts_at => '2027-03-25 12:00:00-05', event_time_zone => 'America/Chicago')::text, true);
  perform public.set_auto_nudges(current_setting('test.picnic')::uuid, true, false, false, 1);
end $$;
reset role;
insert into public.rsvps (event_id, user_id, response)
select current_setting('test.picnic')::uuid, u, 'going'
  from unnest(array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000005',
                    '00000000-0000-4000-8000-000000000006']::uuid[]) u;
insert into public.nudges (from_user, to_user, kind, event_id, sent_at) values
  ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003', 'rsvp',
   current_setting('test.picnic')::uuid, '2027-03-17 20:00:00 America/Chicago');
select is(public.send_auto_nudges('2027-03-18 09:00:00 America/Chicago'), 0,
  'Mar 18: Alex was nudged by hand 13 hours ago, so Rounds doesn''t ask');
select is(public.send_auto_nudges('2027-03-19 09:00:00 America/Chicago'), 1,
  'Mar 19: it does');

-- A zone half an hour off gets its nudge at 9:30.
update public.events set time_zone = 'Asia/Kolkata' where id = current_setting('test.picnic')::uuid;
select is(public.send_auto_nudges('2027-03-21 08:30:00 Asia/Kolkata'), 0,
  'Kolkata is half an hour off UTC: the job on the hour reaches it at 8:30, too early...');
select is(public.send_auto_nudges('2027-03-21 09:30:00 Asia/Kolkata'), 1,
  '...and at 9:30, the next hour''s run, it goes');
update public.events set time_zone = 'America/Chicago' where id = current_setting('test.picnic')::uuid;

-- A host who left the group: Rounds stops asking for them.
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000001'
   and group_id = current_setting('test.usuals')::uuid;
select is(public.send_auto_nudges('2027-03-23 09:00:00 America/Chicago'), 0,
  'once the host has left the group, no automatic nudges go for their events');

-- Turning nudges back on.
update public.memberships set left_at = null
 where user_id = '00000000-0000-4000-8000-000000000001'
   and group_id = current_setting('test.usuals')::uuid;
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select lives_ok(
  format('select public.set_group_nudges_off(%L, false)', current_setting('test.usuals')),
  'Morgan turns nudges back on');
select is(
  (select g.nudges_off from public.my_groups() g where g.group_id = current_setting('test.usuals')::uuid),
  false, 'and my_groups() says so');

-- Cancelled and polling events.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin perform public.cancel_event(current_setting('test.picnic')::uuid); end $$;
select throws_ok(
  format('select public.set_auto_nudges(%L, false, false, false, 2)', current_setting('test.picnic')),
  'RD015', 'event_cancelled', 'a cancelled event''s automatic nudges can''t be set');

select * from finish();
rollback;
