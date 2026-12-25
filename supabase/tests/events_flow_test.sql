-- Sprint 2's Done-when list, as far as the database goes, with all seven test
-- people in one group, as on the phones:
--   "One test person creates the swap as an event with Secret Santa on, and
--    every other test person sees it after a pull down."
--   "An RSVP saves at once ... and can be changed." (rsvps_test.sql has the rest)
--   "Only the person who made the event sees Edit." The app shows Edit when
--    the event's creator_id is the signed-in person; here, everyone reads the
--    same host, and only the host can change the event.
-- A pull down reads the tables again, which is what each step below does.
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17);

-- What each person read, written down as them.
create temp table seen (person text, title text, host uuid, secret_santa_on boolean);
create temp table going_seen (person text, going integer);
create temp table could_edit (person text);
grant select, insert on seen, going_seen, could_edit to authenticated;

set local role authenticated;

-- Sam starts The Usuals, and the other six join with the code.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
do $$
declare
  n integer;
begin
  for n in 2 .. 7 loop
    perform set_config('request.jwt.claims', json_build_object(
      'sub', '00000000-0000-4000-8000-00000000000' || n, 'role', 'authenticated')::text, true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;

-- Sam makes the swap ------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select set_config('test.swap', public.create_event(
       current_setting('test.usuals')::uuid, 'Holiday swap',
       event_starts_at => '2026-12-05 20:00:00-06', event_place_name => 'Sam''s place',
       secret_santa_on => true)::text, true) $$,
  'Sam creates the swap as an event with Secret Santa on'
);

-- Every other test person pulls down ------------------------------------------------------

do $$
declare
  p record;
begin
  for p in select * from (values (2, 'Jordan'), (3, 'Alex'), (4, 'Riley'), (5, 'Casey'),
                                 (6, 'Morgan'), (7, 'Taylor')) as v (n, name) loop
    perform set_config('request.jwt.claims', json_build_object(
      'sub', '00000000-0000-4000-8000-00000000000' || p.n, 'role', 'authenticated')::text, true);
    insert into seen (person, title, host, secret_santa_on)
    select p.name, e.title, e.creator_id,
           exists (select 1 from public.secret_santa s where s.event_id = e.id)
      from public.events e;
  end loop;
end $$;
select results_eq(
  $$ select person, title, host, secret_santa_on from seen order by person $$,
  $$ values
       ('Alex', 'Holiday swap', '00000000-0000-4000-8000-000000000001'::uuid, true),
       ('Casey', 'Holiday swap', '00000000-0000-4000-8000-000000000001'::uuid, true),
       ('Jordan', 'Holiday swap', '00000000-0000-4000-8000-000000000001'::uuid, true),
       ('Morgan', 'Holiday swap', '00000000-0000-4000-8000-000000000001'::uuid, true),
       ('Riley', 'Holiday swap', '00000000-0000-4000-8000-000000000001'::uuid, true),
       ('Taylor', 'Holiday swap', '00000000-0000-4000-8000-000000000001'::uuid, true) $$,
  'Done when: every other test person sees the swap, with Secret Santa on and Sam as its host'
);

-- Everyone answers, and everyone sees every answer ------------------------------------------

do $$
declare
  n integer;
begin
  for n in 1 .. 7 loop
    perform set_config('request.jwt.claims', json_build_object(
      'sub', '00000000-0000-4000-8000-00000000000' || n, 'role', 'authenticated')::text, true);
    insert into public.rsvps (event_id, user_id, response)
    values (current_setting('test.swap')::uuid, auth.uid(),
            case when n % 3 = 0 then 'maybe' else 'going' end)
    on conflict (event_id, user_id) do update set response = excluded.response;
  end loop;
end $$;
select is(
  (select count(*)::int from public.rsvps where event_id = current_setting('test.swap')::uuid),
  7,
  'all seven test people answer the swap'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ update public.rsvps set response = 'going'
      where event_id = current_setting('test.swap')::uuid and user_id = auth.uid() $$,
  'Alex changes his answer from maybe to going'
);

do $$
declare
  p record;
begin
  for p in select * from (values (1, 'Sam'), (2, 'Jordan'), (3, 'Alex'), (4, 'Riley'),
                                 (5, 'Casey'), (6, 'Morgan'), (7, 'Taylor')) as v (n, name) loop
    perform set_config('request.jwt.claims', json_build_object(
      'sub', '00000000-0000-4000-8000-00000000000' || p.n, 'role', 'authenticated')::text, true);
    insert into going_seen (person, going)
    select p.name, count(*)::int from public.rsvps r
     where r.event_id = current_setting('test.swap')::uuid and r.response = 'going';
  end loop;
end $$;
select is(
  (select array_agg(distinct going) from going_seen),
  array[6],
  'after a pull down, each of the seven sees the same six going, Alex''s change included'
);

-- Only the host can change it ------------------------------------------------------------------

do $$
declare
  p record;
begin
  for p in select * from (values (1, 'Sam'), (2, 'Jordan'), (3, 'Alex'), (4, 'Riley'),
                                 (5, 'Casey'), (6, 'Morgan'), (7, 'Taylor')) as v (n, name) loop
    perform set_config('request.jwt.claims', json_build_object(
      'sub', '00000000-0000-4000-8000-00000000000' || p.n, 'role', 'authenticated')::text, true);
    begin
      perform public.update_event(current_setting('test.swap')::uuid, 'Holiday swap',
        event_starts_at => '2026-12-05 20:00:00-06', event_place_name => 'Sam''s place',
        secret_santa_on => true);
      insert into could_edit values (p.name);
    exception
      when sqlstate 'RD007' then
        null;
    end;
  end loop;
end $$;
select results_eq(
  $$ select person from could_edit $$,
  $$ values ('Sam') $$,
  'Done when: of all seven, only Sam, who made the event, can change it'
);

reset role;
select results_eq(
  $$ select title, place_name, starts_at from public.events $$,
  $$ values ('Holiday swap', 'Sam''s place', '2026-12-05 20:00:00-06'::timestamptz) $$,
  'one event, as Sam made it'
);
select results_eq(
  $$ select event_id from public.secret_santa $$,
  $$ values (current_setting('test.swap')::uuid) $$,
  'and its one Secret Santa row'
);

select * from finish();
rollback;
