-- Circles (Sprint 16.5): who reads a circle, who reads a circle's event and
-- everything hanging off it, read as each of the seven test people and
-- signed out; the circle functions; costs on a circle's event; and leaving.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner), Jordan, Alex, Casey and Morgan.
--     Climbers (Sam's): Sam, Alex, Casey. Jordan and Morgan are outside it.
--     Brunch (Alex's): Alex, Sam. Deleted by Alex part way through.
--   Book Club:  Riley (owner), Alex and Taylor. Readers (Riley's): Riley, Alex.
-- Events in The Usuals, all in 2030 so the clock never matters:
--   Trivia night  the whole group, Nov 25
--   Bouldering    Climbers, Nov 20, Secret Santa and bring list on, with a
--                 slot, replies, a chat line, a wish list, a cost and a
--                 draw; its place changes after the replies
--   Gym session   Climbers, Nov 22, cancelled
--   Brunch day    Brunch, Nov 23
-- Rows a stale or careless writer might leave (Jordan's reply to Gym
-- session, Jordan "in" on Bouldering's Secret Santa, a poll day on
-- Bouldering) are written straight to the tables as the database's owner,
-- to prove the server still keeps them from Jordan.
begin;
create extension if not exists pgtap with schema extensions;
select plan(91);

create function pg_temp.p(n integer)
returns uuid
language sql
immutable
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

create function pg_temp.act_as(n integer)
returns void
language sql
as $$
  select set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.p(n)), true);
$$;

create function pg_temp.t(key text)
returns uuid
language sql
stable
as $$ select current_setting('test.' || key)::uuid $$;

-- The circle's events, as one array.
create function pg_temp.circle_events()
returns uuid[]
language sql
stable
as $$ select array[pg_temp.t('bouldering'), pg_temp.t('gym'), pg_temp.t('brunch_day')] $$;

-- Each person's view of Bouldering's draw: rows that aren't their own as
-- giver, and rows that are.
create function pg_temp.assignments_seen(n integer, out others integer, out own integer)
language plpgsql
as $$
begin
  perform pg_temp.act_as(n);
  select count(*) filter (where a.giver <> pg_temp.p(n)),
         count(*) filter (where a.giver = pg_temp.p(n))
    into others, own
    from public.ss_assignments a
   where a.event_id = pg_temp.t('bouldering');
end;
$$;

-- Setup ------------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  (pg_temp.p(1), 'Sam', 3, 14),
  (pg_temp.p(2), 'Jordan', 7, 2),
  (pg_temp.p(3), 'Alex', 11, 30),
  (pg_temp.p(4), 'Riley', 1, 9),
  (pg_temp.p(5), 'Casey', 2, 28),
  (pg_temp.p(6), 'Morgan', 12, 25),
  (pg_temp.p(7), 'Taylor', 6, 1);

set local role authenticated;

do $$
declare
  i integer;
begin
  perform pg_temp.act_as(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select g.code from public.group_invite(pg_temp.t('usuals')) g), true);
  foreach i in array array[2, 3, 5, 6] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.code'));
  end loop;

  perform pg_temp.act_as(4);
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_code',
    (select g.code from public.group_invite(pg_temp.t('book_club')) g), true);
  foreach i in array array[3, 7] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.book_code'));
  end loop;
  perform pg_temp.act_as(4);
  perform set_config('test.readers',
    public.create_circle(pg_temp.t('book_club'), 'Readers', array[pg_temp.p(3)])::text, true);

  -- Sam names himself too, and pads the name: both are fine.
  perform pg_temp.act_as(1);
  perform set_config('test.climbers', public.create_circle(pg_temp.t('usuals'), '  Climbers ',
    array[pg_temp.p(3), pg_temp.p(5), pg_temp.p(1)])::text, true);
  perform set_config('test.trivia', public.create_event(pg_temp.t('usuals'), 'Trivia night',
    event_starts_at => '2030-11-25 19:30 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.bouldering', public.create_event(pg_temp.t('usuals'), 'Bouldering',
    event_starts_at => '2030-11-20 18:00 America/Chicago', event_time_zone => 'America/Chicago',
    secret_santa_on => true, bring_list_on => true,
    event_circle_id => pg_temp.t('climbers'))::text, true);
  perform set_config('test.gym', public.create_event(pg_temp.t('usuals'), 'Gym session',
    event_starts_at => '2030-11-22 07:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_circle_id => pg_temp.t('climbers'))::text, true);
  perform set_config('test.chalk',
    (public.add_slot(pg_temp.t('bouldering'), 'Chalk')).id::text, true);

  perform pg_temp.act_as(3);
  insert into public.rsvps (event_id, user_id, response) values
    (pg_temp.t('bouldering'), pg_temp.p(3), 'going'),
    (pg_temp.t('gym'), pg_temp.p(3), 'going');
  perform public.claim_slot(pg_temp.t('chalk'));
  perform public.send_message(pg_temp.t('bouldering'), gen_random_uuid(), 'Who has a rope?');
  insert into public.ss_participants (event_id, user_id, joined)
  values (pg_temp.t('bouldering'), pg_temp.p(3), true);
  insert into public.ss_wishes (event_id, user_id, note)
  values (pg_temp.t('bouldering'), pg_temp.p(3), 'A chalk bag');
  perform set_config('test.brunch',
    public.create_circle(pg_temp.t('usuals'), 'Brunch', array[pg_temp.p(1)])::text, true);
  perform set_config('test.brunch_day', public.create_event(pg_temp.t('usuals'), 'Brunch day',
    event_starts_on => '2030-11-23', event_time_zone => 'America/Chicago',
    event_circle_id => pg_temp.t('brunch'))::text, true);

  perform pg_temp.act_as(5);
  insert into public.rsvps (event_id, user_id, response)
  values (pg_temp.t('bouldering'), pg_temp.p(5), 'maybe');
  insert into public.ss_participants (event_id, user_id, joined)
  values (pg_temp.t('bouldering'), pg_temp.p(5), true);

  perform pg_temp.act_as(1);
  insert into public.ss_participants (event_id, user_id, joined)
  values (pg_temp.t('bouldering'), pg_temp.p(1), true);
  perform set_config('test.passes', (public.add_expense(gen_random_uuid(), pg_temp.t('bouldering'),
    3000, 'Day passes', array[pg_temp.p(1), pg_temp.p(3), pg_temp.p(5)])).id::text, true);
  update public.events set place_name = 'Granite Arch' where id = pg_temp.t('bouldering');
end $$;

-- Rows nobody should be able to make, written as the owner.
reset role;
insert into public.rsvps (event_id, user_id, response)
values (pg_temp.t('gym'), pg_temp.p(2), 'going');
insert into public.ss_participants (event_id, user_id, joined)
values (pg_temp.t('bouldering'), pg_temp.p(2), true);
insert into public.date_poll_options (event_id, starts_on)
values (pg_temp.t('bouldering'), '2030-11-21');
set local role authenticated;

do $$ begin
  perform pg_temp.act_as(1);
  perform public.cancel_event(pg_temp.t('gym'));
  perform public.draw_secret_santa(pg_temp.t('bouldering'));
end $$;


-- The circle, read by each kind of person -------------------------------------

select is((select rowsecurity from pg_tables where schemaname = 'public' and tablename = 'circles')
          and (select rowsecurity from pg_tables where schemaname = 'public' and tablename = 'circle_members'),
  true, 'row-level security is on for circles and circle_members');

select pg_temp.act_as(3);
select results_eq(
  $$ select name, creator_id from public.circles where id = pg_temp.t('climbers') $$,
  $$ values ('Climbers'::text, pg_temp.p(1)) $$,
  'Alex, in Climbers, reads it: the name trimmed, Sam its creator');
select results_eq(
  $$ select user_id from public.circle_members where circle_id = pg_temp.t('climbers') order by added_at $$,
  $$ values (pg_temp.p(1)), (pg_temp.p(3)), (pg_temp.p(5)) $$,
  'and who is in it: Sam first, then Alex and Casey in the order given');

select pg_temp.act_as(2);
select is((select count(*)::int from public.circles where id = pg_temp.t('climbers')), 0,
  'Jordan, in The Usuals but not Climbers, reads no circles row');
select is((select count(*)::int from public.circle_members where circle_id = pg_temp.t('climbers')), 0,
  'nor who is in it');
select is((select count(*)::int from public.group_circles(pg_temp.t('usuals'))), 0,
  'and group_circles shows him none');

select pg_temp.act_as(4);
select is((select count(*)::int from public.circles where group_id = pg_temp.t('usuals')), 0,
  'Riley, outside The Usuals, reads none of its circles');
select is((select count(*)::int from public.circle_members where circle_id = pg_temp.t('climbers')), 0,
  'nor their people');
select throws_ok($$ select * from public.group_circles(pg_temp.t('usuals')) $$,
  'RD006', 'not_a_member', 'and group_circles for The Usuals is refused');

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select * from public.circles $$, '42501', null,
  'signed out can''t read circles');
select throws_ok($$ select * from public.circle_members $$, '42501', null,
  'or circle_members');
select throws_ok($$ select * from public.group_circles(pg_temp.t('usuals')) $$, '42501', null,
  'or run group_circles');
set local role authenticated;

select pg_temp.act_as(1);
select results_eq(
  $$ select name, creator_id, member_count, member_ids from public.group_circles(pg_temp.t('usuals')) $$,
  $$ values ('Climbers'::text, pg_temp.p(1), 3, array[pg_temp.p(1), pg_temp.p(3), pg_temp.p(5)]),
            ('Brunch'::text, pg_temp.p(3), 2, array[pg_temp.p(3), pg_temp.p(1)]) $$,
  'Sam''s group_circles: both his circles, oldest first, people oldest first');


-- A circle's event, read by the member and by the rest ---------------------------

select pg_temp.act_as(3);
select is((select count(*)::int from public.events where id = any (pg_temp.circle_events())), 3,
  'Alex reads all three circle events');
select is((select count(*)::int from public.rsvps where event_id = pg_temp.t('bouldering')), 3,
  'and Bouldering''s replies: Alex''s, Casey''s and Sam''s Going as its host');
select is((select count(*)::int from public.slots where event_id = pg_temp.t('bouldering')), 1,
  'its bring list');
select is((select count(*)::int from public.expenses where event_id = pg_temp.t('bouldering')), 1,
  'its cost');

select pg_temp.act_as(2);
select is((select count(*)::int from public.events where id = pg_temp.t('trivia')), 1,
  'Jordan reads the whole group''s Trivia night');
select is((select count(*)::int from public.events where id = any (pg_temp.circle_events())), 0,
  'but no circle event: events');
select is((select count(*)::int from public.rsvps where event_id = any (pg_temp.circle_events())), 0,
  'rsvps, not even his own stale one');
select is((select count(*)::int from public.event_messages where event_id = any (pg_temp.circle_events())), 0,
  'event_messages');
select is((select count(*)::int from public.slots where event_id = any (pg_temp.circle_events())), 0,
  'slots');
select is((select count(*)::int from public.expenses where event_id = any (pg_temp.circle_events())), 0,
  'expenses');
select is((select count(*)::int from public.expense_shares where expense_id = pg_temp.t('passes')), 0,
  'expense_shares');
select is((select count(*)::int from public.secret_santa where event_id = any (pg_temp.circle_events())), 0,
  'secret_santa');
select is((select count(*)::int from public.ss_participants where event_id = any (pg_temp.circle_events())), 0,
  'ss_participants, not even his own stale one');
select is((select count(*)::int from public.ss_wishes where event_id = any (pg_temp.circle_events())), 0,
  'ss_wishes');
select is((select count(*)::int from public.date_poll_options where event_id = any (pg_temp.circle_events())), 0,
  'date_poll_options');
select is((select count(*)::int from public.reminders where event_id = any (pg_temp.circle_events())), 0,
  'reminders');
select is((select count(*)::int from public.notifications where event_id = any (pg_temp.circle_events())), 0,
  'notifications');

select throws_ok(
  format($$ insert into public.rsvps (event_id, user_id, response) values (%L, %L, 'going') $$,
         pg_temp.t('bouldering'), pg_temp.p(2)),
  '42501', null, 'Jordan can''t reply to Bouldering');
select throws_ok(
  format($$ insert into public.ss_participants (event_id, user_id, joined) values (%L, %L, true) $$,
         pg_temp.t('bouldering'), pg_temp.p(2)),
  '42501', null, 'or join its Secret Santa');
select throws_ok(
  format($$ insert into public.ss_wishes (event_id, user_id, note) values (%L, %L, 'Socks') $$,
         pg_temp.t('bouldering'), pg_temp.p(2)),
  '42501', null, 'or write a wish list for it');
select throws_ok($$ select public.send_message(pg_temp.t('bouldering'), gen_random_uuid(), 'Hi') $$,
  'RD007', 'event_not_found', 'or post in its chat');
select throws_ok($$ select public.add_slot(pg_temp.t('bouldering'), 'Rope') $$,
  'RD007', 'event_not_found', 'or add to its bring list');
select throws_ok($$ select public.claim_slot(pg_temp.t('chalk')) $$,
  'RD040', 'slot_not_found', 'or touch its slot');
select throws_ok(
  $$ select public.add_expense(gen_random_uuid(), pg_temp.t('bouldering'), 1000, 'Gas',
                               array[pg_temp.p(1), pg_temp.p(2)]) $$,
  'RD007', 'event_not_found', 'or add a cost to it');
select throws_ok($$ select * from public.expense_people(pg_temp.t('passes')) $$,
  'RD031', 'expense_not_found', 'or list its cost''s people');

select results_eq(
  $$ select next_event_id, waiting_count from public.my_groups() where group_id = pg_temp.t('usuals') $$,
  $$ values (pg_temp.t('trivia'), 1) $$,
  'my_groups: Jordan''s next event is Trivia night, and only it is waiting on him');
select pg_temp.act_as(1);
select is(
  (select next_event_id from public.my_groups() where group_id = pg_temp.t('usuals')),
  pg_temp.t('bouldering'), 'while Sam''s is Bouldering, sooner');

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
set local request.headers to '{"x-forwarded-for": "203.0.113.9"}';
select is(
  (select next_event_title from public.invite_preview(current_setting('test.code'))),
  'Trivia night', 'invite_preview shows Trivia night, never a circle''s event');
set local role authenticated;


-- Who was told, and who has reminders (read as the owner) --------------------------

reset role;
select is(
  (select count(*)::int from public.notifications
    where user_id in (pg_temp.p(2), pg_temp.p(6)) and event_id = any (pg_temp.circle_events())),
  0, 'Jordan and Morgan got no row when the circle events were made, changed, cancelled or chatted in');
select results_eq(
  $$ select kind from public.notifications
      where user_id = pg_temp.p(3) and event_id = any (pg_temp.circle_events())
      order by kind, event_id $$,
  $$ values ('event_cancelled'::text), ('event_changed'), ('event_new'), ('event_new'), ('expense_new'),
            ('santa_drawn') $$,
  'while Alex was told of each new one he didn''t make, the move, the cancel, the cost and the draw');
select results_eq(
  $$ select user_id, kind from public.notifications
      where event_id = pg_temp.t('bouldering') and kind in ('chat_message', 'event_changed')
      order by kind, user_id $$,
  $$ values (pg_temp.p(1), 'chat_message'::text), (pg_temp.p(5), 'chat_message'),
            (pg_temp.p(3), 'event_changed'), (pg_temp.p(5), 'event_changed') $$,
  'Alex''s chat line reached Sam and Casey, the move reached the two who replied');
select is(
  (select count(*)::int from public.reminders
    where user_id in (pg_temp.p(2), pg_temp.p(6)) and event_id = any (pg_temp.circle_events())),
  0, 'Jordan and Morgan have no reminders for them');
select ok(
  (select count(*) from public.reminders
    where user_id = pg_temp.p(3) and event_id = pg_temp.t('bouldering')) > 0,
  'Alex has Bouldering''s');
select ok(
  not (public.calendar_feed((select ics_token from public.profiles where id = pg_temp.p(2))) -> 'events'
       @> pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object('id', pg_temp.t('bouldering'))))
  and (public.calendar_feed((select ics_token from public.profiles where id = pg_temp.p(2))) -> 'events'
       @> pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object('id', pg_temp.t('trivia')))),
  'Jordan''s calendar feed has Trivia night and not Bouldering');
select ok(
  public.calendar_feed((select ics_token from public.profiles where id = pg_temp.p(3))) -> 'events'
    @> pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object('id', pg_temp.t('bouldering'))),
  'Alex''s has Bouldering');


-- Secret Santa draws from the circle only; each match read only by its giver ----------

select results_eq(
  $$ select giver from public.ss_assignments where event_id = pg_temp.t('bouldering') order by giver $$,
  $$ values (pg_temp.p(1)), (pg_temp.p(3)), (pg_temp.p(5)) $$,
  'the draw took Sam, Alex and Casey, not Jordan''s stale "in"');
select is(
  (select count(*)::int from public.ss_assignments
    where event_id = pg_temp.t('bouldering') and receiver = pg_temp.p(2)),
  0, 'and nobody drew Jordan');
set local role authenticated;
select results_eq(
  $$ select n, s.others, s.own from generate_series(1, 7) n
       cross join lateral pg_temp.assignments_seen(n) s order by n $$,
  $$ values (1, 0, 1), (2, 0, 0), (3, 0, 1), (4, 0, 0), (5, 0, 1), (6, 0, 0), (7, 0, 0) $$,
  'read as each of the seven: only a giver reads a match, their own, the host Sam included');


-- create_event and the circle it is for ---------------------------------------------

select pg_temp.act_as(2);
select throws_ok(
  $$ select public.create_event(pg_temp.t('usuals'), 'Crag day', event_starts_on => '2030-12-01',
                                event_circle_id => pg_temp.t('climbers')) $$,
  'RD049', 'circle_not_found', 'Jordan can''t make an event for Climbers, which he isn''t in');
select throws_ok(
  format($$ insert into public.events (group_id, creator_id, title, starts_on, circle_id)
            values (%L, %L, 'Crag day', '2030-12-01', %L) $$,
         pg_temp.t('usuals'), pg_temp.p(2), pg_temp.t('climbers')),
  '42501', null, 'not even straight into the table');
select pg_temp.act_as(3);
select throws_ok(
  $$ select public.create_event(pg_temp.t('usuals'), 'Reading', event_starts_on => '2030-12-01',
                                event_circle_id => pg_temp.t('readers')) $$,
  'RD049', 'circle_not_found', 'Alex can''t make a Usuals event for Readers, another group''s circle he is in');
select pg_temp.act_as(1);
select throws_ok(
  $$ select public.create_event(pg_temp.t('usuals'), 'Nowhere', event_starts_on => '2030-12-01',
                                event_circle_id => gen_random_uuid()) $$,
  'RD049', 'circle_not_found', 'nobody can make one for a circle that doesn''t exist');
select throws_ok(
  format($$ update public.events set circle_id = null where id = %L $$, pg_temp.t('bouldering')),
  '42501', null, 'the host can''t change who Bouldering is for');
reset role;
select throws_ok(
  format($$ update public.events set circle_id = null where id = %L $$, pg_temp.t('bouldering')),
  '42501', 'circle_id cannot change', 'nor can anyone, the owner included');
select throws_ok(
  format($$ insert into public.events (group_id, creator_id, title, starts_on, circle_id)
            values (%L, %L, 'Mixed up', '2030-12-01', %L) $$,
         pg_temp.t('book_club'), pg_temp.p(4), pg_temp.t('climbers')),
  'RD049', 'circle_not_found', 'and an event''s circle is always in the event''s group');
set local role authenticated;


-- Making, editing and deleting circles ----------------------------------------------

select pg_temp.act_as(1);
select throws_ok($$ select public.create_circle(pg_temp.t('usuals'), 'Solo', array[pg_temp.p(1)]) $$,
  'RD050', 'circle_needs_people', 'a circle needs someone besides the one starting it');
select throws_ok($$ select public.create_circle(pg_temp.t('usuals'), 'Mixed', array[pg_temp.p(4)]) $$,
  'RD023', 'member_not_found', 'and only people in the group');
select throws_ok($$ select public.create_circle(pg_temp.t('usuals'), ' ', array[pg_temp.p(2)]) $$,
  '23514', null, 'and a name');
select pg_temp.act_as(4);
select throws_ok($$ select public.create_circle(pg_temp.t('usuals'), 'Outsiders', array[pg_temp.p(1)]) $$,
  'RD006', 'not_a_member', 'someone outside the group can''t start one in it');

select pg_temp.act_as(3);
select throws_ok(
  $$ select public.update_circle(pg_temp.t('climbers'), 'Alex''s now', array[pg_temp.p(3)]) $$,
  'RD051', 'not_circle_creator', 'Alex, in Climbers, can''t edit it');
select throws_ok($$ select public.delete_circle(pg_temp.t('climbers')) $$,
  'RD051', 'not_circle_creator', 'or delete it');
select pg_temp.act_as(2);
select throws_ok(
  $$ select public.update_circle(pg_temp.t('climbers'), 'Mine', array[pg_temp.p(2)]) $$,
  'RD049', 'circle_not_found', 'and Jordan, outside it, can''t find it to edit');
select pg_temp.act_as(1);
select throws_ok($$ select public.delete_circle(pg_temp.t('brunch')) $$,
  'RD051', 'not_circle_creator', 'Sam can''t delete Alex''s Brunch');

select pg_temp.act_as(3);
select lives_ok($$ select public.delete_circle(pg_temp.t('brunch')) $$, 'Alex deletes Brunch');
select throws_ok(
  $$ select public.create_event(pg_temp.t('usuals'), 'Brunch again', event_starts_on => '2030-12-07',
                                event_circle_id => pg_temp.t('brunch')) $$,
  'RD049', 'circle_not_found', 'and nobody makes an event for a deleted circle');
select pg_temp.act_as(1);
select is(
  (select array_agg(name order by name) from public.group_circles(pg_temp.t('usuals'))),
  array['Climbers'], 'a deleted circle drops out of group_circles');
select is((select count(*)::int from public.events where id = pg_temp.t('brunch_day')), 1,
  'but Sam, still in it, reads Brunch day');
select pg_temp.act_as(2);
select is((select count(*)::int from public.events where id = pg_temp.t('brunch_day')), 0,
  'and Jordan still doesn''t');


-- Costs on a circle's event ------------------------------------------------------------

select pg_temp.act_as(1);
select throws_ok(
  $$ select public.add_expense(gen_random_uuid(), pg_temp.t('bouldering'), 2000, 'Rope',
                               array[pg_temp.p(1), pg_temp.p(2)]) $$,
  'RD048', 'not_in_circle', 'a cost on Bouldering can''t split with Jordan');
select throws_ok(
  $$ select public.update_expense(pg_temp.t('passes'), pg_temp.t('bouldering'), 3000, 'Day passes',
                                  array[pg_temp.p(1), pg_temp.p(3), pg_temp.p(5), pg_temp.p(2)]) $$,
  'RD048', 'not_in_circle', 'nor be changed to take him in');

-- Sam takes Casey out of Climbers.
select lives_ok(
  $$ select public.update_circle(pg_temp.t('climbers'), 'Climbers', array[pg_temp.p(3)]) $$,
  'Sam takes Casey out of Climbers');
select pg_temp.act_as(5);
select is((select count(*)::int from public.events where id = pg_temp.t('bouldering')), 0,
  'Casey stops seeing Bouldering');
select is((select count(*)::int from public.expenses where id = pg_temp.t('passes')), 0,
  'and its cost');
select is((select count(*)::int from public.notifications where event_id = pg_temp.t('bouldering')), 0,
  'and her bell rows about it');
select results_eq(
  $$ select i_owe_cents from public.money_balances(pg_temp.t('usuals')) where person_id = pg_temp.p(1) $$,
  $$ values (1000::bigint) $$,
  'but still sees the 10 dollars she owes Sam in money_balances');
select results_eq(
  $$ select expense_id, share_cents, direction from public.balance_items(pg_temp.p(1), pg_temp.t('usuals')) $$,
  $$ values (pg_temp.t('passes'), 1000, 'i_owe'::text) $$,
  'and in balance_items');
select lives_ok($$ select public.mark_paid(pg_temp.p(1), 'i_owe', pg_temp.t('usuals')) $$,
  'and settles it');
reset role;
select ok(
  (select paid_at is not null from public.expense_shares
    where expense_id = pg_temp.t('passes') and user_id = pg_temp.p(5)),
  'her share is paid');
select is(
  (select count(*)::int from public.rsvps where event_id = pg_temp.t('bouldering') and user_id = pg_temp.p(5))
  + (select count(*)::int from public.reminders where event_id = pg_temp.t('bouldering') and user_id = pg_temp.p(5)),
  0, 'her reply and her reminders for Bouldering are gone');
set local role authenticated;


-- Leaving the group --------------------------------------------------------------------

select pg_temp.act_as(2);
select set_config('test.hikers',
  public.create_circle(pg_temp.t('usuals'), 'Hikers', array[pg_temp.p(6), pg_temp.p(3)])::text, true);
select lives_ok($$ select public.leave_group(pg_temp.t('usuals')) $$, 'Jordan, who started Hikers, leaves the group');
reset role;
select results_eq(
  $$ select c.creator_id, array_agg(cm.user_id order by cm.added_at), c.deleted_at is null
       from public.circles c join public.circle_members cm on cm.circle_id = c.id
      where c.id = pg_temp.t('hikers') group by c.id $$,
  $$ values (pg_temp.p(6), array[pg_temp.p(6), pg_temp.p(3)], true) $$,
  'he is out of Hikers, and Morgan, in it longest, takes it over');
set local role authenticated;

select pg_temp.act_as(1);
select set_config('test.code2',
  (select g.code from public.group_invite(pg_temp.t('usuals')) g), true);
select pg_temp.act_as(2);
select lives_ok($$ select public.join_group(current_setting('test.code2')) $$, 'Jordan comes back');
select is((select count(*)::int from public.group_circles(pg_temp.t('usuals'))), 0,
  'and is in no circle: coming back restores none');

select pg_temp.act_as(6);
select lives_ok($$ select public.leave_group(pg_temp.t('usuals')) $$, 'Morgan leaves too');
select pg_temp.act_as(3);
select results_eq(
  $$ select creator_id, member_ids from public.group_circles(pg_temp.t('usuals')) where id = pg_temp.t('hikers') $$,
  $$ values (pg_temp.p(3), array[pg_temp.p(3)]) $$,
  'Alex, the last in Hikers, is its creator now');
select lives_ok($$ select public.leave_group(pg_temp.t('usuals')) $$, 'Alex leaves');
reset role;
select results_eq(
  $$ select c.deleted_at is not null,
            (select count(*)::int from public.circle_members cm where cm.circle_id = c.id)
       from public.circles c where c.id = pg_temp.t('hikers') $$,
  $$ values (true, 0) $$,
  'Hikers, left with nobody, is deleted');
select results_eq(
  $$ select c.creator_id, c.deleted_at is null,
            (select array_agg(cm.user_id) from public.circle_members cm where cm.circle_id = c.id)
       from public.circles c where c.id = pg_temp.t('climbers') $$,
  $$ values (pg_temp.p(1), true, array[pg_temp.p(1)]) $$,
  'and Alex is out of Climbers too, which stays Sam''s');

select * from finish();
rollback;
