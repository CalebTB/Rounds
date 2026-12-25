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
--   Jordan  one group, The Usuals, where he has hosted a few events
--   Alex    two groups: The Usuals and Work Friends (Alex's)
--   Morgan  a profile, no group, and an unused live invite to The Usuals
--   Sam     three groups: owns The Usuals (eight people, two years of
--           events, RSVPs, costs and a date poll), and is in Work Friends
--           and Roommates
--
-- Guests (Sprint 17): Sam hosts Game night at mine, a one-off with two web
-- guests (Pat, Kim) and one claimed guest, Jordan.
--
-- Birthday plans (bday-1): Priya's birthday is six days off and her plan in
-- The Usuals is open, three of seven signed (Jordan and Alex not yet); it's
-- Jordan's birthday today, and his card from The Usuals is waiting. Both
-- birthdays move to fit the day the seed runs.
--
-- Wishlists (bday-2): Priya has five wishes; on her plan in The Usuals Sam
-- has claimed the Film camera and Marcus the Cookbook. Sam keeps three of
-- his own.
--
-- Gift chip-in (bday-3): Sam is organising a stand mixer for Priya in her
-- plan, $140 of $220 in from five (Sam, Marcus, Dana, Leo, Nina); Jordan and
-- Alex haven't chipped in. Sam has pay links (Venmo, Cash App, Zelle), so
-- Chip in shows them. Its link is Priya's Stand mixer wish's, so that wish
-- reads "The group's chip-in" on her wishlist (Part C).
--
-- Circles (Sprint 16.5): Sam started Climbers in The Usuals with Alex and
-- Priya, and made Climbing gym, coming up, just for them. Jordan, also in
-- The Usuals, is in no circle and doesn't see Climbing gym.
--
-- Rounds+ (plus-1): no group starts with a pass. The test switch is on
-- (app_config's plus_test_switch), so set_test_plus can turn a test pass on,
-- into its grace days, lapsed or off for any group a person is in.
--
-- The crew: five more people who exist only to fill groups: Priya, Marcus,
-- Dana, Leo and Nina, ids 00000000-0000-4000-8000-000000000201 to ...205.
-- Each is an auth user with a profile, but no password and no sign-in
-- identity, so nobody can sign in as them, and they are never in the app's
-- "Sign in as" list of seven. Nina owns Roommates.
--
-- Run in one transaction (seed_cases.sh uses psql --single-transaction; the
-- cases test includes it inside its own), so it all loads or none of it. It
-- expects a fresh reset and refuses to run twice. Server functions run as
-- each person by setting request.jwt.claims, as the app's calls would;
-- history (past events and their RSVPs) is written straight to the tables,
-- with no caller, so the write limits don't count it.

do $$ begin
  if exists (select 1 from public.profiles)
     or exists (select 1 from auth.users u where u.id::text like '00000000-0000-4000-8000-0000000002__')
  then
    raise exception 'cases.sql expects a fresh `supabase db reset --local`: people already exist';
  end if;
end $$;

-- The Rounds+ test switch: on for the local stack only (plus-1, Builds 8).
update public.app_config set value = 'true' where key = 'plus_test_switch';

create function pg_temp.person(n integer)
returns uuid
language sql
immutable
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

create function pg_temp.act_as(n integer)
returns void
language sql
as $$
  select set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.person(n)), true);
$$;

-- The crew's accounts: no password, no identity, so no sign-in ----------------------------

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, email_change, email_change_token_new, recovery_token
)
select '00000000-0000-0000-0000-000000000000', pg_temp.person(n), 'authenticated', 'authenticated',
       'crew-' || lower(first_name) || '@example.test', null, now(),
       '{"provider": "email", "providers": ["email"]}'::jsonb,
       jsonb_build_object('first_name', first_name), now(), now(),
       '', '', '', ''
  from (values (201, 'Priya'), (202, 'Marcus'), (203, 'Dana'), (204, 'Leo'), (205, 'Nina'))
       crew(n, first_name);

-- Profiles: everyone but Casey ---------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day, created_at) values
  (pg_temp.person(1),   'Sam',     3, 14, now() - interval '2 years'),
  (pg_temp.person(2),   'Jordan',  7,  2, now() - interval '8 months'),
  (pg_temp.person(3),   'Alex',   11, 30, now() - interval '2 years'),
  (pg_temp.person(4),   'Riley',   1,  9, now() - interval '3 days'),
  (pg_temp.person(6),   'Morgan', 12, 25, now() - interval '1 day'),
  (pg_temp.person(7),   'Taylor',  5, 21, now() - interval '5 months'),
  (pg_temp.person(201), 'Priya',   4, 17, now() - interval '22 months'),
  (pg_temp.person(202), 'Marcus',  9,  3, now() - interval '20 months'),
  (pg_temp.person(203), 'Dana',    2, 11, now() - interval '18 months'),
  (pg_temp.person(204), 'Leo',     8, 26, now() - interval '14 months'),
  (pg_temp.person(205), 'Nina',   10,  5, now() - interval '12 months');

-- Groups, and who joins which ------------------------------------------------------------------

do $$
declare
  usuals uuid;
  work uuid;
  roommates uuid;
  book_club uuid;
  usuals_code text;
  work_code text;
  roommates_code text;
  n integer;
begin
  -- Each owner starts their group and gets its code.
  perform pg_temp.act_as(1);
  usuals := public.start_group('The Usuals');
  select i.code into usuals_code from public.group_invite(usuals) i;
  perform pg_temp.act_as(3);
  work := public.start_group('Work Friends');
  select i.code into work_code from public.group_invite(work) i;
  perform pg_temp.act_as(205);
  roommates := public.start_group('Roommates');
  select i.code into roommates_code from public.group_invite(roommates) i;
  perform pg_temp.act_as(7);
  book_club := public.start_group('Book Club');

  -- Everyone else joins with the group's code, as the app does.
  foreach n in array array[3, 201, 202, 203, 204, 205, 2] loop
    perform pg_temp.act_as(n);
    perform public.join_group(usuals_code);
  end loop;
  foreach n in array array[1, 203, 204] loop
    perform pg_temp.act_as(n);
    perform public.join_group(work_code);
  end loop;
  foreach n in array array[1, 202] loop
    perform pg_temp.act_as(n);
    perform public.join_group(roommates_code);
  end loop;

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

update public.memberships m set joined_at = now() - x.ago
  from (values
    ('cases.usuals',    1,   interval '2 years'),
    ('cases.usuals',    3,   interval '23 months'),
    ('cases.usuals',    201, interval '22 months'),
    ('cases.usuals',    202, interval '20 months'),
    ('cases.usuals',    203, interval '18 months'),
    ('cases.usuals',    204, interval '14 months'),
    ('cases.usuals',    205, interval '12 months'),
    ('cases.usuals',    2,   interval '8 months'),
    ('cases.work',      3,   interval '14 months'),
    ('cases.work',      1,   interval '13 months'),
    ('cases.work',      203, interval '13 months'),
    ('cases.work',      204, interval '12 months'),
    ('cases.roommates', 205, interval '8 months'),
    ('cases.roommates', 1,   interval '8 months' - interval '1 day'),
    ('cases.roommates', 202, interval '7 months'),
    ('cases.book_club', 7,   interval '5 months')
  ) x(setting, n, ago)
 where m.group_id = current_setting(x.setting)::uuid
   and m.user_id = pg_temp.person(x.n);

-- History: past events, answered by whoever was in the group then ------------------------------

-- The Usuals: a night every three weeks for two years. Jordan, in it for
-- eight months, hosted two of them; Alex every third.
insert into public.events (group_id, creator_id, title, place_name, starts_at, time_zone, created_at)
select current_setting('cases.usuals')::uuid,
       case when k in (2, 7) then pg_temp.person(2)
            when k % 3 = 0 then pg_temp.person(3)
            else pg_temp.person(1) end,
       case when k in (2, 7) then (array['Jordan''s game night', 'Jordan''s chili cook-off'])[1 + k / 5]
            else (array['Trivia night', 'Board games', 'Karaoke', 'Wings and the game',
                        'Bowling', 'Movie night', 'Pub quiz', 'Taco night'])[1 + k % 8] end,
       (array['The Crown & Anchor', 'Sam''s place', 'Lucky Strike', 'Alex''s place'])[1 + k % 4],
       ((current_date - (k * 21))::timestamp + time '19:30') at time zone 'America/Chicago',
       'America/Chicago',
       ((current_date - (k * 21) - 7)::timestamp + time '12:00') at time zone 'America/Chicago'
  from generate_series(1, 34) k;

-- Work Friends and Roommates: a few each.
insert into public.events (group_id, creator_id, title, place_name, starts_at, time_zone, created_at)
select current_setting(x.setting)::uuid, pg_temp.person(x.host), x.title, x.place,
       ((current_date - x.days_ago)::timestamp + x.at) at time zone 'America/Chicago',
       'America/Chicago',
       now() - make_interval(days => x.days_ago + 5)
  from (values
    ('cases.work',      3,   'Friday drinks',  'The Rooftop',   30,  time '17:30'),
    ('cases.work',      3,   'Escape room',    'Lockbox',       95,  time '18:00'),
    ('cases.work',      203, 'Holiday lunch',  'Sushi Ko',      340, time '12:00'),
    ('cases.roommates', 205, 'House meeting',  'The kitchen',   12,  time '20:00'),
    ('cases.roommates', 205, 'Move-in pizza',  'Home',          230, time '19:00')
  ) x(setting, host, title, place, days_ago, at);

-- Each member who had joined a week before an event answered it. The host
-- was Going from the moment they made it (events_host_going); that reply is
-- taken back here and given again with the rest, dated like theirs.
delete from public.rsvps r
 using public.events e
 where r.event_id = e.id and r.user_id = e.creator_id and e.starts_at < now();
insert into public.rsvps (event_id, user_id, response, updated_at)
select e.id, m.user_id,
       case when m.user_id = e.creator_id then 'going'
            else case abs(hashtext(e.id::text || m.user_id::text)) % 7
                   when 0 then 'no' when 1 then 'maybe' else 'going' end end,
       e.created_at + interval '1 day'
  from public.events e
  join public.memberships m
    on m.group_id = e.group_id
   and m.left_at is null
   and m.joined_at < e.created_at
 where e.starts_at < now();

-- What is coming up, and the costs, made through the app's functions ----------------------------

do $$
declare
  usuals constant uuid := current_setting('cases.usuals')::uuid;
  work constant uuid := current_setting('cases.work')::uuid;
  roommates constant uuid := current_setting('cases.roommates')::uuid;
  next_trivia uuid;
  climbers uuid;
  cleaning uuid;
  n integer;
  past uuid[];
begin
  select array_agg(e.id order by e.starts_at desc) into past
    from public.events e
   where e.group_id = usuals and e.starts_at < now();

  -- The Usuals: next week's trivia, a December swap, a poll for a trip, and
  -- Jordan's next one.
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
  perform pg_temp.act_as(2);
  perform public.create_event(usuals, 'Jordan''s game night',
    event_starts_at => ((current_date + 13)::timestamp + time '19:00') at time zone 'America/Chicago',
    event_place_name => 'Jordan''s place', event_time_zone => 'America/Chicago',
    bring_list_on => true);
  foreach n in array array[3, 201, 202] loop
    perform pg_temp.act_as(n);
    insert into public.rsvps (event_id, user_id, response)
    values (next_trivia, auth.uid(), case when n = 202 then 'maybe' else 'going' end);
  end loop;

  -- Sam's circle, Climbers, with Alex and Priya, and its one event coming up.
  perform pg_temp.act_as(1);
  climbers := public.create_circle(usuals, 'Climbers', array[pg_temp.person(3), pg_temp.person(201)]);
  perform public.create_event(usuals, 'Climbing gym',
    event_starts_at => ((current_date + 4)::timestamp + time '18:00') at time zone 'America/Chicago',
    event_place_name => 'Granite Arch', event_time_zone => 'America/Chicago',
    bring_list_on => false, event_circle_id => climbers);
  perform set_config('cases.climbers', climbers::text, true);

  -- Costs in The Usuals on the latest nights: some owed, one settled.
  perform pg_temp.act_as(1);
  perform public.add_expense(gen_random_uuid(), past[1], 4800, 'Pitchers',
    array[pg_temp.person(1), pg_temp.person(2), pg_temp.person(3), pg_temp.person(201)]);
  perform pg_temp.act_as(3);
  perform public.add_expense(gen_random_uuid(), past[2], 6200, 'Pizza',
    array[pg_temp.person(1), pg_temp.person(3), pg_temp.person(202), pg_temp.person(203)]);
  perform pg_temp.act_as(201);
  perform public.add_expense(gen_random_uuid(), past[3], 7500, 'Lanes and shoes',
    array[pg_temp.person(1), pg_temp.person(201), pg_temp.person(204), pg_temp.person(205),
          pg_temp.person(2)]);
  perform pg_temp.act_as(1);
  perform public.mark_paid(pg_temp.person(3), 'i_owe', usuals);

  -- Work Friends: Alex paid for drinks; Sam owes his share there.
  perform pg_temp.act_as(3);
  perform public.add_expense(gen_random_uuid(),
    (select e.id from public.events e where e.group_id = work and e.title = 'Friday drinks'),
    4800, 'First round',
    array[pg_temp.person(1), pg_temp.person(3), pg_temp.person(203), pg_temp.person(204)]);
  perform public.create_event(work, 'Team lunch',
    event_starts_at => ((current_date + 3)::timestamp + time '12:00') at time zone 'America/Chicago',
    event_place_name => 'Sushi Ko', event_time_zone => 'America/Chicago', bring_list_on => false);

  -- Roommates: Nina's cost for supplies, and what's next.
  perform pg_temp.act_as(205);
  perform public.add_expense(gen_random_uuid(),
    (select e.id from public.events e where e.group_id = roommates and e.title = 'House meeting'),
    3600, 'Cleaning supplies',
    array[pg_temp.person(1), pg_temp.person(202), pg_temp.person(205)]);
  cleaning := public.create_event(roommates, 'Deep clean',
    event_starts_on => current_date + 2, event_place_name => 'Home',
    event_time_zone => 'America/Chicago', bring_list_on => true);
  perform public.add_slot(cleaning, 'Trash bags');

  -- Taylor's Book Club, alone: one meeting on the books.
  perform pg_temp.act_as(7);
  perform public.create_event(current_setting('cases.book_club')::uuid, 'Book Club: chapters 1-10',
    event_starts_at => ((current_date + 9)::timestamp + time '19:00') at time zone 'America/Chicago',
    event_place_name => 'Taylor''s place', event_time_zone => 'America/Chicago', bring_list_on => false);

  -- Guests (Sprint 17): Sam hosts Game night at mine, a one-off in 12 days.
  -- Two web guests answered from the link (Pat going with one more, Kim
  -- maybe), and Jordan answered on the web and then claimed the row from
  -- the app, so it is a one-off in Jordan's selector too.
  perform pg_temp.act_as(1);
  perform set_config('cases.game_night', public.create_event(null, 'Game night at mine',
    event_starts_at => ((current_date + 12)::timestamp + time '19:00') at time zone 'America/Chicago',
    event_place_name => 'Sam''s place', event_time_zone => 'America/Chicago',
    bring_list_on => true)::text, true);
  perform set_config('cases.game_link',
    public.event_link(current_setting('cases.game_night')::uuid), true);
  perform public.guest_answer(current_setting('cases.game_link'), null, 'Pat', 'going', 1, '127.0.0.1');
  perform public.guest_answer(current_setting('cases.game_link'), null, 'Kim', 'maybe', 0, '127.0.0.1');
  perform pg_temp.act_as(2);
  perform public.claim_guest(current_setting('cases.game_link'),
    public.guest_answer(current_setting('cases.game_link'), null, 'Jordan', 'going', 0,
                        '127.0.0.1') ->> 'token');

  -- Morgan's invite: the live code of The Usuals, which Morgan hasn't used.
  perform pg_temp.act_as(1);
  perform set_config('cases.morgan_code',
    (select i.code from public.group_invite(usuals) i), true);
end $$;

do $$ begin perform set_config('request.jwt.claims', '', true); end $$;

-- Birthday plans (bday-1), in Central time, written straight to the tables
-- as history is. Priya's birthday is moved to six days from the day the
-- seed runs, so her plan in The Usuals is open: Sam, Marcus and Dana have
-- signed; Jordan, Alex, Leo and Nina haven't. Jordan's is moved to today:
-- his card from The Usuals went out at midnight with four notes, and he
-- hasn't opened it. pg_cron's queue_birthday_plans then writes the day's
-- pushes and the crew chat's birthday line from 9 AM.
do $$
declare
  usuals constant uuid := current_setting('cases.usuals')::uuid;
  zone constant text := 'America/Chicago';
  today constant date := (now() at time zone 'America/Chicago')::date;
  priya_day constant date := today + 6;
  priya_plan uuid;
  jordan_plan uuid;
begin
  update public.profiles
     set birth_month = extract(month from priya_day), birth_day = extract(day from priya_day)
   where id = pg_temp.person(201);
  update public.profiles
     set birth_month = extract(month from today), birth_day = extract(day from today)
   where id = pg_temp.person(2);

  insert into public.birthday_plans
    (group_id, person_id, birthday, time_zone, opens_at, sends_at, closes_at, created_at)
  values (usuals, pg_temp.person(201), priya_day, zone,
          (priya_day - 14)::timestamp at time zone zone,
          priya_day::timestamp at time zone zone,
          (priya_day + 7)::timestamp at time zone zone,
          (priya_day - 14)::timestamp at time zone zone)
  returning id into priya_plan;
  insert into public.birthday_card_notes (plan_id, user_id, body, created_at, updated_at)
  select priya_plan, pg_temp.person(x.n), x.body, x.at, x.at
    from (values (1,   'Another lap around the sun! Dinner’s on me.', now() - interval '6 days'),
                 (202, 'To the best trivia partner.',                 now() - interval '4 days'),
                 (203, 'Have the best day, P.',                       now() - interval '1 day'))
         as x(n, body, at);

  insert into public.birthday_plans
    (group_id, person_id, birthday, time_zone, opens_at, sends_at, closes_at, sent_at,
     group_name, created_at)
  values (usuals, pg_temp.person(2), today, zone,
          (today - 14)::timestamp at time zone zone,
          today::timestamp at time zone zone,
          (today + 7)::timestamp at time zone zone,
          today::timestamp at time zone zone,
          'The Usuals',
          (today - 14)::timestamp at time zone zone)
  returning id into jordan_plan;
  insert into public.birthday_card_notes (plan_id, user_id, body, created_at, updated_at)
  select jordan_plan, pg_temp.person(x.n), x.body, x.at, x.at
    from (values (1,   'Happy birthday, J! Cake’s on us.', now() - interval '12 days'),
                 (3,   'HBD! See you Saturday.',           now() - interval '9 days'),
                 (201, 'So glad you’re in this crew.',     now() - interval '5 days'),
                 (202, 'Next round’s on me.',              now() - interval '2 days'))
         as x(n, body, at);
end $$;

-- Wishlists (bday-2), written straight to the tables: the server puts each
-- at the end of its owner's list. Priya's five, two claimed on her plan in
-- The Usuals (Sam the Film camera, Marcus the Cookbook), and Sam's three.
do $$
declare
  priya_plan constant uuid := (select p.id from public.birthday_plans p
                                where p.person_id = pg_temp.person(201));
begin
  insert into public.wishlist_items (user_id, name, url)
  select pg_temp.person(x.n), x.name, x.url
    from (values (1, 201, 'Stand mixer', 'https://example.com/stand-mixer'),
                 (2, 201, 'Trail shoes', 'https://example.com/trail-shoes'),
                 (3, 201, 'Cookbook',    'https://example.com/cookbook'),
                 (4, 201, 'Film camera', 'https://example.com/film-camera'),
                 (5, 201, 'Plant pot',   'https://example.com/plant-pot'),
                 (6, 1,   'Wool socks',  'https://example.com/wool-socks'),
                 (7, 1,   'Card game',   'https://example.com/card-game'),
                 (8, 1,   'Grill set',   'https://example.com/grill-set'))
         as x(ord, n, name, url)
   order by x.ord;
  insert into public.wishlist_claims (plan_id, item_id, user_id)
  select priya_plan, i.id, pg_temp.person(x.n)
    from (values ('Film camera', 1), ('Cookbook', 202)) as x(name, n)
    join public.wishlist_items i
      on i.user_id = pg_temp.person(201) and i.name = x.name;
end $$;

-- Gift chip-in (bday-3), written straight to the tables: Sam organises a
-- stand mixer in Priya's plan, $220, with five in for $140, first marked
-- over the past week. Sam's pay links are set so Chip in has them.
do $$
declare
  chip uuid;
begin
  update public.profiles
     set venmo = 'sam-rounds', cashapp = 'samrounds', zelle = 'sam@example.com'
   where id = pg_temp.person(1);

  insert into public.birthday_chip_ins (plan_id, organiser_id, gift, link, target_cents, created_at, updated_at)
  select p.id, pg_temp.person(1), 'Stand mixer', 'https://example.com/stand-mixer', 22000,
         now() - interval '7 days', now() - interval '7 days'
    from public.birthday_plans p
   where p.person_id = pg_temp.person(201)
     and p.group_id = current_setting('cases.usuals')::uuid
  returning id into chip;

  insert into public.birthday_chip_in_shares (chip_in_id, user_id, amount_cents, paid_at, updated_at)
  select chip, pg_temp.person(x.n), x.cents, x.at, x.at
    from (values (1,   4000, now() - interval '7 days'),
                 (202, 3000, now() - interval '5 days'),
                 (203, 3000, now() - interval '3 days'),
                 (204, 2000, now() - interval '2 days'),
                 (205, 2000, now() - interval '1 day'))
         as x(n, cents, at);
end $$;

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
