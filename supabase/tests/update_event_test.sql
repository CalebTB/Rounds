-- update_event: the host replaces every field of their event and turns its
-- Secret Santa on or off. Nobody else changes it, and nobody moves it to
-- another group or hands it to another host.
--
-- The Usuals: Sam (owner) and Jordan. Morgan joined, made Farewell, then left.
-- Book Club:  Riley (owner).
-- Alex has a profile and no group. Taylor has neither.
-- Sam hosts Holiday swap; Jordan hosts Game night.
begin;
create extension if not exists pgtap with schema extensions;
select plan(49);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.swap', public.create_event(
    current_setting('test.usuals')::uuid, 'Holiday swap',
    event_starts_at => '2026-12-05 20:00:00-06', event_place_name => 'Sam''s place',
    event_address => '12 Elm St', event_note => 'Bring a wrapped gift')::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.join_group(current_setting('test.code'));
  perform set_config('test.game_night', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night', event_starts_on => '2026-12-12')::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  perform public.join_group(current_setting('test.code'));
  perform set_config('test.farewell', public.create_event(
    current_setting('test.usuals')::uuid, 'Farewell', event_starts_on => '2026-12-20')::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform set_config('test.book_club', public.start_group('Book Club')::text, true); end $$;
reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

-- What can never change, kept to compare.
create temp table fixed_before as
select id, group_id, creator_id, created_at from public.events;

-- The parameters ---------------------------------------------------------------------

select is(
  (select proargnames from pg_proc where oid =
     'public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer, boolean, integer)'::regprocedure),
  array['target_event_id', 'event_title', 'event_starts_at', 'event_starts_on',
        'event_place_name', 'event_address', 'event_note', 'secret_santa_on',
        'event_time_zone', 'event_repeat_unit', 'event_repeat_every', 'bring_list_on',
        'event_cost_per_head_cents'],
  'update_event takes the event and the form''s fields, the zone and the repeat (Sprint 5), the bring list switch (Sprint 12), the estimate (money-1), and no group, host, status or series'
);
select is(
  (select proargnames from pg_proc where oid =
     'public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean, integer)'::regprocedure),
  array['event_group_id', 'event_title', 'event_starts_at', 'event_starts_on',
        'event_place_name', 'event_address', 'event_note', 'secret_santa_on', 'new_event_id',
        'event_time_zone', 'event_repeat_unit', 'event_repeat_every', 'bring_list_on',
        'event_circle_id', 'event_guests_on', 'event_cost_per_head_cents'],
  'create_event takes the group, the form''s fields, the phone''s id, its zone, the repeat (Sprint 5), the bring list switch (Sprint 12), the circle (Sprint 16.5), the guests switch (Sprint 17) and the estimate (money-1), and no host: the host is the caller'
);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select throws_ok(
  $$ select public.update_event(target_event_id => current_setting('test.swap')::uuid,
       event_title => 'Holiday swap', event_starts_on => '2026-12-05',
       event_group_id => current_setting('test.book_club')::uuid) $$,
  '42883', null,
  'update_event can''t be asked to move the event to another group'
);
select throws_ok(
  $$ select public.update_event(target_event_id => current_setting('test.swap')::uuid,
       event_title => 'Holiday swap', event_starts_on => '2026-12-05',
       event_creator_id => '00000000-0000-4000-8000-000000000002'::uuid) $$,
  '42883', null,
  'update_event can''t be asked to change the host'
);
select throws_ok(
  $$ update public.events set group_id = current_setting('test.book_club')::uuid
      where id = current_setting('test.swap')::uuid $$,
  '42501', null, 'the host can''t move the event to another group directly either'
);
select throws_ok(
  $$ update public.events set creator_id = '00000000-0000-4000-8000-000000000002'
      where id = current_setting('test.swap')::uuid $$,
  '42501', null, 'the host can''t hand the event to someone else directly either'
);

-- The host changes every field ---------------------------------------------------------

select lives_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid,
       event_title => '  Holiday swap 2.0 ',
       event_starts_on => '2026-12-06',
       event_place_name => ' Jordan''s place ',
       event_address => '34 Oak Ave ',
       event_note => E'Bring a wrapped gift.\nUnder $30.\n',
       secret_santa_on => true) $$,
  'the host changes every field, clears the time to a day only, and turns Secret Santa on'
);
select results_eq(
  $$ select title, note, starts_at, starts_on, place_name, address
       from public.events where id = current_setting('test.swap')::uuid $$,
  $$ values ('Holiday swap 2.0', E'Bring a wrapped gift.\nUnder $30.', null::timestamptz,
             '2026-12-06'::date, 'Jordan''s place', '34 Oak Ave') $$,
  'every field is replaced and trimmed, and the time is gone'
);
select results_eq(
  $$ select event_id, budget_cents, drawn_at from public.secret_santa $$,
  $$ values (current_setting('test.swap')::uuid, null::integer, null::timestamptz) $$,
  'Secret Santa is on: the event has its row'
);

select lives_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-05 19:00:00-06', event_place_name => 'Sam''s place',
       event_address => '12 Elm St', event_note => 'Bring a wrapped gift',
       secret_santa_on => false) $$,
  'the host sets a time again and turns Secret Santa off'
);
select results_eq(
  $$ select title, starts_at, starts_on from public.events where id = current_setting('test.swap')::uuid $$,
  $$ values ('Holiday swap', '2026-12-05 19:00:00-06'::timestamptz, null::date) $$,
  'the event has a time and no day'
);
select is((select count(*)::int from public.secret_santa), 0,
  'Secret Santa is off: the row is gone');

select lives_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-05 19:00:00-06', event_place_name => 'Sam''s place',
       event_address => '12 Elm St', event_note => 'Bring a wrapped gift',
       secret_santa_on => true) $$,
  'the host turns Secret Santa back on'
);
select lives_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-05 19:00:00-06', event_place_name => 'Sam''s place',
       event_address => '12 Elm St', event_note => 'Bring a wrapped gift',
       secret_santa_on => true) $$,
  'saving again with Secret Santa still on is fine'
);
select results_eq(
  $$ select event_id from public.secret_santa $$,
  $$ values (current_setting('test.swap')::uuid) $$,
  'and the event still has exactly one Secret Santa row'
);

select lives_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-05 19:00:00-06') $$,
  'the host saves with the optional fields and the switch left out'
);
select results_eq(
  $$ select place_name, address, note, (select count(*)::int from public.secret_santa)
       from public.events where id = current_setting('test.swap')::uuid $$,
  $$ values (null::text, null::text, null::text, 0) $$,
  'every field left out is cleared, and Secret Santa is off'
);
select lives_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-05 19:00:00-06', event_place_name => ' ',
       event_address => E'\n', event_note => E'  \n\n ', secret_santa_on => null) $$,
  'the host saves blank optional fields and a null switch'
);
select results_eq(
  $$ select place_name, address, note, (select count(*)::int from public.secret_santa)
       from public.events where id = current_setting('test.swap')::uuid $$,
  $$ values (null::text, null::text, null::text, 0) $$,
  'blank fields are stored as null, and a null switch is off'
);

reset role;
select results_eq(
  $$ select id, group_id, creator_id, created_at from public.events order by id $$,
  $$ select id, group_id, creator_id, created_at from fixed_before order by id $$,
  'after every save, each event keeps its id, group, host and created_at'
);

-- Anyone else: RD007 ------------------------------------------------------------------------

set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Jordan''s now',
                                event_starts_on => '2026-12-05') $$,
  'RD007', 'event_not_found', 'a member who isn''t the host can''t change the event'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, '',
                                event_starts_on => '2026-12-05') $$,
  'RD007', 'event_not_found', 'and a bad title from them still says only event_not_found'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-05 19:00:00-06', secret_santa_on => true) $$,
  'RD007', 'event_not_found', 'a member who isn''t the host can''t turn Secret Santa on'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Book Club''s now',
                                event_starts_on => '2026-12-05') $$,
  'RD007', 'event_not_found', 'in another group: can''t change the event'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Alex''s now',
                                event_starts_on => '2026-12-05') $$,
  'RD007', 'event_not_found', 'in no group: can''t change the event'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Taylor''s now',
                                event_starts_on => '2026-12-05') $$,
  'RD007', 'event_not_found', 'no profile: can''t change the event'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_event(current_setting('test.farewell')::uuid, 'Still here',
                                event_starts_on => '2026-12-20') $$,
  'RD007', 'event_not_found', 'past member: can''t change the event they made once they''ve left'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_event(current_setting('test.game_night')::uuid, 'Sam''s now',
                                event_starts_on => '2026-12-12') $$,
  'RD007', 'event_not_found', 'the group''s owner can''t change a crewmate''s event'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.farewell')::uuid, 'Sam''s now',
                                event_starts_on => '2026-12-20') $$,
  'RD007', 'event_not_found', 'nor one made by someone who has since left'
);
select throws_ok(
  $$ select public.update_event(gen_random_uuid(), 'Nothing', event_starts_on => '2026-12-12') $$,
  'RD007', 'event_not_found', 'no such event: the same error'
);
select throws_ok(
  $$ select public.update_event(null, 'Nothing', event_starts_on => '2026-12-12') $$,
  'RD007', 'event_not_found', 'no event given: event_not_found'
);

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Ghosts',
                                event_starts_on => '2026-12-05') $$,
  'RD001', 'not_signed_in', 'no caller in the token: refused'
);
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Crashed',
                                event_starts_on => '2026-12-05') $$,
  '42501', null, 'signed out: cannot run update_event at all'
);
reset role;

-- Bad fields from the host: 23514 ----------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, '   ', event_starts_on => '2026-12-05') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_trimmed"',
  'the host can''t blank the title'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, E'Holiday\nswap', event_starts_on => '2026-12-05') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_one_line"',
  'the host can''t put the title on two lines'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, U&'\202EHoliday swap', event_starts_on => '2026-12-05') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_no_direction_override"',
  'the host can''t put a text-direction control in the title'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, repeat('x', 61), event_starts_on => '2026-12-05') $$,
  '23514', 'title is longer than 60 characters',
  'the host can''t make the title longer than 60'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-05 19:00:00-06', event_starts_on => '2026-12-05') $$,
  '23514', 'new row for relation "events" violates check constraint "events_one_start"',
  'the host can''t give the event both a time and a day'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap') $$,
  '23514', 'new row for relation "events" violates check constraint "events_one_start"',
  'the host can''t leave the event with neither a time nor a day'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_on => '2026-12-05', event_place_name => repeat('p', 61)) $$,
  '23514', 'place_name is longer than 60 characters',
  'the host can''t make the place name longer than 60'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_on => '2026-12-05', event_address => repeat('a', 201)) $$,
  '23514', 'address is longer than 200 characters',
  'the host can''t make the address longer than 200'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_on => '2026-12-05', event_note => repeat('n', 501)) $$,
  '23514', 'note is longer than 500 characters',
  'the host can''t make the note longer than 500'
);
select results_eq(
  $$ select title, starts_at, starts_on, place_name from public.events
      where id = current_setting('test.swap')::uuid $$,
  $$ values ('Holiday swap', '2026-12-05 19:00:00-06'::timestamptz, null::date, null::text) $$,
  'every refused save left the event as it was'
);

-- A lowered limit doesn't lock out a form that sends every field -----------------------------

reset role;
update public.events set title = repeat('x', 60) where id = current_setting('test.swap')::uuid;
update public.app_config set value = '5' where key = 'event_title_max_length';
set local role authenticated;
select lives_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, repeat('x', 60),
       event_starts_at => '2026-12-05 19:00:00-06', event_place_name => 'Sam''s place') $$,
  'under a lowered limit, the host saves the same longer title with another field changed'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, repeat('y', 60),
       event_starts_at => '2026-12-05 19:00:00-06') $$,
  '23514', 'title is longer than 5 characters',
  'under a lowered limit, a changed title is still checked'
);
reset role;
update public.app_config set value = '60' where key = 'event_title_max_length';
update public.events set title = 'Holiday swap' where id = current_setting('test.swap')::uuid;

-- All or nothing ---------------------------------------------------------------------------
-- With the Secret Santa delete made to fail, the field changes that go with
-- it must not be kept.

set local role authenticated;
select lives_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-05 19:00:00-06', secret_santa_on => true) $$,
  'the host turns Secret Santa on'
);
reset role;
revoke delete on public.secret_santa from authenticated;
set local role authenticated;
select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Half saved',
       event_starts_at => '2026-12-05 19:00:00-06', secret_santa_on => false) $$,
  '42501', null,
  'when the Secret Santa row can''t be deleted, update_event fails'
);
reset role;
grant delete on public.secret_santa to authenticated;
select results_eq(
  $$ select e.title, (select count(*)::int from public.secret_santa s where s.event_id = e.id)
       from public.events e where e.id = current_setting('test.swap')::uuid $$,
  $$ values ('Holiday swap', 1) $$,
  'and neither the new title nor the switch was saved'
);

-- Nobody else's event changed ----------------------------------------------------------------

select results_eq(
  $$ select title, starts_on from public.events
      where id in (current_setting('test.game_night')::uuid, current_setting('test.farewell')::uuid)
      order by title $$,
  $$ values ('Farewell', '2026-12-20'::date), ('Game night', '2026-12-12'::date) $$,
  'Jordan''s and Morgan''s events are as they were made'
);

select * from finish();
rollback;
