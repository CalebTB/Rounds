-- Demo plans for the App Store screenshots. LOCAL STACK ONLY.
--
-- Not a migration, and never for the live project. It writes straight into
-- the tables as the postgres superuser, skipping the server functions, but
-- every row keeps to the constraints and triggers in supabase/migrations/.
-- It refuses to run unless the seven test people from supabase/seed.sql
-- exist, which they never do on live.
--
-- Re-runnable: it deletes the demo group and everything that hangs off it,
-- then writes it again. Dates are relative to now() in America/Chicago, so
-- the shots stay sensible when it is run again a few days later.
--
-- As Sam sees it: one group, "The Usuals", with all seven; Friendsgiving
-- with a bring list and chat; Pizza + Mario Kart; a Holiday party with
-- names drawn for Secret Santa; a "Cabin weekend" date poll; and a past
-- Game night carrying two costs (Sam owes Jordan $60; Casey, Morgan and
-- Taylor owe Sam $12 each).

begin;

do $$
declare
  sam    constant uuid := '00000000-0000-4000-8000-000000000001';
  jordan constant uuid := '00000000-0000-4000-8000-000000000002';
  alex   constant uuid := '00000000-0000-4000-8000-000000000003';
  riley  constant uuid := '00000000-0000-4000-8000-000000000004';
  casey  constant uuid := '00000000-0000-4000-8000-000000000005';
  morgan constant uuid := '00000000-0000-4000-8000-000000000006';
  taylor constant uuid := '00000000-0000-4000-8000-000000000007';
  everyone constant uuid[] := array[sam, jordan, alex, riley, casey, morgan, taylor];

  demo_group      constant uuid := 'de300000-0000-4000-8000-000000000001';
  friendsgiving   constant uuid := 'de300000-0000-4000-8000-000000000011';
  pizza           constant uuid := 'de300000-0000-4000-8000-000000000012';
  holiday         constant uuid := 'de300000-0000-4000-8000-000000000013';
  cabin_poll      constant uuid := 'de300000-0000-4000-8000-000000000014';
  game_night      constant uuid := 'de300000-0000-4000-8000-000000000015';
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
  seed_count integer;
begin
  -- The guard: the seven seed accounts, by id and email, or nothing runs.
  select count(*)
    into seed_count
    from auth.users u
    join (values
      (sam, 'sam@example.test'), (jordan, 'jordan@example.test'),
      (alex, 'alex@example.test'), (riley, 'riley@example.test'),
      (casey, 'casey@example.test'), (morgan, 'morgan@example.test'),
      (taylor, 'taylor@example.test')
    ) as seed (id, email) on seed.id = u.id and seed.email = u.email;

  if seed_count <> 7 then
    raise exception 'demo_plans.sql is for the local stack only: the seven seed accounts from supabase/seed.sql are missing (found %)', seed_count;
  end if;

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
    raise exception 'A test person is already in another group (one group per person). Leave or delete it locally first.';
  end if;

  -- Saturday after next, and the Friday that starts each cabin weekend.
  next_saturday := today + ((6 - extract(dow from today)::integer + 6) % 7) + 1;
  next_friday := next_saturday - 1;
  alex_birthday := today + 10;

  -- Profiles ----------------------------------------------------------------

  insert into public.profiles as p (id, display_name, birth_month, birth_day, venmo)
  values
    (sam,    'Sam',    4,  14, 'sam-k'),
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
     'Sam''s', zone, false, now() - interval '12 days');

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
    (holiday, alex, 'going'), (holiday, casey, 'maybe');

  insert into public.rsvps (event_id, user_id, response)
  select game_night, person, 'going' from unnest(everyone) as person;

  -- Friendsgiving's bring list ----------------------------------------------

  insert into public.slots (event_id, label, added_by, created_at, claimed_by, claimed_at)
  values
    (friendsgiving, 'Turkey', jordan, now() - interval '70 hours', jordan, now() - interval '70 hours'),
    (friendsgiving, 'Mashed potatoes', jordan, now() - interval '69 hours', sam, now() - interval '40 hours'),
    (friendsgiving, 'Pie', jordan, now() - interval '68 hours', riley, now() - interval '9 hours'),
    (friendsgiving, 'Rolls', jordan, now() - interval '67 hours', null, null),
    (friendsgiving, 'Cranberry sauce', jordan, now() - interval '66 hours', null, null);

  -- Friendsgiving's chat ----------------------------------------------------

  insert into public.event_messages (event_id, user_id, kind, body, created_at)
  values
    (friendsgiving, jordan, 'text', 'Turkey''s in the oven Saturday at noon 🦃', now() - interval '22 hours'),
    (friendsgiving, alex, 'text', 'Yes!! Can''t wait', now() - interval '20 hours'),
    (friendsgiving, riley, 'text', 'I''ll bring two pies', now() - interval '9 hours'),
    (friendsgiving, sam, 'text', 'Can someone grab ice?', now() - interval '5 hours'),
    (friendsgiving, morgan, 'text', 'On it 🧊', now() - interval '4 hours'),
    (friendsgiving, casey, 'text', 'Might be late, coming from work', now() - interval '1 hour');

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
    (holiday, riley, 'Board games or hot sauce', '[]'::jsonb);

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
end;
$$;

commit;
