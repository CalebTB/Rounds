-- Birthday piece 1 · Part A: the birthday card's server (docs/sprints/bday-1-plan.md).
--
-- Two weeks before a friend's birthday the server opens a secret plan for
-- everyone in the group but them. Friends sign one card; on the day the
-- birthday person gets it. Caleb approved the plan on Dec 17, 2026.
--
-- New tables (names.json and the spec's data model, Caleb's edit with the plan):
--   birthday_plans       one per birthday person, group and birthday: the
--                        date that year, the zone it runs in (the person's
--                        latest phone's when it opened, else UTC, Decided
--                        4), when it opens (midnight 14 days ahead), sends
--                        (midnight on the day) and closes (midnight 7 days
--                        after), when the card went out and was first
--                        opened, and the group's name as it was when the
--                        card went out (Builds 19)
--   birthday_card_notes  one per plan and signer: the note, when written
--                        and last changed
--
-- Who reads what (Builds 2):
--   friends              read a plan, and its notes, while it is open and
--                        through its 7 days after, when they are an active
--                        member of its group and not its birthday person
--                        (sees_birthday_plan, the one rule, used by both
--                        tables' policies and by seen_birthday_plans)
--   the birthday person  never reads their plan or its notes, before or
--                        after the day. They read only their sent cards,
--                        through birthday_cards(), less notes by people
--                        they blocked
--   nobody               writes either table from the phone: only the
--                        functions below
--
-- New server functions:
--   seen_birthday_plans  the plans a friend sees (one group, or one plan),
--                        each with its stage, counts, the caller's note
--                        and every note with its author's name
--   sign_birthday_card   adds or changes the caller's note
--   open_birthday_card   the birthday person opened their card
--   birthday_cards       the cards sent to the caller, newest first
--   queue_birthday_plans the job, every 15 minutes: opens plans, sends
--                        cards, writes the pushes and the crew chat line
--   and their helpers: sees_birthday_plan, birthday_on, person_time_zone,
--   app_version_at_least, push_birthday_card, and two triggers' functions,
--   drop_birthday_plans_on_leave and birthday_plans_follow_profile.
--
-- Changed:
--   notifications.kind   gains birthday_heads_up, birthday_last_call,
--                        birthday_card and birthday_today. birthday_card is
--                        a push only: the read policy hides it, as it hides
--                        chat_reaction and chat_mention (Decided 7)
--   group_messages       a system line birthday_today, its shape checked
--   queue_birthday_pushes  the week-ahead push goes only to people whose
--                        latest phone is below birthday_plan_min_app_version
--                        (Builds 21)
--   app_config           birthday_plan_days 14, birthday_plan_after_days 7,
--                        birthday_note_max_length 200,
--                        birthday_plan_min_app_version "1.7.0" (Decided 5:
--                        release prep confirms the version bday-1 ships in)
--
-- New errors (the next free code was RD086):
--   RD086  birthday_plan_not_found  no such plan, or the caller can't see
--                                   it: not in its group, their own, not
--                                   open yet or closed; for
--                                   open_birthday_card, not their sent card
--   RD087  birthday_card_sent       the card has gone out, so a note
--                                   written before can't change; or the
--                                   day is over, so no note can be added
-- The next free code after this is RD088.


-- Shared values -------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('birthday_plan_days', '14'),
  ('birthday_plan_after_days', '7'),
  ('birthday_note_max_length', '200'),
  ('birthday_plan_min_app_version', '"1.7.0"');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; crew_chat_keep_days and crew_pushes_min_app_version; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_reactions_max_count, rate_events_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days; circle_name_max_length; slot_label_max_length and slots_max_per_event; guest_name_max_length, guest_misses_max_count, guest_misses_window_minutes, guest_answers_max_count and guest_answers_window_minutes; auto_nudge_max_count and auto_nudge_hour; mention_breakthrough_minutes, how long after a mention has broken through someone''s mute or switch, the same sender''s next mentions of them in the same chat don''t push; web_events_account_max_count, web_events_address_max_count and web_events_window_minutes; email_codes_email_max_count, email_codes_address_max_count, email_codes_window_minutes, email_code_minutes and email_code_tries_max; guest_preview_misses_max_count and guest_preview_misses_window_minutes; birthday_plan_days (how many days ahead a birthday plan opens), birthday_plan_after_days (how many days after the day it stays open), birthday_note_max_length, and birthday_plan_min_app_version (the first app version that opens a birthday plan: its pushes go only to phones at or above it, and the week-ahead birthday push only to people whose latest phone is below it). Readable without signing in.';


-- Helpers ---------------------------------------------------------------------------------

-- The day a birthday falls on in a year: Feb 29 is Feb 28 in a year without
-- one (Builds 4), as the week-ahead push counts it.
create function public.birthday_on(year integer, birth_month smallint, birth_day smallint)
returns date
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
  select case
           when birthday_on.birth_month = 2 and birthday_on.birth_day = 29
                and pg_catalog.date_part('day',
                      pg_catalog.make_date(birthday_on.year, 3, 1) - 1) = 28
             then pg_catalog.make_date(birthday_on.year, 2, 28)
           else pg_catalog.make_date(birthday_on.year, birthday_on.birth_month,
                                     birthday_on.birth_day)
         end;
$$;

comment on function public.birthday_on(integer, smallint, smallint) is
  'The date a birthday (month and day) falls on in year: Feb 29 is Feb 28 in a year without one. Internal.';

revoke all on function public.birthday_on(integer, smallint, smallint)
  from public, anon, authenticated, service_role;


-- A person's zone: their most recently registered phone's, else UTC, as the
-- week-ahead push reads it.
create function public.person_time_zone(person uuid)
returns text
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  select coalesce(
    (select d.time_zone
       from public.device_tokens d
      where d.user_id = person_time_zone.person
      order by d.updated_at desc, d.token
      limit 1),
    'UTC');
$$;

comment on function public.person_time_zone(uuid) is
  'The zone of the person''s most recently registered phone, else UTC. Internal: the birthday jobs run it as the database''s owner.';

revoke all on function public.person_time_zone(uuid)
  from public, anon, authenticated, service_role;


-- Whether an app version (major.minor.patch) is at or above a minimum, as
-- send-push's versions.ts reads them: a missing or unreadable version is
-- below everything; a missing or unreadable minimum lets any readable
-- version through.
create function public.app_version_at_least(version text, minimum text)
returns boolean
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
  select case
           when app_version_at_least.version is null
                or app_version_at_least.version !~ '^[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}$'
             then false
           when app_version_at_least.minimum is null
                or app_version_at_least.minimum !~ '^[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}$'
             then true
           else pg_catalog.string_to_array(app_version_at_least.version, '.')::integer[]
                >= pg_catalog.string_to_array(app_version_at_least.minimum, '.')::integer[]
         end;
$$;

comment on function public.app_version_at_least(text, text) is
  'Whether version (major.minor.patch) is at or above minimum, as send-push''s versions.ts reads them: a missing or unreadable version is below everything, a missing or unreadable minimum lets any readable version through. Internal.';

revoke all on function public.app_version_at_least(text, text)
  from public, anon, authenticated, service_role;


-- Tables ----------------------------------------------------------------------------------

create table public.birthday_plans (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups (id) on delete cascade,
  person_id uuid not null references public.profiles (id) on delete cascade,
  birthday date not null,
  time_zone text not null,
  opens_at timestamptz not null,
  sends_at timestamptz not null,
  closes_at timestamptz not null,
  sent_at timestamptz,
  opened_at timestamptz,
  group_name text,
  created_at timestamptz not null default now(),
  constraint birthday_plans_one_per_birthday unique (group_id, person_id, birthday),
  constraint birthday_plans_in_order check (opens_at < sends_at and sends_at < closes_at),
  constraint birthday_plans_opened_once_sent check (opened_at is null or sent_at is not null),
  constraint birthday_plans_name_when_sent check ((sent_at is null) = (group_name is null))
);

comment on table public.birthday_plans is
  'A group''s secret plan for one person''s birthday (bday-1): one per birthday person, group and birthday. Opened by queue_birthday_plans 14 days ahead at midnight in the person''s zone; read by the group''s other active members until closes_at (sees_birthday_plan); never by the birthday person, who reads only their sent card through birthday_cards(). Written only by the server''s functions. Dropped, with its notes, when the birthday person leaves the group before the card goes out, or deletes their account; a deleted group takes its plans with it.';
comment on column public.birthday_plans.birthday is
  'The birthday''s date that year, on the birthday person''s calendar: Feb 29 is Feb 28 in a year without one.';
comment on column public.birthday_plans.time_zone is
  'The zone the plan runs in: the birthday person''s latest phone''s when it opened, else UTC, kept so midnight and 9 AM don''t move if they travel (Decided 4).';
comment on column public.birthday_plans.opens_at is
  'Midnight birthday_plan_days (14) before the day, in time_zone.';
comment on column public.birthday_plans.sends_at is
  'Midnight on the day, in time_zone: the card goes out, and notes written before can no longer change.';
comment on column public.birthday_plans.closes_at is
  'Midnight birthday_plan_after_days (7) after the day, in time_zone: friends no longer see the plan.';
comment on column public.birthday_plans.sent_at is
  'When the card went out: sends_at when someone had signed by then, else the moment a first late note on the day sent it. Null: not sent (before the day, or nobody signed).';
comment on column public.birthday_plans.opened_at is
  'When the birthday person first opened the card (open_birthday_card); later openings don''t change it (Decided 13).';
comment on column public.birthday_plans.group_name is
  'The group''s name when the card went out, so the card keeps it (Builds 19). Null until sent.';
comment on column public.birthday_plans.created_at is
  'When queue_birthday_plans opened it, as of its at. Someone who joined the group after this gets no heads-up (Builds 4).';

create index birthday_plans_person_idx on public.birthday_plans (person_id);
create index birthday_plans_unsent_idx on public.birthday_plans (sends_at) where sent_at is null;

create table public.birthday_card_notes (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.birthday_plans (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint birthday_card_notes_one_each unique (plan_id, user_id),
  constraint birthday_card_notes_body_not_empty check (body <> '')
);

comment on table public.birthday_card_notes is
  'One note on a birthday card per plan and signer (bday-1), up to birthday_note_max_length characters, trimmed. Read by whoever sees its plan (friends, through the plans'' rule); the birthday person reads it only on their sent card, through birthday_cards(), and never a note by someone they blocked. Written only by sign_birthday_card. A friend who leaves the group keeps their note; a deleted account''s note goes with it (Decided 12).';
comment on column public.birthday_card_notes.created_at is
  'When it was first written: the card lists notes oldest first.';
comment on column public.birthday_card_notes.updated_at is
  'When it last changed.';

create index birthday_card_notes_user_idx on public.birthday_card_notes (user_id);


-- Access rules ------------------------------------------------------------------------------

-- The one rule for a friend seeing a plan: signed in, an active member of
-- its group, not the birthday person, and the plan open or in its days
-- after. Runs as the caller: is_group_member reads the caller's own
-- membership.
create function public.sees_birthday_plan(
  group_id uuid, person_id uuid, opens_at timestamptz, closes_at timestamptz)
returns boolean
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  select (select auth.uid()) is not null
     and sees_birthday_plan.person_id <> (select auth.uid())
     and sees_birthday_plan.opens_at <= pg_catalog.now()
     and pg_catalog.now() < sees_birthday_plan.closes_at
     and public.is_group_member(sees_birthday_plan.group_id);
$$;

comment on function public.sees_birthday_plan(uuid, uuid, timestamptz, timestamptz) is
  'Whether the caller sees a birthday plan with these columns: signed in, an active member of group_id, not person_id, and now between opens_at and closes_at. The one rule behind both birthday tables'' read policies and seen_birthday_plans.';

revoke all on function public.sees_birthday_plan(uuid, uuid, timestamptz, timestamptz)
  from public, anon, authenticated;
grant execute on function public.sees_birthday_plan(uuid, uuid, timestamptz, timestamptz)
  to authenticated;

alter table public.birthday_plans enable row level security;
alter table public.birthday_card_notes enable row level security;

revoke all on table public.birthday_plans, public.birthday_card_notes
  from public, anon, authenticated;
grant select on table public.birthday_plans, public.birthday_card_notes
  to authenticated;

create policy "Friends read a birthday plan, never its birthday person"
  on public.birthday_plans
  for select
  to authenticated
  using (public.sees_birthday_plan(group_id, person_id, opens_at, closes_at));

-- The plan check reads birthday_plans as the caller, so its policy applies:
-- a note shows only on a plan the reader sees.
create policy "Friends read the notes of a plan they see"
  on public.birthday_card_notes
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.birthday_plans p
       where p.id = birthday_card_notes.plan_id));


-- notifications: the four birthday kinds ---------------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known check (kind in (
    'event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge', 'santa_nudge',
    'santa_drawn', 'reminder', 'poll_new', 'poll_nudge', 'poll_picked', 'birthday',
    'chat_message', 'expense_new', 'balance_paid', 'balance_nudge', 'slot_removed',
    'guest_answered', 'chat_reaction', 'chat_mention', 'crew_message', 'event_nudge',
    'birthday_heads_up', 'birthday_last_call', 'birthday_card', 'birthday_today'));

-- A birthday_card row is a push only, never a bell row (Decided 7): the
-- envelope and Home's card are where it lives.
alter policy "People read their own notifications" on public.notifications
  using (user_id = (select auth.uid())
         and kind not in ('chat_reaction', 'chat_mention', 'birthday_card')
         and case when event_id is null then public.is_group_member(group_id)
                  else event_id = any ((select public.my_event_ids())::uuid[]) end);

-- How the job finds a plan's pushes already written.
create index notifications_birthday_plan_idx
  on public.notifications ((data ->> 'plan_id'), kind, user_id)
  where kind in ('birthday_heads_up', 'birthday_last_call', 'birthday_card', 'birthday_today');

comment on column public.notifications.kind is
  'event_new, event_changed, event_cancelled, rsvp_nudge, santa_nudge, santa_drawn, reminder, poll_new, poll_nudge, poll_picked, birthday, chat_message, expense_new, balance_paid, balance_nudge, slot_removed, guest_answered, chat_reaction, chat_mention, crew_message, event_nudge, birthday_heads_up, birthday_last_call, birthday_card or birthday_today.';
comment on column public.notifications.data is
  'Snapshots, so the row reads the same later: title, starts_at (UTC ISO 8601) or starts_on, time_zone, actor_name; changed (time, place) for event_changed; lead (week, day, hours) for reminder. A poll has no day, so poll_new and poll_nudge carry neither starts_at nor starts_on; poll_picked carries the picked one. birthday has no event: actor_name (the birthday person''s first name), year (the calendar year of the birthday) and days_before (7: it is told a week ahead), never a year of birth or age. chat_message is one row per chat until it is read: actor_name (the latest sender), sender_ids (latest first), message_count, and pending and sending ([{message_id, actor_name}], for send-push), never a message''s text. expense_new (with the event): expense_id, amount_cents, share_cents, note. balance_paid (no event): side (debtor or creditor: who marked), debtor_id, creditor_id, amount_cents, share_count, paid_at (UTC ISO 8601, microseconds), and expense_id, note and title when every share marked is on one cost. balance_nudge (no event): amount_cents. slot_removed (with the event): label, the thing the host took off. event_nudge (with the event, nudges-1): asks (answer, pay and bring, in that order: what it asks for), automatic (true when Rounds sent it, with no actor), note (with pay, when the person''s unpaid shares are on one cost: its note), labels (with bring: the first two unclaimed things, oldest first) and open_count (how many are unclaimed), and days_to_go (automatic, before the event starts: whole days to its day in its zone); never an amount. The birthday plan''s kinds (bday-1) have no event, group_id the plan''s group and plan_id (text): birthday_heads_up (actor the birthday person, actor_name) adds birthday (yyyy-MM-dd); birthday_last_call (the same) adds signed_count and group_size as they were; birthday_today (the same) adds sent (whether the card went out) and note_count (its notes then, when it did); birthday_card (to the birthday person, no actor, a push only) adds person_name (their first name) and group_name. Amounts in cents, never written out. Exact moments, never written-out times.';
comment on column public.notifications.actor_id is
  'Who did it: the host for an event, a nudge, a draw or a thing taken off the bring list; the birthday person for birthday, birthday_heads_up, birthday_last_call and birthday_today; the latest sender for chat_message; the payer for expense_new; who marked for balance_paid; the creditor for balance_nudge. Null for a reminder, an automatic event_nudge and birthday_card.';


-- group_messages: the crew chat's birthday line -----------------------------------------------

-- The line (Builds 17): a system row, no user_id, empty body, with data
--   line         birthday_today
--   plan_id      the plan, as text: one line per plan
--   person_id    the birthday person, as text
--   person_name  their first name then
alter table public.group_messages
  add constraint group_messages_birthday_line_known
    check (kind <> 'system'
           or coalesce(data ->> 'line', '') <> 'birthday_today'
           or ((data - 'line' - 'plan_id' - 'person_id' - 'person_name') = '{}'::jsonb
               and coalesce(jsonb_typeof(data -> 'plan_id'), '') = 'string'
               and coalesce(jsonb_typeof(data -> 'person_id'), '') = 'string'
               and coalesce(jsonb_typeof(data -> 'person_name'), '') = 'string'));

create unique index group_messages_one_birthday_line
  on public.group_messages ((data ->> 'plan_id'))
  where kind = 'system' and data ->> 'line' = 'birthday_today';

comment on column public.group_messages.data is
  'A text message''s: reply_to (the id, as text, of the message it answers, kept when that one goes) and mentions (the ids, as text, of the 1 to 20 people it mentions). A headcount card''s: headcount_id. A poll card''s: poll_id. An event card''s: event_id and headcount_id. A system line''s snapshot: line (headcount_event), actor_id, actor_name, title, event_id, headcount_id; or, for something made from a message (chat-4), line (event_made, poll_started), actor_id, actor_name, source_id (the message), made_id (the event), ids only; or, for one made from the chat''s + (chat-6/plus-menu), the same less source_id; or, on a birthday (bday-1), line birthday_today, plan_id, person_id and person_name.';


-- seen_birthday_plans ---------------------------------------------------------------------------

create function public.seen_birthday_plans(
  target_group_id uuid default null, target_plan_id uuid default null)
returns table (
  id uuid,
  group_id uuid,
  person_id uuid,
  person_name text,
  birthday date,
  opens_at timestamptz,
  sends_at timestamptz,
  closes_at timestamptz,
  sent_at timestamptz,
  opened_at timestamptz,
  stage text,
  signed_count integer,
  group_size integer,
  you_signed boolean,
  your_note text,
  notes jsonb)
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The plans the caller sees (sees_birthday_plan), in target_group_id, or
-- the one plan target_plan_id, or every one with both null; soonest first.
-- Each with:
--   person_name   the birthday person's first name
--   stage         open (before the day before), last_call (the day
--                 before), today (the day) or after (its days after), each
--                 day in the plan's own zone: what Home shows is the
--                 server's to say
--   signed_count  notes by people still in the group ("5 of 7")
--   group_size    the group's active members but the birthday person, now
--                 (Decided 3)
--   you_signed, your_note  the caller's own note
--   notes         every note, oldest first: [{author_id, author_name,
--                 words, written_at}], a friend who left included
-- Nothing for someone signed out, and nothing about a plan they can't see:
-- it reads as their policies would, and as the owner only so it can name
-- a note's author who has since left.
  select p.id,
         p.group_id,
         p.person_id,
         person.display_name,
         p.birthday,
         p.opens_at,
         p.sends_at,
         p.closes_at,
         p.sent_at,
         p.opened_at,
         case
           when pg_catalog.now() < ((p.birthday - 1)::timestamp at time zone p.time_zone) then 'open'
           when pg_catalog.now() < p.sends_at then 'last_call'
           when pg_catalog.now() < ((p.birthday + 1)::timestamp at time zone p.time_zone) then 'today'
           else 'after'
         end,
         (select pg_catalog.count(*)
            from public.birthday_card_notes n
            join public.memberships m
              on m.group_id = p.group_id
             and m.user_id = n.user_id
             and m.left_at is null
           where n.plan_id = p.id)::integer,
         (select pg_catalog.count(*)
            from public.memberships m
           where m.group_id = p.group_id
             and m.left_at is null
             and m.user_id <> p.person_id)::integer,
         mine.body is not null,
         mine.body,
         coalesce(
           (select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
                     'author_id', n.user_id,
                     'author_name', author.display_name,
                     'words', n.body,
                     'written_at', n.created_at)
                   order by n.created_at, n.id)
              from public.birthday_card_notes n
              join public.profiles author on author.id = n.user_id
             where n.plan_id = p.id),
           '[]'::jsonb)
    from public.birthday_plans p
    join public.profiles person on person.id = p.person_id
    left join public.birthday_card_notes mine
      on mine.plan_id = p.id
     and mine.user_id = (select auth.uid())
   where public.sees_birthday_plan(p.group_id, p.person_id, p.opens_at, p.closes_at)
     and (seen_birthday_plans.target_group_id is null
          or p.group_id = seen_birthday_plans.target_group_id)
     and (seen_birthday_plans.target_plan_id is null
          or p.id = seen_birthday_plans.target_plan_id)
   order by p.sends_at, p.id;
$$;

comment on function public.seen_birthday_plans(uuid, uuid) is
  'The birthday plans the caller sees as a friend (sees_birthday_plan), in target_group_id, or the one plan target_plan_id; soonest first. Each: id, group_id, person_id, person_name, birthday, opens_at, sends_at, closes_at, sent_at, opened_at, stage (open, last_call, today or after, in the plan''s zone), signed_count (notes by active members), group_size (active members but the birthday person), you_signed, your_note, and notes ([{author_id, author_name, words, written_at}], oldest first). Empty when signed out. Never the caller''s own plan.';

revoke all on function public.seen_birthday_plans(uuid, uuid) from public, anon, authenticated;
grant execute on function public.seen_birthday_plans(uuid, uuid) to authenticated;


-- push_birthday_card: the card push to the birthday person ---------------------------------------

create function public.push_birthday_card(target_plan_id uuid, at timestamptz)
returns integer
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Writes the card push (birthday_card) to the plan's birthday person, once,
-- when the card has gone out and at is 9 AM or later on the day in the
-- plan's zone (Builds 12): at 9 AM, or as a late first note sends it after
-- 9 AM. Before 9 AM it writes nothing; the job writes it at 9. No actor:
-- the words name the person (person_name) and the group (group_name).
-- send-push sends it past the group's mute (its always list) and only to
-- phones that can open the card; an older phone gets "Update Rounds to
-- open it". Returns how many rows it wrote (0 or 1). Internal.
declare
  plan public.birthday_plans;
begin
  select * into plan from public.birthday_plans p where p.id = push_birthday_card.target_plan_id;
  if not found
     or plan.sent_at is null
     or push_birthday_card.at < ((plan.birthday + time '09:00') at time zone plan.time_zone)
     or push_birthday_card.at >= ((plan.birthday + 1)::timestamp at time zone plan.time_zone)
     or exists (
          select 1
            from public.notifications n
           where (n.data ->> 'plan_id') = plan.id::text
             and n.kind = 'birthday_card'
             and n.user_id = plan.person_id)
  then
    return 0;
  end if;

  return public.notify_people(
    array[plan.person_id], 'birthday_card', null, null,
    pg_catalog.jsonb_build_object(
      'plan_id', plan.id,
      'group_name', plan.group_name,
      'person_name', (select p.display_name from public.profiles p where p.id = plan.person_id)),
    plan.group_id);
end;
$$;

comment on function public.push_birthday_card(uuid, timestamptz) is
  'Writes the birthday_card push to the plan''s birthday person once, when the card has gone out and at is from 9 AM to the end of the day in the plan''s zone. Returns 0 or 1. Internal: the job and sign_birthday_card run it.';

revoke all on function public.push_birthday_card(uuid, timestamptz)
  from public, anon, authenticated, service_role;


-- sign_birthday_card ----------------------------------------------------------------------------

create function public.sign_birthday_card(target_plan_id uuid, words text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Signs the card of target_plan_id with words, trimmed, or changes the
-- caller's note (Builds 9). Before the day: add or change. On the day,
-- once the card has gone out at midnight, a note written before can't
-- change, but someone who hasn't signed may still add one (a late note,
-- Builds 3), which joins the card with no second push. A late note on a
-- card nobody had signed sends it then, and its push too when it is 9 AM
-- or later (Builds 11, 12). After the day nobody can sign.
-- Holds the plan's row, so it takes turns with the job sending the card.
-- Errors, checked in this order:
--   RD001 not_signed_in            no signed-in caller
--   RD086 birthday_plan_not_found  no such plan, or the caller doesn't see
--                                  it (sees_birthday_plan): their own, not
--                                  in its group, not open yet, or closed
--   23514 birthday_note_bad        empty, or longer than
--                                  birthday_note_max_length characters
--   RD087 birthday_card_sent       the card has gone out and the caller
--                                  signed before it did, or the day is over
declare
  caller constant uuid := auth.uid();
  plan public.birthday_plans;
  trimmed text;
  max_length integer;
  mine uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select * into plan
    from public.birthday_plans p
   where p.id = sign_birthday_card.target_plan_id
     for update;

  if not found
     or not public.sees_birthday_plan(plan.group_id, plan.person_id, plan.opens_at, plan.closes_at)
  then
    raise exception using errcode = 'RD086', message = 'birthday_plan_not_found';
  end if;

  select (c.value #>> '{}')::integer into max_length
    from public.app_config c
   where c.key = 'birthday_note_max_length';
  if max_length is null then
    raise exception 'app_config has no value for birthday_note_max_length';
  end if;

  trimmed := pg_catalog.regexp_replace(
    coalesce(sign_birthday_card.words, ''), '^[[:space:]]+|[[:space:]]+$', '', 'g');
  if trimmed = '' or pg_catalog.char_length(trimmed) > max_length then
    raise exception using errcode = '23514', message = 'birthday_note_bad';
  end if;

  select n.id into mine
    from public.birthday_card_notes n
   where n.plan_id = plan.id
     and n.user_id = caller;

  if pg_catalog.now() >= ((plan.birthday + 1)::timestamp at time zone plan.time_zone)
     or (pg_catalog.now() >= plan.sends_at and mine is not null)
  then
    raise exception using errcode = 'RD087', message = 'birthday_card_sent';
  end if;

  if mine is null then
    insert into public.birthday_card_notes (plan_id, user_id, body)
    values (plan.id, caller, trimmed);
  else
    update public.birthday_card_notes n
       set body = trimmed,
           updated_at = pg_catalog.now()
     where n.id = mine
       and n.body is distinct from trimmed;
  end if;

  if pg_catalog.now() >= plan.sends_at and plan.sent_at is null then
    update public.birthday_plans p
       set sent_at = pg_catalog.now(),
           group_name = (select g.name from public.groups g where g.id = p.group_id)
     where p.id = plan.id;
    perform public.push_birthday_card(plan.id, pg_catalog.now());
  end if;
end;
$$;

comment on function public.sign_birthday_card(uuid, text) is
  'The caller signs a birthday plan''s card with words (trimmed), or changes their note, until the card goes out at midnight on the day; on the day someone who hasn''t signed may still add a late note, and a first late note sends the card (and its push from 9 AM). Errors: RD001 not_signed_in, RD086 birthday_plan_not_found (their own, not in its group, not open, closed, no such plan), 23514 birthday_note_bad (empty or over birthday_note_max_length), RD087 birthday_card_sent (signed before it went out, or the day is over).';

revoke all on function public.sign_birthday_card(uuid, text) from public, anon, authenticated;
grant execute on function public.sign_birthday_card(uuid, text) to authenticated;


-- open_birthday_card ---------------------------------------------------------------------------------

create function public.open_birthday_card(target_plan_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The birthday person opened their card: opened_at, the first time only
-- (Decided 13). Friends see it as "Priya opened it at 9:14 AM".
-- Errors, checked in this order:
--   RD001 not_signed_in            no signed-in caller
--   RD086 birthday_plan_not_found  no such plan, it isn't the caller's own,
--                                  or its card hasn't gone out
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  update public.birthday_plans p
     set opened_at = coalesce(p.opened_at, pg_catalog.now())
   where p.id = open_birthday_card.target_plan_id
     and p.person_id = caller
     and p.sent_at is not null;

  if not found then
    raise exception using errcode = 'RD086', message = 'birthday_plan_not_found';
  end if;
end;
$$;

comment on function public.open_birthday_card(uuid) is
  'The birthday person opened their sent card: sets opened_at the first time only. Errors: RD001 not_signed_in, RD086 birthday_plan_not_found (no such plan, not their own, or not sent).';

revoke all on function public.open_birthday_card(uuid) from public, anon, authenticated;
grant execute on function public.open_birthday_card(uuid) to authenticated;


-- birthday_cards ---------------------------------------------------------------------------------------

create function public.birthday_cards()
returns table (
  plan_id uuid,
  group_id uuid,
  group_name text,
  group_photo_path text,
  birthday date,
  sent_at timestamptz,
  opened_at timestamptz,
  today boolean,
  notes jsonb)
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Every card sent to the caller, newest first (Builds 19), whether or not
-- they are still in its group:
--   group_name        the group's name when it went out
--   group_photo_path  the group's photo now, for the envelope's seal, or
--                     null (the letter tile)
--   today             whether its day is today in the plan's zone: Home's
--                     card and the envelope (Builds 13, 16)
--   notes             oldest first, [{author_id, author_name, words,
--                     written_at}], less any by someone the caller blocked
--                     (Builds 14)
-- Never a plan that hasn't sent its card, never who hasn't signed. Nothing
-- when signed out.
  select p.id,
         p.group_id,
         p.group_name,
         g.photo_url,
         p.birthday,
         p.sent_at,
         p.opened_at,
         p.sends_at <= pg_catalog.now()
           and pg_catalog.now() < ((p.birthday + 1)::timestamp at time zone p.time_zone),
         coalesce(
           (select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
                     'author_id', n.user_id,
                     'author_name', author.display_name,
                     'words', n.body,
                     'written_at', n.created_at)
                   order by n.created_at, n.id)
              from public.birthday_card_notes n
              join public.profiles author on author.id = n.user_id
             where n.plan_id = p.id
               and not exists (
                     select 1
                       from public.blocks b
                      where b.blocker_id = p.person_id
                        and b.blocked_id = n.user_id)),
           '[]'::jsonb)
    from public.birthday_plans p
    left join public.groups g on g.id = p.group_id
   where p.person_id = (select auth.uid())
     and p.sent_at is not null
   order by p.birthday desc, p.sent_at desc, p.id;
$$;

comment on function public.birthday_cards() is
  'Every birthday card sent to the caller, newest first: plan_id, group_id, group_name (as it was when sent), group_photo_path (the group''s photo now, or null), birthday, sent_at, opened_at, today (its day is today in the plan''s zone), and notes ([{author_id, author_name, words, written_at}], oldest first, less any by people the caller blocked). Empty when signed out.';

revoke all on function public.birthday_cards() from public, anon, authenticated;
grant execute on function public.birthday_cards() to authenticated;


-- queue_birthday_plans: the job ---------------------------------------------------------------------

create function public.queue_birthday_plans(at timestamptz default now())
returns integer
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- at is the moment to run as: now() for pg_cron, any moment for a test.
-- In order:
--   1. Opens a plan for each active member with a birthday, in each of
--      their groups with another active member, whose next birthday is 1 to
--      birthday_plan_days days ahead on their own calendar (their latest
--      phone's zone, else UTC), unless it has one: opens at midnight
--      birthday_plan_days before, sends at midnight on the day, closes at
--      midnight birthday_plan_after_days after, all in that zone, kept
--      (Builds 1, Decided 4). A deleted account, a profile with no birthday
--      and a group of one get none. created_at is at.
--   2. Sends each card due: at midnight on the day, when anyone has signed
--      (Builds 11). sent_at is sends_at; group_name is kept.
--   3. The card push to the birthday person, from 9 AM on the day in the
--      plan's zone (push_birthday_card).
--   4. The crew chat line "Priya's birthday is today", from 9 AM on the
--      day in the plan's zone, once per plan, whether or not anyone signed
--      (Builds 17).
--   5. The heads-up (Builds 10) to each friend who was in the group when
--      the plan opened, at the first 9 AM in their own zone at or after it
--      opened, while the day before hasn't come for them: only for a plan
--      opened on its first day.
--   6. The last call to each friend who hasn't signed, from 9 AM in their
--      own zone on the day before, until the card's midnight (Builds 10).
--   7. The friends' push on the day (Builds 18), from 9 AM in each one's
--      own zone on the day: sent and note_count when the card went out.
-- Every push and the line follow the birthday person's Birthday reminders
-- switch (profiles.birthday_reminders), except the card push, which is
-- theirs. Each push is written once per person and plan; send-push holds a
-- friend's back when they muted the group. Nothing ever goes to the
-- birthday person but their card.
-- Two runs at once take turns on one lock. Runs as its caller, which can
-- only be the database's owner (the grants below), so row-level security
-- doesn't apply. Returns how many plans it opened and cards it sent, plus
-- how many pushes and lines it wrote.
declare
  plan_days integer;
  after_days integer;
  made integer := 0;
  step integer;
  plan record;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('queue_birthday_plans', 0));

  select (c.value #>> '{}')::integer into plan_days
    from public.app_config c where c.key = 'birthday_plan_days';
  select (c.value #>> '{}')::integer into after_days
    from public.app_config c where c.key = 'birthday_plan_after_days';
  if plan_days is null or after_days is null then
    raise exception 'app_config has no value for birthday_plan_days or birthday_plan_after_days';
  end if;

  -- 1. Open.
  with people as (
    select m.group_id, m.user_id, p.birth_month, p.birth_day,
           public.person_time_zone(m.user_id) as zone
      from public.memberships m
      join public.profiles p on p.id = m.user_id
     where m.left_at is null
       and p.deleted_at is null
       and p.birth_month is not null
       and p.birth_day is not null
       and exists (
             select 1
               from public.memberships o
              where o.group_id = m.group_id
                and o.left_at is null
                and o.user_id <> m.user_id)
  ),
  local as (
    select x.*, (queue_birthday_plans.at at time zone x.zone)::date as today
      from people x
  ),
  coming as (
    select l.*,
           case when public.birthday_on(pg_catalog.date_part('year', l.today)::integer,
                                        l.birth_month, l.birth_day) >= l.today
                then public.birthday_on(pg_catalog.date_part('year', l.today)::integer,
                                        l.birth_month, l.birth_day)
                else public.birthday_on(pg_catalog.date_part('year', l.today)::integer + 1,
                                        l.birth_month, l.birth_day)
           end as birthday
      from local l
  )
  insert into public.birthday_plans
    (group_id, person_id, birthday, time_zone, opens_at, sends_at, closes_at, created_at)
  select c.group_id, c.user_id, c.birthday, c.zone,
         (c.birthday - plan_days)::timestamp at time zone c.zone,
         c.birthday::timestamp at time zone c.zone,
         (c.birthday + after_days)::timestamp at time zone c.zone,
         queue_birthday_plans.at
    from coming c
   where c.birthday - c.today between 1 and plan_days
  on conflict on constraint birthday_plans_one_per_birthday do nothing;
  get diagnostics step = row_count;
  made := made + step;

  -- 2. Send.
  update public.birthday_plans p
     set sent_at = p.sends_at,
         group_name = g.name
    from public.groups g
   where g.id = p.group_id
     and p.sent_at is null
     and p.sends_at <= queue_birthday_plans.at
     and queue_birthday_plans.at < ((p.birthday + 1)::timestamp at time zone p.time_zone)
     and exists (select 1 from public.birthday_card_notes n where n.plan_id = p.id);
  get diagnostics step = row_count;
  made := made + step;

  -- 3. The card push.
  for plan in
    select p.id
      from public.birthday_plans p
     where p.sent_at is not null
       and ((p.birthday + time '09:00') at time zone p.time_zone) <= queue_birthday_plans.at
       and queue_birthday_plans.at < ((p.birthday + 1)::timestamp at time zone p.time_zone)
     order by p.id
  loop
    made := made + public.push_birthday_card(plan.id, queue_birthday_plans.at);
  end loop;

  -- 4. The crew chat line.
  insert into public.group_messages (group_id, user_id, kind, data, created_at)
  select p.group_id, null, 'system',
         pg_catalog.jsonb_build_object(
           'line', 'birthday_today',
           'plan_id', p.id::text,
           'person_id', p.person_id::text,
           'person_name', bp.display_name),
         pg_catalog.clock_timestamp()
    from public.birthday_plans p
    join public.profiles bp on bp.id = p.person_id
   where bp.birthday_reminders
     and ((p.birthday + time '09:00') at time zone p.time_zone) <= queue_birthday_plans.at
     and queue_birthday_plans.at < ((p.birthday + 1)::timestamp at time zone p.time_zone)
     and not exists (
           select 1
             from public.group_messages gm
            where gm.kind = 'system'
              and gm.data ->> 'line' = 'birthday_today'
              and gm.data ->> 'plan_id' = p.id::text)
   order by p.id;
  get diagnostics step = row_count;
  made := made + step;

  -- 5 to 7. The friends' pushes, one batch per plan and kind.
  with friends as (
    select p.id as plan_id, p.group_id, p.person_id, p.birthday, p.opens_at,
           p.sends_at, p.sent_at, p.created_at as plan_made,
           m.user_id, m.joined_at,
           queue_birthday_plans.at at time zone public.person_time_zone(m.user_id) as local_now,
           p.opens_at at time zone public.person_time_zone(m.user_id) as local_open,
           public.person_time_zone(m.user_id) as zone
      from public.birthday_plans p
      join public.profiles bp on bp.id = p.person_id
      join public.memberships m
        on m.group_id = p.group_id
       and m.left_at is null
       and m.user_id <> p.person_id
     where bp.birthday_reminders
       and p.opens_at <= queue_birthday_plans.at
       and queue_birthday_plans.at < p.closes_at
  ),
  due as (
    select f.plan_id, f.group_id, f.person_id, f.user_id,
           case
             when f.local_now::date = f.birthday
                  and f.local_now::time >= time '09:00'
               then 'birthday_today'
             when f.local_now::date = f.birthday - 1
                  and f.local_now::time >= time '09:00'
                  and queue_birthday_plans.at < f.sends_at
                  and not exists (
                        select 1 from public.birthday_card_notes n
                         where n.plan_id = f.plan_id and n.user_id = f.user_id)
               then 'birthday_last_call'
             when f.local_now::date < f.birthday - 1
                  and f.joined_at <= f.plan_made
                  and f.plan_made < f.opens_at + interval '1 day'
                  and queue_birthday_plans.at >=
                        case when (f.local_open::date + time '09:00') >= f.local_open
                             then (f.local_open::date + time '09:00') at time zone f.zone
                             else ((f.local_open::date + 1) + time '09:00') at time zone f.zone
                        end
               then 'birthday_heads_up'
           end as kind
      from friends f
  ),
  batches as (
    select d.plan_id, d.group_id, d.person_id, d.kind,
           pg_catalog.array_agg(d.user_id order by d.user_id) as people
      from due d
     where d.kind is not null
       and not exists (
             select 1
               from public.notifications n
              where (n.data ->> 'plan_id') = d.plan_id::text
                and n.kind = d.kind
                and n.user_id = d.user_id)
     group by d.plan_id, d.group_id, d.person_id, d.kind
  )
  select coalesce(sum(public.notify_people(
           b.people, b.kind, null, b.person_id,
           pg_catalog.jsonb_build_object('plan_id', b.plan_id::text)
           || case b.kind
                when 'birthday_heads_up' then pg_catalog.jsonb_build_object(
                  'birthday', (select p.birthday::text from public.birthday_plans p
                                where p.id = b.plan_id))
                when 'birthday_last_call' then pg_catalog.jsonb_build_object(
                  'signed_count', (select pg_catalog.count(*)
                                     from public.birthday_card_notes n
                                     join public.memberships m
                                       on m.group_id = b.group_id
                                      and m.user_id = n.user_id
                                      and m.left_at is null
                                    where n.plan_id = b.plan_id),
                  'group_size', (select pg_catalog.count(*)
                                   from public.memberships m
                                  where m.group_id = b.group_id
                                    and m.left_at is null
                                    and m.user_id <> b.person_id))
                else (select pg_catalog.jsonb_build_object('sent', p.sent_at is not null)
                             || case when p.sent_at is not null
                                     then pg_catalog.jsonb_build_object(
                                            'note_count', (select pg_catalog.count(*)
                                                             from public.birthday_card_notes n
                                                            where n.plan_id = p.id))
                                     else '{}'::jsonb end
                        from public.birthday_plans p
                       where p.id = b.plan_id)
              end,
           b.group_id)), 0)::integer
    into step
    from batches b;
  made := made + step;

  return made;
end;
$$;

comment on function public.queue_birthday_plans(timestamptz) is
  'The birthday plan''s job, as of at (now() by default): opens plans 1 to birthday_plan_days days ahead of a birthday (zone of the person''s latest phone, else UTC; a group of one, no birthday or a deleted account gets none), sends each card at midnight on the day when anyone has signed, and writes from 9 AM the card push (birthday_card), the crew chat line (birthday_today) and, each in the friend''s own zone, the heads-up (birthday_heads_up, to friends in the group when it opened), the last call (birthday_last_call, the day before, to those who haven''t signed) and the day''s push (birthday_today). Each once. The friends'' pushes and the line follow the birthday person''s birthday_reminders. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many plans, cards, pushes and lines it wrote.';

revoke all on function public.queue_birthday_plans(timestamptz)
  from public, anon, authenticated, service_role;


-- Leaving, deleting and changing a birthday ---------------------------------------------------------

create function public.drop_birthday_plans_on_leave()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The birthday person left the group (or was removed, or deleted their
-- account): their plan there goes, with its notes, unless its card has
-- already gone out (Builds 4, 19). A friend who leaves keeps their note.
begin
  delete from public.birthday_plans p
   where p.group_id = new.group_id
     and p.person_id = new.user_id
     and p.sent_at is null;
  return null;
end;
$$;

comment on function public.drop_birthday_plans_on_leave() is
  'Trigger: when someone leaves a group, drops their unsent birthday plans in it, with their notes. Internal.';

revoke all on function public.drop_birthday_plans_on_leave()
  from public, anon, authenticated, service_role;

create trigger memberships_drop_birthday_plans
  after update of left_at on public.memberships
  for each row
  when (old.left_at is null and new.left_at is not null)
  execute function public.drop_birthday_plans_on_leave();


create function public.birthday_plans_follow_profile()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- A deleted account: every plan for them goes, sent cards too (cards stay
-- while the account does, Builds 19), and every note they wrote (Decided
-- 12).
-- A changed birthday: each unsent plan for them moves to the new day in
-- its year, opens, sends and closes with it, notes kept; it is dropped
-- when the new day has already passed on the plan's calendar, or there is
-- no birthday now, or that day already has a plan (Builds 4).
declare
  plan public.birthday_plans;
  moved date;
begin
  if new.deleted_at is not null and old.deleted_at is null then
    delete from public.birthday_plans p where p.person_id = new.id;
    delete from public.birthday_card_notes n where n.user_id = new.id;
    return null;
  end if;

  if new.deleted_at is not null then
    return null;
  end if;

  for plan in
    select * from public.birthday_plans p
     where p.person_id = new.id
       and p.sent_at is null
     order by p.id
       for update
  loop
    moved := case when new.birth_month is null or new.birth_day is null then null
                  else public.birthday_on(pg_catalog.date_part('year', plan.birthday)::integer,
                                          new.birth_month, new.birth_day) end;
    if moved is null
       or moved < (pg_catalog.now() at time zone plan.time_zone)::date
       or exists (
            select 1 from public.birthday_plans o
             where o.group_id = plan.group_id
               and o.person_id = plan.person_id
               and o.birthday = moved
               and o.id <> plan.id)
    then
      delete from public.birthday_plans p where p.id = plan.id;
    elsif moved <> plan.birthday then
      update public.birthday_plans p
         set birthday = moved,
             opens_at = (moved - (plan.birthday - (plan.opens_at at time zone plan.time_zone)::date))
                          ::timestamp at time zone plan.time_zone,
             sends_at = moved::timestamp at time zone plan.time_zone,
             closes_at = (moved + ((plan.closes_at at time zone plan.time_zone)::date - plan.birthday))
                          ::timestamp at time zone plan.time_zone
       where p.id = plan.id;
    end if;
  end loop;
  return null;
end;
$$;

comment on function public.birthday_plans_follow_profile() is
  'Trigger: a deleted account takes every birthday plan for it and every note it wrote; a changed birthday moves each unsent plan to the new day in its year (dropped when that day has passed, there is none, or it already has a plan). Internal.';

revoke all on function public.birthday_plans_follow_profile()
  from public, anon, authenticated, service_role;

create trigger profiles_birthday_plans
  after update of deleted_at, birth_month, birth_day on public.profiles
  for each row
  when (old.deleted_at is distinct from new.deleted_at
        or old.birth_month is distinct from new.birth_month
        or old.birth_day is distinct from new.birth_day)
  execute function public.birthday_plans_follow_profile();


-- queue_birthday_pushes: the week-ahead push gives way (Builds 21) ------------------------------------

-- As 20261206060533_hardening.sql made it, but a person told whose latest
-- phone is at or above birthday_plan_min_app_version isn't told a week
-- ahead: that phone opens the plan, whose heads-up, last call and day's
-- push replace it. Someone with no phone, or whose latest phone is older,
-- is told as before.
create or replace function public.queue_birthday_pushes(at timestamptz default now())
returns integer
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- For each active member (the person told) whose latest phone is below
-- birthday_plan_min_app_version (or who has none): the local time at at in
-- their zone, which is the zone of their most recently registered phone,
-- or UTC with none. When that local time is 09:00 or later, every other
-- active member of their group with birthday_reminders on whose birthday is
-- seven days after that local date gets them a birthday notification,
-- actor the birthday person, data year the birthday's year and days_before
-- 7, unless they already have one for that person and year. A Feb 29
-- birthday is Feb 28 in a year without a Feb 29, so it is told on Feb 21.
-- Deleted profiles are never told nor told about.
-- The few dates seven days ahead (one or two, three at most across every
-- zone) are found first, then the profiles born on each, by month and day,
-- so the birthday people come from the index, not from every profile.
-- notify_people adds actor_name and checks active membership again.
-- Two runs at once take turns on one lock, so nobody is told twice.
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  made integer;
  gate text;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('queue_birthday_pushes', 0));

  select c.value #>> '{}' into gate
    from public.app_config c
   where c.key = 'birthday_plan_min_app_version';

  with told as (
    select m.user_id, m.group_id,
           (queue_birthday_pushes.at at time zone coalesce(latest.time_zone, 'UTC')) as local_time
      from public.memberships m
      join public.profiles p on p.id = m.user_id
      left join lateral (
        select d.time_zone, d.app_version
          from public.device_tokens d
         where d.user_id = m.user_id
         order by d.updated_at desc, d.token
         limit 1
      ) latest on true
     where m.left_at is null
       and p.deleted_at is null
       and (latest.app_version is null
            or not public.app_version_at_least(latest.app_version, gate))
  ),
  ahead as (
    select t.user_id, t.group_id, (t.local_time::date + 7) as birthday
      from told t
     where t.local_time::time >= time '09:00'
  ),
  days as (
    select distinct a.birthday
      from ahead a
  ),
  -- The month and day of a birthday kept on each date: its own, and Feb 29
  -- on a Feb 28 in a year without a Feb 29.
  born_on as (
    select d.birthday,
           pg_catalog.date_part('month', d.birthday)::smallint as birth_month,
           pg_catalog.date_part('day', d.birthday)::smallint as birth_day
      from days d
    union all
    select d.birthday, 2::smallint, 29::smallint
      from days d
     where pg_catalog.date_part('month', d.birthday) = 2
       and pg_catalog.date_part('day', d.birthday) = 28
       -- No Feb 29 that year: the day before Mar 1 is the 28th.
       and pg_catalog.date_part('day',
             pg_catalog.make_date(pg_catalog.date_part('year', d.birthday)::integer, 3, 1)
             - 1) = 28
  ),
  due as (
    select a.user_id as person_told,
           b.user_id as birthday_person,
           pg_catalog.date_part('year', a.birthday)::integer as birthday_year
      from born_on o
      join public.profiles bp
        on bp.birth_month = o.birth_month
       and bp.birth_day = o.birth_day
      join public.memberships b
        on b.user_id = bp.id
       and b.left_at is null
      join ahead a
        on a.group_id = b.group_id
       and a.birthday = o.birthday
       and a.user_id <> b.user_id
     where bp.birthday_reminders
       and bp.deleted_at is null
       and not exists (
         select 1 from public.notifications n
          where n.kind = 'birthday'
            and n.user_id = a.user_id
            and n.actor_id = b.user_id
            and (n.data ->> 'year') = pg_catalog.date_part('year', a.birthday)::integer::text)
  ),
  batches as (
    select d.birthday_person, d.birthday_year,
           pg_catalog.array_agg(d.person_told order by d.person_told) as people
      from due d
     group by d.birthday_person, d.birthday_year
  )
  select coalesce(sum(public.notify_people(
           b.people, 'birthday', null, b.birthday_person,
           pg_catalog.jsonb_build_object('year', b.birthday_year, 'days_before', 7))), 0)::integer
    into made
    from batches b;

  return made;
end;
$$;

comment on function public.queue_birthday_pushes(timestamptz) is
  'Writes a birthday notification, once a year, to every other active member of any group of each person with birthday_reminders on, seven days before their birthday, from 09:00 in the zone of the person told (latest phone''s, else UTC), unless that latest phone is at or above birthday_plan_min_app_version (it opens the birthday plan instead, bday-1). One row per person told, in the oldest group they share with the birthday person, by their own joined_at. Feb 29 is counted from Feb 28 in other years. Deleted profiles are skipped. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many notifications it wrote.';

revoke all on function public.queue_birthday_pushes(timestamptz)
  from public, anon, authenticated, service_role;


-- Schedule ----------------------------------------------------------------------------------------------

-- pg_cron runs a job as the role that scheduled it, the database's owner
-- here. Every 15 minutes, as queue_birthday_pushes, so a card goes out by
-- 00:15 and a push lands by 09:15 in each zone. cron.schedule with a job
-- name replaces a job of that name, so this can run again safely.
select cron.schedule(
  'queue_birthday_plans',
  '*/15 * * * *',
  'select public.queue_birthday_plans()'
);
