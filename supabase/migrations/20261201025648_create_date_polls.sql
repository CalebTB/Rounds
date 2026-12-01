-- Find a date (Sprint 7): date_poll_options and date_poll_votes, and a date
-- poll as an event with status polling.
--
-- A date poll is an event row like any other (title, place name, address,
-- note, time zone, host), with status polling and no day yet: no starts_at,
-- no starts_on, no ends_at and no repeat. It offers 2 to poll_max_days days
-- in date_poll_options, each joined with the poll's one time and stored as
-- an exact moment in starts_at, so a friend in another time zone votes on
-- their own local time. A poll with no time stores plain dates in
-- starts_on. Each member answers Can (available true) or Can't (false) per
-- day in date_poll_votes; no row is no answer yet.
--
-- The life of a poll:
--   create_poll     the host sends it. The event is made with status polling
--                   and its options, and the host starts as Can on every day
--                   (Sprint 7 note, decision 1). Every member but the host is
--                   told (poll_new).
--   vote_on_poll    each active member, the host too, answers a day, and can
--                   change it until the host picks or cancels.
--   send_nudge      the host nudges a member with no vote at all ('poll'),
--                   once in 24 hours, as for the other kinds (poll_nudge).
--   pick_poll_day   the host picks a day still to come (decision 4). The
--                   event takes the option's start, status scheduled and its
--                   ends_at, as any event; everyone whose vote on that day is
--                   Can, and the host, gets a Going reply; everyone else has
--                   no reply, so is asked. Every member but the host is told
--                   the day (poll_picked). Reminders are then built as for
--                   any scheduled event.
--   cancel_event    the host cancels the poll instead (decision 3). Those
--                   who voted are told (event_cancelled), as those who
--                   replied are for an event.
-- Options and votes stay after the pick or the cancel, read-only.
--
-- While an event is polling, nothing that needs a day happens to it: a reply
-- (RSVP), an edit (update_event, or a direct write from the phone), turning
-- Secret Santa on or any Secret Santa setup step, and an rsvp or santa nudge
-- are all refused with RD018. It has no reminders: rebuild_reminders makes
-- them only for a scheduled event.
--
-- Who can do what, beyond Sprint 6:
--   Signed out (anon): nothing. No privilege on the two tables, and no
--   function to call.
--   Signed in, as an active member of the event's group:
--     - reads every option and every vote of the group's polls, so everyone
--       sees the grid;
--     - votes for themselves, through vote_on_poll;
--     - makes a poll in their group, as its host, through create_poll.
--   As the poll's host, while still an active member of its group:
--     - picks the day (pick_poll_day), nudges (send_nudge 'poll') and cancels
--       (cancel_event).
--   Nobody writes the two tables from the phone: there is no insert, update
--   or delete grant. Only the server functions write them.
--   Someone outside the group, someone who left it, and someone with no
--   profile read and write nothing in the two tables.
--
-- Every policy asks Sprint 1's one helper, public.is_group_member, whether
-- the caller has a row in memberships for the event's group with no left_at.
--
-- Pushes and the bell, through notify_people (the one writer), never to the
-- person who did it, only to active members:
--   poll_new     a poll is made: every active member but the host. A polling
--                event never also sends event_new
--   poll_nudge   the host nudges a member to vote: that member
--   poll_picked  the host picks the day: every active member but the host. A
--                pick never also sends event_changed
-- notifications.data for all three is the event's snapshot, as Sprint 6 has
-- it: title, time_zone and actor_name. poll_picked adds the picked day's
-- starts_at (UTC ISO 8601) or starts_on, read after the pick; a poll has
-- neither before it.
--
-- Limits the app also shows live in app_config: poll_min_days (2, new here)
-- and poll_max_days (5, since Sprint 0). create_poll checks both; the
-- enforce_poll_max_days trigger on date_poll_options checks the max again,
-- as the data model asks.
--
-- Errors the server functions and triggers raise. The app tells outcomes
-- apart by the SQLSTATE (PostgREST returns it as "code"); the message is a
-- stable key, never words to show. RD001 to RD017 are listed at the top of
-- the earlier migrations. New here:
--   RD018  event_polling  the event is a date poll still picking its day, so
--                         the change is refused: a reply or a change of
--                         reply, an edit, Secret Santa on or a Secret Santa
--                         setup step, or an rsvp or santa nudge
--   RD019  poll_closed    the poll's day is already picked, so a vote, or a
--                         pick of another day, is refused
--   RD020  day_passed     a day is over in the poll's time zone: create_poll
--                         was sent a day before today there, or the host
--                         picked a day that has ended there
-- Used again here: RD001 not_signed_in, RD006 not_a_member (create_poll),
-- RD007 event_not_found, RD008 event_id_taken (create_poll, as create_event),
-- RD015 event_cancelled, RD017 nothing_to_nudge (send_nudge 'poll').
--   23514  check_violation  also: fewer days than poll_min_days or more than
--                           poll_max_days (the constraint is the app_config
--                           key), the same day twice
--                           (date_poll_options_one_per_day), a null day
--                           (date_poll_options_one_start), a zone that isn't
--                           an IANA name (events_time_zone_known), and the
--                           title, place, address and note rules as
--                           create_event. The constraint names the rule
--   23502  not_null_violation  vote_on_poll was sent a null vote_available
-- The next free code is RD021.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema, as Sprint 1's do (see the
-- top of 20261128163602_create_crew_and_invites.sql for why).


-- Limits ---------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('poll_min_days', '2');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes. Readable without signing in.';


-- events: polling ------------------------------------------------------------

-- A polling event has neither starts_at nor starts_on (so set_ends_at leaves
-- ends_at null) and no repeat. A cancelled event may have neither too: a
-- poll that was cancelled. A scheduled event still has exactly one.
alter table public.events
  drop constraint events_status_known,
  drop constraint events_one_start,
  add constraint events_status_known
    check (status in ('polling', 'scheduled', 'cancelled')),
  add constraint events_one_start check (
    case status
      when 'polling' then starts_at is null and starts_on is null
      when 'cancelled' then starts_at is null or starts_on is null
      else (starts_at is null) <> (starts_on is null)
    end),
  add constraint events_polling_no_repeat
    check (status <> 'polling' or repeat_unit is null);

comment on table public.events is
  'An event in a group: a title, a time (starts_at) or a day (starts_on), an optional place name, address and note, a time zone, an optional repeat, and a status. A date poll is an event with status polling and no day until its host picks one. Read by the group''s active members; made by any of them, as its host; changed and cancelled only by its host. Not deleted from the app. Written through create_event, create_poll, update_event, pick_poll_day and cancel_event; the next event of a repeat is made by make_next_repeats.';
comment on column public.events.status is
  'polling, scheduled or cancelled. polling: a date poll, made by create_poll, with no starts_at, starts_on, ends_at or repeat; pick_poll_day makes it scheduled. Set to cancelled only by cancel_event; a cancelled event can''t be changed or answered, and a polling one can''t be edited or answered.';
comment on column public.events.starts_at is
  'An event with a time: the exact moment, which each phone shows in its own time zone. Set exactly when starts_on is null, except on a date poll (status polling, or a cancelled poll), which has neither.';
comment on column public.events.starts_on is
  'An event with a day and no time: the date, which reads the same for everyone. Set exactly when starts_at is null, except on a date poll (status polling, or a cancelled poll), which has neither.';


-- Trigger functions ----------------------------------------------------------

-- A before-insert trigger on date_poll_options that refuses an option beyond
-- poll_max_days for its event: 23514 check_violation, with the app_config
-- key as the constraint, as enforce_max_value does. It counts the event's
-- options already there, the ones inserted earlier in the same statement
-- included, while holding a lock keyed on the event, so two inserts at once
-- take turns.
-- Nobody calls it directly; it only runs as a trigger.
create function public.enforce_poll_max_days()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
declare
  max_days integer;
  already integer;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('poll_options:' || new.event_id::text, 0));

  select (c.value #>> '{}')::integer
    into max_days
    from public.app_config c
   where c.key = 'poll_max_days';

  if max_days is null then
    raise exception 'app_config has no value for poll_max_days';
  end if;

  select count(*)
    into already
    from public.date_poll_options o
   where o.event_id = new.event_id;

  if already >= max_days then
    raise exception using
      errcode = 'check_violation',
      message = format('a poll has more than %s days', max_days),
      table = tg_table_name,
      constraint = 'poll_max_days';
  end if;

  return new;
end;
$$;

revoke all on function public.enforce_poll_max_days() from public, anon, authenticated;

-- A before-update trigger on events that refuses any change to a polling
-- event that leaves it polling: RD018 event_polling. The backstop for a
-- direct write from the phone; update_event checks first and raises the same
-- error. pick_poll_day (to scheduled) and cancel_event (to cancelled) move it
-- on, so they don't fire it.
-- Nobody calls it directly; it only runs as a trigger.
create function public.refuse_change_while_polling()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
begin
  raise exception using errcode = 'RD018', message = 'event_polling';
end;
$$;

revoke all on function public.refuse_change_while_polling() from public, anon, authenticated;

-- A before-insert trigger on secret_santa that refuses to switch Secret Santa
-- on for a polling event: RD018 event_polling. A poll has no day to swap on.
-- Runs as the caller, so it reads events through row-level security:
-- someone who can't see the event learns nothing, and is then refused by the
-- table's own policy.
-- Nobody calls it directly; it only runs as a trigger.
create function public.refuse_santa_while_polling()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
begin
  if exists (
    select 1 from public.events e
     where e.id = new.event_id
       and e.status = 'polling'
  ) then
    raise exception using errcode = 'RD018', message = 'event_polling';
  end if;
  return new;
end;
$$;

revoke all on function public.refuse_santa_while_polling() from public, anon, authenticated;

-- refuse_answer_after_cancel: as Sprint 5 made it, and now also refuses a
-- reply to a polling event: RD018 event_polling. pick_poll_day takes the
-- event's status lock in exclusive mode, as cancel_event does, so a reply
-- sent during a pick waits, then reads the scheduled status and goes in.
create or replace function public.refuse_answer_after_cancel()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
declare
  event_status text;
begin
  perform pg_catalog.pg_advisory_xact_lock_shared(
    pg_catalog.hashtextextended('event_status:' || new.event_id::text, 0));

  select e.status
    into event_status
    from public.events e
   where e.id = new.event_id;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if event_status = 'polling' then
    raise exception using errcode = 'RD018', message = 'event_polling';
  end if;

  return new;
end;
$$;

-- tell_about_event: as Sprint 6 made it, with polls:
--   made, scheduled:                event_new, to every active member
--   made, polling:                  poll_new, to every active member (never
--                                   event_new as well)
--   polling to scheduled (a pick):  poll_picked, to every active member, with
--                                   the picked day (never event_changed)
--   polling to cancelled:           event_cancelled, to everyone who voted
--   scheduled to cancelled:         event_cancelled, to everyone who replied
--   scheduled, time or place moved: event_changed, to everyone who replied,
--                                   with changed: time (starts_at or
--                                   starts_on), place (place_name or address)
-- never to the host, who did it. A title, note or zone edit alone tells
-- nobody.
create or replace function public.tell_about_event()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
declare
  people uuid[];
  changed text[] := '{}';
begin
  if tg_op = 'INSERT' then
    if new.status in ('scheduled', 'polling') then
      select pg_catalog.array_agg(m.user_id)
        into people
        from public.memberships m
       where m.group_id = new.group_id
         and m.left_at is null;
      perform public.notify_people(
        people,
        case new.status when 'polling' then 'poll_new' else 'event_new' end,
        new.id, new.creator_id, '{}'::jsonb);
    end if;
    return null;
  end if;

  if old.status = 'polling' then
    if new.status = 'scheduled' then
      select pg_catalog.array_agg(m.user_id)
        into people
        from public.memberships m
       where m.group_id = new.group_id
         and m.left_at is null;
      perform public.notify_people(people, 'poll_picked', new.id, new.creator_id, '{}'::jsonb);
    elsif new.status = 'cancelled' then
      select pg_catalog.array_agg(distinct v.user_id)
        into people
        from public.date_poll_votes v
        join public.date_poll_options o on o.id = v.option_id
       where o.event_id = new.id;
      perform public.notify_people(people, 'event_cancelled', new.id, new.creator_id, '{}'::jsonb);
    end if;
    return null;
  end if;

  if old.status <> 'scheduled' then
    return null;
  end if;

  select pg_catalog.array_agg(r.user_id)
    into people
    from public.rsvps r
   where r.event_id = new.id;

  if new.status = 'cancelled' then
    perform public.notify_people(people, 'event_cancelled', new.id, new.creator_id, '{}'::jsonb);
    return null;
  end if;

  if new.status <> 'scheduled' then
    return null;
  end if;

  -- A zone alone is not a time change: update_event saves the phone's zone
  -- on every edit, and the moment or day everyone sees doesn't move with it.
  if old.starts_at is distinct from new.starts_at
     or old.starts_on is distinct from new.starts_on
  then
    changed := pg_catalog.array_append(changed, 'time'::text);
  end if;
  if old.place_name is distinct from new.place_name
     or old.address is distinct from new.address
  then
    changed := pg_catalog.array_append(changed, 'place'::text);
  end if;

  if pg_catalog.cardinality(changed) > 0 then
    perform public.notify_people(people, 'event_changed', new.id, new.creator_id,
                                 pg_catalog.jsonb_build_object('changed', pg_catalog.to_jsonb(changed)));
  end if;
  return null;
end;
$$;


-- Triggers on events and secret_santa ----------------------------------------

create trigger events_polling_stays
  before update on public.events
  for each row
  when (old.status = 'polling' and new.status = 'polling')
  execute function public.refuse_change_while_polling();

create trigger secret_santa_not_while_polling
  before insert on public.secret_santa
  for each row
  execute function public.refuse_santa_while_polling();


-- notifications: the poll kinds ----------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known check (kind in (
    'event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge', 'santa_nudge',
    'santa_drawn', 'reminder', 'poll_new', 'poll_nudge', 'poll_picked'));

comment on column public.notifications.kind is
  'event_new, event_changed, event_cancelled, rsvp_nudge, santa_nudge, santa_drawn, reminder, poll_new, poll_nudge or poll_picked.';
comment on column public.notifications.data is
  'Snapshots, so the row reads the same later: title, starts_at (UTC ISO 8601) or starts_on, time_zone, actor_name; changed (time, place) for event_changed; lead (week, day, hours) for reminder. A poll has no day, so poll_new and poll_nudge carry neither starts_at nor starts_on; poll_picked carries the picked one. Exact moments, never written-out times.';


-- Tables ---------------------------------------------------------------------

create table public.date_poll_options (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events (id) on delete cascade,
  -- The offered day joined with the poll's one time, as an exact moment; or,
  -- for a poll with no time, the plain date.
  starts_at timestamptz,
  starts_on date,

  constraint date_poll_options_one_start
    check ((starts_at is null) <> (starts_on is null)),
  -- One option per day. A null never clashes, so each covers its own kind.
  constraint date_poll_options_one_per_day unique (event_id, starts_at),
  constraint date_poll_options_one_per_date unique (event_id, starts_on)
);

comment on table public.date_poll_options is
  'The days a date poll offers: 2 to poll_max_days per polling event. Read by the active members of the event''s group. Written only by create_poll; never changed or deleted from the app, and kept after the pick.';
comment on column public.date_poll_options.starts_at is
  'The offered day at the poll''s one time, in the poll''s time zone, as an exact moment, so each phone shows it in its own zone. Set exactly when starts_on is null.';
comment on column public.date_poll_options.starts_on is
  'For a poll with no time: the offered date, which reads the same for everyone. Set exactly when starts_at is null.';

create trigger date_poll_options_max_days
  before insert on public.date_poll_options
  for each row
  execute function public.enforce_poll_max_days();

create table public.date_poll_votes (
  option_id uuid not null references public.date_poll_options (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- true: Can. false: Can't. No row: no answer yet.
  available boolean not null,
  updated_at timestamptz not null default now(),

  -- One answer per person per day.
  primary key (option_id, user_id)
);

comment on table public.date_poll_votes is
  'One answer per person per offered day: available true is Can, false is Can''t. No row means no answer yet. Read by the active members of the event''s group. Written only by create_poll (the host''s Can on every day) and vote_on_poll, while the event is polling; kept, read-only, after the pick.';
comment on column public.date_poll_votes.updated_at is
  'When the answer was given or last changed. Set by the database.';

create index date_poll_votes_user_id_idx on public.date_poll_votes (user_id);

create trigger date_poll_votes_set_updated_at
  before update on public.date_poll_votes
  for each row
  execute function public.set_updated_at();


-- Access rules ---------------------------------------------------------------

alter table public.date_poll_options enable row level security;
alter table public.date_poll_votes enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back, then give back reading only. Every write goes through
-- a server function.
revoke all on table public.date_poll_options, public.date_poll_votes
  from public, anon, authenticated;

grant select on table public.date_poll_options, public.date_poll_votes to authenticated;

create policy "Members read their group's poll days"
  on public.date_poll_options
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.events e
       where e.id = date_poll_options.event_id
         and public.is_group_member(e.group_id)
    )
  );

create policy "Members read their group's poll answers"
  on public.date_poll_votes
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.date_poll_options o
        join public.events e on e.id = o.event_id
       where o.id = date_poll_votes.option_id
         and public.is_group_member(e.group_id)
    )
  );


-- Server functions -----------------------------------------------------------

-- create_poll: the host sends a date poll to their group. Returns its id.
create function public.create_poll(
  poll_event_id uuid,
  poll_title text,
  poll_days date[],
  poll_time time default null,
  poll_time_zone text default null,
  poll_place_name text default null,
  poll_address text default null,
  poll_note text default null
)
returns uuid
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Makes an event with status polling in the caller's group (their one active
-- membership), with the caller as host, one date_poll_options row per day,
-- and the host's Can on every one of them (decision 1).
-- poll_event_id is the id the phone picked, as create_event's new_event_id
-- (Sprint 2, decision 23), so a send that is retried can't make a second
-- poll. Null: the database makes the id.
--   No event has the id:      the poll is made with it.
--   The caller's own event in their group has it: a retry. Returns the id
--                             and changes nothing, whatever the other fields
--                             say.
--   Any other event has it:   RD008.
-- poll_days are the offered dates, poll_time the one time for all of them,
-- poll_time_zone the phone's IANA zone. Each day plus the time is turned
-- into a moment on the clock in that zone, so daylight saving between two
-- days is handled. A null poll_time stores the plain dates.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     the caller isn't an active member of any group
--   RD008 event_id_taken   poll_event_id belongs to an event that isn't the
--                          caller's own in their group. The same error
--                          whoever made it and wherever it is
--   23514 check_violation  the zone is null or not an IANA name
--                          (events_time_zone_known); a day is null
--                          (date_poll_options_one_start); a day is offered
--                          twice (date_poll_options_one_per_day); fewer days
--                          than poll_min_days or more than poll_max_days (the
--                          key is the constraint); the title, place name,
--                          address or note breaks its rule or limit, as
--                          create_event. A retry returns before any field is
--                          read
--   RD020 day_passed       a day is before today in poll_time_zone
-- Text is trimmed and blanks become null, as in create_event. Runs as its
-- owner, because the phone has no grant on status or on the two poll
-- tables; it checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  caller_group uuid;
  min_days integer;
  max_days integer;
  made_event_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select m.group_id
    into caller_group
    from public.memberships m
   where m.user_id = caller
     and m.left_at is null;

  if caller_group is null then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  -- A retry of a send that was saved.
  if exists (
    select 1 from public.events e
     where e.id = poll_event_id
       and e.creator_id = caller
       and e.group_id = caller_group
  ) then
    return poll_event_id;
  end if;

  if poll_time_zone is null
     or not exists (
       select 1 from pg_catalog.pg_timezone_names z where z.name = poll_time_zone)
  then
    raise exception using
      errcode = 'check_violation',
      message = 'time_zone is not a known time zone name',
      table = 'events',
      column = 'time_zone',
      constraint = 'events_time_zone_known';
  end if;

  if pg_catalog.array_position(poll_days, null::date) is not null then
    raise exception using
      errcode = 'check_violation',
      message = 'a day is null',
      table = 'date_poll_options',
      constraint = 'date_poll_options_one_start';
  end if;

  if (select count(distinct d) from pg_catalog.unnest(poll_days) as u(d))
     <> coalesce(pg_catalog.cardinality(poll_days), 0)
  then
    raise exception using
      errcode = 'check_violation',
      message = 'a day is offered twice',
      table = 'date_poll_options',
      constraint = 'date_poll_options_one_per_day';
  end if;

  select (c.value #>> '{}')::integer into min_days
    from public.app_config c where c.key = 'poll_min_days';
  select (c.value #>> '{}')::integer into max_days
    from public.app_config c where c.key = 'poll_max_days';
  if min_days is null or max_days is null then
    raise exception 'app_config has no value for poll_min_days or poll_max_days';
  end if;

  if coalesce(pg_catalog.cardinality(poll_days), 0) < min_days then
    raise exception using
      errcode = 'check_violation',
      message = format('a poll has fewer than %s days', min_days),
      table = 'date_poll_options',
      constraint = 'poll_min_days';
  end if;

  if pg_catalog.cardinality(poll_days) > max_days then
    raise exception using
      errcode = 'check_violation',
      message = format('a poll has more than %s days', max_days),
      table = 'date_poll_options',
      constraint = 'poll_max_days';
  end if;

  if exists (
    select 1 from pg_catalog.unnest(poll_days) as u(d)
     where u.d < (pg_catalog.now() at time zone poll_time_zone)::date
  ) then
    raise exception using errcode = 'RD020', message = 'day_passed';
  end if;

  -- An id already in use, even by an event the caller can't see, makes the
  -- insert do nothing rather than fail with a duplicate key.
  insert into public.events as e
    (id, group_id, creator_id, title, note, place_name, address, time_zone, status)
  values (
    coalesce(poll_event_id, gen_random_uuid()),
    caller_group,
    caller,
    regexp_replace(coalesce(poll_title, ''), '^\s+|\s+$', '', 'g'),
    nullif(regexp_replace(coalesce(poll_note, ''), '^\s+|\s+$', '', 'g'), ''),
    nullif(regexp_replace(coalesce(poll_place_name, ''), '^\s+|\s+$', '', 'g'), ''),
    nullif(regexp_replace(coalesce(poll_address, ''), '^\s+|\s+$', '', 'g'), ''),
    poll_time_zone,
    'polling'
  )
  on conflict (id) do nothing
  returning e.id into made_event_id;

  if made_event_id is null then
    -- Two sends of the same poll at once: the second waits for the first,
    -- then finds it here and is a retry.
    if exists (
      select 1 from public.events e
       where e.id = poll_event_id
         and e.creator_id = caller
         and e.group_id = caller_group
    ) then
      return poll_event_id;
    end if;
    raise exception using errcode = 'RD008', message = 'event_id_taken';
  end if;

  insert into public.date_poll_options (event_id, starts_at, starts_on)
  select made_event_id,
         case when poll_time is not null
              then (u.d + poll_time) at time zone poll_time_zone end,
         case when poll_time is null then u.d end
    from pg_catalog.unnest(poll_days) as u(d)
   order by u.d;

  insert into public.date_poll_votes (option_id, user_id, available)
  select o.id, caller, true
    from public.date_poll_options o
   where o.event_id = made_event_id;

  return made_event_id;
end;
$$;

comment on function public.create_poll(uuid, text, date[], time, text, text, text, text) is
  'Sends a date poll to the caller''s group: an event with status polling, one option per day (each day at poll_time in poll_time_zone as an exact moment, or the plain date when poll_time is null), and the host''s Can on every day. Takes the phone''s id in poll_event_id, or makes one; sending the same id again returns the same poll and changes nothing. Returns the event''s id. Errors: RD001 not_signed_in, RD006 not_a_member, RD008 event_id_taken, 23514 a bad field or day count, RD020 day_passed.';

revoke all on function public.create_poll(uuid, text, date[], time, text, text, text, text)
  from public, anon, authenticated;
grant execute on function public.create_poll(uuid, text, date[], time, text, text, text, text)
  to authenticated;

-- vote_on_poll: the caller answers one offered day, Can or Can't.
create function public.vote_on_poll(vote_option_id uuid, vote_available boolean)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Adds the caller's answer for the day, or changes the one they gave. The
-- host answers like anyone (decision 1).
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD007 event_not_found     there is no such option, or the caller isn't an
--                             active member of its event's group (the same
--                             error, so nothing is revealed)
--   RD015 event_cancelled     the poll was cancelled
--   RD019 poll_closed         the poll's day is picked
--   23502 not_null_violation  vote_available is null
-- It takes the event's status lock in shared mode, which pick_poll_day and
-- cancel_event take in exclusive mode, so a vote sent during a pick either
-- lands first and counts, or waits and is refused. Runs as its owner,
-- because the phone has no grant on date_poll_votes; it writes only the
-- caller's row. One write.
declare
  caller constant uuid := auth.uid();
  target record;
  event_status text;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select o.event_id, e.group_id
    into target
    from public.date_poll_options o
    join public.events e on e.id = o.event_id
   where o.id = vote_option_id;

  if not found or not public.is_group_member(target.group_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock_shared(
    pg_catalog.hashtextextended('event_status:' || target.event_id::text, 0));

  select e.status
    into event_status
    from public.events e
   where e.id = target.event_id;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if event_status <> 'polling' then
    raise exception using errcode = 'RD019', message = 'poll_closed';
  end if;

  insert into public.date_poll_votes as v (option_id, user_id, available)
  values (vote_option_id, caller, vote_available)
  on conflict (option_id, user_id) do update
    set available = excluded.available;
end;
$$;

comment on function public.vote_on_poll(uuid, boolean) is
  'The caller answers one day of a poll in their group: available true is Can, false Can''t. Adds or changes their answer, until the host picks or cancels. Errors: RD001 not_signed_in, RD007 event_not_found, RD015 event_cancelled, RD019 poll_closed, 23502 a null answer.';

revoke all on function public.vote_on_poll(uuid, boolean) from public, anon, authenticated;
grant execute on function public.vote_on_poll(uuid, boolean) to authenticated;

-- pick_poll_day: the host picks the day, and the poll becomes the event.
create function public.pick_poll_day(pick_event_id uuid, pick_option_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The event takes the option's starts_at or starts_on and status scheduled;
-- set_ends_at gives it its ends_at, and reminders are built as for any
-- scheduled event. Every active member whose answer for that day is Can, and
-- the host, gets a Going reply. Everyone else is left with no reply, so is
-- asked to reply. Every active member but the host is told the day
-- (poll_picked, by tell_about_event).
-- Picking the day the event already has (a retried send) changes nothing and
-- succeeds.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, the caller isn't its host
--                          and an active member of its group, or the option
--                          isn't one of its days (the same error, so nothing
--                          is revealed)
--   RD015 event_cancelled  the poll was cancelled
--   RD019 poll_closed      another day is already picked
--   RD020 day_passed       the option's day has ended in the event's time
--                          zone (decision 4)
-- It takes the event's status lock in exclusive mode, as cancel_event does,
-- so votes sent meanwhile land before it reads them or are refused after,
-- and a pick and a cancel take turns. Runs as its owner, because the phone
-- has no grant on status; it checks the caller itself. All the writes
-- happen, or none do.
declare
  caller constant uuid := auth.uid();
  event_group_id uuid;
  target record;
  picked record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id
    into event_group_id
    from public.events e
   where e.id = pick_event_id
     and e.creator_id = caller;

  if event_group_id is null or not public.is_group_member(event_group_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('event_status:' || pick_event_id::text, 0));

  select e.status, e.starts_at, e.starts_on, e.time_zone
    into target
    from public.events e
   where e.id = pick_event_id
     for no key update;

  select o.starts_at, o.starts_on
    into picked
    from public.date_poll_options o
   where o.id = pick_option_id
     and o.event_id = pick_event_id;

  if not found then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  if target.status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if target.status <> 'polling' then
    if target.starts_at is not distinct from picked.starts_at
       and target.starts_on is not distinct from picked.starts_on
    then
      return;
    end if;
    raise exception using errcode = 'RD019', message = 'poll_closed';
  end if;

  if coalesce((picked.starts_at at time zone target.time_zone)::date, picked.starts_on)
     < (pg_catalog.now() at time zone target.time_zone)::date
  then
    raise exception using errcode = 'RD020', message = 'day_passed';
  end if;

  update public.events e
     set status = 'scheduled',
         starts_at = picked.starts_at,
         starts_on = picked.starts_on
   where e.id = pick_event_id;

  insert into public.rsvps (event_id, user_id, response)
  select pick_event_id, m.user_id, 'going'
    from public.memberships m
   where m.group_id = event_group_id
     and m.left_at is null
     and (m.user_id = caller
          or exists (
            select 1 from public.date_poll_votes v
             where v.option_id = pick_option_id
               and v.user_id = m.user_id
               and v.available))
  on conflict (event_id, user_id) do nothing;
end;
$$;

comment on function public.pick_poll_day(uuid, uuid) is
  'The host picks one of a polling event''s days: the event takes that start, becomes scheduled and gets its ends_at and reminders; every active member who said Can for that day, and the host, is marked Going; everyone else has no reply. Every member but the host is told (poll_picked). Picking the day it already has succeeds and changes nothing. Errors: RD001 not_signed_in, RD007 event_not_found, RD015 event_cancelled, RD019 poll_closed, RD020 day_passed.';

revoke all on function public.pick_poll_day(uuid, uuid) from public, anon, authenticated;
grant execute on function public.pick_poll_day(uuid, uuid) to authenticated;

-- update_event: as Sprint 5 made it, and now refused for a polling event
-- (RD018): a poll's days and time can't be edited once it is sent (Sprint 7
-- note, decision 3), and it has no day to save.
create or replace function public.update_event(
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
  event_repeat_every integer default null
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
         repeat_every = event_repeat_every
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

comment on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer) is
  'Replaces every field of an event the caller hosts, its repeat included (a null zone keeps the event''s), and turns its Secret Santa row on or off to match; off is refused once names are drawn. Refused for a cancelled event and for a date poll. Errors: RD001 not_signed_in, RD007 event_not_found, RD015 event_cancelled, RD018 event_polling, 23514 a bad field, RD009 already_drawn.';

-- lock_secret_santa: as Sprint 5 left it, and now refused for a polling
-- event (RD018), so every host setup step and the draw are refused on a
-- poll, before they would find no Secret Santa row.
create or replace function public.lock_secret_santa(target_event_id uuid)
returns uuid
language plpgsql
volatile
security invoker
set search_path = pg_catalog, pg_temp
as $$
-- Returns the event's group id once the caller is known to be its host, an
-- active member, with the event not cancelled or polling, Secret Santa on
-- and names not yet drawn. Holds the event's draw lock (see
-- refuse_after_draw) and the secret_santa row's lock to the end of the
-- transaction, so setup changes and the draw take turns, and an answer can't
-- slip in while names are drawn. The draw lock is taken before the row lock,
-- as an answer takes them, so the two never deadlock. The status is read
-- after the draw lock, which cancel_event also takes, so a cancel and a draw
-- take turns.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   there is no such event, or the caller isn't its
--                           host and an active member of its group
--   RD015 event_cancelled   the event is cancelled
--   RD018 event_polling     the event is a date poll still picking its day
--   RD012 secret_santa_off  the event has no Secret Santa row
--   RD009 already_drawn     names are drawn
declare
  caller constant uuid := auth.uid();
  event_group_id uuid;
  event_status text;
  drawn timestamptz;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id
    into event_group_id
    from public.events e
   where e.id = target_event_id
     and e.creator_id = caller;

  if event_group_id is null or not public.is_group_member(event_group_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('secret_santa:' || target_event_id::text, 0));

  select e.status
    into event_status
    from public.events e
   where e.id = target_event_id;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if event_status = 'polling' then
    raise exception using errcode = 'RD018', message = 'event_polling';
  end if;

  select s.drawn_at
    into drawn
    from public.secret_santa s
   where s.event_id = target_event_id
     for update;

  if not found then
    raise exception using errcode = 'RD012', message = 'secret_santa_off';
  end if;

  if drawn is not null then
    raise exception using errcode = 'RD009', message = 'already_drawn';
  end if;

  return event_group_id;
end;
$$;

-- send_nudge: as Sprint 6 made it, with a third kind, poll.
create or replace function public.send_nudge(nudge_event_id uuid, nudge_to uuid, nudge_kind text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- nudge_kind:
--   rsvp   the guest list's Nudge: nudge_to has no reply to the event
--   santa  Secret Santa host setup's Nudge: nudge_to has no "I'm in" or
--          "Not this year" yet, before the draw
--   poll   a poll's host page Nudge: nudge_to has no vote on any of its days,
--          while it is polling
-- Writes the nudges row and tells them (rsvp_nudge, santa_nudge or
-- poll_nudge).
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   23514 check_violation   nudge_kind isn't rsvp, santa or poll
--   RD007 event_not_found   no such event, or the caller isn't its host and
--                           an active member of its group (the same error,
--                           so nothing is revealed)
--   RD015 event_cancelled   the event is cancelled
--   RD018 event_polling     rsvp or santa, and the event is a date poll
--   RD012 secret_santa_off  santa, and the event has no Secret Santa
--   RD009 already_drawn     santa, and names are drawn
--   RD017 nothing_to_nudge  rsvp or santa, and the event has ended; poll,
--                           and its day is already picked; or nudge_to is
--                           the caller, isn't an active member of the group,
--                           or has answered (any vote, for poll)
--   RD016 nudge_too_soon    nudge_to had a nudge of this kind about this
--                           event in the last 24 hours, from anyone
-- Two nudges at once to the same person, kind and event take turns on a
-- lock, so the second sees the first and is refused. Runs as its owner,
-- because the phone has no grant on nudges or notifications; it checks the
-- caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target record;
  drawn timestamptz;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if nudge_kind is null or nudge_kind not in ('rsvp', 'santa', 'poll') then
    raise exception using
      errcode = 'check_violation',
      message = 'nudge_kind must be rsvp, santa or poll',
      constraint = 'send_nudge_kind_known';
  end if;

  select e.group_id, e.status, e.ends_at
    into target
    from public.events e
   where e.id = nudge_event_id
     and e.creator_id = caller;

  if not found or not public.is_group_member(target.group_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  if target.status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if target.status = 'polling' and nudge_kind <> 'poll' then
    raise exception using errcode = 'RD018', message = 'event_polling';
  end if;

  if nudge_kind = 'santa' then
    select s.drawn_at into drawn
      from public.secret_santa s
     where s.event_id = nudge_event_id;
    if not found then
      raise exception using errcode = 'RD012', message = 'secret_santa_off';
    end if;
    if drawn is not null then
      raise exception using errcode = 'RD009', message = 'already_drawn';
    end if;
  end if;

  if (nudge_kind = 'poll' and target.status <> 'polling')
     or (nudge_kind <> 'poll' and target.ends_at <= now())
     or nudge_to is null
     or nudge_to = caller
     or not exists (
       select 1 from public.memberships m
        where m.group_id = target.group_id
          and m.user_id = nudge_to
          and m.left_at is null)
     or (nudge_kind = 'rsvp' and exists (
       select 1 from public.rsvps r
        where r.event_id = nudge_event_id
          and r.user_id = nudge_to))
     or (nudge_kind = 'santa' and exists (
       select 1 from public.ss_participants p
        where p.event_id = nudge_event_id
          and p.user_id = nudge_to))
     or (nudge_kind = 'poll' and exists (
       select 1 from public.date_poll_votes v
         join public.date_poll_options o on o.id = v.option_id
        where o.event_id = nudge_event_id
          and v.user_id = nudge_to))
  then
    raise exception using errcode = 'RD017', message = 'nothing_to_nudge';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'nudge:' || nudge_event_id::text || ':' || nudge_to::text || ':' || nudge_kind, 0));

  if exists (
    select 1 from public.nudges n
     where n.event_id = nudge_event_id
       and n.to_user = nudge_to
       and n.kind = nudge_kind
       and n.sent_at > now() - interval '24 hours'
  ) then
    raise exception using errcode = 'RD016', message = 'nudge_too_soon';
  end if;

  insert into public.nudges (from_user, to_user, kind, event_id)
  values (caller, nudge_to, nudge_kind, nudge_event_id);

  perform public.notify_people(
    array[nudge_to],
    case nudge_kind
      when 'rsvp' then 'rsvp_nudge'
      when 'santa' then 'santa_nudge'
      else 'poll_nudge'
    end,
    nudge_event_id,
    caller,
    '{}'::jsonb);
end;
$$;

comment on function public.send_nudge(uuid, uuid, text) is
  'The host nudges an active member who hasn''t answered: rsvp (no reply), santa (no Secret Santa answer, before the draw) or poll (no vote, while polling). Once in 24 hours per person, kind and event. Writes the nudge and their notification. Errors: RD001 not_signed_in, 23514 a bad kind, RD007 event_not_found, RD015 event_cancelled, RD018 event_polling, RD012 secret_santa_off, RD009 already_drawn, RD017 nothing_to_nudge, RD016 nudge_too_soon.';

comment on table public.nudges is
  'One row per nudge sent. At most one per person, kind and event in 24 hours; send_nudge refuses a second. Read by its sender while an active member of the event''s group, so the guest list and a poll''s host page can show Nudged. Written only by send_nudge.';
comment on column public.nudges.kind is
  'balance, rsvp, poll or santa. rsvp (the guest list) and santa (Secret Santa host setup) from Sprint 6, poll (a poll''s host page) from Sprint 7; balance comes with Money.';
