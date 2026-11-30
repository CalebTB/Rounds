-- Events, finished (Sprint 5): repeats, an event's end and time zone,
-- cancel, and plus-ones on a reply. No new tables.
--
-- events gains, with the data model's names:
--   status        scheduled or cancelled. polling comes with Sprint 7. Cancel
--                 is a status, never a delete.
--   cancelled_at  when it was cancelled. Set exactly when status is
--                 cancelled.
--   time_zone     the IANA name of the zone of the phone that made or last
--                 edited it (Sprint 5 note, decision 4). Only the server uses
--                 it: to end the event's day and to keep a repeat at the same
--                 clock time across daylight saving. Events made before this
--                 migration had no zone; they get 'UTC'.
--   ends_at       the end of the event's day in its time_zone: midnight after
--                 the day starts_at falls on there, or after starts_on.
--                 Written only by the set_ends_at trigger, never by the
--                 phone. An event is past once ends_at <= now() (decision 8).
--   repeat_unit   day, week, month or year; with repeat_every, how often the
--   repeat_every  event repeats. Both null is Never. The tiles: Every week is
--                 week 1, Every 2 weeks week 2, Every month month 1, Every
--                 year year 1, Custom days, weeks or months 1 to
--                 repeat_every_max.
--                   month  the same nth weekday as the event ("First
--                          Thursday"). A fifth weekday is the last weekday of
--                          the later months.
--                   year   the same date. Feb 29 is Feb 28 in a year that
--                          isn't a leap year, and Feb 29 again in one that is.
--   series_id     the first event's id, shared by every event of a repeat.
--                 Set by the set_series_id trigger once an event first gets
--                 a repeat, and copied to each next one. Never written by the
--                 phone. It stays when Repeats goes back to Never.
-- rsvps gains:
--   plus_ones     guests a person brings, 0 to plus_ones_max (5). Only for
--                 going: a reply of maybe or no has 0. Changing to maybe or
--                 no resets it to 0 (reset_plus_ones), rather than refusing
--                 the change.
--
-- The next event of a repeat is made by the server, after each one ends
-- (make_next_repeats, run by pg_cron every 15 minutes). It copies the event
-- that just ended: title, note, place, time of day, zone and repeat, the host
-- and the group (decision 1), with the same series_id. Never its Secret Santa
-- and never its replies. A cancelled event still makes its next one
-- (decision 2). Editing an event carries forward because the next one is
-- copied from it; setting Repeats to Never ends the series.
--
-- Who can do what, beyond Sprints 2 and 3:
--   Signed out (anon): nothing new. No privilege on events or rsvps, and no
--   function to call.
--   Signed in, as an active member of the event's group:
--     - reads every new column of the group's events, and plus_ones on every
--       reply to them;
--     - writes their own reply's plus_ones, as they write its response;
--     - answers nothing on a cancelled event: adding or changing a reply to
--       it is refused (RD015).
--   As the event's host, while still an active member of its group:
--     - sets time_zone and the repeat when making and editing the event;
--     - cancels it with cancel_event. Not after its Secret Santa names are
--       drawn (RD009, decision 3), and a cancelled event can't be edited
--       (RD015), or set up or drawn for Secret Santa (RD015).
--   Nobody writes status, cancelled_at, ends_at or series_id from the phone:
--   there is no grant for them. Only the server functions and triggers write
--   them.
--   Nobody but the database's owner (pg_cron) runs make_next_repeats.
--
-- Policies are unchanged: every one still asks Sprint 1's helper,
-- public.is_group_member, whether the caller has a row in memberships for the
-- event's group with no left_at. New columns are read and written under the
-- same policies as the rest of their row.
--
-- Live: rsvps joins the supabase_realtime publication, so a member's phone
-- hears replies change. Realtime applies the table's select policy to each
-- change, so only the group's active members hear them. A reply is never
-- deleted, and the phone reads the new row of an insert or an update, so
-- the default replica identity (the primary key) is enough.
--
-- Limits the app also shows live in app_config, checked by Sprint 3's
-- enforce_max_value: repeat_every_max (12) and plus_ones_max (5).
--
-- Errors the server functions and triggers raise. The app tells outcomes
-- apart by the SQLSTATE (PostgREST returns it as "code"); the message is a
-- stable key, never words to show. RD001 to RD014 are listed at the top of
-- 20261128163602_create_crew_and_invites.sql,
-- 20261129033235_create_events_and_rsvps.sql,
-- 20261129155158_create_secret_santa.sql and
-- 20261129184527_limit_invite_code_guesses.sql. New here:
--   RD015  event_cancelled   the event is cancelled, so the change is
--                            refused: a reply or a change of reply, an edit,
--                            or a Secret Santa setup step or draw
-- Used again here: RD001 not_signed_in, RD007 event_not_found (cancel_event,
-- as update_event), RD009 already_drawn (cancel_event).
--   23514  check_violation   also: a time_zone that isn't an IANA name
--                            (events_time_zone_known), a repeat unit that
--                            isn't day, week, month or year, a repeat_every
--                            under 1 or over repeat_every_max, one repeat
--                            field without the other, plus_ones under 0 or
--                            over plus_ones_max. The constraint names the
--                            rule
-- The next free code is RD016.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema, as Sprint 1's do (see the
-- top of 20261128163602_create_crew_and_invites.sql for why).


-- Limits ---------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('repeat_every_max', '12'),
  ('plus_ones_max', '5');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes. Readable without signing in.';


-- Trigger functions ----------------------------------------------------------

-- A before-insert-or-update trigger on events that checks time_zone is an
-- IANA zone name Postgres knows (pg_timezone_names, so not an abbreviation
-- like CST) and sets ends_at: the midnight that ends the event's day in that
-- zone. For starts_at, the day that moment falls on there; for starts_on,
-- that date. Neither (a date poll, from Sprint 7) leaves it null.
-- The zone is checked only when it is new or changed, because listing the
-- zones reads them from disk. A null zone is left to the column's not-null
-- rule.
-- Nobody calls it directly; it only runs as a trigger.
create function public.set_ends_at()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
begin
  if new.time_zone is not null
     and (tg_op = 'INSERT' or new.time_zone is distinct from old.time_zone)
     and not exists (
       select 1 from pg_catalog.pg_timezone_names z where z.name = new.time_zone)
  then
    raise exception using
      errcode = 'check_violation',
      message = 'time_zone is not a known time zone name',
      table = tg_table_name,
      column = 'time_zone',
      constraint = 'events_time_zone_known';
  end if;

  new.ends_at := case
    when new.starts_at is not null then
      (((new.starts_at at time zone new.time_zone)::date + 1)::timestamp
        at time zone new.time_zone)
    when new.starts_on is not null then
      ((new.starts_on + 1)::timestamp at time zone new.time_zone)
  end;
  return new;
end;
$$;

revoke all on function public.set_ends_at() from public, anon, authenticated;

-- A before-insert-or-update trigger on events that starts a series: the
-- first time an event gets a repeat, its series_id becomes its own id. An
-- event that already has one keeps it.
-- Nobody calls it directly; it only runs as a trigger.
create function public.set_series_id()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
begin
  if new.repeat_unit is not null and new.series_id is null then
    new.series_id := new.id;
  end if;
  return new;
end;
$$;

revoke all on function public.set_series_id() from public, anon, authenticated;

-- A before-update trigger on events that refuses any change to a cancelled
-- event: RD015 event_cancelled. The backstop for a direct write from the
-- phone; update_event checks first and raises the same error. Cancelling
-- can't be undone, so nothing moves a status back.
-- Nobody calls it directly; it only runs as a trigger.
create function public.refuse_change_after_cancel()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
begin
  raise exception using errcode = 'RD015', message = 'event_cancelled';
end;
$$;

revoke all on function public.refuse_change_after_cancel() from public, anon, authenticated;

-- A before-insert-or-update trigger on rsvps that refuses a reply to a
-- cancelled event: RD015 event_cancelled.
--
-- It first takes the event's status lock in shared mode, which waits while
-- cancel_event is cancelling that event; cancel_event takes the same lock in
-- exclusive mode before it reads the status. So a reply sent during a cancel
-- either commits first, or waits, then reads the cancelled status and is
-- refused. The key is the event's id, hashed; two events that share a hash
-- only wait for each other.
--
-- Runs as the caller, so it reads events through row-level security:
-- someone outside the group sees no event, learns nothing, and is then
-- refused by the table's own policy.
-- Nobody calls it directly; it only runs as a trigger.
create function public.refuse_answer_after_cancel()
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

  return new;
end;
$$;

revoke all on function public.refuse_answer_after_cancel() from public, anon, authenticated;

-- A before-insert-or-update trigger on rsvps that sets plus_ones to 0 for a
-- reply that isn't going. Going to maybe or no drops the guests, rather than
-- refusing the change; the rsvps_plus_ones_only_going constraint backs it.
-- Nobody calls it directly; it only runs as a trigger.
create function public.reset_plus_ones()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
begin
  if new.response is distinct from 'going' then
    new.plus_ones := 0;
  end if;
  return new;
end;
$$;

revoke all on function public.reset_plus_ones() from public, anon, authenticated;


-- events: the new columns ----------------------------------------------------

-- The default fills the rows already there: status scheduled, and time_zone
-- 'UTC', since no phone sent a zone before this sprint. A write that names
-- no zone still gets 'UTC'; create_event sends the phone's.
alter table public.events
  add column status text not null default 'scheduled',
  add column cancelled_at timestamptz,
  add column ends_at timestamptz,
  add column time_zone text not null default 'UTC',
  add column repeat_unit text,
  add column repeat_every integer,
  -- Not a foreign key: the first event of a series may one day be deleted
  -- (data model: an event with no unpaid shares) while the rest go on.
  add column series_id uuid,

  add constraint events_status_known check (status in ('scheduled', 'cancelled')),
  add constraint events_cancelled_at_with_status
    check ((status = 'cancelled') = (cancelled_at is not null)),
  add constraint events_repeat_unit_known
    check (repeat_unit in ('day', 'week', 'month', 'year')),
  add constraint events_repeat_every_positive check (repeat_every >= 1),
  add constraint events_repeat_together
    check ((repeat_unit is null) = (repeat_every is null)),
  add constraint events_repeat_has_series
    check (repeat_unit is null or series_id is not null);

comment on table public.events is
  'An event in a group: a title, a time (starts_at) or a day (starts_on), an optional place name, address and note, a time zone, an optional repeat, and a status. Read by the group''s active members; made by any of them, as its host; changed and cancelled only by its host. Not deleted from the app. Written through create_event, update_event and cancel_event; the next event of a repeat is made by make_next_repeats.';
comment on column public.events.status is
  'scheduled or cancelled (polling comes in Sprint 7). Set to cancelled only by cancel_event; a cancelled event can''t be changed or answered.';
comment on column public.events.cancelled_at is
  'When the host cancelled it. Set exactly when status is cancelled.';
comment on column public.events.ends_at is
  'The end of the event''s day in time_zone. Set by the set_ends_at trigger, never by the phone. An event is past once ends_at <= now().';
comment on column public.events.time_zone is
  'The IANA zone name of the phone that made or last edited the event. Only the server uses it. Events made before Sprint 5 have UTC.';
comment on column public.events.repeat_unit is
  'day, week, month (the same nth weekday; a fifth is the last) or year (the same date; Feb 29 is Feb 28 in other years). Null with repeat_every is Never.';
comment on column public.events.repeat_every is
  'How many repeat_units between one event and the next, 1 to repeat_every_max. Null with repeat_unit is Never.';
comment on column public.events.series_id is
  'The id of the first event of a repeat, shared by every event in it. Set by the set_series_id trigger and copied by make_next_repeats; never written by the phone.';

create index events_series_id_idx on public.events (series_id);
create index events_repeat_ends_at_idx on public.events (ends_at)
  where repeat_unit is not null;

create trigger events_set_ends_at
  before insert or update of starts_at, starts_on, time_zone, ends_at on public.events
  for each row
  execute function public.set_ends_at();

create trigger events_set_series_id
  before insert or update of repeat_unit, series_id on public.events
  for each row
  execute function public.set_series_id();

create trigger events_repeat_every_max
  before insert or update of repeat_every on public.events
  for each row
  execute function public.enforce_max_value('repeat_every', 'repeat_every_max');

-- Every event already here gets its end, in UTC. Naming time_zone in the
-- update fires events_set_ends_at.
update public.events set time_zone = time_zone;

-- Created after the backfill above, which no cancelled event exists for yet.
create trigger events_cancelled_stays
  before update on public.events
  for each row
  when (old.status = 'cancelled')
  execute function public.refuse_change_after_cancel();


-- rsvps: plus_ones -----------------------------------------------------------

alter table public.rsvps
  add column plus_ones integer not null default 0,
  add constraint rsvps_plus_ones_not_negative check (plus_ones >= 0),
  add constraint rsvps_plus_ones_only_going check (plus_ones = 0 or response = 'going');

comment on table public.rsvps is
  'One reply per person per event: going, maybe or no, and for going, how many guests they bring. No row means no reply yet. Read by the active members of the event''s group; each writes only their own, and nobody answers a cancelled event. Never deleted from the app. Published to Realtime.';
comment on column public.rsvps.plus_ones is
  'Guests the person brings, 0 to plus_ones_max. Only for going; set to 0 by reset_plus_ones when the reply is maybe or no.';

-- Triggers fire in name order: the cancelled check first, then the reset,
-- so a maybe sent with guests is reset before the limit is checked.
create trigger rsvps_cancelled_event_closed
  before insert or update on public.rsvps
  for each row
  execute function public.refuse_answer_after_cancel();

create trigger rsvps_plus_ones_going_only
  before insert or update of response, plus_ones on public.rsvps
  for each row
  execute function public.reset_plus_ones();

create trigger rsvps_plus_ones_max
  before insert or update of plus_ones on public.rsvps
  for each row
  execute function public.enforce_max_value('plus_ones', 'plus_ones_max');


-- Access rules ---------------------------------------------------------------

-- Row-level security and the policies on events and rsvps are unchanged
-- (20261129033235_create_events_and_rsvps.sql). Reading stays a table-wide
-- select grant, which covers the new columns. Writes are column grants:
-- create_event and update_event run as the caller, so the zone and the
-- repeat need them. status, cancelled_at, ends_at and series_id get none.
grant insert (time_zone, repeat_unit, repeat_every) on public.events to authenticated;
grant update (time_zone, repeat_unit, repeat_every) on public.events to authenticated;

grant insert (plus_ones) on public.rsvps to authenticated;
grant update (plus_ones) on public.rsvps to authenticated;


-- Server functions -----------------------------------------------------------

-- create_event and update_event take the zone and the repeat. Their
-- signatures change, so the old ones are dropped rather than left beside
-- them: PostgREST can't choose between two functions that both fit a call.
-- The new parameters come last and have defaults, so a call written for
-- Sprint 2's signature, by name or by position, still works.
drop function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid);
drop function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean);

-- create_event: makes an event in the caller's group, with the caller as its
-- host, and its Secret Santa row when the switch is on. Returns its id.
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
  event_repeat_every integer default null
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
     time_zone, repeat_unit, repeat_every)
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
    event_repeat_every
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

comment on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer) is
  'Makes an event in the caller''s group, with the caller as host, in the phone''s time zone (UTC if none is sent), with its repeat, and its Secret Santa row when secret_santa_on. Takes the phone''s id in new_event_id, or makes one; sending the same id again returns the same event and changes nothing. Returns the event''s id. Errors: RD001 not_signed_in, RD006 not_a_member, RD008 event_id_taken, 23514 a bad field.';

revoke all on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer)
  from public, anon, authenticated;
grant execute on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer)
  to authenticated;

-- update_event: replaces every field of an event the caller hosts, and adds
-- or deletes its Secret Santa row to match the switch.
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
  -- saves of the same event, or a save and a cancel, take turns; a save that
  -- waited on a cancel reads the cancelled status here.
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
  'Replaces every field of an event the caller hosts, its repeat included (a null zone keeps the event''s), and turns its Secret Santa row on or off to match; off is refused once names are drawn. Refused for a cancelled event. Errors: RD001 not_signed_in, RD007 event_not_found, RD015 event_cancelled, 23514 a bad field, RD009 already_drawn.';

revoke all on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer)
  from public, anon, authenticated;
grant execute on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer)
  to authenticated;

-- cancel_event: the host cancels their event. It stays, with its replies
-- and Secret Santa row, marked cancelled.
create function public.cancel_event(target_event_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Cancelling an event that is already cancelled changes nothing and
-- succeeds, so a retried send is safe. Cancelling one event of a repeat
-- skips that one; the next is still made (decision 2).
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, or the caller isn't its
--                          host and an active member of its group (the same
--                          error, so nothing is revealed)
--   RD009 already_drawn    its Secret Santa names are drawn (decision 3)
-- Runs as its owner, because the phone has no grant on status or
-- cancelled_at; it checks the caller itself. It first waits out a draw of
-- this event that is running (the draw's lock, in shared mode, as
-- refuse_after_draw takes it), then takes the event's status lock, so a
-- reply sent meanwhile waits and is then refused (refuse_answer_after_cancel).
-- One write, or none.
declare
  caller constant uuid := auth.uid();
  event_group_id uuid;
  event_status text;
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

  perform pg_catalog.pg_advisory_xact_lock_shared(
    pg_catalog.hashtextextended('secret_santa:' || target_event_id::text, 0));
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('event_status:' || target_event_id::text, 0));

  select e.status
    into event_status
    from public.events e
   where e.id = target_event_id
     for no key update;

  if event_status = 'cancelled' then
    return;
  end if;

  if exists (
    select 1 from public.secret_santa s
     where s.event_id = target_event_id
       and s.drawn_at is not null
  ) then
    raise exception using errcode = 'RD009', message = 'already_drawn';
  end if;

  update public.events e
     set status = 'cancelled',
         cancelled_at = now()
   where e.id = target_event_id;
end;
$$;

comment on function public.cancel_event(uuid) is
  'Cancels an event the caller hosts: status cancelled, cancelled_at now. Already cancelled: changes nothing and succeeds. Refused once its Secret Santa names are drawn. Errors: RD001 not_signed_in, RD007 event_not_found, RD009 already_drawn.';

revoke all on function public.cancel_event(uuid) from public, anon, authenticated;
grant execute on function public.cancel_event(uuid) to authenticated;

-- lock_secret_santa: as Sprint 3 made it, and now refused for a cancelled
-- event, so a cancelled swap can't be set up or drawn.
create or replace function public.lock_secret_santa(target_event_id uuid)
returns uuid
language plpgsql
volatile
security invoker
set search_path = pg_catalog, pg_temp
as $$
-- Returns the event's group id once the caller is known to be its host, an
-- active member, with the event not cancelled, Secret Santa on and names not
-- yet drawn. Holds the event's draw lock (see refuse_after_draw) and the
-- secret_santa row's lock to the end of the transaction, so setup changes
-- and the draw take turns, and an answer can't slip in while names are
-- drawn. The draw lock is taken before the row lock, as an answer takes
-- them, so the two never deadlock. The status is read after the draw lock,
-- which cancel_event also takes, so a cancel and a draw take turns.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   there is no such event, or the caller isn't its
--                           host and an active member of its group
--   RD015 event_cancelled   the event is cancelled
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

revoke all on function public.lock_secret_santa(uuid) from public, anon, authenticated;

-- repeat_day: the day of a repeat, a number of steps after from_day. Only
-- make_next_repeats calls it; nobody else can.
create function public.repeat_day(
  from_day date,
  unit text,
  every integer,
  steps integer,
  last_weekday boolean,
  leap_day boolean
)
returns date
language plpgsql
immutable
set search_path = pg_catalog, pg_temp
as $$
-- Step k of a repeat of every units, from from_day, where k = steps:
--   day    every * k days later
--   week   7 * every * k days later
--   month  every * k months later, on from_day's weekday: the same nth one
--          (from_day's day of the month, 1 to 7 is the first, 8 to 14 the
--          second, and so on), or the last one when last_weekday is set or
--          from_day is a fifth one (day 29 or later)
--   year   every * k years later, on the same date. Feb 29, or any date when
--          leap_day is set, is Feb 29 in a leap year and Feb 28 otherwise
-- Each step is counted from from_day, never from the step before, so a
-- month's 31st or a Feb 29 never drifts.
declare
  n constant integer := every * steps;
  months integer;
  month_start date;
  month_end date;
  weekday integer;
  nth integer;
  target_year integer;
begin
  if unit = 'day' then
    return from_day + n;
  elsif unit = 'week' then
    return from_day + 7 * n;
  elsif unit = 'month' then
    months := extract(year from from_day)::integer * 12
              + extract(month from from_day)::integer - 1 + n;
    month_start := pg_catalog.make_date(months / 12, months % 12 + 1, 1);
    weekday := extract(isodow from from_day)::integer;
    nth := (extract(day from from_day)::integer - 1) / 7 + 1;
    if last_weekday or nth = 5 then
      month_end := pg_catalog.make_date((months + 1) / 12, (months + 1) % 12 + 1, 1) - 1;
      return month_end - (extract(isodow from month_end)::integer - weekday + 7) % 7;
    end if;
    return month_start
           + (weekday - extract(isodow from month_start)::integer + 7) % 7
           + 7 * (nth - 1);
  elsif unit = 'year' then
    target_year := extract(year from from_day)::integer + n;
    if leap_day or (extract(month from from_day) = 2 and extract(day from from_day) = 29) then
      return pg_catalog.make_date(target_year, 3, 1) - 1;
    end if;
    return pg_catalog.make_date(target_year,
                                extract(month from from_day)::integer,
                                extract(day from from_day)::integer);
  end if;
  raise exception 'unknown repeat unit %', unit;
end;
$$;

revoke all on function public.repeat_day(date, text, integer, integer, boolean, boolean)
  from public, anon, authenticated, service_role;

-- make_next_repeats: makes the next event of every repeat whose latest event
-- has ended. Run by pg_cron (below). Returns how many it made.
create function public.make_next_repeats(at timestamptz default now())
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
-- host, group and series. Its day is the first step of the repeat whose day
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
         time_zone, repeat_unit, repeat_every, series_id)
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
        tip.series_id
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
  'Makes the next event of every repeat whose latest event has ended by at (now() by default): a copy, without Secret Santa or replies, on the first step of the repeat whose day hasn''t ended, at the same clock time in its zone. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many it made.';

revoke all on function public.make_next_repeats(timestamptz)
  from public, anon, authenticated, service_role;


-- Schedule -------------------------------------------------------------------

-- pg_cron runs a job as the role that scheduled it, the database's owner
-- here. Every 15 minutes, so the next event appears at most a quarter of an
-- hour after midnight ends the last one's day. cron.schedule with a job name
-- replaces a job of that name, so this can run again safely.
create extension if not exists pg_cron with schema pg_catalog;

select cron.schedule(
  'make_next_repeats',
  '*/15 * * * *',
  'select public.make_next_repeats()'
);


-- Realtime -------------------------------------------------------------------

alter publication supabase_realtime add table public.rsvps;
