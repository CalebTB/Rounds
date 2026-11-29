-- ss_participants: "I'm in" or "Not this year", each person for themselves,
-- changeable until the draw and locked by it.
--
-- The Usuals: Sam (owner, and host of the swap), Jordan, Alex and Casey.
-- Morgan joined and left. Book Club: Riley (owner). Taylor has no profile.
-- Sam's events: Holiday swap (Secret Santa on) and Game night (off).
-- Done when: "A second draw, a late "I'm in" and a draw by someone who isn't
-- the host are each refused by the server." This file has the late "I'm
-- in"; draw_secret_santa_test.sql has the other two.
begin;
create extension if not exists pgtap with schema extensions;
select plan(37);

-- Setup -----------------------------------------------------------------------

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
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.swap', public.create_event(current_setting('test.usuals')::uuid,
    'Holiday swap', event_starts_on => '2026-12-19', secret_santa_on => true)::text, true);
  perform set_config('test.game_night', public.create_event(current_setting('test.usuals')::uuid,
    'Game night', event_starts_on => '2026-12-12')::text, true);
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
reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

-- Answering, before the draw -----------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select lives_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002', true) $$,
  'a member (Jordan) says "I''m in"'
);
select results_eq(
  $$ select joined, answered_at from public.ss_participants
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values (true, now()) $$,
  'the answer is saved, and the database stamps answered_at'
);
select lives_ok(
  $$ update public.ss_participants set joined = false
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'before the draw, Jordan changes it to "Not this year"'
);
select results_eq(
  $$ select joined from public.ss_participants where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values (false) $$,
  'the change is saved'
);
-- The way the app saves an answer: a PostgREST upsert, which sets every
-- column it sends, the key included.
select lives_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002', true)
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id, joined = excluded.joined $$,
  'Jordan changes back to "I''m in" by upsert'
);
select results_eq(
  $$ select joined from public.ss_participants where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values (true) $$,
  'the upsert is saved'
);
select ok(
  (select count(*) > 0 from pg_locks
    where locktype = 'advisory' and mode = 'ShareLock' and pid = pg_backend_pid()),
  'an answer takes the event''s draw lock in shared mode, so it waits while names are drawn'
);

select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined, answered_at)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002', true,
             now() - interval '1 day') $$,
  '42501', null, 'the phone can''t set answered_at'
);
select throws_ok(
  $$ update public.ss_participants set answered_at = now() - interval '1 day'
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'or change it'
);
select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', true) $$,
  '42501', 'new row violates row-level security policy for table "ss_participants"',
  'a member can''t answer for someone else'
);
select throws_ok(
  $$ update public.ss_participants set user_id = '00000000-0000-4000-8000-000000000003'
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', 'user_id cannot change',
  'a member can''t move their answer to someone else'
);
select throws_ok(
  $$ delete from public.ss_participants where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'nobody deletes an answer, their own included'
);
select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000002', true) $$,
  '23503', null, 'nobody answers for an event with Secret Santa off'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000001', true) $$,
  'the host (Sam) answers too (decision 3)'
);
select lives_ok(
  $$ update public.ss_participants set joined = false
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  'the host changing Jordan''s answer runs, and touches no row'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', true) $$,
  'Alex says "I''m in", with no RSVP (decision 3)'
);
select results_eq(
  $$ select user_id, joined from public.ss_participants order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, true),
            ('00000000-0000-4000-8000-000000000002'::uuid, true),
            ('00000000-0000-4000-8000-000000000003'::uuid, true) $$,
  'a member reads everyone''s answer: who''s in so far'
);

-- Outside the group -----------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000004', true) $$,
  '42501', 'new row violates row-level security policy for table "ss_participants"',
  'someone in another group (Riley) can''t answer'
);
select is((select count(*)::int from public.ss_participants), 0,
  'someone in another group reads no answer');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000006', true) $$,
  '42501', 'new row violates row-level security policy for table "ss_participants"',
  'someone who left the group (Morgan) can''t answer'
);
select is((select count(*)::int from public.ss_participants), 0,
  'someone who left reads no answer');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000007', true) $$,
  '42501', 'new row violates row-level security policy for table "ss_participants"',
  'someone with no profile (Taylor) can''t answer'
);

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select user_id from public.ss_participants $$, '42501', null,
  'signed out: cannot read answers');
select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002', true) $$,
  '42501', null, 'signed out: cannot answer');
reset role;

-- The draw locks who's in -------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.draw_secret_santa(current_setting('test.swap')::uuid) $$,
  'Sam draws names for the three who are in'
);
select ok(
  (select count(*) > 0 from pg_locks
    where locktype = 'advisory' and mode = 'ExclusiveLock' and pid = pg_backend_pid()),
  'the draw takes the event''s draw lock in exclusive mode'
);

reset role;
create temp table answers_after_draw as
select user_id, joined, answered_at from public.ss_participants;
set local role authenticated;

-- Casey never answered.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000005', true) $$,
  'RD009', 'already_drawn',
  'Done when: a late "I''m in" (Casey, after the draw) is refused'
);
select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000005', false) $$,
  'RD009', 'already_drawn',
  'a late "Not this year" is refused too'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ update public.ss_participants set joined = false
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'RD009', 'already_drawn',
  'after the draw, Jordan can''t drop out'
);
select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002', false)
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id, joined = excluded.joined $$,
  'RD009', 'already_drawn',
  'nor by upsert'
);
select throws_ok(
  $$ update public.ss_participants set joined = true
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'RD009', 'already_drawn',
  'and saving the same answer again is refused as well'
);
select throws_ok(
  $$ delete from public.ss_participants where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'nor delete his answer'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ update public.ss_participants set joined = false
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000001' $$,
  'RD009', 'already_drawn',
  'the host can''t change his answer after the draw either'
);

-- Someone outside still learns nothing: their write is refused by the
-- policy, not by the draw, so it doesn't reveal that names are drawn.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000004', true) $$,
  '42501', 'new row violates row-level security policy for table "ss_participants"',
  'after the draw, someone in another group gets the same refusal as before it'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select user_id, joined from public.ss_participants order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, true),
            ('00000000-0000-4000-8000-000000000002'::uuid, true),
            ('00000000-0000-4000-8000-000000000003'::uuid, true) $$,
  'after the draw, members still read who''s in'
);

reset role;
select set_eq(
  $$ select user_id, joined, answered_at from public.ss_participants $$,
  $$ select user_id, joined, answered_at from answers_after_draw $$,
  'none of the refused writes changed an answer'
);
select is(
  (select count(*)::int from public.ss_assignments
    where '00000000-0000-4000-8000-000000000005' in (giver, receiver)),
  0, 'and Casey is not in the draw'
);

select * from finish();
rollback;
