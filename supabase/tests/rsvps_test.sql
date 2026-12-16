-- Writing rsvps: a member answers for themselves only, for an event in their
-- group, and can change their answer. Nobody deletes a reply, writes someone
-- else's, or moves one to another event.
--
-- The Usuals: Sam (owner) and Jordan. Morgan joined, answered, then left.
-- Book Club:  Riley (owner) and Casey.
-- Alex has a profile and no group. Taylor has neither.
-- Events: Holiday swap (Sam's) and Game night (Jordan's) in The Usuals,
-- Book swap (Riley's) in Book Club. Each host is Going on their own event
-- from the moment it is made.
-- Done when: "An RSVP saves at once, survives a restart, and can be changed."
-- Surviving a restart of the app is a step on a real phone; here, a reply is
-- saved by one write and read back.
begin;
create extension if not exists pgtap with schema extensions;
select plan(47);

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
  perform set_config('test.usuals_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.swap', public.create_event(
    current_setting('test.usuals')::uuid, 'Holiday swap',
    event_starts_at => '2026-12-05 20:00:00-06', secret_santa_on => true)::text, true);
end $$;
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000001', 'going')
on conflict (event_id, user_id) do update set response = excluded.response;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.join_group(current_setting('test.usuals_code'));
  perform set_config('test.game_night', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night', event_starts_on => '2026-12-12')::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.usuals_code')); end $$;
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000006', 'going');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select i.code from public.group_invite(current_setting('test.book_club')::uuid) i), true);
  perform set_config('test.book_swap', public.create_event(
    current_setting('test.book_club')::uuid, 'Book swap', event_starts_on => '2026-12-08')::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.book_club_code')); end $$;

reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

select trigger_is('public', 'rsvps', 'rsvps_set_updated_at', 'public', 'set_updated_at',
  'rsvps: updated_at is kept current by set_updated_at');
select trigger_is('public', 'rsvps', 'rsvps_keep_key', 'public', 'refuse_key_change',
  'rsvps: the key is held still by refuse_key_change');

-- Jordan answers, then changes his answer twice -------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select lives_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002', 'going') $$,
  'a member answers going'
);
select results_eq(
  $$ select response, updated_at = now() from public.rsvps
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('going', true) $$,
  'Done when: the answer is saved at once, with the time it was made'
);

-- Every write in a test shares one transaction time, now(), so the reply is
-- dated back from it by hand, with the trigger off, before each change.
reset role;
alter table public.rsvps disable trigger rsvps_set_updated_at;
update public.rsvps set updated_at = now() - interval '1 day'
 where event_id = current_setting('test.swap')::uuid
   and user_id = '00000000-0000-4000-8000-000000000002';
alter table public.rsvps enable trigger rsvps_set_updated_at;
set local role authenticated;
select results_eq(
  $$ select updated_at from public.rsvps
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values (now() - interval '1 day') $$,
  'the answer is dated a day back'
);

select lives_ok(
  $$ update public.rsvps set response = 'maybe'
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'Done when: the member changes their answer to maybe'
);
select results_eq(
  $$ select response, updated_at = now() from public.rsvps
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('maybe', true) $$,
  'the answer is maybe, and updated_at moved to the time of the change'
);

reset role;
alter table public.rsvps disable trigger rsvps_set_updated_at;
update public.rsvps set updated_at = now() - interval '2 hours'
 where event_id = current_setting('test.swap')::uuid
   and user_id = '00000000-0000-4000-8000-000000000002';
alter table public.rsvps enable trigger rsvps_set_updated_at;
set local role authenticated;
select results_eq(
  $$ select updated_at from public.rsvps
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values (now() - interval '2 hours') $$,
  'the answer is dated two hours back'
);

select lives_ok(
  $$ update public.rsvps set response = 'no'
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'the member changes their answer to no'
);
select results_eq(
  $$ select response, updated_at = now() from public.rsvps
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('no', true) $$,
  'the answer is no, and updated_at moved again'
);

select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response, updated_at)
     values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000002',
             'going', '2026-01-01 00:00:00+00') $$,
  '42501', null, 'a member can''t date their answer'
);
select throws_ok(
  $$ update public.rsvps set updated_at = '2026-01-01 00:00:00+00'
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'a member can''t change when their answer was made'
);
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002', 'going') $$,
  '23505', null, 'one answer per person per event'
);
select throws_ok(
  $$ update public.rsvps set response = 'yes'
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  '23514', 'new row for relation "rsvps" violates check constraint "rsvps_response_known"',
  'an answer other than going, maybe or no is refused'
);
select throws_ok(
  $$ delete from public.rsvps
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'a member can''t delete their answer'
);

-- Not for anyone else, not for another group, not moved ------------------------------

select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000001', 'going') $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'a member can''t answer for someone else'
);
select lives_ok(
  $$ update public.rsvps set response = 'no'
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000001' $$,
  'changing someone else''s answer runs, and touches no row'
);
select results_eq(
  $$ select response from public.rsvps
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values ('going') $$,
  'Sam''s answer is as he gave it'
);
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.book_swap')::uuid, '00000000-0000-4000-8000-000000000002', 'going') $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'a member can''t answer an event in another group'
);
select throws_ok(
  $$ update public.rsvps set event_id = current_setting('test.game_night')::uuid
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', 'event_id cannot change',
  'a member can''t move their answer to another event, which would take it off this one'
);
select throws_ok(
  $$ update public.rsvps set event_id = current_setting('test.book_swap')::uuid
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', 'event_id cannot change',
  'nor to another group''s event'
);
select throws_ok(
  $$ update public.rsvps set user_id = '00000000-0000-4000-8000-000000000003'
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', 'user_id cannot change',
  'a member can''t hand their answer to someone else'
);
select lives_ok(
  $$ update public.rsvps set event_id = event_id, user_id = user_id, response = 'going'
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'setting the key to the value it has, as an upsert does, is fine'
);
select results_eq(
  $$ select e.title, r.response from public.rsvps r join public.events e on e.id = r.event_id
      where r.user_id = '00000000-0000-4000-8000-000000000002' order by e.title $$,
  $$ values ('Game night'::text, 'going'::text), ('Holiday swap', 'going') $$,
  'Jordan''s answer is still on Holiday swap, beside his Going on his own Game night'
);

-- The upsert path: Casey, in Book Club ------------------------------------------------
-- The shape PostgREST sends for an upsert on (event_id, user_id)
-- (Prefer: resolution=merge-duplicates): it sets every column it was sent,
-- the key included, from EXCLUDED.

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';

select lives_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     select b.event_id, b.user_id, b.response
       from json_populate_record(null::public.rsvps, json_build_object(
              'event_id', current_setting('test.book_swap'),
              'user_id', '00000000-0000-4000-8000-000000000005',
              'response', 'maybe')) b
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id, response = excluded.response $$,
  'upsert: a first answer goes in'
);
select lives_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     select b.event_id, b.user_id, b.response
       from json_populate_record(null::public.rsvps, json_build_object(
              'event_id', current_setting('test.book_swap'),
              'user_id', '00000000-0000-4000-8000-000000000005',
              'response', 'going')) b
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id, response = excluded.response $$,
  'upsert: a second answer from the same person changes the first'
);
select results_eq(
  $$ select user_id, response, updated_at = now() from public.rsvps
      where event_id = current_setting('test.book_swap')::uuid order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000004'::uuid, 'going', true),
            ('00000000-0000-4000-8000-000000000005'::uuid, 'going', true) $$,
  'upsert: one row for Casey, with the new answer, beside Riley''s Going as host'
);
-- Riley is Going on Book swap as its host; her reply is taken away, as the
-- owner, so she hasn't answered, and put back below.
reset role;
delete from public.rsvps
 where event_id = current_setting('test.book_swap')::uuid
   and user_id = '00000000-0000-4000-8000-000000000004';
set local role authenticated;
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.book_swap')::uuid, '00000000-0000-4000-8000-000000000004', 'no')
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id, response = excluded.response $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'upsert: can''t answer for someone who hasn''t answered yet'
);

reset role;
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.book_swap')::uuid, '00000000-0000-4000-8000-000000000004', 'going');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';

select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.book_swap')::uuid, '00000000-0000-4000-8000-000000000004', 'no')
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id, response = excluded.response $$,
  '42501', null,
  'upsert: can''t overwrite someone else''s answer'
);
select results_eq(
  $$ select response from public.rsvps
      where event_id = current_setting('test.book_swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000004' $$,
  $$ values ('going') $$,
  'Riley''s answer is as she gave it'
);
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000005', 'going')
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id, response = excluded.response $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'upsert: can''t answer an event in another group'
);
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response, updated_at)
     values (current_setting('test.book_swap')::uuid, '00000000-0000-4000-8000-000000000005',
             'no', '2026-01-01 00:00:00+00')
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id, response = excluded.response,
           updated_at = excluded.updated_at $$,
  '42501', null,
  'upsert: sending updated_at is refused; the app leaves it out'
);

-- Outside the group -------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', 'going') $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'in no group: can''t answer'
);
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', 'going')
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id, response = excluded.response $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'in no group: can''t answer by upsert'
);
select lives_ok(
  $$ update public.rsvps set response = 'no' $$,
  'in no group: changing any answer runs, and touches no row'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000004', 'going') $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'in another group: can''t answer The Usuals'' event'
);
select lives_ok(
  $$ update public.rsvps set response = 'no' where event_id = current_setting('test.swap')::uuid $$,
  'in another group: changing The Usuals'' answers runs, and touches no row'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select lives_ok(
  $$ update public.rsvps set response = 'no'
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000006' $$,
  'past member: changing the answer they gave runs, and touches no row'
);
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.game_night')::uuid, '00000000-0000-4000-8000-000000000006', 'going') $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'past member: can''t answer an event of the group they left'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000007', 'going') $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'no profile: can''t answer'
);

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', 'going') $$,
  '42501', 'new row violates row-level security policy for table "rsvps"',
  'no caller in the token: can''t answer'
);

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select response from public.rsvps $$,
  '42501', null, 'signed out: can''t read answers'
);
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', 'going') $$,
  '42501', null, 'signed out: can''t answer'
);
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', 'going')
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id, response = excluded.response $$,
  '42501', null, 'signed out: can''t answer by upsert'
);
select throws_ok(
  $$ update public.rsvps set response = 'no' $$,
  '42501', null, 'signed out: can''t change an answer'
);
select throws_ok(
  $$ delete from public.rsvps $$,
  '42501', null, 'signed out: can''t delete an answer'
);

-- What was written ------------------------------------------------------------------------

reset role;
select results_eq(
  $$ select e.title, r.user_id, r.response
       from public.rsvps r join public.events e on e.id = r.event_id
      order by e.title, r.user_id $$,
  $$ values
       ('Book swap', '00000000-0000-4000-8000-000000000004'::uuid, 'going'),
       ('Book swap', '00000000-0000-4000-8000-000000000005'::uuid, 'going'),
       ('Game night', '00000000-0000-4000-8000-000000000002'::uuid, 'going'),
       ('Holiday swap', '00000000-0000-4000-8000-000000000001'::uuid, 'going'),
       ('Holiday swap', '00000000-0000-4000-8000-000000000002'::uuid, 'going'),
       ('Holiday swap', '00000000-0000-4000-8000-000000000006'::uuid, 'going') $$,
  'only the answers each person gave for themselves were saved, and none was changed by anyone else'
);

select * from finish();
rollback;
