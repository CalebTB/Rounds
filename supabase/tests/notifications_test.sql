-- Who is told what: event_new, event_changed, event_cancelled and
-- santa_drawn, and what each row's data holds. Nudges and reminders have
-- their own tests.
--
-- The Usuals: Sam (owner, the host throughout), Jordan, Alex, Riley, Casey
-- and Morgan. Morgan leaves before anything happens; Riley leaves partway.
-- Elsewhere: Taylor, alone, in another group.
-- The session's own zone is Tokyo, so nothing leans on it.
-- Done when:
--   "With pushes turned off on the phone, the bell's list still fills."
--   The rows are written whether or not a phone is registered or send-push
--   is reachable: nobody here has a phone, and no Vault secret is set.
--   "Someone who has left the group gets nothing." (new events, changes,
--   cancels)
begin;
create extension if not exists pgtap with schema extensions;
select plan(27);

set local timezone to 'Asia/Tokyo';
select setseed(0.5);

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
do $$ begin perform public.start_group('Elsewhere'); end $$;
reset role;

update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

-- Who got a kind of row about an event.
create function pg_temp.told(kind text, event_id uuid)
returns uuid[]
language sql
as $$
  select coalesce(array_agg(n.user_id order by n.user_id), '{}')
    from public.notifications n
   where n.kind = told.kind and n.event_id = told.event_id
$$;

-- event_new -------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.game', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_at => '2030-01-15 20:00 America/Chicago',
    event_place_name => 'Sam''s', event_address => '12 Elm St',
    event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.picnic', public.create_event(
    current_setting('test.usuals')::uuid, 'Picnic',
    event_starts_on => '2030-06-20', event_time_zone => 'America/Chicago')::text, true);
end $$;
reset role;

select is(
  pg_temp.told('event_new', current_setting('test.game')::uuid),
  array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003',
        '00000000-0000-4000-8000-000000000004', '00000000-0000-4000-8000-000000000005']::uuid[],
  'a new event tells every active member but the host: not Sam, not Morgan who left, not Taylor in another group'
);
select results_eq(
  $$ select actor_id, data from public.notifications
      where kind = 'event_new' and event_id = current_setting('test.game')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid,
             '{"title": "Game night", "starts_at": "2030-01-16T02:00:00Z",
               "time_zone": "America/Chicago", "actor_name": "Sam"}'::jsonb) $$,
  'event_new data: title, the moment in UTC, the zone and the host''s name'
);
select is(
  (select data from public.notifications
    where kind = 'event_new' and event_id = current_setting('test.picnic')::uuid
      and user_id = '00000000-0000-4000-8000-000000000002'),
  '{"title": "Picnic", "starts_on": "2030-06-20", "time_zone": "America/Chicago",
    "actor_name": "Sam"}'::jsonb,
  'a day with no time carries starts_on and no starts_at'
);
select is(
  (select count(*)::int from public.notifications where pushed_at is null),
  8,
  'Done when: the bell''s list fills with nobody''s phone registered and send-push unreachable'
);

-- Replies: Sam going, Jordan going, Alex no, Riley maybe. Casey doesn't reply.
set local role authenticated;
do $$
declare
  reply record;
begin
  for reply in
    select * from (values (1, 'going'), (2, 'going'), (3, 'no'), (4, 'maybe')) as r(n, response)
  loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}',
      lpad(reply.n::text, 12, '0')), true);
    insert into public.rsvps (event_id, user_id, response)
    values (current_setting('test.game')::uuid, auth.uid(), reply.response)
    on conflict (event_id, user_id) do update set response = excluded.response;
  end loop;
end $$;
reset role;

-- event_changed ------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.update_event(current_setting('test.game')::uuid, 'Game night at Sam''s',
    event_starts_at => '2030-01-15 20:00 America/Chicago',
    event_place_name => 'Sam''s', event_address => '12 Elm St',
    event_note => 'Bring a game');
end $$;
reset role;

select is(
  pg_temp.told('event_changed', current_setting('test.game')::uuid),
  '{}'::uuid[],
  'a title and note edit tells nobody'
);

set local role authenticated;
do $$ begin
  perform public.update_event(current_setting('test.game')::uuid, 'Game night at Sam''s',
    event_starts_at => '2030-01-15 19:00 America/Chicago',
    event_place_name => 'Sam''s', event_address => '12 Elm St');
end $$;
reset role;

select is(
  pg_temp.told('event_changed', current_setting('test.game')::uuid),
  array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003',
        '00000000-0000-4000-8000-000000000004']::uuid[],
  'a time change tells everyone who replied, no included: not Sam who made it, not Casey who never replied'
);
select is(
  (select data from public.notifications
    where kind = 'event_changed' and event_id = current_setting('test.game')::uuid
      and user_id = '00000000-0000-4000-8000-000000000003'),
  '{"title": "Game night at Sam''s", "starts_at": "2030-01-16T01:00:00Z",
    "time_zone": "America/Chicago", "actor_name": "Sam", "changed": ["time"]}'::jsonb,
  'event_changed data: the new moment, and changed: time'
);

-- Sam edits from a phone on Eastern time: the same moment, the same place,
-- only the zone update_event saves changes.
delete from public.notifications where kind = 'event_changed';
select set_config('test.reminders_before', (
  select array_agg(id order by id)::text from public.reminders
   where event_id = current_setting('test.game')::uuid), true);
set local role authenticated;
do $$ begin
  perform public.update_event(current_setting('test.game')::uuid, 'Game night at Sam''s',
    event_starts_at => '2030-01-15 19:00 America/Chicago',
    event_place_name => 'Sam''s', event_address => '12 Elm St',
    event_time_zone => 'America/New_York');
end $$;
reset role;

select is(
  pg_temp.told('event_changed', current_setting('test.game')::uuid),
  '{}'::uuid[],
  'a zone-only edit, with the same starts_at, tells nobody: the moment everyone sees hasn''t moved'
);
select results_eq(
  $$ select time_zone,
            (select array_agg(r.id order by r.id)::text from public.reminders r
              where r.event_id = e.id) <> current_setting('test.reminders_before')
       from public.events e where e.id = current_setting('test.game')::uuid $$,
  $$ values ('America/New_York'::text, true) $$,
  'but the zone is saved, and the reminders are rebuilt for it'
);

-- And back to Central, which tells nobody either.
set local role authenticated;
do $$ begin
  perform public.update_event(current_setting('test.game')::uuid, 'Game night at Sam''s',
    event_starts_at => '2030-01-15 19:00 America/Chicago',
    event_place_name => 'Sam''s', event_address => '12 Elm St',
    event_time_zone => 'America/Chicago');
end $$;
reset role;
select is(
  pg_temp.told('event_changed', current_setting('test.game')::uuid),
  '{}'::uuid[],
  'a zone-only edit back to Central tells nobody'
);

delete from public.notifications where kind = 'event_changed';
set local role authenticated;
do $$ begin
  perform public.update_event(current_setting('test.game')::uuid, 'Game night at Sam''s',
    event_starts_at => '2030-01-15 19:00 America/Chicago',
    event_place_name => 'Jordan''s', event_address => '4 Oak Ave');
end $$;
reset role;

select is(
  (select array_agg(distinct data -> 'changed' ->> 0) from public.notifications
    where kind = 'event_changed'),
  array['place'],
  'a new place and address: changed: place'
);

delete from public.notifications where kind = 'event_changed';
set local role authenticated;
do $$ begin
  perform public.update_event(current_setting('test.game')::uuid, 'Game night at Sam''s',
    event_starts_on => '2030-01-16', event_address => '4 Oak Ave');
end $$;
reset role;

select is(
  (select data from public.notifications
    where kind = 'event_changed' and user_id = '00000000-0000-4000-8000-000000000002'),
  '{"title": "Game night at Sam''s", "starts_on": "2030-01-16",
    "time_zone": "America/Chicago", "actor_name": "Sam", "changed": ["time", "place"]}'::jsonb,
  'to a day with no time, and the place name cleared: changed: time and place'
);

delete from public.notifications where kind = 'event_changed';
set local role authenticated;
do $$ begin
  perform public.update_event(current_setting('test.game')::uuid, 'Game night at Sam''s',
    event_starts_on => '2030-01-16', event_address => '4 Oak Ave',
    event_time_zone => 'America/New_York');
end $$;
reset role;

select is(
  pg_temp.told('event_changed', current_setting('test.game')::uuid),
  '{}'::uuid[],
  'a zone-only edit of a day with no time tells nobody either: the day reads the same everywhere'
);

-- Riley leaves; then a change.
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000004';
delete from public.notifications where kind = 'event_changed';
set local role authenticated;
do $$ begin
  perform public.update_event(current_setting('test.game')::uuid, 'Game night at Sam''s',
    event_starts_on => '2030-01-17', event_address => '4 Oak Ave');
end $$;
reset role;

select is(
  pg_temp.told('event_changed', current_setting('test.game')::uuid),
  array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003']::uuid[],
  'Done when: Riley, who replied and then left, is not told of the change'
);

-- event_cancelled ------------------------------------------------------------------------------

delete from public.notifications where kind = 'event_changed';
set local role authenticated;
do $$ begin
  perform public.cancel_event(current_setting('test.game')::uuid);
  perform public.cancel_event(current_setting('test.game')::uuid);
end $$;
reset role;

select is(
  pg_temp.told('event_cancelled', current_setting('test.game')::uuid),
  array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003']::uuid[],
  'a cancel tells everyone who replied and is still in the group, but the host; a second cancel tells nobody again'
);
select is(
  (select data from public.notifications
    where kind = 'event_cancelled' and user_id = '00000000-0000-4000-8000-000000000002'),
  '{"title": "Game night at Sam''s", "starts_on": "2030-01-17",
    "time_zone": "America/New_York", "actor_name": "Sam"}'::jsonb,
  'event_cancelled data: what was cancelled, as it stood, and by whom'
);
select is(
  pg_temp.told('event_changed', current_setting('test.game')::uuid),
  '{}'::uuid[],
  'cancelling is not also a change'
);

-- The next of a repeat ---------------------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform set_config('test.weekly', public.create_event(
    current_setting('test.usuals')::uuid, 'Book swap',
    event_starts_at => '2030-02-01 19:00 America/Chicago', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week', event_repeat_every => 1)::text, true);
end $$;
reset role;

select is(public.make_next_repeats(at => '2030-02-02 06:00+00'), 1,
  'setup: the repeat''s next event is made');
select is(
  (select pg_temp.told('event_new', e.id) from public.events e
    where e.series_id = current_setting('test.weekly')::uuid
      and e.id <> current_setting('test.weekly')::uuid),
  array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003',
        '00000000-0000-4000-8000-000000000005']::uuid[],
  'the next of a repeat tells every active member but its host, as a new event'
);
select is(
  (select actor_id from public.notifications n
     join public.events e on e.id = n.event_id
    where e.series_id = current_setting('test.weekly')::uuid
      and e.id <> current_setting('test.weekly')::uuid
    limit 1),
  '00000000-0000-4000-8000-000000000001'::uuid,
  'with the host as its actor'
);

-- santa_drawn ------------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.swap', public.create_event(
    current_setting('test.usuals')::uuid, 'Holiday swap',
    event_starts_on => '2030-12-19', secret_santa_on => true)::text, true);
  perform set_config('test.small_swap', public.create_event(
    current_setting('test.usuals')::uuid, 'Small swap',
    event_starts_on => '2030-12-20', secret_santa_on => true)::text, true);
end $$;

-- Sam, Jordan and Alex are in; Casey says not this year. In the small swap,
-- only Sam and Jordan.
do $$
declare
  answer record;
begin
  for answer in
    select * from (values (1, true), (2, true), (3, true), (5, false)) as a(n, joined)
  loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}',
      lpad(answer.n::text, 12, '0')), true);
    insert into public.ss_participants (event_id, user_id, joined)
    values (current_setting('test.swap')::uuid, auth.uid(), answer.joined);
    if answer.n in (1, 2) then
      insert into public.ss_participants (event_id, user_id, joined)
      values (current_setting('test.small_swap')::uuid, auth.uid(), true);
    end if;
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin perform public.draw_secret_santa(current_setting('test.swap')::uuid); end $$;
select throws_ok($$ select public.draw_secret_santa(current_setting('test.small_swap')::uuid) $$,
  'RD010', 'too_few_people', 'setup: the small swap''s draw fails');
reset role;

select is(
  pg_temp.told('santa_drawn', current_setting('test.swap')::uuid),
  array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003']::uuid[],
  'names drawn tells everyone who is in but the host: not Casey, who said not this year'
);
select is(
  (select array_agg(distinct k order by k) from public.notifications n,
          jsonb_object_keys(n.data) k
    where n.kind = 'santa_drawn'),
  array['actor_name', 'starts_on', 'time_zone', 'title'],
  'santa_drawn data holds the event and the host''s name, and nothing about who drew whom'
);
select is(
  pg_temp.told('santa_drawn', current_setting('test.small_swap')::uuid),
  '{}'::uuid[],
  'a draw that fails tells nobody'
);

-- Across everything ---------------------------------------------------------------------------------

select is(
  (select count(*)::int from public.notifications where user_id = actor_id),
  0,
  'nobody is ever told of what they did themselves'
);
select is(
  (select count(*)::int from public.notifications
    where user_id = '00000000-0000-4000-8000-000000000006'),
  0,
  'Done when: Morgan, who left first, got nothing at all'
);
select is(
  (select count(*)::int from public.notifications
    where user_id = '00000000-0000-4000-8000-000000000007'),
  0,
  'Taylor, in another group, got nothing at all'
);

select * from finish();
rollback;
