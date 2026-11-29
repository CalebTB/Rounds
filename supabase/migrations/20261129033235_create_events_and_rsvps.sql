-- Events and RSVPs (Sprint 2): events, rsvps, and the Secret Santa switch.
--
-- Only Sprint 2's columns (Sprint 2 note, decision 3). An event's status,
-- repeats, series, bring list, cancel, time zone and end, and a reply's
-- plus-ones come with later sprints. secret_santa comes forward from Sprint 3
-- with its data-model columns, because a row in it is the event's Secret
-- Santa switch (decision 2).
--
-- Who can do what:
--   Signed out (anon): nothing. No privilege on the three tables, and no
--   function to call.
--   Signed in (authenticated), as an active member of the event's group:
--     - reads the group's events, every reply to them, and their Secret
--       Santa rows;
--     - creates an event in their group, as its creator, the host
--       (decision 5). The phone may pick the new event's id, so a retried
--       send returns the event the first send made (decision 23);
--     - answers for themselves only: adds and changes their own row in
--       rsvps. Nobody deletes a reply.
--   As the event's host, while still an active member of its group:
--     - changes its title, note, starts_at or starts_on, place name and
--       address. Nobody changes an event's group_id, creator_id or
--       created_at, and nobody deletes an event (cancel comes later);
--     - turns Secret Santa on (adds the row) and off (deletes it). Nobody
--       writes budget_cents or drawn_at yet (Sprint 3).
--   Someone outside the group, someone who left it, and someone with no
--   profile read and write nothing in the three tables.
--
-- Every policy asks Sprint 1's one helper, public.is_group_member, whether
-- the caller has a row in memberships for the event's group with no left_at.
--
-- create_event and update_event save an event and its Secret Santa row
-- together, or neither (decision 15). They run as the caller (security
-- invoker), so the rules above decide what they may write.
--
-- Limits the app also shows live in app_config and are checked by Sprint 1's
-- enforce_max_length trigger (decision 16): event_title_max_length,
-- place_name_max_length, address_max_length and event_note_max_length.
--
-- Errors the server functions raise. The app tells outcomes apart by the
-- SQLSTATE (PostgREST returns it as "code"); the message is a stable key,
-- never words to show. Each function lists the ones it can raise.
--   RD001  not_signed_in    no signed-in caller (auth.uid() is null)
--   RD006  not_a_member     the caller is not an active member of that group,
--                           or there is no such group (the same error, so
--                           nothing is revealed), as Sprint 1 defines it
--   RD007  event_not_found  no event the caller can change has that id: there
--                           is none, the caller can't see it, or the caller
--                           isn't its host and an active member of its group
--                           (the same error, so nothing is revealed)
--   RD008  event_id_taken   create_event was given an id that another event
--                           already has, and it isn't the caller's own retry
--                           (made by them, in that group). The same error
--                           whoever made that event and whichever group it is
--                           in, so nothing about it is revealed
--   23514  check_violation  a title, place name, address or note breaks its
--                           text rule or is too long, or the event has both a
--                           time and a day, or neither. The constraint names
--                           the rule
-- A write from the phone that the grants or policies refuse fails with
-- 42501 insufficient_privilege, from Postgres itself. So does an update that
-- tries to move a reply to another event or person (refuse_key_change).
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema, as Sprint 1's do (see the
-- top of 20261128163602_create_crew_and_invites.sql for why).


-- Limits ---------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('event_title_max_length', '60'),
  ('place_name_max_length', '60'),
  ('address_max_length', '200'),
  ('event_note_max_length', '500');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform, poll_max_days, display_name_max_length, group_name_max_length, event_title_max_length, place_name_max_length, address_max_length and event_note_max_length. Readable without signing in.';


-- Trigger functions ----------------------------------------------------------

-- A before-update trigger that sets updated_at to the time of the change:
-- the transaction's time, as every default here uses.
-- Nobody calls it directly; it only runs as a trigger.
create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

revoke all on function public.set_updated_at() from public, anon, authenticated;

-- A before-update trigger that refuses a change to any column named in its
-- arguments. It is for a key that a column grant can't hold still: a
-- PostgREST upsert sets every column it sends, the key included, so the key
-- columns need the update grant. Setting a key to the value it already has,
-- as an upsert does, is allowed.
-- Nobody calls it directly; it only runs as a trigger.
create function public.refuse_key_change()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
declare
  column_name text;
begin
  foreach column_name in array tg_argv loop
    if (to_jsonb(old) -> column_name) is distinct from (to_jsonb(new) -> column_name) then
      raise exception using
        errcode = 'insufficient_privilege',
        message = format('%s cannot change', column_name),
        table = tg_table_name,
        column = column_name;
    end if;
  end loop;
  return new;
end;
$$;

revoke all on function public.refuse_key_change() from public, anon, authenticated;


-- Tables ---------------------------------------------------------------------

create table public.events (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups (id) on delete cascade,
  -- The host. No action on delete, as for groups.owner_id: deleting an
  -- account keeps the profile row (data model), so an event never loses its
  -- host. Delete account comes with a later sprint.
  creator_id uuid not null references public.profiles (id),
  title text not null,
  note text,
  -- An event with a time stores the exact moment, and every phone shows it
  -- in its own time zone. An event with a day and no time stores the date,
  -- which reads the same for everyone.
  starts_at timestamptz,
  starts_on date,
  place_name text,
  address text,
  created_at timestamptz not null default now(),

  -- Exactly one of the two. A date poll, which has neither, comes in Sprint 7
  -- with the event's status.
  constraint events_one_start
    check ((starts_at is null) <> (starts_on is null)),

  -- The title, the place name and the address are one line each, with the
  -- same four rules as profiles.display_name and groups.name, character for
  -- character; see profiles in 20261128163602_create_crew_and_invites.sql
  -- for what each rule refuses. supabase/tests/events_text_rules_test.sql
  -- checks they match groups.name's. The place name and address may be
  -- null; the title may not.
  constraint events_title_trimmed check (title ~ '^\S(.*\S)?$'),
  constraint events_title_one_line check (title !~ '[[:cntrl:]  ]'),
  constraint events_title_no_direction_override
    check (title !~ '[‪-‮⁦-⁩]'),
  constraint events_title_visible
    check (title ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]'),

  constraint events_place_name_trimmed check (place_name ~ '^\S(.*\S)?$'),
  constraint events_place_name_one_line check (place_name !~ '[[:cntrl:]  ]'),
  constraint events_place_name_no_direction_override
    check (place_name !~ '[‪-‮⁦-⁩]'),
  constraint events_place_name_visible
    check (place_name ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]'),

  constraint events_address_trimmed check (address ~ '^\S(.*\S)?$'),
  constraint events_address_one_line check (address !~ '[[:cntrl:]  ]'),
  constraint events_address_no_direction_override
    check (address !~ '[‪-‮⁦-⁩]'),
  constraint events_address_visible
    check (address ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]'),

  -- The note may run to several lines. The same rules, except that in place
  -- of the one-line rule a tab, a line feed or a carriage return may sit
  -- inside it; any other control character is refused. Line and paragraph
  -- separators (U+2028, U+2029) are line breaks, so they are allowed too.
  -- Trimmed means no space or line break at either end: . matches a line
  -- break here, and ^ and $ mean only the start and end of the whole note.
  constraint events_note_trimmed check (note ~ '^\S(.*\S)?$'),
  constraint events_note_no_control
    check (translate(note, E'\t\n\r', '') !~ '[[:cntrl:]]'),
  constraint events_note_no_direction_override
    check (note !~ '[‪-‮⁦-⁩]'),
  constraint events_note_visible
    check (note ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]')
);

comment on table public.events is
  'An event in a group: a title, a time (starts_at) or a day (starts_on), and an optional place name, address and note. Read by the group''s active members; made by any of them, as its host; changed only by its host. Not deleted from the app. Written through create_event and update_event.';
comment on column public.events.creator_id is
  'The host: the person who made the event, and the only one who changes it. Never changes.';
comment on column public.events.starts_at is
  'An event with a time: the exact moment, which each phone shows in its own time zone. Set exactly when starts_on is null.';
comment on column public.events.starts_on is
  'An event with a day and no time: the date, which reads the same for everyone. Set exactly when starts_at is null.';

create index events_group_id_idx on public.events (group_id);
create index events_creator_id_idx on public.events (creator_id);

create trigger events_title_max_length
  before insert or update of title on public.events
  for each row
  execute function public.enforce_max_length('title', 'event_title_max_length');

create trigger events_note_max_length
  before insert or update of note on public.events
  for each row
  execute function public.enforce_max_length('note', 'event_note_max_length');

create trigger events_place_name_max_length
  before insert or update of place_name on public.events
  for each row
  execute function public.enforce_max_length('place_name', 'place_name_max_length');

create trigger events_address_max_length
  before insert or update of address on public.events
  for each row
  execute function public.enforce_max_length('address', 'address_max_length');

create table public.rsvps (
  event_id uuid not null references public.events (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  response text not null,
  updated_at timestamptz not null default now(),

  -- One reply per person per event. No row means no reply yet.
  primary key (event_id, user_id),
  constraint rsvps_response_known check (response in ('going', 'maybe', 'no'))
);

comment on table public.rsvps is
  'One reply per person per event: going, maybe or no. No row means no reply yet. Read by the active members of the event''s group; each writes only their own. Never deleted from the app.';
comment on column public.rsvps.updated_at is
  'When the reply was made or last changed. Set by the database.';

create index rsvps_user_id_idx on public.rsvps (user_id);

-- A reply stays with its event and its person. Fires only when an update
-- names a key column.
create trigger rsvps_keep_key
  before update of event_id, user_id on public.rsvps
  for each row
  execute function public.refuse_key_change('event_id', 'user_id');

create trigger rsvps_set_updated_at
  before update on public.rsvps
  for each row
  execute function public.set_updated_at();

create table public.secret_santa (
  event_id uuid primary key references public.events (id) on delete cascade,
  -- The gift limit, in whole cents. Set in the host's setup in Sprint 3.
  budget_cents integer,
  -- When names were drawn. Written by the draw in Sprint 3.
  drawn_at timestamptz,

  constraint secret_santa_budget_not_negative check (budget_cents >= 0)
);

comment on table public.secret_santa is
  'One row per event with Secret Santa switched on: the row is the switch. Read by the active members of the event''s group; added and deleted only by the event''s host. budget_cents and drawn_at stay empty until Sprint 3.';


-- Access rules ---------------------------------------------------------------

alter table public.events enable row level security;
alter table public.rsvps enable row level security;
alter table public.secret_santa enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back, then give back only what signed-in people need.
revoke all on table public.events, public.rsvps, public.secret_santa
  from public, anon, authenticated;

-- events: read in full. Added with every column but created_at, which the
-- database sets. id may be inserted because create_event runs as the caller
-- and takes the phone's id (decision 23); it gives a direct insert nothing
-- create_event doesn't, since an id already in use is refused either way.
-- Changed only in the fields the edit form has, so id, group_id, creator_id
-- and created_at never change. No delete.
grant select on table public.events to authenticated;
grant insert (id, group_id, creator_id, title, note, starts_at, starts_on, place_name, address)
  on public.events to authenticated;
grant update (title, note, starts_at, starts_on, place_name, address)
  on public.events to authenticated;

-- rsvps: read in full. A reply is added and changed by its key and its
-- response; updated_at is the database's. The update grant covers the key
-- columns because a PostgREST upsert sets every column it sends, the key
-- included; the rsvps_keep_key trigger stops a key from actually changing.
-- No delete.
grant select on table public.rsvps to authenticated;
grant insert (event_id, user_id, response) on public.rsvps to authenticated;
grant update (event_id, user_id, response) on public.rsvps to authenticated;

-- secret_santa: read in full. Turning the switch on adds the row with its
-- event alone; turning it off deletes the row. Nothing is updated until
-- Sprint 3 writes budget_cents and drawn_at.
grant select on table public.secret_santa to authenticated;
grant insert (event_id) on public.secret_santa to authenticated;
grant delete on table public.secret_santa to authenticated;

create policy "Members read their group's events"
  on public.events
  for select
  to authenticated
  using (public.is_group_member(group_id));

create policy "Members make events in their group, as the host"
  on public.events
  for insert
  to authenticated
  with check (
    creator_id = (select auth.uid())
    and public.is_group_member(group_id)
  );

create policy "The host changes their event"
  on public.events
  for update
  to authenticated
  using (
    creator_id = (select auth.uid())
    and public.is_group_member(group_id)
  )
  with check (
    creator_id = (select auth.uid())
    and public.is_group_member(group_id)
  );

create policy "Members read the replies to their group's events"
  on public.rsvps
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.events e
       where e.id = rsvps.event_id
         and public.is_group_member(e.group_id)
    )
  );

create policy "Members answer for themselves"
  on public.rsvps
  for insert
  to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = rsvps.event_id
         and public.is_group_member(e.group_id)
    )
  );

create policy "Members change their own answer"
  on public.rsvps
  for update
  to authenticated
  using (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = rsvps.event_id
         and public.is_group_member(e.group_id)
    )
  )
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = rsvps.event_id
         and public.is_group_member(e.group_id)
    )
  );

create policy "Members read their group's Secret Santa switches"
  on public.secret_santa
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.events e
       where e.id = secret_santa.event_id
         and public.is_group_member(e.group_id)
    )
  );

create policy "The host turns Secret Santa on"
  on public.secret_santa
  for insert
  to authenticated
  with check (
    exists (
      select 1
        from public.events e
       where e.id = secret_santa.event_id
         and e.creator_id = (select auth.uid())
         and public.is_group_member(e.group_id)
    )
  );

create policy "The host turns Secret Santa off"
  on public.secret_santa
  for delete
  to authenticated
  using (
    exists (
      select 1
        from public.events e
       where e.id = secret_santa.event_id
         and e.creator_id = (select auth.uid())
         and public.is_group_member(e.group_id)
    )
  );


-- Server functions -----------------------------------------------------------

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
  new_event_id uuid default null
)
returns uuid
language plpgsql
volatile
security invoker
set search_path = pg_catalog, pg_temp
as $$
-- new_event_id is the id the phone picked (decision 23), so a send that is
-- retried can't make a second event. Null: the database makes the id.
--   No event has the id:      the event is made with it.
--   The caller's own event in event_group_id has it: a retry. Returns the
--                             id and changes nothing, whatever the other
--                             fields say.
--   Any other event has it:   RD008.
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
--                          limit; or the event has both a time and a day, or
--                          neither. A retry returns before any field is read
-- Every text is trimmed here, and an optional one that is empty once trimmed
-- is stored as null. A null secret_santa_on is off. Runs as the caller, so
-- the access rules decide what it may write. All the writes happen, or none
-- do.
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
    (id, group_id, creator_id, title, note, starts_at, starts_on, place_name, address)
  values (
    coalesce(new_event_id, gen_random_uuid()),
    event_group_id,
    caller,
    regexp_replace(coalesce(event_title, ''), '^\s+|\s+$', '', 'g'),
    nullif(regexp_replace(coalesce(event_note, ''), '^\s+|\s+$', '', 'g'), ''),
    event_starts_at,
    event_starts_on,
    nullif(regexp_replace(coalesce(event_place_name, ''), '^\s+|\s+$', '', 'g'), ''),
    nullif(regexp_replace(coalesce(event_address, ''), '^\s+|\s+$', '', 'g'), '')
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

comment on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid) is
  'Makes an event in the caller''s group, with the caller as host, and its Secret Santa row when secret_santa_on. Takes the phone''s id in new_event_id, or makes one; sending the same id again returns the same event and changes nothing. Returns the event''s id. Errors: RD001 not_signed_in, RD006 not_a_member, RD008 event_id_taken, 23514 a bad field.';

revoke all on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid)
  from public, anon, authenticated;
grant execute on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid)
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
  secret_santa_on boolean default false
)
returns void
language plpgsql
volatile
security invoker
set search_path = pg_catalog, pg_temp
as $$
-- The edit form sends every field, so every field is replaced: a field left
-- out is cleared. The group, the host and created_at have no parameter and
-- never change.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, the caller can't see it,
--                          or the caller isn't its host and an active member
--                          of its group (the same error, so nothing is
--                          revealed)
--   23514 check_violation  as create_event. Only once the event is found, so
--                          someone who can't change it learns nothing from a
--                          bad field
-- Text is trimmed and blanks become null, as in create_event. A null
-- secret_santa_on is off. Runs as the caller, so the access rules decide
-- which event it may change. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  -- Row-level security leaves this update only an event the caller hosts in
  -- a group they are still in. The update locks the row, so two saves of
  -- the same event take turns, Secret Santa row included.
  update public.events e
     set title = regexp_replace(coalesce(event_title, ''), '^\s+|\s+$', '', 'g'),
         note = nullif(regexp_replace(coalesce(event_note, ''), '^\s+|\s+$', '', 'g'), ''),
         starts_at = event_starts_at,
         starts_on = event_starts_on,
         place_name = nullif(regexp_replace(coalesce(event_place_name, ''), '^\s+|\s+$', '', 'g'), ''),
         address = nullif(regexp_replace(coalesce(event_address, ''), '^\s+|\s+$', '', 'g'), '')
   where e.id = target_event_id;

  if not found then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  if coalesce(secret_santa_on, false) then
    insert into public.secret_santa as ss (event_id)
    values (target_event_id)
    on conflict (event_id) do nothing;
  else
    delete from public.secret_santa ss
     where ss.event_id = target_event_id;
  end if;
end;
$$;

comment on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean) is
  'Replaces every field of an event the caller hosts, and turns its Secret Santa row on or off to match. Errors: RD001 not_signed_in, RD007 event_not_found, 23514 a bad field.';

revoke all on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean)
  from public, anon, authenticated;
grant execute on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean)
  to authenticated;
