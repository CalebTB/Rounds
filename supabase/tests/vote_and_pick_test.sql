-- vote_on_poll, pick_poll_day, send_nudge 'poll', and cancel_event on a poll.
--
-- The Usuals: Sam (owner, host of every poll here), Jordan, Alex, Riley,
-- Casey and Morgan. Elsewhere: Taylor, alone, with her own poll.
-- Game night: Jan 15, 16 and 18, 2030, at 8 PM Central.
--   Jordan: Can on the 15th, Can't on the 16th.
--   Alex:   Can on the 15th.
--   Riley:  Can't on the 15th, Can on the 16th.
--   Casey:  no answer.
--   Morgan: Can on the 15th, then leaves.
-- Sam picks the 15th.
-- Done when:
--   "After Pick, friends who said they can are Going, the rest are asked,
--   and everyone gets the push."
--   "A vote can be changed until the pick, and not after."
--   "Only the host sees Pick and Nudge." (only the host can do either)
begin;
create extension if not exists pgtap with schema extensions;
select plan(63);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 6, 6);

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
  for i in 2 .. 6 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
do $$ begin
  perform public.start_group('Elsewhere');
  perform set_config('test.taylors', public.create_poll(null, 'Taylor''s dinner',
    array['2030-02-01', '2030-02-02']::date[], null, 'UTC')::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.game', public.create_poll(null, 'Game night',
    array['2030-01-15', '2030-01-16', '2030-01-18']::date[], '20:00', 'America/Chicago',
    'Sam''s')::text, true);
  perform set_config('test.movie', public.create_poll(null, 'Movie night',
    array['2030-02-08', '2030-02-09']::date[], '19:00', 'America/Chicago')::text, true);
end $$;
reset role;

do $$ begin
  perform set_config('test.d15', (select o.id::text from public.date_poll_options o
    where o.event_id = current_setting('test.game')::uuid order by o.starts_at limit 1), true);
  perform set_config('test.d16', (select o.id::text from public.date_poll_options o
    where o.event_id = current_setting('test.game')::uuid order by o.starts_at offset 1 limit 1), true);
  perform set_config('test.d18', (select o.id::text from public.date_poll_options o
    where o.event_id = current_setting('test.game')::uuid order by o.starts_at offset 2 limit 1), true);
  perform set_config('test.m8', (select o.id::text from public.date_poll_options o
    where o.event_id = current_setting('test.movie')::uuid order by o.starts_at limit 1), true);
  perform set_config('test.m9', (select o.id::text from public.date_poll_options o
    where o.event_id = current_setting('test.movie')::uuid order by o.starts_at offset 1 limit 1), true);
  perform set_config('test.taylor_day', (select o.id::text from public.date_poll_options o
    where o.event_id = current_setting('test.taylors')::uuid order by o.starts_on limit 1), true);
end $$;
set local role authenticated;

-- A shorthand for each person's claims.
create function pg_temp.as_person(n integer) returns void language sql as $$
  select set_config('request.jwt.claims', format(
    '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(n::text, 12, '0')), true);
$$;


-- Votes ------------------------------------------------------------------------------------

select pg_temp.as_person(2);
select lives_ok(
  $$ select public.vote_on_poll(current_setting('test.d15')::uuid, true),
            public.vote_on_poll(current_setting('test.d16')::uuid, false) $$,
  'Jordan says Can to the 15th and Can''t to the 16th'
);
select results_eq(
  $$ select option_id, available from public.date_poll_votes
      where user_id = auth.uid() order by available desc $$,
  $$ values (current_setting('test.d15')::uuid, true), (current_setting('test.d16')::uuid, false) $$,
  'Jordan''s two answers are saved, and the 18th has none'
);

reset role;
update public.date_poll_votes set updated_at = now() - interval '1 hour'
 where user_id = '00000000-0000-4000-8000-000000000002';
set local role authenticated;
select pg_temp.as_person(2);

select lives_ok(
  $$ select public.vote_on_poll(current_setting('test.d16')::uuid, true) $$,
  'Jordan changes the 16th to Can'
);
select results_eq(
  $$ select count(*)::int, bool_and(available), bool_and(updated_at = now())
       from public.date_poll_votes
      where user_id = auth.uid() and option_id = current_setting('test.d16')::uuid $$,
  $$ values (1, true, true) $$,
  'Done when: a vote can be changed before the pick: still one row, now Can, its time moved'
);
select lives_ok(
  $$ select public.vote_on_poll(current_setting('test.d16')::uuid, false) $$,
  'and back to Can''t'
);
select is(
  (select available from public.date_poll_votes
    where user_id = auth.uid() and option_id = current_setting('test.d16')::uuid),
  false, 'the change back is saved'
);
select throws_ok(
  $$ select public.vote_on_poll(current_setting('test.d18')::uuid, null) $$,
  '23502', null, 'an answer must be Can or Can''t, not null'
);
select throws_ok(
  $$ select public.vote_on_poll(current_setting('test.taylor_day')::uuid, true) $$,
  'RD007', 'event_not_found', 'Jordan can''t vote on a poll in another group'
);

select pg_temp.as_person(3);
select lives_ok(
  $$ select public.vote_on_poll(current_setting('test.d15')::uuid, true) $$,
  'Alex says Can to the 15th'
);
select pg_temp.as_person(4);
select lives_ok(
  $$ select public.vote_on_poll(current_setting('test.d15')::uuid, false),
            public.vote_on_poll(current_setting('test.d16')::uuid, true) $$,
  'Riley says Can''t to the 15th and Can to the 16th'
);
select pg_temp.as_person(6);
select lives_ok(
  $$ select public.vote_on_poll(current_setting('test.d15')::uuid, true) $$,
  'Morgan says Can to the 15th'
);

select pg_temp.as_person(1);
select lives_ok(
  $$ select public.vote_on_poll(current_setting('test.d18')::uuid, false) $$,
  'decision 1: the host changes their own Can on the 18th to Can''t, like anyone'
);
select results_eq(
  $$ select option_id, available from public.date_poll_votes
      where user_id = auth.uid() and option_id in (current_setting('test.d15')::uuid,
                                                   current_setting('test.d18')::uuid)
      order by available desc $$,
  $$ values (current_setting('test.d15')::uuid, true), (current_setting('test.d18')::uuid, false) $$,
  'the host''s 18th is now Can''t; the 15th is still Can'
);

reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';
delete from public.notifications;
set local role authenticated;


-- Nudging to vote --------------------------------------------------------------------------

select pg_temp.as_person(2);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'poll') $$,
  'RD007', 'event_not_found', 'Done when: only the host nudges; Jordan can''t'
);

select pg_temp.as_person(1);
select lives_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'poll') $$,
  'the host nudges Casey, who hasn''t voted'
);
select results_eq(
  $$ select from_user, to_user, kind, event_id from public.nudges $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, '00000000-0000-4000-8000-000000000005'::uuid,
             'poll'::text, current_setting('test.game')::uuid) $$,
  'the poll nudge is written, and the host reads it back for Nudged'
);
reset role;
select results_eq(
  $$ select user_id, kind, actor_id, data from public.notifications $$,
  $$ values ('00000000-0000-4000-8000-000000000005'::uuid, 'poll_nudge'::text,
             '00000000-0000-4000-8000-000000000001'::uuid,
             '{"title": "Game night", "time_zone": "America/Chicago", "actor_name": "Sam"}'::jsonb) $$,
  'Casey alone is told: a poll_nudge from Sam about Game night, with no day in it'
);
set local role authenticated;
select pg_temp.as_person(1);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'poll') $$,
  'RD016', 'nudge_too_soon', 'a second poll nudge to Casey inside 24 hours is refused'
);
reset role;
update public.nudges set sent_at = now() - interval '24 hours 1 minute';
set local role authenticated;
select pg_temp.as_person(1);
select lives_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'poll') $$,
  'after 24 hours Casey can be nudged again'
);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000002', 'poll') $$,
  'RD017', 'nothing_to_nudge', 'Jordan has voted, so there is nothing to nudge'
);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000004', 'poll') $$,
  'RD017', 'nothing_to_nudge', 'nor Riley, whose only Can is another day: any vote counts'
);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000006', 'poll') $$,
  'RD017', 'nothing_to_nudge', 'Morgan has left'
);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000007', 'poll') $$,
  'RD017', 'nothing_to_nudge', 'Taylor isn''t in the group'
);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000001', 'poll') $$,
  'RD017', 'nothing_to_nudge', 'the host can''t nudge themselves'
);


-- Picking the day --------------------------------------------------------------------------

select pg_temp.as_person(2);
select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.game')::uuid,
       current_setting('test.d15')::uuid) $$,
  'RD007', 'event_not_found', 'Done when: only the host picks; Jordan can''t'
);
select pg_temp.as_person(6);
select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.game')::uuid,
       current_setting('test.d15')::uuid) $$,
  'RD007', 'event_not_found', 'Morgan, who left, can''t'
);
select pg_temp.as_person(7);
select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.game')::uuid,
       current_setting('test.d15')::uuid) $$,
  'RD007', 'event_not_found', 'Taylor, outside the group, can''t'
);
select pg_temp.as_person(1);
select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.game')::uuid,
       current_setting('test.m8')::uuid) $$,
  'RD007', 'event_not_found', 'the host can''t pick a day from another poll'
);
select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.taylors')::uuid,
       current_setting('test.taylor_day')::uuid) $$,
  'RD007', 'event_not_found', 'nor pick on someone else''s poll'
);
select is(
  (select status from public.events where id = current_setting('test.game')::uuid),
  'polling', 'after all that, Game night is still polling'
);

reset role;
delete from public.notifications;
set local role authenticated;
select pg_temp.as_person(1);

select lives_ok(
  $$ select public.pick_poll_day(current_setting('test.game')::uuid,
       current_setting('test.d15')::uuid) $$,
  'the host picks Tuesday the 15th'
);
select results_eq(
  $$ select status, starts_at, starts_on, ends_at from public.events
      where id = current_setting('test.game')::uuid $$,
  $$ values ('scheduled'::text, '2030-01-16 02:00+00'::timestamptz, null::date,
             '2030-01-16 06:00+00'::timestamptz) $$,
  'the poll becomes a scheduled event at 8 PM Central on the 15th, ending at midnight Central as any event does'
);
select results_eq(
  $$ select user_id, response, plus_ones from public.rsvps
      where event_id = current_setting('test.game')::uuid order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'going'::text, 0),
            ('00000000-0000-4000-8000-000000000002', 'going', 0),
            ('00000000-0000-4000-8000-000000000003', 'going', 0) $$,
  'Done when: Sam (the host) and Jordan and Alex, who said they can, are Going; Riley, Casey and Morgan have no reply'
);
reset role;
select results_eq(
  $$ select user_id, kind, actor_id, data from public.notifications order by user_id $$,
  $$ values
       ('00000000-0000-4000-8000-000000000002'::uuid, 'poll_picked'::text,
        '00000000-0000-4000-8000-000000000001'::uuid,
        '{"title": "Game night", "starts_at": "2030-01-16T02:00:00Z",
          "time_zone": "America/Chicago", "actor_name": "Sam"}'::jsonb),
       ('00000000-0000-4000-8000-000000000003', 'poll_picked', '00000000-0000-4000-8000-000000000001',
        '{"title": "Game night", "starts_at": "2030-01-16T02:00:00Z",
          "time_zone": "America/Chicago", "actor_name": "Sam"}'),
       ('00000000-0000-4000-8000-000000000004', 'poll_picked', '00000000-0000-4000-8000-000000000001',
        '{"title": "Game night", "starts_at": "2030-01-16T02:00:00Z",
          "time_zone": "America/Chicago", "actor_name": "Sam"}'),
       ('00000000-0000-4000-8000-000000000005', 'poll_picked', '00000000-0000-4000-8000-000000000001',
        '{"title": "Game night", "starts_at": "2030-01-16T02:00:00Z",
          "time_zone": "America/Chicago", "actor_name": "Sam"}') $$,
  'Done when: everyone is told the day (poll_picked, with the picked moment): Jordan, Alex, Riley and Casey; not Sam, nor Morgan who left; and no event_changed'
);
select results_eq(
  $$ select user_id, count(*)::int from public.reminders
      where event_id = current_setting('test.game')::uuid group by user_id order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 3),
            ('00000000-0000-4000-8000-000000000002', 3), ('00000000-0000-4000-8000-000000000003', 3),
            ('00000000-0000-4000-8000-000000000004', 3), ('00000000-0000-4000-8000-000000000005', 3) $$,
  'reminders are built as for any scheduled event: week, day and 2 hours for every active member, none for Morgan'
);
select is(
  (select send_at from public.reminders
    where event_id = current_setting('test.game')::uuid and kind = 'hours' limit 1),
  '2030-01-16 00:00+00'::timestamptz,
  'the 2-hour reminder is at 6 PM Central on the 15th'
);
select is(
  (select count(*)::int from public.date_poll_votes v
     join public.date_poll_options o on o.id = v.option_id
    where o.event_id = current_setting('test.game')::uuid),
  9, 'every answer stays after the pick: Sam 3, Jordan 2, Alex 1, Riley 2 and Morgan 1'
);
set local role authenticated;

-- After the pick -----------------------------------------------------------------------------

select pg_temp.as_person(2);
select throws_ok(
  $$ select public.vote_on_poll(current_setting('test.d16')::uuid, true) $$,
  'RD019', 'poll_closed', 'Done when: a vote can''t be changed after the pick'
);
select throws_ok(
  $$ select public.vote_on_poll(current_setting('test.d18')::uuid, true) $$,
  'RD019', 'poll_closed', 'nor a new one added'
);
select pg_temp.as_person(1);
select throws_ok(
  $$ select public.vote_on_poll(current_setting('test.d18')::uuid, true) $$,
  'RD019', 'poll_closed', 'the host can''t vote after the pick either'
);
select lives_ok(
  $$ select public.pick_poll_day(current_setting('test.game')::uuid,
       current_setting('test.d15')::uuid) $$,
  'picking the same day again (a retried send) succeeds'
);
select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.game')::uuid,
       current_setting('test.d16')::uuid) $$,
  'RD019', 'poll_closed', 'picking another day once one is picked is refused'
);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'poll') $$,
  'RD017', 'nothing_to_nudge', 'a poll nudge once the day is picked has nothing to nudge about'
);
select lives_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'rsvp') $$,
  'but Casey, asked to reply, can now get an RSVP nudge'
);
select pg_temp.as_person(4);
select lives_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.game')::uuid, auth.uid(), 'maybe') $$,
  'Riley, asked to reply, can now answer'
);
reset role;
select results_eq(
  $$ select (select count(*)::int from public.notifications where kind = 'poll_picked'),
            (select count(*)::int from public.notifications where kind = 'event_changed'),
            (select count(*)::int from public.date_poll_votes
              where user_id = '00000000-0000-4000-8000-000000000002' and available) $$,
  $$ values (4, 0, 1) $$,
  'the retried pick told nobody again, and Jordan''s refused votes changed nothing'
);
set local role authenticated;
select pg_temp.as_person(1);
select lives_ok(
  $$ select public.update_event(current_setting('test.game')::uuid, 'Game night',
       event_starts_at => '2030-01-15 19:00 America/Chicago', event_place_name => 'Sam''s',
       event_time_zone => 'America/Chicago') $$,
  'once picked it is a normal event: the host can edit it'
);


-- A day that has passed (decision 4) --------------------------------------------------------

do $$ begin
  perform set_config('test.brunch', public.create_poll(null, 'Brunch',
    array['2030-03-01', '2030-03-02']::date[], null, 'UTC')::text, true);
  perform set_config('test.drinks', public.create_poll(null, 'Drinks',
    array['2030-03-01', '2030-03-02']::date[], '18:00', 'America/Chicago')::text, true);
end $$;
reset role;
-- Move the offered days back, as time passing would.
update public.date_poll_options set starts_on = (now() at time zone 'UTC')::date - 3
 where event_id = current_setting('test.brunch')::uuid and starts_on = '2030-03-01';
update public.date_poll_options set starts_on = (now() at time zone 'UTC')::date
 where event_id = current_setting('test.brunch')::uuid and starts_on = '2030-03-02';
update public.date_poll_options set starts_at = now() - interval '2 days'
 where event_id = current_setting('test.drinks')::uuid and starts_at = '2030-03-02 00:00+00';
set local role authenticated;
select pg_temp.as_person(1);

select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.brunch')::uuid,
       (select id from public.date_poll_options
         where event_id = current_setting('test.brunch')::uuid order by starts_on limit 1)) $$,
  'RD020', 'day_passed', 'decision 4: a day that has passed can''t be picked'
);
select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.drinks')::uuid,
       (select id from public.date_poll_options
         where event_id = current_setting('test.drinks')::uuid order by starts_at limit 1)) $$,
  'RD020', 'day_passed', 'nor a timed day whose date has gone by in the poll''s zone'
);
select pg_temp.as_person(2);
select lives_ok(
  $$ select public.vote_on_poll((select id from public.date_poll_options
       where event_id = current_setting('test.drinks')::uuid order by starts_at limit 1), true) $$,
  'decision 4: a poll whose days have all passed stays open, and a friend can still vote'
);
select pg_temp.as_person(1);
select lives_ok(
  $$ select public.pick_poll_day(current_setting('test.brunch')::uuid,
       (select id from public.date_poll_options
         where event_id = current_setting('test.brunch')::uuid order by starts_on desc limit 1)) $$,
  'today, in the poll''s zone, is still to come and can be picked'
);
select results_eq(
  $$ select status, starts_on, starts_at from public.events
      where id = current_setting('test.brunch')::uuid $$,
  $$ values ('scheduled'::text, (now() at time zone 'UTC')::date, null::timestamptz) $$,
  'a poll with no time becomes an event with a day and no time'
);


-- Cancelling a poll (decision 3) -------------------------------------------------------------

select pg_temp.as_person(2);
select lives_ok(
  $$ select public.vote_on_poll(current_setting('test.m8')::uuid, false),
            public.vote_on_poll(current_setting('test.m9')::uuid, false) $$,
  'Jordan can''t make Movie night at all'
);
select pg_temp.as_person(3);
select lives_ok(
  $$ select public.vote_on_poll(current_setting('test.m9')::uuid, true) $$,
  'Alex can make the 9th'
);
select pg_temp.as_person(2);
select throws_ok(
  $$ select public.cancel_event(current_setting('test.movie')::uuid) $$,
  'RD007', 'event_not_found', 'only the host can cancel a poll'
);
reset role;
delete from public.notifications;
set local role authenticated;
select pg_temp.as_person(1);
select lives_ok(
  $$ select public.cancel_event(current_setting('test.movie')::uuid) $$,
  'the host cancels Movie night while it is still polling'
);
select results_eq(
  $$ select status, cancelled_at = now(), starts_at, starts_on, ends_at from public.events
      where id = current_setting('test.movie')::uuid $$,
  $$ values ('cancelled'::text, true, null::timestamptz, null::date, null::timestamptz) $$,
  'it is cancelled, with no day'
);
reset role;
select results_eq(
  $$ select user_id, kind, data from public.notifications order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'event_cancelled'::text,
             '{"title": "Movie night", "time_zone": "America/Chicago", "actor_name": "Sam"}'::jsonb),
            ('00000000-0000-4000-8000-000000000003', 'event_cancelled',
             '{"title": "Movie night", "time_zone": "America/Chicago", "actor_name": "Sam"}') $$,
  'for a poll, "those who replied" are those who voted: Jordan and Alex are told, Riley and Casey are not'
);
set local role authenticated;
select pg_temp.as_person(1);
select lives_ok(
  $$ select public.cancel_event(current_setting('test.movie')::uuid) $$,
  'cancelling it again changes nothing and succeeds'
);
select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.movie')::uuid, current_setting('test.m9')::uuid) $$,
  'RD015', 'event_cancelled', 'a cancelled poll''s day can''t be picked'
);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.movie')::uuid,
       '00000000-0000-4000-8000-000000000005', 'poll') $$,
  'RD015', 'event_cancelled', 'nor anyone nudged to vote on it'
);
select pg_temp.as_person(3);
select throws_ok(
  $$ select public.vote_on_poll(current_setting('test.m8')::uuid, true) $$,
  'RD015', 'event_cancelled', 'nor a vote changed'
);
select results_eq(
  $$ select count(*)::int from public.date_poll_votes
      where option_id in (current_setting('test.m8')::uuid, current_setting('test.m9')::uuid) $$,
  $$ values (5) $$,
  'its days and answers stay, read-only (Sam 2, Jordan 2, Alex 1)'
);

select * from finish();
rollback;
