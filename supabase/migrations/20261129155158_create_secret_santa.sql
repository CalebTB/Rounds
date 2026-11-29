-- Secret Santa (Sprint 3): ss_participants, ss_exclusions, ss_assignments,
-- ss_wishes, and the rest of secret_santa: the gift limit and the draw.
--
-- Every new table hangs off secret_santa(event_id) with on delete cascade,
-- so switching Secret Santa off before the draw takes everyone's answers,
-- pairs and wish lists with it (Sprint 3 note, decision 1).
--
-- Who can do what:
--   Signed out (anon): nothing. No privilege on the four tables, and no
--   function to call.
--   Signed in (authenticated), as an active member of the event's group:
--     - reads everyone's answer, "I'm in" or "Not this year", in
--       ss_participants ("who's in so far");
--     - answers for themselves only, the host included, whatever their RSVP
--       (decision 3), and changes the answer until names are drawn. Nobody
--       deletes an answer;
--     - reads and writes their own wish list in ss_wishes, before and after
--       the draw. Nobody deletes one; it is emptied instead;
--     - after the draw, reads their own row in ss_assignments (whom they
--       give to) and that person's wish list. Nothing else in either table.
--   As the event's host, while still an active member of its group
--   (decision 4: a host who left freezes setup and the draw):
--     - reads the event's pairs in ss_exclusions. Nobody else reads them;
--     - sets the gift limit, adds and removes pairs, and draws names, each
--       through a server function below, and only before the draw;
--     - still turns Secret Santa off, as in Sprint 2, but only before the
--       draw. After it, update_event and a direct delete are both refused.
--   Nobody, the host included, reads anyone else's row in ss_assignments.
--   Nobody writes ss_assignments, ss_exclusions, secret_santa.budget_cents or
--   secret_santa.drawn_at from the phone: there is no grant for it. Only the
--   server functions write them.
--   Someone outside the group, someone who left it, and someone with no
--   profile read and write nothing in the four tables. That includes a giver
--   who leaves after the draw: their pair stays as drawn (decision 5), but
--   they no longer read it.
--
-- Every policy asks Sprint 1's one helper, public.is_group_member, whether
-- the caller has a row in memberships for the event's group with no left_at.
--
-- Once drawn_at is set, nothing about the swap changes: no answer, no pair,
-- no gift limit, no second draw, and the Secret Santa row can't be deleted.
-- Wish lists stay open. An answer and the draw take turns on a lock keyed on
-- the event (see refuse_after_draw), so an "I'm in" sent while names are
-- being drawn either lands before the draw reads the answers or is refused.
--
-- Limits the app also shows live in app_config: secret_santa_min_people
-- (read by the draw), secret_santa_budget_max_cents (enforce_max_value),
-- wish_note_max_length (enforce_max_length), and wish_links_max_count,
-- wish_link_name_max_length and wish_link_url_max_length (check_wish_links).
--
-- Errors the server functions and triggers raise. The app tells outcomes
-- apart by the SQLSTATE (PostgREST returns it as "code"); the message is a
-- stable key, never words to show. Each function lists the ones it can raise.
--   RD001  not_signed_in        no signed-in caller (auth.uid() is null), as
--                               Sprint 1 defines it
--   RD007  event_not_found      no event the caller can change has that id:
--                               there is none, the caller can't see it, or the
--                               caller isn't its host and an active member of
--                               its group (the same error, so nothing is
--                               revealed), as Sprint 2 defines it
--   RD009  already_drawn        names are drawn for this event, so the change
--                               is refused: a second draw, an answer or a
--                               change of answer, a pair, the gift limit, or
--                               turning Secret Santa off
--   RD010  too_few_people       fewer people have said "I'm in" than
--                               secret_santa_min_people
--   RD011  draw_impossible      the pairs leave no way to give everyone who is
--                               in exactly one match. The host removes a pair
--   RD012  secret_santa_off     the event the caller hosts has Secret Santa
--                               switched off (no secret_santa row)
--   RD013  not_in_group         a person named in a pair isn't an active
--                               member of the event's group
--   23514  check_violation      a gift limit that is negative, not whole
--                               dollars or over the limit; a pair of one
--                               person with themselves; a wish note or link
--                               that breaks its rule or is too long, or too
--                               many links. The constraint names the rule
-- A write from the phone that the grants or policies refuse fails with
-- 42501 insufficient_privilege, from Postgres itself.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema, as Sprint 1's do (see the
-- top of 20261128163602_create_crew_and_invites.sql for why).


-- Limits ---------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('secret_santa_min_people', '3'),
  ('secret_santa_budget_max_cents', '100000'),
  ('wish_note_max_length', '500'),
  ('wish_links_max_count', '10'),
  ('wish_link_name_max_length', '60'),
  ('wish_link_url_max_length', '2000');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length. Readable without signing in.';


-- Trigger functions ----------------------------------------------------------

-- A before-insert-or-update trigger that refuses a number column larger than
-- an app_config value. Arguments: the column, then the app_config key. The
-- twin of enforce_max_length: an update that leaves the value as it was isn't
-- checked, and a null is never too large.
-- Nobody calls it directly; it only runs as a trigger.
create function public.enforce_max_value()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
declare
  column_name constant text := tg_argv[0];
  config_key constant text := tg_argv[1];
  max_value numeric;
begin
  if tg_op = 'UPDATE' then
    if (to_jsonb(old) ->> column_name) is not distinct from (to_jsonb(new) ->> column_name) then
      return new;
    end if;
  end if;

  select (c.value #>> '{}')::numeric
    into max_value
    from public.app_config c
   where c.key = config_key;

  if max_value is null then
    raise exception 'app_config has no value for %', config_key;
  end if;

  if (to_jsonb(new) ->> column_name)::numeric > max_value then
    raise exception using
      errcode = 'check_violation',
      message = format('%s is more than %s', column_name, max_value),
      table = tg_table_name,
      column = column_name,
      constraint = config_key;
  end if;

  return new;
end;
$$;

revoke all on function public.enforce_max_value() from public, anon, authenticated;

-- A before-insert-or-update trigger that refuses a write to a Secret Santa
-- table once its event's names are drawn: RD009 already_drawn.
--
-- It first takes the event's draw lock in shared mode, which waits while a
-- draw of that event is running. draw_secret_santa takes the same lock in
-- exclusive mode before it reads the answers. So an answer sent during a
-- draw either commits before the draw reads the answers, and is in it, or
-- waits, then reads the drawn_at the draw wrote, and is refused. The lock is
-- held to the end of the transaction. The key is the event's id, hashed;
-- two events that share a hash only wait for each other.
--
-- Runs as the caller, so it reads secret_santa through row-level security:
-- someone outside the group sees no row, learns nothing, and is then
-- refused by the table's own policy.
-- Nobody calls it directly; it only runs as a trigger.
create function public.refuse_after_draw()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
declare
  drawn timestamptz;
begin
  perform pg_catalog.pg_advisory_xact_lock_shared(
    pg_catalog.hashtextextended('secret_santa:' || new.event_id::text, 0));

  select s.drawn_at
    into drawn
    from public.secret_santa s
   where s.event_id = new.event_id;

  if drawn is not null then
    raise exception using errcode = 'RD009', message = 'already_drawn';
  end if;

  return new;
end;
$$;

revoke all on function public.refuse_after_draw() from public, anon, authenticated;

-- A before-update trigger that sets answered_at to the time of the change,
-- as set_updated_at does for updated_at.
-- Nobody calls it directly; it only runs as a trigger.
create function public.set_answered_at()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
begin
  new.answered_at := now();
  return new;
end;
$$;

revoke all on function public.set_answered_at() from public, anon, authenticated;

-- A before-delete trigger on secret_santa that refuses to delete a row whose
-- names are drawn: RD009 already_drawn. This is the backstop for the host's
-- direct delete; update_event checks first and raises the same error.
-- A delete that cascades from the event or the group (trigger depth above
-- 1) is let through: neither is deleted from the app, and when one is, the
-- swap goes with it.
-- Nobody calls it directly; it only runs as a trigger.
create function public.refuse_delete_after_draw()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
begin
  if old.drawn_at is not null and pg_catalog.pg_trigger_depth() = 1 then
    raise exception using errcode = 'RD009', message = 'already_drawn';
  end if;
  return old;
end;
$$;

revoke all on function public.refuse_delete_after_draw() from public, anon, authenticated;

-- A before-insert-or-update trigger that checks ss_wishes.links: a list of at
-- most wish_links_max_count links, each an object with a "url" and an
-- optional "name", and nothing else.
--   url   starts http:// or https:// (any case) and has a host after it; no
--         space, control or text-direction character anywhere; at most
--         wish_link_url_max_length characters. Nothing is fetched.
--   name  absent or null for none. Otherwise the same four rules as
--         groups.name, character for character (trimmed, one line, no
--         text-direction control, a character that shows), and at most
--         wish_link_name_max_length characters.
-- Each refusal is 23514 check_violation, naming the rule as its constraint:
-- ss_wishes_links_list, ss_wishes_link_shape, ss_wishes_link_url,
-- ss_wishes_link_name_trimmed, ss_wishes_link_name_one_line,
-- ss_wishes_link_name_no_direction_override, ss_wishes_link_name_visible,
-- or the app_config key of the limit it breaks.
-- An update that leaves the links as they were isn't checked, as in
-- enforce_max_length, so lowering a limit never stops someone saving their
-- note.
-- Nobody calls it directly; it only runs as a trigger.
create function public.check_wish_links()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
declare
  max_count integer;
  max_name_length integer;
  max_url_length integer;
  link jsonb;
  link_url text;
  link_name text;
  broken text;
begin
  if tg_op = 'UPDATE' and old.links is not distinct from new.links then
    return new;
  end if;

  if jsonb_typeof(new.links) is distinct from 'array' then
    raise exception using
      errcode = 'check_violation', message = 'links is not a list',
      table = tg_table_name, column = 'links', constraint = 'ss_wishes_links_list';
  end if;

  select (c.value #>> '{}')::integer into max_count
    from public.app_config c where c.key = 'wish_links_max_count';
  select (c.value #>> '{}')::integer into max_name_length
    from public.app_config c where c.key = 'wish_link_name_max_length';
  select (c.value #>> '{}')::integer into max_url_length
    from public.app_config c where c.key = 'wish_link_url_max_length';
  if max_count is null or max_name_length is null or max_url_length is null then
    raise exception 'app_config has no value for a wish link limit';
  end if;

  if jsonb_array_length(new.links) > max_count then
    raise exception using
      errcode = 'check_violation',
      message = format('links has more than %s links', max_count),
      table = tg_table_name, column = 'links', constraint = 'wish_links_max_count';
  end if;

  for link in select l.value from jsonb_array_elements(new.links) l loop
    -- An object first, so the other tests only ever meet one.
    if jsonb_typeof(link) is distinct from 'object' then
      broken := 'ss_wishes_link_shape';
    elsif jsonb_typeof(link -> 'url') is distinct from 'string'
       or coalesce(jsonb_typeof(link -> 'name'), 'null') not in ('string', 'null')
       or exists (select 1 from jsonb_object_keys(link) k where k not in ('url', 'name'))
    then
      broken := 'ss_wishes_link_shape';
    end if;
    if broken is not null then
      raise exception using
        errcode = 'check_violation',
        message = 'a link is not {"url": text, "name": text or null}',
        table = tg_table_name, column = 'links', constraint = broken;
    end if;

    link_url := link ->> 'url';
    if link_url !~* '^https?://[^/?#[:space:]]+'
       or link_url ~ '[[:space:][:cntrl:]]'
       or link_url ~ '[‪-‮⁦-⁩]'
    then
      raise exception using
        errcode = 'check_violation',
        message = 'a link is not an http or https address',
        table = tg_table_name, column = 'links', constraint = 'ss_wishes_link_url';
    end if;
    if char_length(link_url) > max_url_length then
      raise exception using
        errcode = 'check_violation',
        message = format('a link is longer than %s characters', max_url_length),
        table = tg_table_name, column = 'links', constraint = 'wish_link_url_max_length';
    end if;

    link_name := link ->> 'name';
    if link_name is not null then
      -- In the order Postgres checks groups.name's constraints: by name.
      broken := case
        when link_name ~ '[‪-‮⁦-⁩]' then 'ss_wishes_link_name_no_direction_override'
        when link_name ~ '[[:cntrl:]  ]' then 'ss_wishes_link_name_one_line'
        when link_name !~ '^\S(.*\S)?$' then 'ss_wishes_link_name_trimmed'
        when link_name !~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]' then 'ss_wishes_link_name_visible'
      end;
      if broken is not null then
        raise exception using
          errcode = 'check_violation',
          message = format('a link name breaks %s', broken),
          table = tg_table_name, column = 'links', constraint = broken;
      end if;
      if char_length(link_name) > max_name_length then
        raise exception using
          errcode = 'check_violation',
          message = format('a link name is longer than %s characters', max_name_length),
          table = tg_table_name, column = 'links', constraint = 'wish_link_name_max_length';
      end if;
    end if;
  end loop;

  return new;
end;
$$;

revoke all on function public.check_wish_links() from public, anon, authenticated;


-- secret_santa: the gift limit and the lock -----------------------------------

-- Whole dollars, stored as cents (decision 2). Null is no limit. Sprint 2
-- already refuses a negative one (secret_santa_budget_not_negative).
alter table public.secret_santa
  add constraint secret_santa_budget_whole_dollars check (budget_cents % 100 = 0);

comment on table public.secret_santa is
  'One row per event with Secret Santa switched on: the row is the switch. Read by the active members of the event''s group; added and deleted only by the event''s host, and not deleted once names are drawn. budget_cents is written only by set_secret_santa_budget, drawn_at only by draw_secret_santa.';
comment on column public.secret_santa.budget_cents is
  'The gift limit in cents, whole dollars only, at most secret_santa_budget_max_cents. Null is no limit. Set by the host before the draw, through set_secret_santa_budget.';
comment on column public.secret_santa.drawn_at is
  'When names were drawn. Set only by draw_secret_santa. Once set, the swap''s answers, pairs and gift limit are fixed and the row can''t be deleted.';

create trigger secret_santa_budget_max
  before insert or update of budget_cents on public.secret_santa
  for each row
  execute function public.enforce_max_value('budget_cents', 'secret_santa_budget_max_cents');

create trigger secret_santa_keep_after_draw
  before delete on public.secret_santa
  for each row
  execute function public.refuse_delete_after_draw();


-- Tables ---------------------------------------------------------------------

create table public.ss_participants (
  event_id uuid not null references public.secret_santa (event_id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- true: "I'm in". false: "Not this year". No row: no answer yet.
  joined boolean not null,
  answered_at timestamptz not null default now(),

  primary key (event_id, user_id)
);

comment on table public.ss_participants is
  'One answer per person per Secret Santa: joined true is "I''m in", false is "Not this year". No row means no answer yet, and that person is left out of the draw. Read by the active members of the event''s group; each writes only their own, until the draw. Never deleted from the app.';
comment on column public.ss_participants.answered_at is
  'When the answer was given or last changed. Set by the database.';

create index ss_participants_user_id_idx on public.ss_participants (user_id);

create trigger ss_participants_keep_key
  before update of event_id, user_id on public.ss_participants
  for each row
  execute function public.refuse_key_change('event_id', 'user_id');

create trigger ss_participants_locked_at_draw
  before insert or update on public.ss_participants
  for each row
  execute function public.refuse_after_draw();

create trigger ss_participants_set_answered_at
  before update on public.ss_participants
  for each row
  execute function public.set_answered_at();

create table public.ss_exclusions (
  event_id uuid not null references public.secret_santa (event_id) on delete cascade,
  a uuid not null references public.profiles (id) on delete cascade,
  b uuid not null references public.profiles (id) on delete cascade,

  -- A pair blocks both directions, so it is stored once, the smaller id in a.
  primary key (event_id, a, b),
  constraint ss_exclusions_different_people check (a <> b),
  constraint ss_exclusions_ordered check (a < b)
);

comment on table public.ss_exclusions is
  'Pairs who can''t draw each other, in either direction. One row per pair, the smaller id in a. Read only by the event''s host, while an active member. Written only by add_ss_exclusion and remove_ss_exclusion, before the draw.';

create index ss_exclusions_a_idx on public.ss_exclusions (a);
create index ss_exclusions_b_idx on public.ss_exclusions (b);

create table public.ss_assignments (
  event_id uuid not null references public.secret_santa (event_id) on delete cascade,
  giver uuid not null references public.profiles (id) on delete cascade,
  receiver uuid not null references public.profiles (id) on delete cascade,

  -- Everyone in the draw gives once and receives once, and never to
  -- themselves.
  primary key (event_id, giver),
  constraint ss_assignments_one_giver_each unique (event_id, receiver),
  constraint ss_assignments_not_self check (giver <> receiver)
);

comment on table public.ss_assignments is
  'Who gives to whom. Written only by draw_secret_santa. A giver reads their own row, while an active member, and nobody else reads any row, the host included.';

create index ss_assignments_giver_idx on public.ss_assignments (giver);
create index ss_assignments_receiver_idx on public.ss_assignments (receiver);

create table public.ss_wishes (
  event_id uuid not null references public.secret_santa (event_id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  note text,
  -- [{"url": "https://...", "name": "Grill set"}, ...]; name may be left out.
  links jsonb not null default '[]'::jsonb,

  primary key (event_id, user_id),

  -- The note follows events.note's rules, character for character:
  -- several lines allowed, trimmed, no other control character, no
  -- text-direction control, a character that shows. See events.note in
  -- 20261129033235_create_events_and_rsvps.sql.
  constraint ss_wishes_note_trimmed check (note ~ '^\S(.*\S)?$'),
  constraint ss_wishes_note_no_control
    check (translate(note, E'\t\n\r', '') !~ '[[:cntrl:]]'),
  constraint ss_wishes_note_no_direction_override
    check (note !~ '[‪-‮⁦-⁩]'),
  constraint ss_wishes_note_visible
    check (note ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]')
);

comment on table public.ss_wishes is
  'One wish list per person per Secret Santa: a note and link tiles. Read and written by its owner, while an active member, before and after the draw; after the draw, read by their Santa too. Nobody else reads it. Never deleted from the app.';
comment on column public.ss_wishes.links is
  'A list of {"url", "name"?}: http or https links, at most wish_links_max_count, each name at most wish_link_name_max_length. Checked by check_wish_links. Nothing is fetched from the site.';

create index ss_wishes_user_id_idx on public.ss_wishes (user_id);

create trigger ss_wishes_keep_key
  before update of event_id, user_id on public.ss_wishes
  for each row
  execute function public.refuse_key_change('event_id', 'user_id');

create trigger ss_wishes_note_max_length
  before insert or update of note on public.ss_wishes
  for each row
  execute function public.enforce_max_length('note', 'wish_note_max_length');

create trigger ss_wishes_check_links
  before insert or update of links on public.ss_wishes
  for each row
  execute function public.check_wish_links();


-- Access rules ---------------------------------------------------------------

alter table public.ss_participants enable row level security;
alter table public.ss_exclusions enable row level security;
alter table public.ss_assignments enable row level security;
alter table public.ss_wishes enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back, then give back only what signed-in people need.
revoke all on table
  public.ss_participants, public.ss_exclusions, public.ss_assignments, public.ss_wishes
  from public, anon, authenticated;

-- ss_participants: read in full. An answer is added and changed by its key
-- and joined; answered_at is the database's. The update grant covers the
-- key columns because a PostgREST upsert sets every column it sends;
-- ss_participants_keep_key stops a key from actually changing. No delete.
grant select on table public.ss_participants to authenticated;
grant insert (event_id, user_id, joined) on public.ss_participants to authenticated;
grant update (event_id, user_id, joined) on public.ss_participants to authenticated;

-- ss_exclusions and ss_assignments: reading only. Every write goes through a
-- server function.
grant select on table public.ss_exclusions, public.ss_assignments to authenticated;

-- ss_wishes: read in full. Added and changed by its key, note and links, as
-- for ss_participants. No delete: emptying the note and links clears it.
grant select on table public.ss_wishes to authenticated;
grant insert (event_id, user_id, note, links) on public.ss_wishes to authenticated;
grant update (event_id, user_id, note, links) on public.ss_wishes to authenticated;

create policy "Members read who's in"
  on public.ss_participants
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.events e
       where e.id = ss_participants.event_id
         and public.is_group_member(e.group_id)
    )
  );

create policy "Members answer for themselves"
  on public.ss_participants
  for insert
  to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = ss_participants.event_id
         and public.is_group_member(e.group_id)
    )
  );

create policy "Members change their own answer"
  on public.ss_participants
  for update
  to authenticated
  using (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = ss_participants.event_id
         and public.is_group_member(e.group_id)
    )
  )
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = ss_participants.event_id
         and public.is_group_member(e.group_id)
    )
  );

create policy "The host reads the pairs"
  on public.ss_exclusions
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.events e
       where e.id = ss_exclusions.event_id
         and e.creator_id = (select auth.uid())
         and public.is_group_member(e.group_id)
    )
  );

create policy "A giver reads their own match"
  on public.ss_assignments
  for select
  to authenticated
  using (
    giver = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = ss_assignments.event_id
         and public.is_group_member(e.group_id)
    )
  );

-- The Santa's half asks ss_assignments, as the caller, for a row where they
-- are the giver and the list's owner the receiver. That row exists only
-- after the draw, and only the giver can read it.
create policy "Owners and their Santa read a wish list"
  on public.ss_wishes
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.events e
       where e.id = ss_wishes.event_id
         and public.is_group_member(e.group_id)
    )
    and (
      user_id = (select auth.uid())
      or exists (
        select 1
          from public.ss_assignments a
         where a.event_id = ss_wishes.event_id
           and a.giver = (select auth.uid())
           and a.receiver = ss_wishes.user_id
      )
    )
  );

create policy "Members write their own wish list"
  on public.ss_wishes
  for insert
  to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = ss_wishes.event_id
         and public.is_group_member(e.group_id)
    )
  );

create policy "Members change their own wish list"
  on public.ss_wishes
  for update
  to authenticated
  using (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = ss_wishes.event_id
         and public.is_group_member(e.group_id)
    )
  )
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = ss_wishes.event_id
         and public.is_group_member(e.group_id)
    )
  );


-- Server functions -----------------------------------------------------------

-- lock_secret_santa: the checks every host setup function makes first. Only
-- the server functions below call it; nobody else can.
create function public.lock_secret_santa(target_event_id uuid)
returns uuid
language plpgsql
volatile
security invoker
set search_path = pg_catalog, pg_temp
as $$
-- Returns the event's group id once the caller is known to be its host, an
-- active member, with Secret Santa on and names not yet drawn. Holds the
-- event's draw lock (see refuse_after_draw) and the secret_santa row's lock
-- to the end of the transaction, so setup changes and the draw take turns,
-- and an answer can't slip in while names are drawn. The draw lock is taken
-- before the row lock, as an answer takes them, so the two never deadlock.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   there is no such event, or the caller isn't its
--                           host and an active member of its group
--   RD012 secret_santa_off  the event has no Secret Santa row
--   RD009 already_drawn     names are drawn
declare
  caller constant uuid := auth.uid();
  event_group_id uuid;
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

-- set_secret_santa_budget: sets or clears the gift limit.
create function public.set_secret_santa_budget(target_event_id uuid, new_budget_cents integer)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- new_budget_cents is whole dollars in cents, from 0 to
-- secret_santa_budget_max_cents. Null clears it: no limit (decision 2).
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   no such event, or the caller isn't its host and
--                           an active member of its group
--   RD012 secret_santa_off  the event has Secret Santa off
--   RD009 already_drawn     names are drawn
--   23514 check_violation   negative (secret_santa_budget_not_negative), not
--                           whole dollars (secret_santa_budget_whole_dollars)
--                           or over the limit (secret_santa_budget_max_cents)
begin
  perform public.lock_secret_santa(target_event_id);

  update public.secret_santa s
     set budget_cents = new_budget_cents
   where s.event_id = target_event_id;
end;
$$;

comment on function public.set_secret_santa_budget(uuid, integer) is
  'Sets the gift limit of a Secret Santa the caller hosts, in whole-dollar cents; null clears it. Only before the draw. Errors: RD001 not_signed_in, RD007 event_not_found, RD012 secret_santa_off, RD009 already_drawn, 23514 a bad amount.';

revoke all on function public.set_secret_santa_budget(uuid, integer) from public, anon, authenticated;
grant execute on function public.set_secret_santa_budget(uuid, integer) to authenticated;

-- add_ss_exclusion: two people who can't draw each other.
create function public.add_ss_exclusion(target_event_id uuid, person_a uuid, person_b uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The pair blocks both directions and is stored once, whichever order the
-- two are given in. Adding a pair that is already there changes nothing.
-- Either may be the host, and neither needs to have answered yet.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   no such event, or the caller isn't its host and
--                           an active member of its group
--   RD012 secret_santa_off  the event has Secret Santa off
--   RD009 already_drawn     names are drawn
--   RD013 not_in_group      either person isn't an active member of the
--                           event's group, or is null
--   23514 check_violation   the two are the same person
--                           (ss_exclusions_different_people)
declare
  event_group_id uuid;
begin
  event_group_id := public.lock_secret_santa(target_event_id);

  if not exists (
       select 1 from public.memberships m
        where m.group_id = event_group_id and m.user_id = person_a and m.left_at is null)
     or not exists (
       select 1 from public.memberships m
        where m.group_id = event_group_id and m.user_id = person_b and m.left_at is null)
  then
    raise exception using errcode = 'RD013', message = 'not_in_group';
  end if;

  -- The same person twice is refused by ss_exclusions_different_people,
  -- which Postgres checks before ss_exclusions_ordered (by name).
  insert into public.ss_exclusions (event_id, a, b)
  values (target_event_id, least(person_a, person_b), greatest(person_a, person_b))
  on conflict (event_id, a, b) do nothing;
end;
$$;

comment on function public.add_ss_exclusion(uuid, uuid, uuid) is
  'Adds a pair who can''t draw each other, in either direction, to a Secret Santa the caller hosts. Only before the draw. Errors: RD001 not_signed_in, RD007 event_not_found, RD012 secret_santa_off, RD009 already_drawn, RD013 not_in_group, 23514 the same person twice.';

revoke all on function public.add_ss_exclusion(uuid, uuid, uuid) from public, anon, authenticated;
grant execute on function public.add_ss_exclusion(uuid, uuid, uuid) to authenticated;

-- remove_ss_exclusion: takes a pair away.
create function public.remove_ss_exclusion(target_event_id uuid, person_a uuid, person_b uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Either order. Removing a pair that isn't there changes nothing. A pair
-- with someone who has since left the group can still be removed.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   no such event, or the caller isn't its host and
--                           an active member of its group
--   RD012 secret_santa_off  the event has Secret Santa off
--   RD009 already_drawn     names are drawn
begin
  perform public.lock_secret_santa(target_event_id);

  delete from public.ss_exclusions x
   where x.event_id = target_event_id
     and x.a = least(person_a, person_b)
     and x.b = greatest(person_a, person_b);
end;
$$;

comment on function public.remove_ss_exclusion(uuid, uuid, uuid) is
  'Removes a pair from a Secret Santa the caller hosts. Only before the draw. Errors: RD001 not_signed_in, RD007 event_not_found, RD012 secret_santa_off, RD009 already_drawn.';

revoke all on function public.remove_ss_exclusion(uuid, uuid, uuid) from public, anon, authenticated;
grant execute on function public.remove_ss_exclusion(uuid, uuid, uuid) to authenticated;

-- draw_secret_santa: draws names. Writes every pair and drawn_at, or nothing.
create function public.draw_secret_santa(target_event_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Who is in the draw: everyone with joined true who is still an active
-- member of the event's group. Anyone who hasn't answered, or said "Not
-- this year", is left out (decision 3); so is anyone who said "I'm in" and
-- then left the group.
--
-- Each of them gets exactly one receiver: never themselves, never the
-- other person of one of the host's pairs (in either direction), and each
-- receiver is drawn once. That is a perfect matching in the graph of
-- allowed giver-to-receiver edges, found with augmenting paths (Kuhn's
-- algorithm), which finds one exactly when one exists. So the draw never
-- gives up after some number of tries: when it can't place a giver, no
-- assignment exists, and it says so (RD011).
-- The draw is random because the order givers are placed in, and the order
-- each giver tries receivers in, are shuffled with random(). Every allowed
-- assignment can come out, though not all equally often. With n people it
-- does at most about n^3 steps: nothing for a friend group of 50.
--
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   no such event, or the caller isn't its host and
--                           an active member of its group (a host who left
--                           can't draw, decision 4)
--   RD012 secret_santa_off  the event has Secret Santa off
--   RD009 already_drawn     names are already drawn
--   RD010 too_few_people    fewer than secret_santa_min_people are in
--   RD011 draw_impossible   the pairs leave no assignment. The host removes
--                           a pair
-- Nothing is written unless every pair is: an error writes nothing, and
-- drawn_at is set in the same transaction as the pairs.
declare
  event_group_id uuid;
  min_people integer;
  people uuid[];          -- who is in, shuffled: giver and receiver i is people[i]
  n integer;
  allowed boolean[];      -- allowed[(g - 1) * n + r]: giver g may draw receiver r
  try_order integer[];    -- try_order[(g - 1) * n + k]: the k-th receiver g tries
  receiver_of integer[];  -- receiver_of[g]: the receiver g has so far, or 0
  giver_of integer[];     -- giver_of[r]: the giver r has so far, or 0
  seen boolean[];         -- receivers already tried in this search
  stack_giver integer[];  -- the search path: the giver at each depth,
  stack_next integer[];   -- how far through its try_order it is,
  stack_via integer[];    -- and the receiver it holds now (0 at the root)
  depth integer;
  placed boolean;
  r integer;
  held integer;
  pair record;
  ia integer;
  ib integer;
begin
  event_group_id := public.lock_secret_santa(target_event_id);

  select (c.value #>> '{}')::integer
    into min_people
    from public.app_config c
   where c.key = 'secret_santa_min_people';
  if min_people is null then
    raise exception 'app_config has no value for secret_santa_min_people';
  end if;

  select array_agg(p.user_id order by random())
    into people
    from public.ss_participants p
    join public.memberships m
      on m.group_id = event_group_id
     and m.user_id = p.user_id
     and m.left_at is null
   where p.event_id = target_event_id
     and p.joined;

  n := coalesce(cardinality(people), 0);
  if n < min_people then
    raise exception using errcode = 'RD010', message = 'too_few_people';
  end if;

  -- Who may draw whom.
  allowed := array_fill(true, array[n * n]);
  for g in 1 .. n loop
    allowed[(g - 1) * n + g] := false;
  end loop;
  for pair in
    select x.a, x.b from public.ss_exclusions x where x.event_id = target_event_id
  loop
    ia := array_position(people, pair.a);
    ib := array_position(people, pair.b);
    if ia is not null and ib is not null then
      allowed[(ia - 1) * n + ib] := false;
      allowed[(ib - 1) * n + ia] := false;
    end if;
  end loop;

  -- The order each giver tries receivers in.
  try_order := '{}';
  for g in 1 .. n loop
    try_order := try_order || array(select x from generate_series(1, n) x order by random());
  end loop;

  receiver_of := array_fill(0, array[n]);
  giver_of := array_fill(0, array[n]);

  -- Place each giver in turn (people is already shuffled). A depth-first
  -- search looks for a free receiver, moving givers already placed to
  -- another receiver of theirs if that frees one up. If no such path
  -- exists for a giver, none ever will, so no assignment exists.
  for g in 1 .. n loop
    seen := array_fill(false, array[n]);
    stack_giver := array[g];
    stack_next := array[0];
    stack_via := array[0];
    depth := 1;
    placed := false;

    while depth > 0 and not placed loop
      stack_next[depth] := stack_next[depth] + 1;
      if stack_next[depth] > n then
        depth := depth - 1;
        continue;
      end if;

      r := try_order[(stack_giver[depth] - 1) * n + stack_next[depth]];
      if not allowed[(stack_giver[depth] - 1) * n + r] or seen[r] then
        continue;
      end if;
      seen[r] := true;

      if giver_of[r] = 0 then
        -- r is free. Each giver on the path takes the receiver ahead of it,
        -- and lets go of the one it held, for the giver before it.
        for d in reverse depth .. 1 loop
          held := stack_via[d];
          giver_of[r] := stack_giver[d];
          receiver_of[stack_giver[d]] := r;
          r := held;
        end loop;
        placed := true;
      else
        -- r is taken: try to move its giver on.
        depth := depth + 1;
        stack_giver[depth] := giver_of[r];
        stack_next[depth] := 0;
        stack_via[depth] := r;
      end if;
    end loop;

    if not placed then
      raise exception using errcode = 'RD011', message = 'draw_impossible';
    end if;
  end loop;

  insert into public.ss_assignments (event_id, giver, receiver)
  select target_event_id, people[i], people[receiver_of[i]]
    from generate_series(1, n) i;

  update public.secret_santa s
     set drawn_at = now()
   where s.event_id = target_event_id;
end;
$$;

comment on function public.draw_secret_santa(uuid) is
  'Draws names for a Secret Santa the caller hosts: everyone who is in, and still in the group, gets one receiver, never themselves or the other half of a pair, each receiver once. Writes every pair and drawn_at, or nothing. Errors: RD001 not_signed_in, RD007 event_not_found, RD012 secret_santa_off, RD009 already_drawn, RD010 too_few_people, RD011 draw_impossible.';

revoke all on function public.draw_secret_santa(uuid) from public, anon, authenticated;
grant execute on function public.draw_secret_santa(uuid) to authenticated;

-- update_event: as Sprint 2 made it, and now refused when it would turn
-- Secret Santa off after names are drawn.
create or replace function public.update_event(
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
--   RD009 already_drawn    secret_santa_on is off and the event's names are
--                          drawn, so its Secret Santa can't be turned off
--                          (Sprint 3 note, decision 1). Nothing is saved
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

comment on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean) is
  'Replaces every field of an event the caller hosts, and turns its Secret Santa row on or off to match; off is refused once names are drawn. Errors: RD001 not_signed_in, RD007 event_not_found, 23514 a bad field, RD009 already_drawn.';

revoke all on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean)
  from public, anon, authenticated;
grant execute on function public.update_event(uuid, text, timestamptz, date, text, text, text, boolean)
  to authenticated;
