-- Bring list (Sprint 12): events.bring_list_on and the slots table, the four
-- server functions that write it, and the slot_removed push.
--
-- The host switches an event's bring list on in the create or edit form
-- (create_event, update_event: bring_list_on). Anyone in the group then adds
-- things to it, and each friend claims one thing per event; Undo gives it
-- back (build notes, set 9). Switching the list off keeps its slots, which
-- the app hides; switching it on again shows them. A date poll starts with
-- it off (create_poll), and a poll can't be edited, so a poll never has one.
-- The next event of a repeat copies the switch, never the slots
-- (make_next_repeats).
--
-- slots are read by the active members of the event's group and written
-- only through these, each running as its owner:
--   add_slot      a member adds a thing to an event whose list is on
--   claim_slot    a member claims a thing: one conditional update, so of two
--                 claims at once exactly one wins and the other is told it
--                 is taken. One claim per person per event, with
--                 slots_one_claim_per_person as the backstop
--   unclaim_slot  the person who claimed it gives it back (Undo)
--   remove_slot   the host removes any thing; the person who added it
--                 removes it while nobody but they has claimed it. The host
--                 removing a thing a friend claimed tells that friend
--                 (slot_removed)
-- And by two triggers:
--   cancelling an event deletes its slots (clear_slots_on_cancel)
--   leaving or being removed from a group, deleting the account included,
--   gives back the person's claims on that group's events; what they added
--   stays (release_claims_on_leave)
--
-- slot_removed: one push and bell row to the friend whose claim the host
-- took off, with the event, the host as actor, and data.label. It always
-- goes, as a cancel does: no notification setting gates it.
--
-- Errors (SQLSTATE, then the message the app reads):
--   RD039  bring_list_off   add_slot, claim_slot: the event's bring list is
--                           off
--   RD040  slot_not_found   claim_slot, unclaim_slot, remove_slot: no such
--                           slot, or the caller isn't an active member of
--                           its event's group (the same error, so nothing is
--                           revealed)
--   RD041  slot_taken       claim_slot: someone else has claimed it
--   RD042  already_claimed  claim_slot: the caller has claimed another thing
--                           on this event
--   RD043  not_your_slot    unclaim_slot: the caller hasn't claimed it.
--                           remove_slot: the caller isn't the host, and
--                           either didn't add it or a friend has claimed it
--   RD044  too_many_slots   add_slot: the event has slots_max_per_event
--                           things already
-- Used again here: RD001 not_signed_in; RD007 event_not_found (add_slot: no
-- such event, or the caller isn't an active member of its group); RD015
-- event_cancelled (all four).
--   23514  check_violation  add_slot: the label is empty once trimmed,
--                           breaks a name rule, or is longer than
--                           slot_label_max_length
-- The next free code is RD045.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema, as Sprint 1's do (see the
-- top of 20261128163602_create_crew_and_invites.sql for why).


-- Limits ---------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('slot_label_max_length', '40'),
  ('slots_max_per_event', '30');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; chat_message_max_length and chat_keep_days; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; slot_label_max_length and slots_max_per_event. Readable without signing in.';


-- events: the bring list switch ----------------------------------------------

alter table public.events
  add column bring_list_on boolean not null default false;

comment on column public.events.bring_list_on is
  'Whether the event shows its bring list. Set by the host in create_event and update_event. Off keeps the slots, hidden; on shows them again. Copied to the next event of a repeat.';

-- create_event and update_event run as the caller, so the column needs the
-- same grants as the form's other fields.
grant insert (bring_list_on) on public.events to authenticated;
grant update (bring_list_on) on public.events to authenticated;


-- slots ----------------------------------------------------------------------

create table public.slots (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events (id) on delete cascade,
  label text not null,
  added_by uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  claimed_by uuid references public.profiles (id),
  claimed_at timestamptz,

  -- Sprint 1's four name rules, as events.title has them. add_slot trims
  -- first. The length is slot_label_max_length (slots_label_max_length).
  constraint slots_label_trimmed check (label ~ '^\S(.*\S)?$'),
  constraint slots_label_one_line check (label !~ '[[:cntrl:]  ]'),
  constraint slots_label_no_direction_override
    check (label !~ '[‪-‮⁦-⁩]'),
  constraint slots_label_visible
    check (label ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]'),
  constraint slots_claim_whole
    check ((claimed_by is null) = (claimed_at is null))
);

comment on table public.slots is
  'The bring list: the things an event''s guests bring. Anyone in the group adds; each person claims one thing per event; the adder removes an unclaimed thing, the host any. Cancelling the event deletes them. Read by the active members of the event''s group; written only through add_slot, claim_slot, unclaim_slot and remove_slot.';
comment on column public.slots.label is
  'What to bring, trimmed, one line, 1 to slot_label_max_length characters.';
comment on column public.slots.added_by is
  'Who added it. Stays when they leave the group.';
comment on column public.slots.claimed_by is
  'Who is bringing it, or null while it is open. At most one per person per event. Cleared when they leave the group.';
comment on column public.slots.claimed_at is
  'When it was claimed: set with claimed_by, cleared with it.';

-- One claim per person per event: the backstop for claim_slot's own check.
create unique index slots_one_claim_per_person
  on public.slots (event_id, claimed_by)
  where claimed_by is not null;

create index slots_event_id_idx on public.slots (event_id, created_at);
create index slots_added_by_idx on public.slots (added_by);
create index slots_claimed_by_idx on public.slots (claimed_by) where claimed_by is not null;

create trigger slots_label_max_length
  before insert or update of label on public.slots
  for each row
  execute function public.enforce_max_length('label', 'slot_label_max_length');

-- A before-insert trigger on slots that refuses a thing past
-- slots_max_per_event on its event: RD044 too_many_slots. add_slot holds the
-- event's row, so two adds at once take turns and both count right.
-- Nobody calls it directly; it only runs as a trigger.
create function public.check_slot_count()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
declare
  max_count integer;
begin
  select (c.value #>> '{}')::integer
    into max_count
    from public.app_config c
   where c.key = 'slots_max_per_event';

  if max_count is null then
    raise exception 'app_config has no value for slots_max_per_event';
  end if;

  if (select count(*) from public.slots s where s.event_id = new.event_id) >= max_count then
    raise exception using errcode = 'RD044', message = 'too_many_slots';
  end if;

  return new;
end;
$$;

revoke all on function public.check_slot_count() from public, anon, authenticated;

create trigger slots_max_per_event
  before insert on public.slots
  for each row
  execute function public.check_slot_count();


-- Access rules ---------------------------------------------------------------

alter table public.slots enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them back, then give back reading only: every write is a server
-- function.
revoke all on table public.slots from anon, authenticated;
grant select on table public.slots to authenticated;

create policy "Members read their group's bring lists"
  on public.slots
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.events e
       where e.id = slots.event_id
         and public.is_group_member(e.group_id)
    )
  );


-- notifications: slot_removed ------------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known check (kind in (
    'event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge', 'santa_nudge',
    'santa_drawn', 'reminder', 'poll_new', 'poll_nudge', 'poll_picked', 'birthday',
    'chat_message', 'expense_new', 'balance_paid', 'balance_nudge', 'slot_removed'));

comment on column public.notifications.kind is
  'event_new, event_changed, event_cancelled, rsvp_nudge, santa_nudge, santa_drawn, reminder, poll_new, poll_nudge, poll_picked, birthday, chat_message, expense_new, balance_paid, balance_nudge or slot_removed.';
comment on column public.notifications.data is
  'Snapshots, so the row reads the same later: title, starts_at (UTC ISO 8601) or starts_on, time_zone, actor_name; changed (time, place) for event_changed; lead (week, day, hours) for reminder. A poll has no day, so poll_new and poll_nudge carry neither starts_at nor starts_on; poll_picked carries the picked one. birthday has no event: actor_name (the birthday person''s first name), year (the calendar year of the birthday) and days_before (7: it is told a week ahead), never a year of birth or age. chat_message is one row per chat until it is read: actor_name (the latest sender), sender_ids (latest first), message_count, and pending and sending ([{message_id, actor_name}], for send-push), never a message''s text. expense_new (with the event): expense_id, amount_cents, share_cents, note. balance_paid (no event): side (debtor or creditor: who marked), debtor_id, creditor_id, amount_cents, share_count, paid_at (UTC ISO 8601, microseconds), and expense_id, note and title when every share marked is on one cost. balance_nudge (no event): amount_cents. slot_removed (with the event): label, the thing the host took off. Amounts in cents, never written out. Exact moments, never written-out times.';
comment on column public.notifications.actor_id is
  'Who did it: the host for an event, a nudge, a draw or a thing taken off the bring list; the birthday person for birthday; the latest sender for chat_message; the payer for expense_new; who marked for balance_paid; the creditor for balance_nudge. Null for a reminder.';


-- create_event and update_event: bring_list_on ---------------------------------

-- The new parameter comes last with a default, so a call written for the
-- Sprint 5 signature, by name or by position, still works. The old
-- signatures are dropped rather than left beside the new ones: PostgREST
-- can't choose between two functions that both fit a call.
drop function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer);
drop function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer);

-- create_event: as Sprint 5 made it, and now with the bring list switch.
create function public.create_event(
  event_group_id uuid,
  event_title text,
  event_starts_at timestamptz default null,
  event_starts_on date default null,
  event_place_name text default null,
  event_address text default null,
  event_note text default null,
  secret_santa_on boolean default false,
  new_event_id uuid default null,
  event_time_zone text default null,
  event_repeat_unit text default null,
  event_repeat_every integer default null,
  bring_list_on boolean default false
)
returns uuid
language plpgsql
volatile
security invoker
set search_path = pg_catalog, pg_temp
as $$
-- new_event_id is the id the phone picked (Sprint 2, decision 23), so a send
-- that is retried can't make a second event. Null: the database makes the
-- id.
--   No event has the id:      the event is made with it.
--   The caller's own event in event_group_id has it: a retry. Returns the
--                             id and changes nothing, whatever the other
--                             fields say.
--   Any other event has it:   RD008.
-- event_time_zone is the phone's IANA zone name. Null is 'UTC', for a phone
-- built before Sprint 5.
-- event_repeat_unit and event_repeat_every are the repeat: both null for
-- Never, or a unit (day, week, month, year) and 1 to repeat_every_max.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     the caller isn't an active member of the group, or
--                          there is no such group
--   RD008 event_id_taken   new_event_id belongs to an event that isn't the
--                          caller's own in this group. The same error whoever
--                          made it and wherever it is
--   23514 check_violation  the title is empty once trimmed or breaks a name
--                          rule; a place name, address or note breaks its
--                          rule; a field is longer than its app_config
--                          limit; the event has both a time and a day, or
--                          neither; the zone isn't a zone name; the repeat
--                          is half set, an unknown unit, or out of range. A
--                          retry returns before any field is read
-- bring_list_on (Sprint 12) switches the event's bring list on; a null is
-- off.
-- Every text but the zone is trimmed here, and an optional one that is empty
-- once trimmed is stored as null. A null secret_santa_on is off. Runs as the
-- caller, so the access rules decide what it may write. All the writes
-- happen, or none do.
declare
  caller constant uuid := auth.uid();
  made_event_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(event_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  -- A retry of a send that was saved.
  if exists (
    select 1 from public.events e
     where e.id = new_event_id
       and e.creator_id = caller
       and e.group_id = event_group_id
  ) then
    return new_event_id;
  end if;

  -- An id already in use, even by an event the caller can't see, makes the
  -- insert do nothing rather than fail with a duplicate key.
  insert into public.events as e
    (id, group_id, creator_id, title, note, starts_at, starts_on, place_name, address,
     time_zone, repeat_unit, repeat_every, bring_list_on)
  values (
    coalesce(new_event_id, gen_random_uuid()),
    event_group_id,
    caller,
    regexp_replace(coalesce(event_title, ''), '^\s+|\s+$', '', 'g'),
    nullif(regexp_replace(coalesce(event_note, ''), '^\s+|\s+$', '', 'g'), ''),
    event_starts_at,
    event_starts_on,
    nullif(regexp_replace(coalesce(event_place_name, ''), '^\s+|\s+$', '', 'g'), ''),
    nullif(regexp_replace(coalesce(event_address, ''), '^\s+|\s+$', '', 'g'), ''),
    coalesce(event_time_zone, 'UTC'),
    event_repeat_unit,
    event_repeat_every,
    coalesce(create_event.bring_list_on, false)
  )
  on conflict (id) do nothing
  returning e.id into made_event_id;

  if made_event_id is null then
    -- Two sends of the same event at once: the second waits for the first,
    -- then finds it here and is a retry.
    if exists (
      select 1 from public.events e
       where e.id = new_event_id
         and e.creator_id = caller
         and e.group_id = event_group_id
    ) then
      return new_event_id;
    end if;
    raise exception using errcode = 'RD008', message = 'event_id_taken';
  end if;

  if coalesce(secret_santa_on, false) then
    insert into public.secret_santa (event_id) values (made_event_id);
  end if;

  return made_event_id;
end;
$$;


comment on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean) is
  'Makes an event in the caller''s group, with the caller as host, in the phone''s time zone (UTC if none is sent), with its repeat, its Secret Santa row when secret_santa_on, and its bring list on when bring_list_on. Takes the phone''s id in new_event_id, or makes one; sending the same id again returns the same event and changes nothing. Returns the event''s id. Errors: RD001 not_signed_in, RD006 not_a_member, RD008 event_id_taken, 23514 a bad field.';

revoke all on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean)
  from public, anon, authenticated;
grant execute on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean)
  to authenticated;

-- update_event: as Sprint 7 left it, and now with the bring list switch.
create function public.update_event(
  target_event_id uuid,
  event_title text,
  event_starts_at timestamptz default null,
  event_starts_on date default null,
  event_place_name text default null,
  event_address text default null,
  event_note text default null,
  secret_santa_on boolean default false,
  event_time_zone text default null,
  event_repeat_unit text default null,
  event_repeat_every integer default null,
  bring_list_on boolean default false
)
returns void
language plpgsql
volatile
security invoker
set search_path = pg_catalog, pg_temp
as $$
-- The edit form sends every field, so every field is replaced: a field left
-- out is cleared, the repeat included (left out is Never). The one
-- exception is event_time_zone: null keeps the event's zone, so a phone
-- built before Sprint 5 doesn't move it to UTC. The group, the host,
-- created_at, the status and the series have no parameter and never change
-- here.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, the caller can't see it,
--                          or the caller isn't its host and an active member
--                          of its group (the same error, so nothing is
--                          revealed)
--   RD015 event_cancelled  the event is cancelled. Nothing is saved
--   RD018 event_polling    the event is a date poll still picking its day.
--                          Nothing is saved
--   23514 check_violation  as create_event. Only once the event is found, so
--                          someone who can't change it learns nothing from a
--                          bad field
--   RD009 already_drawn    secret_santa_on is off and the event's names are
--                          drawn, so its Secret Santa can't be turned off
--                          (Sprint 3 note, decision 1). Nothing is saved
-- bring_list_on (Sprint 12) switches the bring list on or off; a null is
-- off. Off keeps the event's slots, which the app hides, and on shows them
-- again.
-- Text is trimmed and blanks become null, as in create_event. A null
-- secret_santa_on is off. Runs as the caller, so the access rules decide
-- which event it may change. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  event_status text;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  -- Locking the row asks the update policy as well as the select one, so it
  -- finds only an event the caller hosts in a group they are still in. Two
  -- saves of the same event, or a save and a cancel or a pick, take turns; a
  -- save that waited reads the new status here.
  select e.status
    into event_status
    from public.events e
   where e.id = target_event_id
     for no key update;

  if not found then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if event_status = 'polling' then
    raise exception using errcode = 'RD018', message = 'event_polling';
  end if;

  update public.events e
     set title = regexp_replace(coalesce(event_title, ''), '^\s+|\s+$', '', 'g'),
         note = nullif(regexp_replace(coalesce(event_note, ''), '^\s+|\s+$', '', 'g'), ''),
         starts_at = event_starts_at,
         starts_on = event_starts_on,
         place_name = nullif(regexp_replace(coalesce(event_place_name, ''), '^\s+|\s+$', '', 'g'), ''),
         address = nullif(regexp_replace(coalesce(event_address, ''), '^\s+|\s+$', '', 'g'), ''),
         time_zone = coalesce(event_time_zone, e.time_zone),
         repeat_unit = event_repeat_unit,
         repeat_every = event_repeat_every,
         bring_list_on = coalesce(update_event.bring_list_on, false)
   where e.id = target_event_id;

  if coalesce(secret_santa_on, false) then
    insert into public.secret_santa as ss (event_id)
    values (target_event_id)
    on conflict (event_id) do nothing;
  else
    -- A draw that commits after this check is still caught: the delete
    -- waits for the draw's row lock and secret_santa_keep_after_draw then
    -- sees drawn_at.
    if exists (
      select 1 from public.secret_santa ss
       where ss.event_id = target_event_id
         and ss.drawn_at is not null
    ) then
      raise exception using errcode = 'RD009', message = 'already_drawn';
    end if;

    delete from public.secret_santa ss
     where ss.event_id = target_event_id;
  end if;
end;
$$;

comment on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer, boolean) is
  'Replaces every field of an event the caller hosts, its repeat and bring list switch included (a null zone keeps the event''s), and turns its Secret Santa row on or off to match; off is refused once names are drawn. The bring list switched off keeps its slots. Refused for a cancelled event and for a date poll. Errors: RD001 not_signed_in, RD007 event_not_found, RD015 event_cancelled, RD018 event_polling, 23514 a bad field, RD009 already_drawn.';

revoke all on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer, boolean)
  from public, anon, authenticated;
grant execute on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer, boolean)
  to authenticated;


-- make_next_repeats: copies bring_list_on ----------------------------------------

-- As Sprint 5 made it, and the next event now copies the bring list switch
-- (never the slots). Its grants and schedule are unchanged.
create or replace function public.make_next_repeats(at timestamptz default now())
returns integer
language plpgsql
volatile
security invoker
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- The latest event of a series (the one with the latest ends_at, ties
-- broken by id) makes the next one when:
--   its repeat is set (an event set back to Never ends the series);
--   its day has ended (ends_at <= at);
--   its host is still an active member of its group. A host who left can't
--   change or cancel what would be made, so their series stops; it picks up
--   again if they rejoin.
-- Cancelled or not (decision 2).
-- The next event copies the title, note, place name, address, zone, repeat,
-- host, group, series and whether its bring list is on (Sprint 12); never
-- the slots. Its day is the first step of the repeat whose day
-- hasn't ended at at, so missed steps are skipped, not made. A time keeps
-- the same clock time in the zone: the day and the clock time are put
-- together in local time and only then turned into a moment, so it moves
-- with daylight saving. A day with no time stays a day.
--
-- A monthly step from a fourth weekday that is also its month's last can't
-- tell from that day alone whether it means "fourth" or "last". The events
-- before it in the series decide: walking back over days that are both, the
-- first one that is a fifth weekday means last; anything else means fourth.
-- A yearly Feb 28 in a year that isn't a leap year is read the same way: a
-- Feb 29 before it, over earlier Feb 28s, means Feb 29.
--
-- Runs twice, makes nothing the second time: once made, the next event is
-- the series' latest, and its day hasn't ended. Two runs at once take turns
-- on one lock. A copy a check now refuses (a limit lowered since) is skipped
-- with a warning, and the rest are still made.
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  tip record;
  earlier record;
  made integer := 0;
  tip_day date;
  tip_clock time;
  earlier_day date;
  last_weekday boolean;
  leap_day boolean;
  steps integer;
  next_day date;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('make_next_repeats', 0));

  for tip in
    select e.*
      from public.events e
     where e.repeat_unit is not null
       and e.ends_at <= make_next_repeats.at
       and not exists (
         select 1 from public.events later
          where later.series_id = e.series_id
            and (later.ends_at, later.id) > (e.ends_at, e.id))
       and exists (
         select 1 from public.memberships m
          where m.group_id = e.group_id
            and m.user_id = e.creator_id
            and m.left_at is null)
     order by e.ends_at, e.id
  loop
    tip_day := coalesce((tip.starts_at at time zone tip.time_zone)::date, tip.starts_on);
    tip_clock := (tip.starts_at at time zone tip.time_zone)::time;
    last_weekday := false;
    leap_day := false;

    if tip.repeat_unit = 'month'
       and extract(day from tip_day) between 22 and 28
       and extract(month from tip_day + 7) <> extract(month from tip_day)
    then
      for earlier in
        select e.starts_at, e.starts_on, e.time_zone, e.repeat_unit
          from public.events e
         where e.series_id = tip.series_id
           and (e.ends_at, e.id) < (tip.ends_at, tip.id)
         order by e.ends_at desc, e.id desc
      loop
        earlier_day := coalesce((earlier.starts_at at time zone earlier.time_zone)::date,
                                earlier.starts_on);
        exit when earlier.repeat_unit is distinct from 'month'
               or extract(isodow from earlier_day) <> extract(isodow from tip_day);
        if extract(day from earlier_day) >= 29 then
          last_weekday := true;
          exit;
        end if;
        exit when not (extract(day from earlier_day) between 22 and 28
                       and extract(month from earlier_day + 7) <> extract(month from earlier_day));
      end loop;
    elsif tip.repeat_unit = 'year'
       and extract(month from tip_day) = 2 and extract(day from tip_day) = 28
       and extract(day from pg_catalog.make_date(extract(year from tip_day)::integer, 3, 1) - 1) = 28
    then
      for earlier in
        select e.starts_at, e.starts_on, e.time_zone, e.repeat_unit
          from public.events e
         where e.series_id = tip.series_id
           and (e.ends_at, e.id) < (tip.ends_at, tip.id)
         order by e.ends_at desc, e.id desc
      loop
        earlier_day := coalesce((earlier.starts_at at time zone earlier.time_zone)::date,
                                earlier.starts_on);
        exit when earlier.repeat_unit is distinct from 'year'
               or extract(month from earlier_day) <> 2;
        if extract(day from earlier_day) = 29 then
          leap_day := true;
          exit;
        end if;
        exit when not (extract(day from earlier_day) = 28
                       and extract(day from pg_catalog.make_date(
                             extract(year from earlier_day)::integer, 3, 1) - 1) = 28);
      end loop;
    end if;

    steps := 0;
    loop
      steps := steps + 1;
      next_day := public.repeat_day(tip_day, tip.repeat_unit, tip.repeat_every, steps,
                                    last_weekday, leap_day);
      exit when ((next_day + 1)::timestamp at time zone tip.time_zone) > make_next_repeats.at;
    end loop;

    begin
      insert into public.events
        (group_id, creator_id, title, note, starts_at, starts_on, place_name, address,
         time_zone, repeat_unit, repeat_every, series_id, bring_list_on)
      values (
        tip.group_id,
        tip.creator_id,
        tip.title,
        tip.note,
        case when tip.starts_at is not null
             then (next_day + tip_clock) at time zone tip.time_zone end,
        case when tip.starts_on is not null then next_day end,
        tip.place_name,
        tip.address,
        tip.time_zone,
        tip.repeat_unit,
        tip.repeat_every,
        tip.series_id,
        tip.bring_list_on
      );
      made := made + 1;
    exception when check_violation then
      raise warning 'make_next_repeats skipped the series %: %', tip.series_id, sqlerrm;
    end;
  end loop;

  return made;
end;
$$;


comment on function public.make_next_repeats(timestamptz) is
  'Makes the next event of every repeat whose latest event has ended by at (now() by default): a copy, without Secret Santa, replies or bring list slots but with the bring list switch, on the first step of the repeat whose day hasn''t ended, at the same clock time in its zone. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many it made.';


-- Triggers -------------------------------------------------------------------

-- An after-update trigger on events: when an event becomes cancelled, its
-- slots are deleted, in the same transaction as the cancel (build notes:
-- "the chat and bring list go too"). add_slot holds the event's row while it
-- adds, so a thing can't slip in beside a cancel. Runs as its owner, because
-- nobody has a grant to delete slots.
-- Nobody calls it directly; it only runs as a trigger.
create function public.clear_slots_on_cancel()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
begin
  delete from public.slots s where s.event_id = new.id;
  return null;
end;
$$;

revoke all on function public.clear_slots_on_cancel() from public, anon, authenticated;

create trigger events_clear_slots
  after update of status on public.events
  for each row
  when (new.status = 'cancelled' and old.status is distinct from 'cancelled')
  execute function public.clear_slots_on_cancel();

-- An after-update trigger on memberships: when someone leaves a group, is
-- removed from it (remove_from_group) or deletes their account
-- (delete_account), which all set left_at, their claims on that group's
-- events are given back, so the things are open again. What they added
-- stays. Runs as its owner, because nobody has a grant to write slots.
-- Nobody calls it directly; it only runs as a trigger.
create function public.release_claims_on_leave()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
begin
  update public.slots s
     set claimed_by = null,
         claimed_at = null
   where s.claimed_by = new.user_id
     and s.event_id in (
           select e.id from public.events e where e.group_id = new.group_id);
  return null;
end;
$$;

revoke all on function public.release_claims_on_leave() from public, anon, authenticated;

create trigger memberships_release_claims
  after update of left_at on public.memberships
  for each row
  when (old.left_at is null and new.left_at is not null)
  execute function public.release_claims_on_leave();


-- Server functions -----------------------------------------------------------

-- add_slot: a member adds a thing to an event's bring list.
create function public.add_slot(slot_event_id uuid, slot_label text)
returns public.slots
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The label is trimmed here. Holds the event's row to the end, so two adds
-- take turns on the count and an add and a cancel take turns.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, or the caller isn't an
--                          active member of its group
--   RD015 event_cancelled  the event is cancelled
--   RD039 bring_list_off   the event's bring list is off
--   23514 check_violation  the label is empty once trimmed, breaks a name
--                          rule, or is longer than slot_label_max_length
--   RD044 too_many_slots   the event has slots_max_per_event things
declare
  caller constant uuid := auth.uid();
  event_group_id uuid;
  event_status text;
  list_on boolean;
  made public.slots;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id
    into event_group_id
    from public.events e
   where e.id = slot_event_id;

  if event_group_id is null or not public.is_group_member(event_group_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  select e.status, e.bring_list_on
    into event_status, list_on
    from public.events e
   where e.id = slot_event_id
     for no key update;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if not list_on then
    raise exception using errcode = 'RD039', message = 'bring_list_off';
  end if;

  insert into public.slots (event_id, label, added_by)
  values (
    slot_event_id,
    pg_catalog.regexp_replace(coalesce(slot_label, ''), '^\s+|\s+$', '', 'g'),
    caller)
  returning * into made;

  return made;
end;
$$;

comment on function public.add_slot(uuid, text) is
  'A member adds a thing to an event''s bring list, as its adder. The label is trimmed. Returns the slots row. Errors: RD001 not_signed_in, RD007 event_not_found, RD015 event_cancelled, RD039 bring_list_off, 23514 a bad label, RD044 too_many_slots.';

revoke all on function public.add_slot(uuid, text) from public, anon, authenticated;
grant execute on function public.add_slot(uuid, text) to authenticated;

-- claim_slot: a member claims a thing on the bring list.
create function public.claim_slot(target_slot_id uuid)
returns public.slots
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The claim is one update that only takes an open thing, so of two claims
-- at once exactly one wins: the other waits, finds it taken and gets
-- RD041. Claiming a thing the caller already holds succeeds and changes
-- nothing, so a retried send is safe.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD040 slot_not_found   there is no such slot, or the caller isn't an
--                          active member of its event's group
--   RD015 event_cancelled  the event is cancelled
--   RD039 bring_list_off   the event's bring list is off
--   RD042 already_claimed  the caller holds another thing on this event.
--                          Two claims at once by the same person on two
--                          things meet slots_one_claim_per_person, which is
--                          read as the same error
--   RD041 slot_taken       someone else holds it
declare
  caller constant uuid := auth.uid();
  slot_event uuid;
  event_group_id uuid;
  event_status text;
  list_on boolean;
  claimed public.slots;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select s.event_id, e.group_id, e.status, e.bring_list_on
    into slot_event, event_group_id, event_status, list_on
    from public.slots s
    join public.events e on e.id = s.event_id
   where s.id = target_slot_id;

  if slot_event is null or not public.is_group_member(event_group_id) then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if not list_on then
    raise exception using errcode = 'RD039', message = 'bring_list_off';
  end if;

  if exists (
    select 1 from public.slots s
     where s.event_id = slot_event
       and s.claimed_by = caller
       and s.id <> target_slot_id
  ) then
    raise exception using errcode = 'RD042', message = 'already_claimed';
  end if;

  begin
    update public.slots s
       set claimed_by = caller,
           claimed_at = pg_catalog.now()
     where s.id = target_slot_id
       and s.claimed_by is null
    returning * into claimed;
  exception when unique_violation then
    raise exception using errcode = 'RD042', message = 'already_claimed';
  end;

  if claimed.id is not null then
    return claimed;
  end if;

  -- Taken meanwhile, already the caller's, or removed meanwhile.
  select * into claimed from public.slots s where s.id = target_slot_id;

  if claimed.id is null then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  if claimed.claimed_by = caller then
    return claimed;
  end if;

  raise exception using errcode = 'RD041', message = 'slot_taken';
end;
$$;

comment on function public.claim_slot(uuid) is
  'A member claims an open thing on an event''s bring list: one claim per person per event, and of two claims at once exactly one wins. Claiming one the caller already holds succeeds and changes nothing. Returns the slots row. Errors: RD001 not_signed_in, RD040 slot_not_found, RD015 event_cancelled, RD039 bring_list_off, RD042 already_claimed, RD041 slot_taken.';

revoke all on function public.claim_slot(uuid) from public, anon, authenticated;
grant execute on function public.claim_slot(uuid) to authenticated;

-- unclaim_slot: the person who claimed a thing gives it back (Undo).
create function public.unclaim_slot(target_slot_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD040 slot_not_found   there is no such slot, or the caller isn't an
--                          active member of its event's group
--   RD015 event_cancelled  the event is cancelled
--   RD043 not_your_slot    the caller hasn't claimed it (nobody has, or a
--                          friend has)
declare
  caller constant uuid := auth.uid();
  slot_event uuid;
  event_group_id uuid;
  event_status text;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select s.event_id, e.group_id, e.status
    into slot_event, event_group_id, event_status
    from public.slots s
    join public.events e on e.id = s.event_id
   where s.id = target_slot_id;

  if slot_event is null or not public.is_group_member(event_group_id) then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  update public.slots s
     set claimed_by = null,
         claimed_at = null
   where s.id = target_slot_id
     and s.claimed_by = caller;

  if not found then
    raise exception using errcode = 'RD043', message = 'not_your_slot';
  end if;
end;
$$;

comment on function public.unclaim_slot(uuid) is
  'The person who claimed a thing on a bring list gives it back. Errors: RD001 not_signed_in, RD040 slot_not_found, RD015 event_cancelled, RD043 not_your_slot.';

revoke all on function public.unclaim_slot(uuid) from public, anon, authenticated;
grant execute on function public.unclaim_slot(uuid) to authenticated;

-- remove_slot: a thing comes off the bring list.
create function public.remove_slot(target_slot_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The host (events.creator_id) removes any thing. The person who added it
-- removes it while it is open or they hold it themselves. When the host
-- removes a thing a friend holds, that friend is told (slot_removed, with
-- the label). Holds the slot's row while it decides, so a claim that lands
-- meanwhile waits and then finds it gone.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD040 slot_not_found   there is no such slot, or the caller isn't an
--                          active member of its event's group
--   RD015 event_cancelled  the event is cancelled
--   RD043 not_your_slot    the caller isn't the host, and didn't add it or
--                          a friend holds it
declare
  caller constant uuid := auth.uid();
  slot public.slots;
  event_group_id uuid;
  event_status text;
  host uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id
    into event_group_id
    from public.slots s
    join public.events e on e.id = s.event_id
   where s.id = target_slot_id;

  if event_group_id is null or not public.is_group_member(event_group_id) then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  select * into slot from public.slots s where s.id = target_slot_id for update;

  if slot.id is null then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  select e.status, e.creator_id
    into event_status, host
    from public.events e
   where e.id = slot.event_id;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if caller is distinct from host
     and not (caller = slot.added_by
              and (slot.claimed_by is null or slot.claimed_by = caller))
  then
    raise exception using errcode = 'RD043', message = 'not_your_slot';
  end if;

  delete from public.slots s where s.id = target_slot_id;

  if caller = host and slot.claimed_by is not null and slot.claimed_by <> caller then
    perform public.notify_people(
      array[slot.claimed_by], 'slot_removed', slot.event_id, caller,
      pg_catalog.jsonb_build_object('label', slot.label));
  end if;
end;
$$;

comment on function public.remove_slot(uuid) is
  'Takes a thing off a bring list: the host any thing, the adder one nobody but they holds. The host taking off a friend''s claim tells that friend (slot_removed). Errors: RD001 not_signed_in, RD040 slot_not_found, RD015 event_cancelled, RD043 not_your_slot.';

revoke all on function public.remove_slot(uuid) from public, anon, authenticated;
grant execute on function public.remove_slot(uuid) to authenticated;
