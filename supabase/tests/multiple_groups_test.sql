-- Several groups per person (Sprint 16): start_group and join_group add a
-- group and keep the others, leave_group leaves one, set_group_muted
-- touches only the caller's own membership, and my_groups lists them.
--
-- The people, set up inside this test's own transaction:
--   Sam starts The Usuals, then Work Friends.
--   Jordan joins The Usuals by code, then starts Roommates.
--   Alex joins The Usuals and Roommates.
--   Taylor has no profile.
-- Dates are counted from today, so every "upcoming" stays upcoming.
begin;
create extension if not exists pgtap with schema extensions;
select plan(38);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30);

set local role authenticated;

-- Starting a second group keeps the first -------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.usuals_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
reset role;
-- Joined a minute apart, so "oldest joined first" has an order to keep.
update public.memberships set joined_at = now() - interval '10 days'
 where group_id = current_setting('test.usuals')::uuid;
set local role authenticated;

select lives_ok(
  $$ select set_config('test.work', public.start_group('Work Friends')::text, true) $$,
  'Sam, already in The Usuals, starts Work Friends'
);
select results_eq(
  $$ select g.name, m.role from public.memberships m join public.groups g on g.id = m.group_id
      where m.user_id = auth.uid() and m.left_at is null order by m.joined_at $$,
  $$ values ('The Usuals'::text, 'owner'::text), ('Work Friends', 'owner') $$,
  'Sam owns both groups, The Usuals kept'
);

-- Joining a second group keeps the first ---------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(
  public.join_group(current_setting('test.usuals_code')),
  current_setting('test.usuals')::uuid,
  'Jordan joins The Usuals'
);
reset role;
update public.memberships set joined_at = now() - interval '9 days'
 where user_id = '00000000-0000-4000-8000-000000000002';
set local role authenticated;
select lives_ok(
  $$ select set_config('test.roommates', public.start_group('Roommates')::text, true) $$,
  'Jordan, in The Usuals, starts Roommates'
);
do $$ begin
  perform set_config('test.roommates_code',
    (select i.code from public.group_invite(current_setting('test.roommates')::uuid) i), true);
end $$;
select is(
  (select count(*)::int from public.memberships where user_id = auth.uid() and left_at is null),
  2,
  'Jordan is in two groups'
);
select is(
  public.join_group(lower(current_setting('test.usuals_code'))),
  current_setting('test.usuals')::uuid,
  'a code of a group Jordan is already in returns its id'
);
reset role;
select is(
  (select count(*)::int from public.invite_code_attempts
    where user_id = '00000000-0000-4000-8000-000000000002'),
  0,
  'and is not counted as a miss'
);
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is(public.join_group(current_setting('test.usuals_code')),
  current_setting('test.usuals')::uuid, 'Alex joins The Usuals');
select is(public.join_group(current_setting('test.roommates_code')),
  current_setting('test.roommates')::uuid, 'Alex joins Roommates too');

-- set_group_muted ------------------------------------------------------------------------

select lives_ok(
  $$ select public.set_group_muted(current_setting('test.usuals')::uuid, true) $$,
  'Alex mutes The Usuals'
);
reset role;
select results_eq(
  $$ select user_id, muted from public.memberships
      where group_id = current_setting('test.usuals')::uuid order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, false),
            ('00000000-0000-4000-8000-000000000002'::uuid, false),
            ('00000000-0000-4000-8000-000000000003'::uuid, true) $$,
  'only Alex''s own membership of The Usuals is muted'
);
select is(
  (select muted from public.memberships
    where group_id = current_setting('test.roommates')::uuid
      and user_id = '00000000-0000-4000-8000-000000000003'),
  false,
  'and his Roommates membership is not'
);
set local role authenticated;
select throws_ok(
  $$ select public.set_group_muted(current_setting('test.work')::uuid, true) $$,
  'RD006', 'not_a_member',
  'muting a group you aren''t in is refused'
);
select throws_ok(
  $$ select public.set_group_muted(current_setting('test.usuals')::uuid, null) $$,
  '23502', 'mute is null',
  'a null mute is refused'
);
select throws_ok(
  $$ update public.memberships set muted = false where user_id = auth.uid() $$,
  '42501', null,
  'the phone can''t write muted itself'
);
select lives_ok(
  $$ select public.set_group_muted(current_setting('test.usuals')::uuid, false) $$,
  'Alex unmutes The Usuals'
);
select results_eq(
  $$ select name, muted from public.my_groups() order by name $$,
  $$ values ('Roommates'::text, false), ('The Usuals', false) $$,
  'and my_groups shows him his own memberships unmuted'
);
select throws_ok(
  $$ select muted from public.memberships where user_id = auth.uid() $$,
  '42501', null,
  'muted is private: not even its owner reads it from the table, only through my_groups'
);

-- A fellow member can't read anyone's muted.
select lives_ok(
  $$ select public.set_group_muted(current_setting('test.usuals')::uuid, true) $$,
  'Alex mutes The Usuals again'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select muted from public.memberships
      where group_id = current_setting('test.usuals')::uuid
        and user_id = '00000000-0000-4000-8000-000000000003' $$,
  '42501', null,
  'Sam, in The Usuals with Alex, can''t read Alex''s muted'
);
select is(
  (select count(*)::int from public.memberships
    where group_id = current_setting('test.usuals')::uuid),
  3,
  'though he still reads the three memberships themselves'
);
select results_eq(
  $$ select name, muted from public.my_groups() order by name $$,
  $$ values ('The Usuals'::text, false), ('Work Friends', false) $$,
  'and his my_groups shows his own muted, not Alex''s'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.set_group_muted(current_setting('test.usuals')::uuid, false); end $$;

-- my_groups ---------------------------------------------------------------------------------

-- In The Usuals: two upcoming events (Jordan answers the later), one past,
-- one cancelled, and two polls (Jordan votes in one).
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.soon', public.create_event(current_setting('test.usuals')::uuid,
    'Trivia', event_starts_on => current_date + 3)::text, true);
  perform set_config('test.later', public.create_event(current_setting('test.usuals')::uuid,
    'Bowling', event_starts_on => current_date + 9)::text, true);
  perform set_config('test.gone', public.create_event(current_setting('test.usuals')::uuid,
    'Called off', event_starts_on => current_date + 5)::text, true);
  perform public.cancel_event(current_setting('test.gone')::uuid);
  perform set_config('test.poll_a', public.create_poll(current_setting('test.usuals')::uuid, null,
    'Dinner', array[current_date + 20, current_date + 21], null, 'UTC', null, null, null)::text, true);
  perform set_config('test.poll_b', public.create_poll(current_setting('test.usuals')::uuid, null,
    'Hike', array[current_date + 22, current_date + 23], null, 'UTC', null, null, null)::text, true);
end $$;
reset role;
insert into public.events (group_id, creator_id, title, starts_on)
values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000001',
        'Last week', current_date - 7);
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.later')::uuid, '00000000-0000-4000-8000-000000000002', 'going');
do $$ begin
  perform public.vote_on_poll(
    (select o.id from public.date_poll_options o
      where o.event_id = current_setting('test.poll_a')::uuid order by o.starts_on limit 1), false);
end $$;

select results_eq(
  $$ select group_id, name, photo_path, role, muted, member_count, owner_name,
            next_event_id, next_event_title, next_event_starts_at, next_event_starts_on,
            waiting_count
       from public.my_groups() $$,
  $$ values
       (current_setting('test.usuals')::uuid, 'The Usuals'::text, null::text, 'member'::text,
        false, 3, 'Sam'::text, current_setting('test.soon')::uuid, 'Trivia'::text,
        null::timestamptz, current_date + 3, 2),
       (current_setting('test.roommates')::uuid, 'Roommates', null, 'owner',
        false, 2, 'Jordan', null, null, null, null, 0) $$,
  'Jordan''s groups, oldest joined first: The Usuals with Trivia next and two waiting (Trivia unanswered, the Hike poll unvoted), then Roommates with nothing'
);
select ok(
  (select bool_and(joined_at is not null) from public.my_groups()),
  'each row carries the caller''s joined_at'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select name, role, waiting_count from public.my_groups() $$,
  $$ values ('The Usuals'::text, 'owner'::text, 0), ('Work Friends', 'owner', 0) $$,
  'Sam hosts every event and poll in The Usuals, so nothing waits on him, though he answered none'
);

-- Leaving one group leaves the others -------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ select public.leave_group(current_setting('test.usuals')::uuid) $$,
  'Alex leaves The Usuals'
);
select results_eq(
  $$ select name, role from public.my_groups() $$,
  $$ values ('Roommates'::text, 'member'::text) $$,
  'and is still in Roommates'
);
select is(
  (select count(*)::int from public.events), 0,
  'and reads none of The Usuals'' events now'
);
select is(public.join_group(current_setting('test.usuals_code')),
  current_setting('test.usuals')::uuid, 'Alex comes back to The Usuals with its code');
select results_eq(
  $$ select name, muted from public.my_groups() order by name $$,
  $$ values ('Roommates'::text, false), ('The Usuals', false) $$,
  'and is in both again'
);

-- The v1 create_poll sends to the oldest group ------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform set_config('test.v1_poll', public.create_poll(null, 'Old phone',
    array[current_date + 40, current_date + 41], null, 'UTC')::text, true);
  perform set_config('test.v2_poll', public.create_poll(current_setting('test.roommates')::uuid,
    null, 'Chores day', array[current_date + 40, current_date + 41],
    null, 'UTC', null, null, null)::text, true);
end $$;
select is(
  (select e.group_id from public.events e where e.id = current_setting('test.v1_poll')::uuid),
  current_setting('test.usuals')::uuid,
  'the v1 create_poll sends Jordan''s poll to The Usuals, his oldest group'
);
select is(
  (select e.group_id from public.events e where e.id = current_setting('test.v2_poll')::uuid),
  current_setting('test.roommates')::uuid,
  'create_poll with target_group_id sends to Roommates'
);

-- No caller, no profile, signed out ------------------------------------------------------------

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select * from public.my_groups() $$, 'RD001', 'not_signed_in',
  'my_groups with no caller: refused');
select throws_ok($$ select public.set_group_muted(current_setting('test.usuals')::uuid, true) $$,
  'RD001', 'not_signed_in', 'set_group_muted with no caller: refused');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is((select count(*)::int from public.my_groups()), 0,
  'Taylor, with no profile, has no groups');

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select * from public.my_groups() $$, '42501', null,
  'signed out: cannot run my_groups');
select throws_ok($$ select public.set_group_muted(current_setting('test.usuals')::uuid, true) $$,
  '42501', null, 'signed out: cannot run set_group_muted');

reset role;
select is(
  (select count(*)::int from pg_proc
    where oid in ('public.start_group(text)'::regprocedure, 'public.join_group(text)'::regprocedure,
                  'public.set_group_muted(uuid, boolean)'::regprocedure,
                  'public.my_groups()'::regprocedure,
                  'public.notify_people(uuid[], text, uuid, uuid, jsonb, uuid)'::regprocedure,
                  'public.create_poll(uuid, uuid, text, date[], time, text, text, text, text)'::regprocedure,
                  'public.create_poll(uuid, text, date[], time, text, text, text, text)'::regprocedure,
                  'public.money_balances(uuid, uuid, boolean)'::regprocedure,
                  'public.money_activity(uuid, uuid, boolean)'::regprocedure,
                  'public.balance_items(uuid, uuid, uuid, boolean)'::regprocedure,
                  'public.mark_paid(uuid, text, uuid, uuid, boolean)'::regprocedure,
                  'public.undo_mark_paid(uuid, text, timestamptz, uuid, uuid, boolean)'::regprocedure,
                  'public.send_balance_nudge(uuid, uuid, uuid, boolean)'::regprocedure)
      and prosecdef
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  13,
  'Sprint 16''s thirteen new and replaced server functions (the six money ones with Sprint 17''s target_event_id and plus-3''s with_group_costs) run as their owner with search_path pinned to pg_catalog, pg_temp last'
);

select * from finish();
rollback;
