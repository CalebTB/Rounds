-- The test people's cases (Sprint 16), for the local stack only.
--
-- Loaded by scripts/seed_cases.sh after `supabase db reset --local`, on top of
-- seed.sql's seven accounts. Kept out of seed.sql (and out of config.toml's
-- [db.seed]) because every supabase/tests file builds its own people and
-- groups on a plain seed. Nothing here is ever loaded on the live project.
--
--   Casey   brand new: no profile
--   Riley   a profile, no group
--   Taylor  alone in a group: Book Club
--   Jordan  one group, a few events: Roommates (Jordan's), with Sam
--   Alex    two groups: The Usuals and Work Friends (Alex's)
--   Morgan  a profile, no group, and an unused live invite to The Usuals
--   Sam     three groups: owns The Usuals (two years of weekly-ish events,
--           RSVPs, costs and a date poll), and is in Work Friends and
--           Roommates
--
-- With seven people and these cases, The Usuals' active crew is Sam and Alex:
-- everyone else's case keeps them out of it.
--
-- Run in one transaction (seed_cases.sh uses psql --single-transaction; the
-- cases test includes it inside its own), so it all loads or none of it.
-- It expects a fresh reset and refuses to run twice. Server functions run as each person by setting
-- request.jwt.claims, as the app's calls would; history (past events and
-- their RSVPs) is written straight to the tables, with no caller, so the
-- write limits don't count it.

do $$ begin
  if exists (select 1 from public.profiles) then
    raise exception 'cases.sql expects a fresh `supabase db reset --local`: profiles already exist';
  end if;
end $$;

create function pg_temp.act_as(n integer)
returns void
language sql
as $$
  select set_config('request.jwt.claims', format(
    '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(n::text, 12, '0')), true);
$$;

create function pg_temp.person(n integer)
returns uuid
language sql
immutable
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

-- Profiles: everyone but Casey ---------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day, created_at) values
  (pg_temp.person(1), 'Sam',    3, 14, now() - interval '2 years'),
  (pg_temp.person(2), 'Jordan', 7,  2, now() - interval '8 months'),
  (pg_temp.person(3), 'Alex',  11, 30, now() - interval '2 years'),
  (pg_temp.person(4), 'Riley',  1,  9, now() - interval '3 days'),
  (pg_temp.person(6), 'Morgan', 12, 25, now() - interval '1 day'),
  (pg_temp.person(7), 'Taylor', 5, 21, now() - interval '5 months');

-- Groups ----------------------------------------------------------------------------------------

do $$
declare
  usuals uuid;
  work uuid;
  roommates uuid;
  book_club uuid;
  usuals_code text;
  work_code text;
  roommates_code text;
begin
  -- Each owner starts their group and gets its code.
  perform pg_temp.act_as(1);
  usuals := public.start_group('The Usuals');
  select i.code into usuals_code from public.group_invite(usuals) i;
  perform pg_temp.act_as(3);
  work := public.start_group('Work Friends');
  select i.code into work_code from public.group_invite(work) i;
  perform pg_temp.act_as(2);
  roommates := public.start_group('Roommates');
  select i.code into roommates_code from public.group_invite(roommates) i;
  perform pg_temp.act_as(7);
  book_club := public.start_group('Book Club');

  -- Members join with each group's code, as the app does.
  perform pg_temp.act_as(3);
  perform public.join_group(usuals_code);
  perform pg_temp.act_as(1);
  perform public.join_group(work_code);
  perform public.join_group(roommates_code);

  perform set_config('cases.usuals', usuals::text, true);
  perform set_config('cases.work', work::text, true);
  perform set_config('cases.roommates', roommates::text, true);
  perform set_config('cases.book_club', book_club::text, true);
end $$;

do $$ begin perform set_config('request.jwt.claims', '', true); end $$;

-- When each group began and each person joined: The Usuals two years ago.
update public.groups g set created_at = x.made
  from (values
    (current_setting('cases.usuals')::uuid,    now() - interval '2 years'),
    (current_setting('cases.work')::uuid,      now() - interval '14 months'),
    (current_setting('cases.roommates')::uuid, now() - interval '8 months'),
    (current_setting('cases.book_club')::uuid, now() - interval '5 months')
  ) x(id, made)
 where g.id = x.id;

update public.memberships m set joined_at = x.joined
  from (values
    (current_setting('cases.usuals')::uuid,    pg_temp.person(1), now() - interval '2 years'),
    (current_setting('cases.usuals')::uuid,    pg_temp.person(3), now() - interval '23 months'),
    (current_setting('cases.work')::uuid,      pg_temp.person(3), now() - interval '14 months'),
    (current_setting('cases.work')::uuid,      pg_temp.person(1), now() - interval '13 months'),
    (current_setting('cases.roommates')::uuid, pg_temp.person(2), now() - interval '8 months'),
    (current_setting('cases.roommates')::uuid, pg_temp.person(1), now() - interval '8 months' + interval '1 day'),
    (current_setting('cases.book_club')::uuid, pg_temp.person(7), now() - interval '5 months')
  ) x(group_id, user_id, joined)
 where m.group_id = x.group_id and m.user_id = x.user_id;

-- The Usuals' history: a Thursday night every three weeks for two years -------------------------

insert into public.events (group_id, creator_id, title, place_name, starts_at, time_zone, created_at)
select current_setting('cases.usuals')::uuid,
       case when k % 3 = 0 then pg_temp.person(3) else pg_temp.person(1) end,
       (array['Trivia night', 'Taco Tuesday (on a Thursday)', 'Board games', 'Karaoke',
              'Wings and the game', 'Bowling', 'Movie night', 'Pub quiz'])[1 + k % 8],
       (array['The Crown & Anchor', 'Sam''s place', 'Lucky Strike', 'Alex''s place'])[1 + k % 4],
       ((current_date - (k * 21))::timestamp + time '19:30') at time zone 'America/Chicago',
       'America/Chicago',
       ((current_date - (k * 21) - 7)::timestamp + time '12:00') at time zone 'America/Chicago'
  from generate_series(1, 34) k;

insert into public.rsvps (event_id, user_id, response, updated_at)
select e.id, p.user_id,
       case when (abs(hashtext(e.id::text || p.user_id::text)) % 6) = 0 then 'no'
            when (abs(hashtext(e.id::text || p.user_id::text)) % 6) = 1 then 'maybe'
            else 'going' end,
       e.created_at + interval '1 day'
  from public.events e
  cross join (values (pg_temp.person(1)), (pg_temp.person(3))) p(user_id)
 where e.group_id = current_setting('cases.usuals')::uuid;

-- Work Friends' and Roommates' past events.
insert into public.events (group_id, creator_id, title, place_name, starts_at, time_zone, created_at)
values
  (current_setting('cases.work')::uuid, pg_temp.person(3), 'Friday drinks', 'The Rooftop',
   ((current_date - 30)::timestamp + time '17:30') at time zone 'America/Chicago', 'America/Chicago',
   now() - interval '35 days'),
  (current_setting('cases.roommates')::uuid, pg_temp.person(2), 'House meeting', 'The kitchen',
   ((current_date - 12)::timestamp + time '20:00') at time zone 'America/Chicago', 'America/Chicago',
   now() - interval '15 days');

insert into public.rsvps (event_id, user_id, response)
select e.id, p.user_id, 'going'
  from public.events e
  cross join (values (pg_temp.person(1)), (pg_temp.person(2)), (pg_temp.person(3))) p(user_id)
 where e.title in ('Friday drinks', 'House meeting')
   and exists (select 1 from public.memberships m
                where m.group_id = e.group_id and m.user_id = p.user_id and m.left_at is null);

-- What is coming up, made through the app's functions ------------------------------------------

do $$
declare
  usuals constant uuid := current_setting('cases.usuals')::uuid;
  work constant uuid := current_setting('cases.work')::uuid;
  roommates constant uuid := current_setting('cases.roommates')::uuid;
  last_trivia uuid;
  next_trivia uuid;
  dinner uuid;
  drinks uuid;
  last_meeting uuid;
  cleaning uuid;
begin
  -- The Usuals: next week's trivia, a December swap, and a poll for a trip.
  perform pg_temp.act_as(1);
  next_trivia := public.create_event(usuals, 'Trivia night',
    event_starts_at => ((current_date + 6)::timestamp + time '19:30') at time zone 'America/Chicago',
    event_place_name => 'The Crown & Anchor', event_time_zone => 'America/Chicago',
    bring_list_on => false);
  perform public.create_event(usuals, 'Holiday swap',
    event_starts_on => current_date + 17, event_place_name => 'Sam''s place',
    secret_santa_on => true, event_time_zone => 'America/Chicago', bring_list_on => true);
  perform public.create_poll(usuals, null, 'Cabin weekend',
    array[current_date + 40, current_date + 47, current_date + 54], null, 'America/Chicago',
    'Lake cabin', null, 'Which weekend works?');
  perform pg_temp.act_as(3);
  insert into public.rsvps (event_id, user_id, response) values (next_trivia, auth.uid(), 'going');

  -- Costs in The Usuals, on the two latest past nights: one settled, one owed.
  select e.id into last_trivia from public.events e
   where e.group_id = usuals and e.starts_at < now()
   order by e.starts_at desc limit 1;
  select e.id into dinner from public.events e
   where e.group_id = usuals and e.starts_at < now()
   order by e.starts_at desc offset 1 limit 1;
  perform pg_temp.act_as(1);
  perform public.add_expense(gen_random_uuid(), last_trivia, 4800, 'Pitchers',
    array[pg_temp.person(1), pg_temp.person(3)]);
  perform pg_temp.act_as(3);
  perform public.add_expense(gen_random_uuid(), dinner, 6200, 'Pizza',
    array[pg_temp.person(1), pg_temp.person(3)]);
  perform pg_temp.act_as(1);
  perform public.mark_paid(pg_temp.person(3), 'i_owe', usuals);

  -- Work Friends: Alex paid for drinks; Sam owes his share there.
  perform pg_temp.act_as(3);
  select e.id into drinks from public.events e where e.group_id = work and e.title = 'Friday drinks';
  perform public.add_expense(gen_random_uuid(), drinks, 3600, 'First round',
    array[pg_temp.person(1), pg_temp.person(3)]);
  perform public.create_event(work, 'Team lunch',
    event_starts_at => ((current_date + 3)::timestamp + time '12:00') at time zone 'America/Chicago',
    event_place_name => 'Sushi Ko', event_time_zone => 'America/Chicago', bring_list_on => false);

  -- Roommates: a few events, Jordan's cost for supplies.
  perform pg_temp.act_as(2);
  select e.id into last_meeting from public.events e where e.group_id = roommates and e.title = 'House meeting';
  perform public.add_expense(gen_random_uuid(), last_meeting, 2400, 'Cleaning supplies',
    array[pg_temp.person(1), pg_temp.person(2)]);
  cleaning := public.create_event(roommates, 'Deep clean',
    event_starts_on => current_date + 2, event_place_name => 'Home',
    event_time_zone => 'America/Chicago', bring_list_on => true);
  perform public.add_slot(cleaning, 'Trash bags');
  perform public.create_event(roommates, 'Rent due drinks',
    event_starts_at => ((current_date + 25)::timestamp + time '18:00') at time zone 'America/Chicago',
    event_place_name => 'The corner bar', event_time_zone => 'America/Chicago', bring_list_on => false);

  -- Taylor's Book Club, alone: one meeting on the books.
  perform pg_temp.act_as(7);
  perform public.create_event(current_setting('cases.book_club')::uuid, 'Book Club: chapter 1-10',
    event_starts_at => ((current_date + 9)::timestamp + time '19:00') at time zone 'America/Chicago',
    event_place_name => 'Taylor''s place', event_time_zone => 'America/Chicago', bring_list_on => false);

  -- Morgan's invite: the live code of The Usuals, which Morgan hasn't used.
  perform pg_temp.act_as(1);
  perform set_config('cases.morgan_code',
    (select i.code from public.group_invite(usuals) i), true);
end $$;

do $$ begin perform set_config('request.jwt.claims', '', true); end $$;

-- No pushes for seeded rows, and none for nights long past.
delete from public.notifications n
 using public.events e
 where e.id = n.event_id and e.ends_at < now();
update public.notifications set pushed_at = now() where pushed_at is null;
-- The seeding isn't anyone's writes for the rate limits.
delete from public.rate_counts;

do $$ begin
  raise notice 'Morgan''s invite to The Usuals: %', current_setting('cases.morgan_code');
end $$;
