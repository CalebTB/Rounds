-- Money piece 1 (money-1), Part A: money in the event, the server side.
-- Plan: docs/sprints/money-1-plan.md.
--
-- No new table. events gains two columns:
--   cost_per_head_cents    the host's estimate of what each person will
--                          spend, in whole cents, or null for none. Read by
--                          everyone who can see the event, with its other
--                          columns. Set only by its host, through
--                          create_event and update_event: the phone's
--                          insert and update grants on it exist only because
--                          those two run as the caller, and the trigger
--                          events_estimate_by_functions refuses any other
--                          write from a signed-in caller. At least 1 cent
--                          and at most expense_amount_max_cents, as a
--                          cost's amount. Never a cost, a share or a push:
--                          changing it tells nobody (Decided 6).
--   split_offer_closed_at  when the host's split offer for the event closed:
--                          they split it, said Not this time
--                          (close_split_offer), or anyone added a cost to
--                          the event (the trigger on expenses). Null while
--                          the offer can still show. Written only by the
--                          server: there is no grant to write it.
--
-- The split offer (Builds 3; Decided 4 and 5). my_split_offers lists the
-- caller's open offers: an event they host, not cancelled, whose day ended
-- (ends_at, the midnight that ends its day in its zone) no more than
-- split_offer_days (3) days ago, that has no cost, whose offer isn't closed,
-- and where at least one other person is Going. Who came is the host plus
-- everyone on the event's guest list (event_people) with an account who is
-- Going now: members, and guests who have claimed an account. Maybe, no
-- answer, a web guest and plus-ones are out. The split itself is
-- add_expense, unchanged (Decided 7): the host is the payer, the people
-- are who came less anyone left out, and expense_new tells them.
--
-- create_event and update_event take event_cost_per_head_cents:
--   create_event   null or 0 is no estimate. A phone on 1.5 sends nothing,
--                  so the new argument's default keeps its call working.
--   update_event   null keeps the event's estimate, 0 clears it, and any
--                  other number replaces it. A phone on 1.5 sends nothing,
--                  so its edit keeps the estimate the host set on a newer
--                  phone, as a null zone keeps the event's zone.
-- Both keep every other argument and rule they had; the old signatures go.
-- headcount_to_event calls create_event without it, so an event made from a
-- headcount starts with no estimate.
--
-- New server functions: my_split_offers, close_split_offer. New trigger
-- functions: events_estimate_by_functions (a guard on events),
-- close_split_offer_on_cost (on expenses). New app_config key:
-- split_offer_days (3).
--
-- Who can do what:
--   Signed out (anon): nothing new. No grant on events, and no function to
--   call.
--   Signed in:
--     - reads an event's estimate wherever they read the event;
--     - sets, changes and clears it only through create_event and
--       update_event, which only the host reaches for an existing event;
--       a direct insert or update with an estimate is refused (42501);
--     - never writes split_offer_closed_at;
--     - my_split_offers: only the caller's own offers, as host;
--     - close_split_offer: only an event the caller hosts and can still
--       see; anyone else gets RD007.
--
-- No new error code: close_split_offer answers RD001 not_signed_in and
-- RD007 event_not_found (no such event, the caller can't see it, or isn't
-- its host: the same error, so nothing is revealed). The next free code is
-- still RD071.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last,
-- and names every table and function with its schema.


-- Limits ------------------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('split_offer_days', '3');


-- events: the estimate and the offer's close ------------------------------------------------

alter table public.events
  add column cost_per_head_cents integer,
  add column split_offer_closed_at timestamptz,
  add constraint events_cost_per_head_positive
    check (cost_per_head_cents is null or cost_per_head_cents >= 1);

comment on column public.events.cost_per_head_cents is
  'The host''s estimate of what each person will spend, in cents (money-1), or null for none. At least 1 cent and at most expense_amount_max_cents. Read with the event; written only by create_event and update_event (events_estimate_by_functions). Never a cost or a share.';
comment on column public.events.split_offer_closed_at is
  'When the host''s split offer for the event closed: they split it or said Not this time (close_split_offer), or a cost was added to the event (close_split_offer_on_cost). Null while it can still show. Never written by the phone.';

create trigger events_cost_per_head_max
  before insert or update of cost_per_head_cents on public.events
  for each row
  execute function public.enforce_max_value('cost_per_head_cents', 'expense_amount_max_cents');

-- create_event and update_event run as the caller, so the phone needs the
-- column grants for them to write it. The guard below takes the write away
-- from everything else.
grant insert (cost_per_head_cents) on public.events to authenticated;
grant update (cost_per_head_cents) on public.events to authenticated;


-- The guard: only create_event and update_event write the estimate -----------------------

create function public.events_estimate_by_functions()
 returns trigger
 language plpgsql
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- A before-insert-or-update trigger on events, for a signed-in caller only
-- (the trigger's when). It refuses a new or changed cost_per_head_cents
-- unless create_event or update_event is writing it: they set the
-- transaction's rounds.event_estimate to on for their own write and back
-- to off after it. A phone can't set it: PostgREST sets no setting by that
-- name, and pg_catalog's set_config isn't one of its functions.
-- Errors: 42501 insufficient_privilege.
-- Nobody calls it directly; it only runs as a trigger.
begin
  if tg_op = 'INSERT' and new.cost_per_head_cents is null then
    return new;
  end if;
  if tg_op = 'UPDATE' and new.cost_per_head_cents is not distinct from old.cost_per_head_cents then
    return new;
  end if;
  if pg_catalog.current_setting('rounds.event_estimate', true) = 'on' then
    return new;
  end if;
  raise exception using
    errcode = 'insufficient_privilege',
    message = 'cost_per_head_cents is written by create_event and update_event only',
    table = tg_table_name,
    column = 'cost_per_head_cents';
end;
$function$;

revoke all on function public.events_estimate_by_functions() from public, anon, authenticated;

create trigger events_estimate_by_functions
  before insert or update of cost_per_head_cents on public.events
  for each row
  when (current_user = 'authenticated')
  execute function public.events_estimate_by_functions();


-- create_event: the estimate --------------------------------------------------------------
-- Gains event_cost_per_head_cents, so the old signature goes and the new one is made.

drop function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean);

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
  bring_list_on boolean default false,
  event_circle_id uuid default null,
  event_guests_on boolean default false,
  event_cost_per_head_cents integer default null)
 returns uuid
 language plpgsql
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- new_event_id is the id the phone picked (Sprint 2, decision 23), so a send
-- that is retried can't make a second event. Null: the database makes the
-- id.
--   No event has the id:      the event is made with it.
--   The caller's own event in event_group_id (or their own one-off, for a
--   null event_group_id) has it: a retry. Returns the id and changes
--                             nothing, whatever the other fields say.
--   Any other event has it:   RD008.
-- event_group_id null makes a one-off (Sprint 17): no group, the caller
-- hosts it, it takes guests whatever event_guests_on says, and it has no
-- circle.
-- event_guests_on (Sprint 17) lets a group event take guests too ("the
-- group plus guests"). A null is off. An event that takes guests gets its
-- first link (event_link) as it is made.
-- event_time_zone is the phone's IANA zone name. Null is 'UTC', for a phone
-- built before Sprint 5.
-- event_repeat_unit and event_repeat_every are the repeat: both null for
-- Never, or a unit (day, week, month, year) and 1 to repeat_every_max.
-- event_circle_id (Sprint 16.5) makes the event for a circle the caller is
-- in, in this group and not deleted: only its people see it. Null is the
-- whole group. Its repeats keep the circle.
-- event_cost_per_head_cents (money-1) is the host's estimate per person, in
-- cents: null or 0 is none (a phone on 1.5 sends nothing), otherwise 1 to
-- expense_amount_max_cents.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     event_group_id is set, and the caller isn't an
--                          active member of the group, or there is no such
--                          group
--   RD002 no_profile       a one-off, and the caller has no profile row
--   RD008 event_id_taken   new_event_id belongs to an event that isn't the
--                          caller's own in this group (or their own one-off).
--                          The same error whoever made it and wherever it is
--   RD049 circle_not_found event_circle_id is no circle, is deleted, is
--                          another group's, or the caller isn't in it; or it
--                          is set on a one-off
--   23514 check_violation  the title is empty once trimmed or breaks a name
--                          rule; a place name, address or note breaks its
--                          rule; a field is longer than its app_config
--                          limit; the event has both a time and a day, or
--                          neither; the zone isn't a zone name; the repeat
--                          is half set, an unknown unit, or out of range;
--                          the estimate is under 0 or over
--                          expense_amount_max_cents. A retry returns before
--                          any field is read
-- bring_list_on (Sprint 12) switches the event's bring list on; a null is
-- off.
-- Every text but the zone is trimmed here, and an optional one that is empty
-- once trimmed is stored as null. A null secret_santa_on is off. Runs as the
-- caller, so the access rules decide what it may write. All the writes
-- happen, or none do.
declare
  caller constant uuid := auth.uid();
  made_event_id uuid;
  takes_guests constant boolean :=
    event_group_id is null or coalesce(create_event.event_guests_on, false);
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if event_group_id is not null and not public.is_group_member(event_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if event_group_id is null and not exists (
    select 1 from public.profiles p where p.id = caller
  ) then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  -- A retry of a send that was saved.
  if exists (
    select 1 from public.events e
     where e.id = new_event_id
       and e.creator_id = caller
       and e.group_id is not distinct from event_group_id
  ) then
    return new_event_id;
  end if;

  if event_circle_id is not null and (event_group_id is null or not exists (
    select 1 from public.circles c
     where c.id = event_circle_id
       and c.group_id = event_group_id
       and c.deleted_at is null
       and public.is_circle_member(c.id)
  )) then
    raise exception using errcode = 'RD049', message = 'circle_not_found';
  end if;

  -- The estimate is written here only (events_estimate_by_functions).
  perform pg_catalog.set_config('rounds.event_estimate', 'on', true);

  -- An id already in use, even by an event the caller can't see, makes the
  -- insert do nothing rather than fail with a duplicate key.
  insert into public.events as e
    (id, group_id, creator_id, title, note, starts_at, starts_on, place_name, address,
     time_zone, repeat_unit, repeat_every, bring_list_on, circle_id, guests_on,
     cost_per_head_cents)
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
    coalesce(create_event.bring_list_on, false),
    event_circle_id,
    takes_guests,
    nullif(event_cost_per_head_cents, 0)
  )
  on conflict (id) do nothing
  returning e.id into made_event_id;

  perform pg_catalog.set_config('rounds.event_estimate', 'off', true);

  if made_event_id is null then
    -- Two sends of the same event at once: the second waits for the first,
    -- then finds it here and is a retry.
    if exists (
      select 1 from public.events e
       where e.id = new_event_id
         and e.creator_id = caller
         and e.group_id is not distinct from event_group_id
    ) then
      return new_event_id;
    end if;
    raise exception using errcode = 'RD008', message = 'event_id_taken';
  end if;

  if coalesce(secret_santa_on, false) then
    insert into public.secret_santa (event_id) values (made_event_id);
  end if;

  if takes_guests then
    perform public.event_link(made_event_id);
  end if;

  return made_event_id;
end;
$function$;

revoke all on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean, integer)
  from public, anon, authenticated;
grant execute on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean, integer)
  to authenticated;
comment on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean, integer) is
  'Makes an event in the caller''s group, or a one-off with no group when event_group_id is null, with the caller as host, in the phone''s time zone (UTC if none is sent), with its repeat, its Secret Santa row when secret_santa_on, its bring list on when bring_list_on, for one of the caller''s circles when event_circle_id is set, taking guests when event_guests_on (always for a one-off), with its first link, and with the host''s estimate per person when event_cost_per_head_cents is over 0. Takes the phone''s id in new_event_id, or makes one; sending the same id again returns the same event and changes nothing. Returns the event''s id. Errors: RD001 not_signed_in, RD006 not_a_member, RD002 no_profile (a one-off), RD008 event_id_taken, RD049 circle_not_found, 23514 a bad field.';


-- update_event: the estimate --------------------------------------------------------------
-- Gains event_cost_per_head_cents, so the old signature goes and the new one is made.

drop function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer, boolean);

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
  bring_list_on boolean default false,
  event_cost_per_head_cents integer default null
)
returns void
language plpgsql
volatile
security invoker
set search_path = pg_catalog, pg_temp
as $$
-- The edit form sends every field, so every field is replaced: a field left
-- out is cleared, the repeat included (left out is Never). Two exceptions:
-- event_time_zone null keeps the event's zone, so a phone built before
-- Sprint 5 doesn't move it to UTC; and event_cost_per_head_cents (money-1)
-- null keeps the event's estimate, so a phone on 1.5 doesn't clear it. 0
-- clears the estimate; any other number replaces it (1 to
-- expense_amount_max_cents). The group, the host, created_at, the status
-- and the series have no parameter and never change here.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, the caller can't see it,
--                          or the caller isn't its host and an active member
--                          of its group (the same error, so nothing is
--                          revealed)
--   RD015 event_cancelled  the event is cancelled. Nothing is saved
--   RD018 event_polling    the event is a date poll still picking its day.
--                          Nothing is saved
--   23514 check_violation  as create_event, the estimate included. Only once
--                          the event is found, so someone who can't change
--                          it learns nothing from a bad field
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

  -- The estimate is written here only (events_estimate_by_functions).
  perform pg_catalog.set_config('rounds.event_estimate', 'on', true);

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
         bring_list_on = coalesce(update_event.bring_list_on, false),
         cost_per_head_cents = case
           when event_cost_per_head_cents is null then e.cost_per_head_cents
           else nullif(event_cost_per_head_cents, 0)
         end
   where e.id = target_event_id;

  perform pg_catalog.set_config('rounds.event_estimate', 'off', true);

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

comment on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer, boolean, integer) is
  'Replaces every field of an event the caller hosts, its repeat and bring list switch included (a null zone keeps the event''s; a null estimate keeps the event''s, 0 clears it), and turns its Secret Santa row on or off to match; off is refused once names are drawn. The bring list switched off keeps its slots. Refused for a cancelled event and for a date poll. Errors: RD001 not_signed_in, RD007 event_not_found, RD015 event_cancelled, RD018 event_polling, 23514 a bad field, RD009 already_drawn.';

revoke all on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer, boolean, integer)
  from public, anon, authenticated;
grant execute on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean, text, text, integer, boolean, integer)
  to authenticated;


-- expenses: a cost closes the event's offer ------------------------------------------------

create function public.close_split_offer_on_cost()
 returns trigger
 language plpgsql
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- An after-insert-or-update-of-event_id trigger on expenses: a cost added
-- to an event, or moved onto it (update_expense), closes the host's split
-- offer for it, so the offer never doubles a cost someone already added
-- (Decided 5). Only a scheduled event's offer, and only once: a closed one
-- keeps its moment.
-- Runs as its caller, which can only be the database's owner: the phone
-- has no write on expenses, and add_expense and update_expense run as their
-- owner.
-- Nobody calls it directly; it only runs as a trigger.
begin
  update public.events e
     set split_offer_closed_at = pg_catalog.now()
   where e.id = new.event_id
     and e.status = 'scheduled'
     and e.split_offer_closed_at is null;
  return null;
end;
$function$;

revoke all on function public.close_split_offer_on_cost() from public, anon, authenticated;

create trigger expenses_close_split_offer
  after insert or update of event_id on public.expenses
  for each row
  execute function public.close_split_offer_on_cost();


-- my_split_offers -----------------------------------------------------------------------------

create function public.my_split_offers()
 returns table(event_id uuid, group_id uuid, title text, ends_at timestamptz,
               cost_per_head_cents integer, total_cents integer, came jsonb)
 language plpgsql
 stable security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
#variable_conflict use_column
-- The caller's open split offers, for Home's card (Builds 3), the latest
-- ended first. An offer is an event that
--   the caller hosts and can still see (can_see_event),
--   is scheduled (not cancelled, not a date poll),
--   ended (ends_at, the end of its day in its zone) no more than
--   split_offer_days days ago, and not in the future,
--   has no split_offer_closed_at and no cost,
--   and has at least one person but the host in came.
-- came is who came, as a json array, the host first, then by name:
--   {"user_id", "display_name", "avatar_path", "is_host"}
-- the host, whatever their answer, and everyone on the event's guest list
-- (event_people) with an account whose answer is Going now: members who
-- still reach the event, and guests who have claimed an account. A web
-- guest, Maybe, Not going, no answer and plus-ones are out (Decided 4).
-- avatar_path is profiles.avatar_url, a path in profile-photos.
-- total_cents is what has been spent on the event so far: always 0, since
-- a cost closes the offer. cost_per_head_cents is the host's estimate, or
-- null.
-- Errors: RD001 not_signed_in.
-- Runs as its owner, because event_people does the reading; it only ever
-- returns the caller's own events.
declare
  caller constant uuid := auth.uid();
  offer_days integer;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select (c.value #>> '{}')::integer
    into offer_days
    from public.app_config c
   where c.key = 'split_offer_days';

  return query
  with mine as materialized (
    select e.id, e.group_id, e.title, e.ends_at, e.cost_per_head_cents
      from public.events e
     where e.creator_id = caller
       and e.status = 'scheduled'
       and e.split_offer_closed_at is null
       and e.ends_at <= pg_catalog.now()
       and pg_catalog.now() < e.ends_at + pg_catalog.make_interval(days => offer_days)
       and not exists (select 1 from public.expenses x where x.event_id = e.id)
       and public.can_see_event(e.id)
  )
  select m.id, m.group_id, m.title, m.ends_at, m.cost_per_head_cents, 0, came.people
    from mine m
    cross join lateral (
      select pg_catalog.jsonb_agg(
               pg_catalog.jsonb_build_object(
                 'user_id', p.user_id,
                 'display_name', p.display_name,
                 'avatar_path', p.avatar_path,
                 'is_host', p.is_host)
               order by p.is_host desc, p.display_name, p.user_id) as people,
             pg_catalog.count(*) filter (where not p.is_host) as others
        from public.event_people(m.id) p
       where p.user_id is not null
         and (p.is_host or p.answer = 'going')
    ) came
   where came.others > 0
   order by m.ends_at desc, m.id;
end;
$function$;

revoke all on function public.my_split_offers() from public, anon, authenticated;
grant execute on function public.my_split_offers() to authenticated;
comment on function public.my_split_offers() is
  'The caller''s open split offers (money-1): events they host and still see, scheduled, ended no more than split_offer_days days ago, with no cost and no closed offer, and someone but the host Going. event_id, group_id, title, ends_at, cost_per_head_cents (the estimate or null), total_cents (0) and came: a json array of {user_id, display_name, avatar_path, is_host}, the host first, then everyone with an account who is Going (members and claimed guests). Latest ended first. Errors: RD001 not_signed_in.';


-- close_split_offer -------------------------------------------------------------------------

create function public.close_split_offer(event_id uuid)
 returns void
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The host says Not this time, or has split: the event's offer closes for
-- good, on every phone. Closing a closed offer, or one on an event that
-- isn't scheduled, changes nothing.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  no such event, the caller can't see it, or isn't
--                          its host (the same error, so nothing is revealed)
-- Runs as its owner, because the phone has no grant to write
-- split_offer_closed_at; it checks the caller itself.
declare
  caller constant uuid := auth.uid();
  host_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.creator_id
    into host_id
    from public.events e
   where e.id = close_split_offer.event_id;

  if not found
     or host_id is distinct from caller
     or not public.can_see_event(close_split_offer.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  update public.events e
     set split_offer_closed_at = pg_catalog.now()
   where e.id = close_split_offer.event_id
     and e.status = 'scheduled'
     and e.split_offer_closed_at is null;
end;
$function$;

revoke all on function public.close_split_offer(uuid) from public, anon, authenticated;
grant execute on function public.close_split_offer(uuid) to authenticated;
comment on function public.close_split_offer(uuid) is
  'The host closes their split offer for an event (Not this time, or after splitting), for good. Closing it again changes nothing. Errors: RD001 not_signed_in, RD007 event_not_found (no such event, not seen, or not the host).';
