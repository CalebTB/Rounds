-- A demo group for Apple's App Review account. FOR THE LIVE PROJECT.
--
-- Run it once in the Supabase dashboard's SQL editor for the live project,
-- after typing the App Review account's email into reviewer_email below.
-- It is data, not a migration, and it changes nothing outside its own rows.
--
-- What it makes, as the reviewer sees it (the same week as the store
-- screenshots, scripts/store_screenshots/demo_plans.sql):
--   - "The Usuals", owned by the reviewer, with six demo friends: Jordan,
--     Alex, Riley, Casey, Morgan and Taylor;
--   - Brunch, Pizza + Mario Kart, Trivia night, Friendsgiving (bring list and
--     chat), a Holiday party with Secret Santa drawn, New Year's Eve, a
--     Cabin weekend date poll, and past Game and Movie nights with costs.
--
-- The demo friends are profiles only: they have no row in auth.users, so no
-- one can ever sign in as them, and they never get an email or a push.
--
-- The guard: it refuses unless exactly one account has the reviewer's email,
-- it is not a test person, and it is not already in another group. It can
-- be run again: it deletes its own group first. Dates are relative to now(),
-- so run it again shortly before each submission.

begin;

do $$
declare
  -- Type the App Review account's email here before running.
  reviewer_email constant text := 'REVIEWER_EMAIL_HERE';

  sam    uuid;  -- the reviewer, found by reviewer_email
  jordan constant uuid := 'de3f0000-0000-4000-8000-000000000002';
  alex   constant uuid := 'de3f0000-0000-4000-8000-000000000003';
  riley  constant uuid := 'de3f0000-0000-4000-8000-000000000004';
  casey  constant uuid := 'de3f0000-0000-4000-8000-000000000005';
  morgan constant uuid := 'de3f0000-0000-4000-8000-000000000006';
  taylor constant uuid := 'de3f0000-0000-4000-8000-000000000007';
  everyone uuid[];

  demo_group      constant uuid := 'de300000-0000-4000-8000-000000000001';
  friendsgiving   constant uuid := 'de300000-0000-4000-8000-000000000011';
  pizza           constant uuid := 'de300000-0000-4000-8000-000000000012';
  holiday         constant uuid := 'de300000-0000-4000-8000-000000000013';
  cabin_poll      constant uuid := 'de300000-0000-4000-8000-000000000014';
  game_night      constant uuid := 'de300000-0000-4000-8000-000000000015';
  brunch          constant uuid := 'de300000-0000-4000-8000-000000000016';
  trivia          constant uuid := 'de300000-0000-4000-8000-000000000017';
  new_years       constant uuid := 'de300000-0000-4000-8000-000000000018';
  movie_night     constant uuid := 'de300000-0000-4000-8000-000000000019';
  movie_tickets   constant uuid := 'de300000-0000-4000-8000-000000000023';
  movie_snacks    constant uuid := 'de300000-0000-4000-8000-000000000024';
  cabin_deposit   constant uuid := 'de300000-0000-4000-8000-000000000021';
  pizza_night     constant uuid := 'de300000-0000-4000-8000-000000000022';
  option_1        constant uuid := 'de300000-0000-4000-8000-000000000031';
  option_2        constant uuid := 'de300000-0000-4000-8000-000000000032';
  option_3        constant uuid := 'de300000-0000-4000-8000-000000000033';

  zone constant text := 'America/Chicago';
  today date := (now() at time zone 'America/Chicago')::date;
  next_saturday date;
  next_friday date;
  alex_birthday date;
  found_count integer;
begin
  -- The guard: exactly one account has the reviewer's email, it is not a
  -- test person, and none of the friends' ids is a real account.
  if reviewer_email = 'REVIEWER_EMAIL_HERE' or reviewer_email not like '%@%' then
    raise exception 'Type the App Review account''s email into reviewer_email first.';
  end if;

  select count(*) into found_count from auth.users where lower(email) = lower(reviewer_email);
  if found_count <> 1 then
    raise exception 'Expected exactly one account with that email, found %.', found_count;
  end if;
  select id into sam from auth.users where lower(email) = lower(reviewer_email);

  if reviewer_email ilike '%@example.test' then
    raise exception 'That is a test person, not the App Review account.';
  end if;

  if exists (
    select 1 from auth.users
     where id = any (array[jordan, alex, riley, casey, morgan, taylor])
  ) then
    raise exception 'A demo friend id belongs to a real account. Nothing was changed.';
  end if;

  everyone := array[sam, jordan, alex, riley, casey, morgan, taylor];

  -- Start again: costs first (an event with unpaid shares refuses delete),
  -- then the group, which takes its events, Secret Santa, bring list, chat,
  -- polls, reminders and notifications with it.
  delete from public.expenses x
   using public.events e
   where e.id = x.event_id and e.group_id = demo_group;
  delete from public.groups where id = demo_group;

  if exists (
    select 1 from public.memberships m
     where m.user_id = any (everyone) and m.left_at is null
  ) then
    raise exception 'The App Review account is already in another group (one group per person). Leave that group in the app first.';
  end if;

  -- Saturday after next, and the Friday that starts each cabin weekend.
  next_saturday := today + ((6 - extract(dow from today)::integer + 6) % 7) + 1;
  next_friday := next_saturday - 1;
  alex_birthday := today + 10;

  -- Profiles ----------------------------------------------------------------

  insert into public.profiles as p (id, display_name, birth_month, birth_day, venmo)
  values
    (sam,    'Sam',    4,  14, null),
    (jordan, 'Jordan', 7,  2,  'jordan-b'),
    (alex,   'Alex',   extract(month from alex_birthday)::smallint,
                       extract(day from alex_birthday)::smallint, null),
    (riley,  'Riley',  9,  23, null),
    (casey,  'Casey',  3,  8,  null),
    (morgan, 'Morgan', 6,  19, null),
    (taylor, 'Taylor', 10, 30, null)
  on conflict (id) do update
    set display_name = excluded.display_name,
        birth_month = excluded.birth_month,
        birth_day = excluded.birth_day,
        venmo = excluded.venmo;

  -- The group ---------------------------------------------------------------

  insert into public.groups (id, name, owner_id, created_at)
  values (demo_group, 'The Usuals', sam, now() - interval '120 days');

  insert into public.memberships (group_id, user_id, role, joined_at)
  select demo_group, person,
         case when person = sam then 'owner' else 'member' end,
         now() - interval '120 days' + (n * interval '1 day')
    from unnest(everyone) with ordinality as e (person, n);

  -- Events ------------------------------------------------------------------

  insert into public.events
    (id, group_id, creator_id, title, note, starts_at, place_name, time_zone,
     bring_list_on, created_at)
  values
    (friendsgiving, demo_group, jordan, 'Friendsgiving', null,
     ((next_saturday + 7) + time '17:00') at time zone zone,
     'Jordan''s place', zone, true, now() - interval '3 days'),
    (pizza, demo_group, sam, 'Pizza + Mario Kart', null,
     ((today + 4) + time '19:00') at time zone zone,
     'Sam''s', zone, false, now() - interval '2 days'),
    (holiday, demo_group, morgan, 'Holiday party', 'Bring a sweater',
     ((today + 17) + time '20:00') at time zone zone,
     'Morgan''s', zone, false, now() - interval '5 days'),
    (game_night, demo_group, sam, 'Game night', null,
     ((today - 6) + time '19:00') at time zone zone,
     'Sam''s', zone, false, now() - interval '12 days'),
    (brunch, demo_group, riley, 'Brunch', null,
     ((today + 2) + time '11:00') at time zone zone,
     'Lou''s Diner', zone, false, now() - interval '2 days'),
    (trivia, demo_group, taylor, 'Trivia night', 'Team name ideas welcome',
     ((today + 11) + time '19:30') at time zone zone,
     'The Tap Room', zone, false, now() - interval '4 days'),
    (new_years, demo_group, riley, 'New Year''s Eve', null,
     ((date_trunc('year', today)::date + interval '1 year' - interval '1 day')::date
        + time '21:00') at time zone zone,
     'Riley''s', zone, false, now() - interval '6 days'),
    (movie_night, demo_group, casey, 'Movie night', null,
     ((today - 20) + time '20:00') at time zone zone,
     'Casey''s', zone, false, now() - interval '25 days');

  -- A date poll is an event with status polling and no day yet.
  insert into public.events
    (id, group_id, creator_id, title, place_name, time_zone, status, created_at)
  values
    (cabin_poll, demo_group, alex, 'Cabin weekend', 'Lake cabin', zone,
     'polling', now() - interval '1 day');

  -- RSVPs -------------------------------------------------------------------

  insert into public.rsvps (event_id, user_id, response)
  values
    (friendsgiving, sam, 'going'), (friendsgiving, jordan, 'going'),
    (friendsgiving, alex, 'going'), (friendsgiving, riley, 'going'),
    (friendsgiving, casey, 'maybe'), (friendsgiving, morgan, 'going'),
    (friendsgiving, taylor, 'no'),
    (pizza, sam, 'going'), (pizza, jordan, 'going'), (pizza, casey, 'going'),
    (pizza, morgan, 'going'), (pizza, taylor, 'going'),
    (holiday, sam, 'going'), (holiday, morgan, 'going'),
    (holiday, jordan, 'going'), (holiday, riley, 'going'),
    (holiday, alex, 'going'), (holiday, casey, 'maybe'),
    (brunch, riley, 'going'), (brunch, sam, 'going'), (brunch, alex, 'going'),
    (brunch, taylor, 'maybe'),
    (trivia, taylor, 'going'), (trivia, sam, 'going'), (trivia, jordan, 'going'),
    (trivia, morgan, 'going'), (trivia, casey, 'going'), (trivia, alex, 'maybe'),
    (new_years, riley, 'going'), (new_years, sam, 'going'), (new_years, jordan, 'going'),
    (new_years, alex, 'going'), (new_years, casey, 'going'), (new_years, morgan, 'going'),
    (new_years, taylor, 'going'),
    (movie_night, casey, 'going'), (movie_night, sam, 'going'), (movie_night, riley, 'going'),
    (movie_night, morgan, 'going')
  -- 1.6.0's database marks the host Going as an event is made.
  on conflict (event_id, user_id) do update set response = excluded.response;

  insert into public.rsvps (event_id, user_id, response)
  select game_night, person, 'going' from unnest(everyone) as person
  on conflict (event_id, user_id) do update set response = excluded.response;

  -- Friendsgiving's bring list ----------------------------------------------

  insert into public.slots (event_id, label, added_by, created_at, claimed_by, claimed_at)
  values
    (friendsgiving, 'Turkey', jordan, now() - interval '70 hours', jordan, now() - interval '70 hours'),
    (friendsgiving, 'Mashed potatoes', jordan, now() - interval '69 hours', sam, now() - interval '40 hours'),
    (friendsgiving, 'Pie', jordan, now() - interval '68 hours', riley, now() - interval '9 hours'),
    (friendsgiving, 'Rolls', jordan, now() - interval '67 hours', null, null),
    (friendsgiving, 'Cranberry sauce', jordan, now() - interval '66 hours', null, null);

  -- Friendsgiving's chat ----------------------------------------------------

  -- Daytime hours, yesterday and early today, so the shot never shows a
  -- 3 AM message. No emoji: the iOS 26.3 simulator draws them as boxes
  -- (they show on a real phone), and the shots come from the simulator.
  insert into public.event_messages (event_id, user_id, kind, body, created_at)
  values
    (friendsgiving, jordan, 'text', 'Friendsgiving is on! My place, Saturday at 5', ((today - 1) + time '11:05') at time zone zone),
    (friendsgiving, taylor, 'text', 'Wouldn''t miss it', ((today - 1) + time '11:12') at time zone zone),
    (friendsgiving, jordan, 'text', 'Turkey goes in at noon, so come hungry', ((today - 1) + time '13:40') at time zone zone),
    (friendsgiving, alex, 'text', 'Yes!! Can''t wait', ((today - 1) + time '13:52') at time zone zone),
    (friendsgiving, riley, 'text', 'I''ll bring two pies. Pumpkin and apple?', ((today - 1) + time '17:20') at time zone zone),
    (friendsgiving, morgan, 'text', 'Apple, always apple', ((today - 1) + time '17:24') at time zone zone),
    (friendsgiving, sam, 'text', 'Can someone grab ice?', ((today - 1) + time '19:05') at time zone zone),
    (friendsgiving, morgan, 'text', 'On it, two bags', ((today - 1) + time '19:09') at time zone zone),
    (friendsgiving, casey, 'text', 'Might be late, coming from work', (today + time '08:15') at time zone zone),
    (cabin_poll, alex, 'text', 'Vote for a weekend! The cabin sleeps eight', ((today - 1) + time '10:30') at time zone zone),
    (cabin_poll, riley, 'text', 'Does it have a hot tub?', ((today - 1) + time '10:41') at time zone zone),
    (cabin_poll, alex, 'text', 'It does. And a dock', (today + time '07:50') at time zone zone),
    (holiday, morgan, 'text', 'Ugly sweaters encouraged, not required', ((today - 1) + time '12:10') at time zone zone),
    (holiday, jordan, 'text', 'Required', ((today - 1) + time '12:14') at time zone zone);

  -- Sam has read Friendsgiving's chat, so the shot shows no "New" line.
  insert into public.event_chat_state (event_id, user_id, last_read_at)
  values (friendsgiving, sam, now());

  -- Holiday party's Secret Santa --------------------------------------------

  insert into public.secret_santa (event_id, budget_cents) values (holiday, 2500);

  insert into public.ss_participants (event_id, user_id, joined)
  select holiday, person, true from unnest(everyone) as person;

  -- A derangement: one cycle through all seven, Sam to Riley.
  insert into public.ss_assignments (event_id, giver, receiver)
  values
    (holiday, sam, riley), (holiday, riley, casey), (holiday, casey, taylor),
    (holiday, taylor, alex), (holiday, alex, morgan), (holiday, morgan, jordan),
    (holiday, jordan, sam);

  insert into public.ss_wishes (event_id, user_id, note, links)
  values
    (holiday, sam, 'Cozy socks, a good mystery novel, or anything coffee',
     '[{"url": "https://www.example.com/wool-socks", "name": "Wool hiking socks"},
       {"url": "https://www.example.com/pour-over", "name": "Pour-over coffee kit"}]'::jsonb),
    (holiday, riley, 'Board games, hot sauce, or anything for my new plants',
     '[{"url": "https://www.example.com/wingspan", "name": "Wingspan board game"},
       {"url": "https://www.example.com/hot-sauce-trio", "name": "Hot sauce sampler"},
       {"url": "https://www.example.com/plant-mister", "name": "Brass plant mister"}]'::jsonb);

  -- Drawn last: the participants lock once drawn_at is set.
  update public.secret_santa set drawn_at = now() - interval '1 day' where event_id = holiday;

  -- The cabin poll: three Fridays, no time ----------------------------------

  insert into public.date_poll_options (id, event_id, starts_on)
  values
    (option_1, cabin_poll, next_friday + 28),
    (option_2, cabin_poll, next_friday + 35),
    (option_3, cabin_poll, next_friday + 42);

  insert into public.date_poll_votes (option_id, user_id, available)
  values
    (option_1, alex, true), (option_2, alex, true), (option_3, alex, true),
    (option_1, sam, true), (option_2, sam, true), (option_3, sam, false),
    (option_1, jordan, true), (option_2, jordan, false), (option_3, jordan, true),
    (option_1, riley, false), (option_2, riley, true), (option_3, riley, true),
    (option_1, morgan, true), (option_2, morgan, true);

  -- Costs on Game night -----------------------------------------------------
  -- As add_expense makes them: an even split, the payer's own share born paid.

  insert into public.expenses (id, event_id, payer_id, amount_cents, note, created_at)
  values
    (cabin_deposit, game_night, jordan, 24000, 'Cabin deposit', now() - interval '6 days'),
    (pizza_night, game_night, sam, 4800, 'Pizza night', now() - interval '6 days');

  insert into public.expense_shares (expense_id, user_id, amount_cents, paid_at, marked_by)
  values
    (cabin_deposit, jordan, 6000, now() - interval '6 days', jordan),
    (cabin_deposit, sam, 6000, null, null),
    (cabin_deposit, alex, 6000, null, null),
    (cabin_deposit, riley, 6000, null, null),
    (pizza_night, sam, 1200, now() - interval '6 days', sam),
    (pizza_night, taylor, 1200, null, null),
    (pizza_night, morgan, 1200, null, null),
    (pizza_night, casey, 1200, null, null);

  -- Movie night's costs: tickets all paid back, snacks with one share open.
  insert into public.expenses (id, event_id, payer_id, amount_cents, note, created_at)
  values
    (movie_tickets, movie_night, riley, 6400, 'Movie tickets', now() - interval '20 days'),
    (movie_snacks, movie_night, sam, 2800, 'Popcorn + snacks', now() - interval '20 days');

  insert into public.expense_shares (expense_id, user_id, amount_cents, paid_at, marked_by)
  values
    (movie_tickets, riley, 1600, now() - interval '20 days', riley),
    (movie_tickets, sam, 1600, now() - interval '18 days', riley),
    (movie_tickets, casey, 1600, now() - interval '17 days', riley),
    (movie_tickets, morgan, 1600, now() - interval '15 days', riley),
    (movie_snacks, sam, 700, now() - interval '20 days', sam),
    (movie_snacks, casey, 700, now() - interval '19 days', sam),
    (movie_snacks, riley, 700, now() - interval '18 days', sam),
    (movie_snacks, morgan, 700, null, null);
end;
$$;

commit;
