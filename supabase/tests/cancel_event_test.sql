-- cancel_event: the host cancels their event. It stays, marked cancelled,
-- for every member; nobody can answer it or change it; cancelling twice is
-- fine; and it is refused once its Secret Santa names are drawn.
--
-- The Usuals: Sam (owner), Jordan, Alex and Casey. Morgan joined, made
--             Farewell, then left.
-- Book Club:  Riley (owner).
-- Taylor has no profile.
-- The events, all in The Usuals but Book swap:
--   Game night      Sam's, Thursdays at 7 PM, every week. Jordan is going
--                   with a guest. Sam cancels it.
--   Holiday swap    Sam's, Secret Santa on, and Sam, Jordan and Alex are in.
--                   Names are drawn.
--   Secret dinner   Sam's, Secret Santa on, not drawn. Sam cancels it.
--   Pizza           Jordan's.
--   Farewell        Morgan's, made before Morgan left.
--   Book swap       Riley's, in Book Club.
-- Done when: "A cancelled event reads struck through with its chip for every
-- member, and can't be answered." The strike and the chip are the phone's;
-- here, every member reads it as cancelled and no answer lands.
begin;
create extension if not exists pgtap with schema extensions;
select plan(52);

select setseed(0.5);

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
  perform set_config('test.game_night', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_at => '2026-12-03 19:00:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week', event_repeat_every => 1)::text, true);
  perform set_config('test.swap', public.create_event(
    current_setting('test.usuals')::uuid, 'Holiday swap',
    event_starts_on => '2026-12-19', event_time_zone => 'America/Chicago',
    secret_santa_on => true)::text, true);
  perform set_config('test.dinner', public.create_event(
    current_setting('test.usuals')::uuid, 'Secret dinner',
    event_starts_on => '2026-12-20', event_time_zone => 'America/Chicago',
    secret_santa_on => true)::text, true);
end $$;
insert into public.ss_participants (event_id, user_id, joined)
values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000001', true);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.join_group(current_setting('test.code'));
  perform set_config('test.pizza', public.create_event(
    current_setting('test.usuals')::uuid, 'Pizza',
    event_starts_on => '2026-12-11', event_time_zone => 'America/Chicago')::text, true);
end $$;
insert into public.rsvps (event_id, user_id, response, plus_ones)
values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000002', 'going', 1);
insert into public.ss_participants (event_id, user_id, joined)
values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002', true);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
insert into public.ss_participants (event_id, user_id, joined)
values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', true);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  perform public.join_group(current_setting('test.code'));
  perform set_config('test.farewell', public.create_event(
    current_setting('test.usuals')::uuid, 'Farewell',
    event_starts_on => '2026-12-22', event_time_zone => 'America/Chicago')::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_swap', public.create_event(
    current_setting('test.book_club')::uuid, 'Book swap',
    event_starts_on => '2026-12-08', event_time_zone => 'America/New_York')::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin perform public.draw_secret_santa(current_setting('test.swap')::uuid); end $$;

reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

select ok(
  (select drawn_at is not null from public.secret_santa where event_id = current_setting('test.swap')::uuid),
  'setup: Holiday swap''s names are drawn'
);

-- Who can't cancel ---------------------------------------------------------------------------

select is(
  (select proargnames from pg_proc where oid = 'public.cancel_event(uuid)'::regprocedure),
  array['target_event_id'],
  'cancel_event takes the event and nothing else'
);

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select public.cancel_event(current_setting('test.game_night')::uuid) $$,
  '42501', null, 'signed out: cannot run cancel_event at all'
);
reset role;

set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.cancel_event(current_setting('test.game_night')::uuid) $$,
  'RD001', 'not_signed_in', 'no caller in the token: refused'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.cancel_event(current_setting('test.game_night')::uuid) $$,
  'RD007', 'event_not_found', 'a member who isn''t the host can''t cancel'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.cancel_event(current_setting('test.game_night')::uuid) $$,
  'RD007', 'event_not_found', 'someone outside the group can''t cancel, and learns nothing'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select throws_ok(
  $$ select public.cancel_event(current_setting('test.farewell')::uuid) $$,
  'RD007', 'event_not_found', 'a host who left the group can''t cancel their own event'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ select public.cancel_event(current_setting('test.game_night')::uuid) $$,
  'RD007', 'event_not_found', 'someone with no profile can''t cancel'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.cancel_event(current_setting('test.pizza')::uuid) $$,
  'RD007', 'event_not_found', 'the group''s owner can''t cancel someone else''s event'
);
select throws_ok(
  $$ select public.cancel_event(current_setting('test.book_swap')::uuid) $$,
  'RD007', 'event_not_found', 'a host can''t cancel another group''s event'
);
select throws_ok(
  $$ select public.cancel_event(gen_random_uuid()) $$,
  'RD007', 'event_not_found', 'no such event: the same error'
);
select throws_ok(
  $$ select public.cancel_event(null) $$,
  'RD007', 'event_not_found', 'no event given: the same error'
);

reset role;
select is(
  (select count(*)::int from public.events where status <> 'scheduled' or cancelled_at is not null),
  0,
  'none of the refused cancels cancelled anything'
);

-- After the draw ---------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.cancel_event(current_setting('test.swap')::uuid) $$,
  'RD009', 'already_drawn', 'decision 3: an event whose names are drawn can''t be cancelled'
);
select results_eq(
  $$ select status, cancelled_at from public.events where id = current_setting('test.swap')::uuid $$,
  $$ values ('scheduled'::text, null::timestamptz) $$,
  'Holiday swap is still scheduled'
);

-- The host cancels --------------------------------------------------------------------------------

select lives_ok(
  $$ select public.cancel_event(current_setting('test.game_night')::uuid) $$,
  'the host cancels Game night'
);
select results_eq(
  $$ select status, cancelled_at = now() from public.events where id = current_setting('test.game_night')::uuid $$,
  $$ values ('cancelled'::text, true) $$,
  'Game night is cancelled, at the time of the cancel'
);

-- Every member reads it cancelled; it stays in the list.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select title, status, cancelled_at is not null from public.events
      where id = current_setting('test.game_night')::uuid $$,
  $$ values ('Game night'::text, 'cancelled'::text, true) $$,
  'Done when: Jordan reads Game night as cancelled'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select status from public.events where id = current_setting('test.game_night')::uuid $$,
  $$ values ('cancelled'::text) $$,
  'Done when: Alex reads it as cancelled'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select results_eq(
  $$ select status from public.events where id = current_setting('test.game_night')::uuid $$,
  $$ values ('cancelled'::text) $$,
  'Done when: Casey, who never answered, reads it as cancelled'
);
select is(
  (select count(*)::int from public.events), 5,
  'a cancelled event stays in the group''s list'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is(
  (select count(*)::int from public.events where id = current_setting('test.game_night')::uuid), 0,
  'someone outside the group still reads nothing of it'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is(
  (select count(*)::int from public.events), 0,
  'a past member still reads nothing of it'
);

-- Its replies stay.
reset role;
select results_eq(
  $$ select user_id, response, plus_ones from public.rsvps
      where event_id = current_setting('test.game_night')::uuid
      order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'going'::text, 0),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'going'::text, 1) $$,
  'the replies to a cancelled event stay as they were'
);

-- Cancelling again is a no-op ----------------------------------------------------------------------

-- Every write in a test shares one now(), so the cancel is dated back by
-- hand, with the hold on cancelled events off, to see that a second cancel
-- leaves it.
alter table public.events disable trigger events_cancelled_stays;
update public.events set cancelled_at = now() - interval '1 day'
 where id = current_setting('test.game_night')::uuid;
alter table public.events enable trigger events_cancelled_stays;

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.cancel_event(current_setting('test.game_night')::uuid) $$,
  'cancelling a cancelled event succeeds, so a retried send is safe'
);
select results_eq(
  $$ select status, cancelled_at from public.events where id = current_setting('test.game_night')::uuid $$,
  $$ values ('cancelled'::text, now() - interval '1 day') $$,
  'and changes nothing: the first cancel''s time stays'
);

-- Nobody answers a cancelled event: RD015 -------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ update public.rsvps set response = 'maybe'
      where event_id = current_setting('test.game_night')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'RD015', 'event_cancelled', 'Done when: Jordan can''t change his answer'
);
select throws_ok(
  $$ update public.rsvps set plus_ones = 3
      where event_id = current_setting('test.game_night')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'RD015', 'event_cancelled', 'nor his guests'
);
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response, plus_ones)
     values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000002', 'no', 0)
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id,
           response = excluded.response, plus_ones = excluded.plus_ones $$,
  'RD015', 'event_cancelled', 'nor by upsert, as the phone sends it'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000003', 'going') $$,
  'RD015', 'event_cancelled', 'Done when: Alex can''t answer it for the first time'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000001', 'going') $$,
  'RD015', 'event_cancelled', 'the host can''t answer it either'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000004', 'going') $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'someone outside the group is refused by the policy, and learns nothing of the cancel'
);

reset role;
select results_eq(
  $$ select user_id, response, plus_ones from public.rsvps
      where event_id = current_setting('test.game_night')::uuid
      order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'going'::text, 0),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'going'::text, 1) $$,
  'no answer to the cancelled event landed'
);

-- Answers to other events still land.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.rsvps (event_id, user_id, response, plus_ones)
     values (current_setting('test.pizza')::uuid, '00000000-0000-4000-8000-000000000003', 'going', 2) $$,
  'Alex still answers Pizza, which isn''t cancelled'
);

-- Nobody changes a cancelled event: RD015 ------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_event(current_setting('test.game_night')::uuid, 'Game night is back',
       event_starts_at => '2026-12-10 19:00:00 America/Chicago',
       event_repeat_unit => 'week', event_repeat_every => 1) $$,
  'RD015', 'event_cancelled', 'the host can''t edit a cancelled event'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.game_night')::uuid, '   ',
       event_starts_at => '2026-12-10 19:00:00 America/Chicago') $$,
  'RD015', 'event_cancelled', 'the cancel is reported before a bad field'
);
select throws_ok(
  $$ update public.events set title = 'Sneaky' where id = current_setting('test.game_night')::uuid $$,
  'RD015', 'event_cancelled', 'nor change it by a direct write'
);
select throws_ok(
  $$ update public.events set repeat_unit = null, repeat_every = null
      where id = current_setting('test.game_night')::uuid $$,
  'RD015', 'event_cancelled', 'nor its repeat'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_event(current_setting('test.game_night')::uuid, 'Mine now',
       event_starts_on => '2026-12-10') $$,
  'RD007', 'event_not_found', 'a member who isn''t the host still gets event_not_found'
);

reset role;
select results_eq(
  $$ select title, status, starts_at, repeat_unit, repeat_every from public.events
      where id = current_setting('test.game_night')::uuid $$,
  $$ values ('Game night'::text, 'cancelled'::text, '2026-12-03 19:00:00 America/Chicago'::timestamptz,
             'week'::text, 1) $$,
  'the cancelled event is as it was cancelled'
);

-- A cancelled Secret Santa can't be set up or drawn: RD015 ------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.cancel_event(current_setting('test.dinner')::uuid) $$,
  'the host cancels Secret dinner before its draw'
);
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.dinner')::uuid, 2500) $$,
  'RD015', 'event_cancelled', 'its gift limit can''t be set'
);
select throws_ok(
  $$ select public.add_ss_exclusion(current_setting('test.dinner')::uuid,
       '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003') $$,
  'RD015', 'event_cancelled', 'no pair can be added'
);
select throws_ok(
  $$ select public.remove_ss_exclusion(current_setting('test.dinner')::uuid,
       '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003') $$,
  'RD015', 'event_cancelled', 'no pair can be removed'
);
select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.dinner')::uuid) $$,
  'RD015', 'event_cancelled', 'and names can''t be drawn'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.dinner')::uuid, 'Secret dinner',
       event_starts_on => '2026-12-20', secret_santa_on => false) $$,
  'RD015', 'event_cancelled', 'nor Secret Santa turned off through an edit'
);
select results_eq(
  $$ select budget_cents, drawn_at from public.secret_santa where event_id = current_setting('test.dinner')::uuid $$,
  $$ values (null::integer, null::timestamptz) $$,
  'its Secret Santa row stays, untouched'
);

-- Someone else's swap: lock_secret_santa still says event_not_found first.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.dinner')::uuid) $$,
  'RD007', 'event_not_found', 'a member who isn''t the host learns nothing of the cancel from the draw'
);

-- The setup functions are as before on an event that isn't cancelled.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 2500) $$,
  'RD009', 'already_drawn', 'Holiday swap, drawn and not cancelled, is still already_drawn'
);
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.pizza')::uuid, 2500) $$,
  'RD007', 'event_not_found', 'Pizza, Jordan''s, is still event_not_found for Sam'
);

-- What the cancels left alone -----------------------------------------------------------------------

reset role;
select results_eq(
  $$ select title, status, cancelled_at is not null from public.events order by title $$,
  $$ values ('Book swap'::text, 'scheduled'::text, false),
            ('Farewell', 'scheduled', false),
            ('Game night', 'cancelled', true),
            ('Holiday swap', 'scheduled', false),
            ('Pizza', 'scheduled', false),
            ('Secret dinner', 'cancelled', true) $$,
  'only the two events their host cancelled are cancelled'
);
select is(
  (select count(*)::int from public.ss_assignments where event_id = current_setting('test.swap')::uuid),
  3,
  'Holiday swap''s pairs are as drawn'
);

select * from finish();
rollback;
