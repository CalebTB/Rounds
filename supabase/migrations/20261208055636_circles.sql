-- Circles (Sprint 16.5): a smaller set of people inside one group, and
-- events made just for them.
--
-- Adds:
--   circles, circle_members   who is in each circle. Anyone in the group can
--                             start one; only the people in it read it or its
--                             members; whoever started it (creator_id) edits
--                             it. Never hard-deleted while its group exists:
--                             delete_circle sets deleted_at and its events
--                             stay, seen by the people still in it
--   events.circle_id          null for the whole group. Set only when the
--                             event is made (create_event), never changed
--   can_see_event(event_id)   the one event access check: an active member
--                             of the event's group and, when it has a
--                             circle, in circle_members for it
--   event_audience(event_id)  who an event reaches: the group's active
--                             members, cut to the circle's people
--   is_circle_member          the circles' own access check
--   create_circle, update_circle, delete_circle, group_circles
--   check_event_circle        an event's circle is in the event's group
--   follow_circle_members     taking someone out of a circle takes away its
--                             events: their reminders, their replies and
--                             bring-list claims on what is still to come.
--                             Putting someone in gives them its reminders
--   leave_circles             leaving or being removed from a group (and so
--                             deleting an account) takes the person out of
--                             the group's circles; the person in a circle
--                             longest (earliest added_at) takes over from a
--                             creator who goes; a circle left empty is
--                             marked deleted. Coming back doesn't restore
--                             them
--
-- Every policy and server function that checked "member of the event's
-- group" now asks can_see_event, and every one that picked "the group's
-- members" for an event picks event_audience. notify_people itself cuts
-- every event notification to the event's audience, so no push, bell row
-- or reminder for a circle's event reaches anyone outside it, whoever the
-- caller named. circle_id null keeps the old behaviour exactly.
--
-- Left as they are on purpose: money_balances, balance_items,
-- money_activity, mark_paid, undo_mark_paid and send_balance_nudge work on
-- the caller's own shares, so someone taken out of a circle still sees and
-- settles what they owe on its events, without reading the cost itself.
-- create_poll makes no circle events (a date poll for a circle is not yet).
--
-- Limits the app also shows live in app_config and are checked by a
-- trigger: circle_name_max_length.
--
-- Errors the server functions raise. The app tells outcomes apart by the
-- SQLSTATE (PostgREST returns it as "code"); the message is a stable key.
-- New here:
--   RD048  not_in_circle        on a circle's event, someone in a cost's
--                               split isn't in the circle (add_expense,
--                               update_expense, share_expense)
--   RD049  circle_not_found     no such circle, it is deleted, the caller
--                               isn't in it, or it is another group's
--   RD050  circle_needs_people  nobody but the caller is in the circle
--   RD051  not_circle_creator   only whoever started a circle edits or
--                               deletes it
-- The next free code is RD052.


-- circles ----------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('circle_name_max_length', '40');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_events_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days; circle_name_max_length. Readable without signing in.';

create table public.circles (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups (id) on delete cascade,
  name text not null,
  creator_id uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  deleted_at timestamptz,

  -- The same four name rules as groups.name.
  constraint circles_name_trimmed check (name ~ '^\S(.*\S)?$'),
  constraint circles_name_one_line check (name !~ '[[:cntrl:]  ]'),
  constraint circles_name_no_direction_override
    check (name !~ '[‪-‮⁦-⁩]'),
  constraint circles_name_visible
    check (name ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]')
);

create index circles_group_id_idx on public.circles (group_id);

create trigger circles_name_max_length
  before insert or update of name on public.circles
  for each row
  execute function public.enforce_max_length('name', 'circle_name_max_length');

comment on table public.circles is
  'A smaller set of people inside one group. Read only by the people in it; written only through create_circle, update_circle and delete_circle. Never hard-deleted while its group exists, so its events keep their audience.';
comment on column public.circles.creator_id is
  'Whoever started it, the only one who edits or deletes it. When they leave the group, the person in it longest (earliest added_at) takes over.';
comment on column public.circles.deleted_at is
  'Null while it exists. Set by delete_circle, or when its last person leaves the group. Its events stay, seen by the people still in circle_members.';

create table public.circle_members (
  circle_id uuid not null references public.circles (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  added_at timestamptz not null default now(),
  primary key (circle_id, user_id)
);

create index circle_members_user_id_idx on public.circle_members (user_id);

comment on table public.circle_members is
  'Who is in each circle; the creator is always a row. Always active members of the circle''s group: leaving the group deletes the person''s rows. Written only through the circle functions.';


-- events.circle_id ---------------------------------------------------------------------
-- Cascade: a circle is only ever hard-deleted with its group, which takes its
-- events too. Never set null, which would show the event to the whole group.

alter table public.events
  add column circle_id uuid references public.circles (id) on delete cascade;

create index events_circle_id_idx on public.events (circle_id) where circle_id is not null;

comment on column public.events.circle_id is
  'The circle the event is for, seen only by the people in it (can_see_event); null for the whole group. Set only when the event is made, never changed.';

-- Insert, as the form's other fields, so a direct insert is held to the same
-- policy; no update grant, and a trigger refuses a change from any role.
grant insert (circle_id) on public.events to authenticated;

create trigger events_keep_circle
  before update of circle_id on public.events
  for each row
  execute function public.refuse_key_change('circle_id');

-- Membership helpers ---------------------------------------------------------------------

create function public.is_circle_member(circle_id uuid)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The caller is in circle_members for the circle and an active member of
-- its group. Deleted circles included, so their events still name them.
  select exists (
    select 1
      from public.circle_members cm
      join public.circles c on c.id = cm.circle_id
     where cm.circle_id = is_circle_member.circle_id
       and cm.user_id = (select auth.uid())
       and public.is_group_member(c.group_id)
  );
$$;

revoke all on function public.is_circle_member(uuid) from public, anon, authenticated;
grant execute on function public.is_circle_member(uuid) to authenticated;

create function public.can_see_event(event_id uuid)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The one event access check: the caller is an active member of the event's
-- group and, when the event has a circle, in circle_members for it (deleted
-- circle or not). False for no such event and for a signed-out caller.
-- Runs as its owner, so a policy on events can call it without recursing.
  select exists (
    select 1
      from public.events e
     where e.id = can_see_event.event_id
       and public.is_group_member(e.group_id)
       and (e.circle_id is null
            or exists (
              select 1
                from public.circle_members cm
               where cm.circle_id = e.circle_id
                 and cm.user_id = (select auth.uid())))
  );
$$;

revoke all on function public.can_see_event(uuid) from public, anon, authenticated;
grant execute on function public.can_see_event(uuid) to authenticated;

create function public.event_audience(event_id uuid)
returns setof uuid
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Who an event reaches, for pushes, the bell, reminders, chat, Secret Santa
-- and the calendar feed: the active members of its group, cut to the
-- circle's people when it has one. Nobody for no such event. Only the
-- database's owner runs it: the functions and triggers that pick people.
  select m.user_id
    from public.events e
    join public.memberships m
      on m.group_id = e.group_id
     and m.left_at is null
   where e.id = event_audience.event_id
     and (e.circle_id is null
          or exists (
            select 1
              from public.circle_members cm
             where cm.circle_id = e.circle_id
               and cm.user_id = m.user_id))
   order by m.user_id;
$$;

revoke all on function public.event_audience(uuid) from public, anon, authenticated;


-- Access rules: circles ----------------------------------------------------------------
-- Supabase grants every privilege on new tables to anon and authenticated.

alter table public.circles enable row level security;
alter table public.circle_members enable row level security;

revoke all on table public.circles from anon, authenticated;
revoke all on table public.circle_members from anon, authenticated;
grant select on table public.circles to authenticated;
grant select on table public.circle_members to authenticated;

create policy "Members read their circles"
  on public.circles for select to authenticated
  using (public.is_circle_member(id));

create policy "Members read who's in their circles"
  on public.circle_members for select to authenticated
  using (public.is_circle_member(circle_id));


-- check_event_circle --------------------------------------------------------------------

create function public.check_event_circle()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- An event's circle is a circle of the event's group: RD049 otherwise,
-- whoever writes it (a direct insert, create_event, make_next_repeats).
-- Whether the caller may use the circle is the insert policy's and
-- create_event's question. Runs as its owner, to read any circle.
begin
  if new.circle_id is not null and not exists (
    select 1 from public.circles c
     where c.id = new.circle_id
       and c.group_id = new.group_id
  ) then
    raise exception using errcode = 'RD049', message = 'circle_not_found';
  end if;
  return new;
end;
$$;

revoke all on function public.check_event_circle() from public, anon, authenticated;

create trigger events_check_circle
  before insert on public.events
  for each row
  execute function public.check_event_circle();


-- The circle functions -------------------------------------------------------------------

create function public.create_circle(target_group_id uuid, circle_name text, people uuid[])
returns uuid
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Starts a circle in the group with the caller as its creator and first
-- person, plus everyone in people (the caller may be in people or not),
-- and returns its id. The rest of the group isn't told. The name is
-- trimmed.
-- Errors, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD006 not_a_member         the caller isn't an active member of the group
--   RD023 member_not_found     someone in people is null or isn't an active
--                              member of the group
--   RD050 circle_needs_people  nobody but the caller is in people
--   23514 check_violation      the name is empty once trimmed, breaks a name
--                              rule or is longer than circle_name_max_length
-- Runs as its owner, because nobody has a grant to write circles; it checks
-- the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  wanted uuid[];
  made_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if exists (
    select 1 from pg_catalog.unnest(create_circle.people) as u(person)
     where u.person is null
        or not exists (
          select 1 from public.memberships m
           where m.group_id = target_group_id
             and m.user_id = u.person
             and m.left_at is null)
  ) then
    raise exception using errcode = 'RD023', message = 'member_not_found';
  end if;

  -- The others, in the order given, each once.
  select coalesce(pg_catalog.array_agg(o.person order by o.first_at), '{}')
    into wanted
    from (select u.person, pg_catalog.min(u.at) as first_at
            from pg_catalog.unnest(create_circle.people) with ordinality as u(person, at)
           where u.person <> caller
           group by u.person) o;

  if pg_catalog.cardinality(wanted) = 0 then
    raise exception using errcode = 'RD050', message = 'circle_needs_people';
  end if;

  -- clock_timestamp, so circles started in one transaction keep their order.
  insert into public.circles (group_id, name, creator_id, created_at)
  values (target_group_id,
          pg_catalog.regexp_replace(coalesce(circle_name, ''), '^\s+|\s+$', '', 'g'),
          caller,
          pg_catalog.clock_timestamp())
  returning id into made_id;

  -- clock_timestamp, so added_at keeps the order people came in, even within
  -- one transaction: the creator first.
  insert into public.circle_members (circle_id, user_id, added_at)
  values (made_id, caller, pg_catalog.clock_timestamp());

  insert into public.circle_members (circle_id, user_id, added_at)
  select made_id, w.person, pg_catalog.clock_timestamp()
    from pg_catalog.unnest(wanted) with ordinality as w(person, at)
   order by w.at;

  return made_id;
end;
$$;

revoke all on function public.create_circle(uuid, text, uuid[]) from public, anon, authenticated;
grant execute on function public.create_circle(uuid, text, uuid[]) to authenticated;
comment on function public.create_circle(uuid, text, uuid[]) is
  'Starts a circle in the group: the caller is its creator and in it, with everyone in people. Errors: RD001 not_signed_in, RD006 not_a_member, RD023 member_not_found, RD050 circle_needs_people, 23514 a name rule or circle_name_max_length.';

create function public.update_circle(target_circle_id uuid, circle_name text, people uuid[])
returns void
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Replaces the circle's name and who's in. The creator stays in whether
-- people names them or not. Someone taken out loses its events (see
-- follow_circle_members) but keeps any share of a cost they still owe or
-- are owed. Someone put in gets added_at now.
-- Errors, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD049 circle_not_found     no such circle, it is deleted, or the caller
--                              isn't in it
--   RD051 not_circle_creator   the caller didn't start it
--   RD023 member_not_found     someone in people is null or isn't an active
--                              member of the circle's group
--   RD050 circle_needs_people  nobody but the creator is in people
--   23514 check_violation      the name is empty once trimmed, breaks a name
--                              rule or is longer than circle_name_max_length
-- Holds the circle's row, so two edits take turns. Runs as its owner,
-- because nobody has a grant to write circles; it checks the caller itself.
-- All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target public.circles;
  wanted uuid[];
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select c.* into target
    from public.circles c
   where c.id = target_circle_id
     and c.deleted_at is null
     and public.is_circle_member(c.id)
     for update;

  if not found then
    raise exception using errcode = 'RD049', message = 'circle_not_found';
  end if;

  if target.creator_id <> caller then
    raise exception using errcode = 'RD051', message = 'not_circle_creator';
  end if;

  if exists (
    select 1 from pg_catalog.unnest(update_circle.people) as u(person)
     where u.person is null
        or not exists (
          select 1 from public.memberships m
           where m.group_id = target.group_id
             and m.user_id = u.person
             and m.left_at is null)
  ) then
    raise exception using errcode = 'RD023', message = 'member_not_found';
  end if;

  select coalesce(pg_catalog.array_agg(o.person order by o.first_at), '{}')
    into wanted
    from (select u.person, pg_catalog.min(u.at) as first_at
            from pg_catalog.unnest(update_circle.people) with ordinality as u(person, at)
           where u.person <> caller
           group by u.person) o;

  if pg_catalog.cardinality(wanted) = 0 then
    raise exception using errcode = 'RD050', message = 'circle_needs_people';
  end if;

  update public.circles c
     set name = pg_catalog.regexp_replace(coalesce(circle_name, ''), '^\s+|\s+$', '', 'g')
   where c.id = target_circle_id;

  delete from public.circle_members cm
   where cm.circle_id = target_circle_id
     and cm.user_id <> caller
     and cm.user_id <> all (wanted);

  insert into public.circle_members (circle_id, user_id, added_at)
  select target_circle_id, w.person, pg_catalog.clock_timestamp()
    from pg_catalog.unnest(wanted) with ordinality as w(person, at)
   order by w.at
  on conflict (circle_id, user_id) do nothing;
end;
$$;

revoke all on function public.update_circle(uuid, text, uuid[]) from public, anon, authenticated;
grant execute on function public.update_circle(uuid, text, uuid[]) to authenticated;
comment on function public.update_circle(uuid, text, uuid[]) is
  'Replaces a circle''s name and who''s in; the creator stays in. Creator only. Errors: RD001 not_signed_in, RD049 circle_not_found, RD051 not_circle_creator, RD023 member_not_found, RD050 circle_needs_people, 23514 a name rule or circle_name_max_length.';

create function public.delete_circle(target_circle_id uuid)
returns void
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Marks the circle deleted: it leaves group_circles and can't take new
-- events. Its events stay, seen only by the people still in circle_members.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD049 circle_not_found    no such circle, it is already deleted, or the
--                             caller isn't in it
--   RD051 not_circle_creator  the caller didn't start it
-- Runs as its owner, because nobody has a grant to write circles.
declare
  caller constant uuid := auth.uid();
  target public.circles;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select c.* into target
    from public.circles c
   where c.id = target_circle_id
     and c.deleted_at is null
     and public.is_circle_member(c.id)
     for update;

  if not found then
    raise exception using errcode = 'RD049', message = 'circle_not_found';
  end if;

  if target.creator_id <> caller then
    raise exception using errcode = 'RD051', message = 'not_circle_creator';
  end if;

  update public.circles c
     set deleted_at = pg_catalog.now()
   where c.id = target_circle_id;
end;
$$;

revoke all on function public.delete_circle(uuid) from public, anon, authenticated;
grant execute on function public.delete_circle(uuid) to authenticated;
comment on function public.delete_circle(uuid) is
  'Marks a circle deleted; its events stay, seen by the people still in it. Creator only. Errors: RD001 not_signed_in, RD049 circle_not_found, RD051 not_circle_creator.';

create function public.group_circles(target_group_id uuid)
returns table (
  id uuid,
  name text,
  creator_id uuid,
  member_count integer,
  member_ids uuid[]
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The caller's circles in the group that aren't deleted, oldest first, for
-- the Crew tab's tiles and the Who's it for sheet: member_ids oldest added
-- first, the creator among them.
-- Errors: RD001 not_signed_in, RD006 not_a_member (the caller isn't an
-- active member of the group).
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  select c.id,
         c.name,
         c.creator_id,
         pg_catalog.cardinality(p.ids),
         p.ids
    from public.circles c
    cross join lateral (
      select pg_catalog.array_agg(cm.user_id order by cm.added_at, cm.user_id) as ids
        from public.circle_members cm
       where cm.circle_id = c.id
    ) p
   where c.group_id = target_group_id
     and c.deleted_at is null
     and exists (
       select 1 from public.circle_members me
        where me.circle_id = c.id
          and me.user_id = caller)
   order by c.created_at, c.id;
end;
$$;

revoke all on function public.group_circles(uuid) from public, anon, authenticated;
grant execute on function public.group_circles(uuid) to authenticated;
comment on function public.group_circles(uuid) is
  'The caller''s circles in the group that aren''t deleted: id, name, creator_id, member_count, member_ids (oldest first). Errors: RD001 not_signed_in, RD006 not_a_member.';


-- Taking people out of circles -----------------------------------------------------------

create function public.follow_circle_members()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- On the circle's scheduled events still to come:
--   someone put in    gets their reminders
--   someone taken out loses their reminders, their reply and their
--                     bring-list claims. Past events, costs and shares stay
-- Runs as its owner, because nobody has a grant to write those tables.
declare
  person uuid;
  circle uuid;
  upcoming record;
begin
  if tg_op = 'DELETE' then
    person := old.user_id;
    circle := old.circle_id;
  else
    person := new.user_id;
    circle := new.circle_id;
  end if;

  for upcoming in
    select e.id
      from public.events e
     where e.circle_id = circle
       and e.status = 'scheduled'
       and e.ends_at > pg_catalog.now()
     order by e.id
  loop
    if tg_op = 'DELETE' then
      delete from public.rsvps r
       where r.event_id = upcoming.id
         and r.user_id = person;
      update public.slots s
         set claimed_by = null,
             claimed_at = null
       where s.event_id = upcoming.id
         and s.claimed_by = person;
    end if;
    perform public.rebuild_reminders(upcoming.id, person);
  end loop;
  return null;
end;
$$;

revoke all on function public.follow_circle_members() from public, anon, authenticated;

create trigger circle_members_follow
  after insert or delete on public.circle_members
  for each row
  execute function public.follow_circle_members();

create function public.leave_circles()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Someone left the group, or was removed, or deleted their account: they
-- leave each of the group's circles. A circle whose creator they were
-- passes to the person in it longest (earliest added_at); one left with
-- nobody is marked deleted. Coming back to the group restores nothing.
-- Fires before memberships_release_claims and memberships_reminders_moved
-- (triggers run by name).
declare
  circle record;
begin
  for circle in
    select c.id, c.creator_id
      from public.circles c
      join public.circle_members cm
        on cm.circle_id = c.id
       and cm.user_id = new.user_id
     where c.group_id = new.group_id
     order by c.id
       for update of c
  loop
    delete from public.circle_members cm
     where cm.circle_id = circle.id
       and cm.user_id = new.user_id;

    if circle.creator_id = new.user_id then
      update public.circles c
         set creator_id = h.user_id
        from (select cm.user_id
                from public.circle_members cm
               where cm.circle_id = circle.id
               order by cm.added_at, cm.user_id
               limit 1) h
       where c.id = circle.id;
    end if;

    update public.circles c
       set deleted_at = pg_catalog.now()
     where c.id = circle.id
       and c.deleted_at is null
       and not exists (
         select 1 from public.circle_members cm where cm.circle_id = circle.id);
  end loop;
  return null;
end;
$$;

revoke all on function public.leave_circles() from public, anon, authenticated;

create trigger memberships_leave_circles
  after update of left_at on public.memberships
  for each row
  when (old.left_at is null and new.left_at is not null)
  execute function public.leave_circles();


-- Access rules: everything that hangs off an event ----------------------------------------
-- The same policies by the same names, each asking can_see_event instead of
-- "a member of the event's group".

-- The events table's own policies spell out can_see_event on the row's
-- columns: an insert ... returning is held to the select policy on a row
-- that isn't in the table yet, where can_see_event(id) would find nothing.
drop policy "Members read their group's events" on public.events;
create policy "Members read their group's events"
  on public.events for select to authenticated
  using (
    public.is_group_member(group_id)
    and (circle_id is null or public.is_circle_member(circle_id)));

drop policy "Members make events in their group, as the host" on public.events;
create policy "Members make events in their group, as the host"
  on public.events for insert to authenticated
  with check (
    creator_id = (select auth.uid())
    and public.is_group_member(group_id)
    and (circle_id is null
         or exists (
           select 1 from public.circles c
            where c.id = events.circle_id
              and c.group_id = events.group_id
              and c.deleted_at is null
              and public.is_circle_member(c.id))));

drop policy "The host changes their event" on public.events;
create policy "The host changes their event"
  on public.events for update to authenticated
  using (
    creator_id = (select auth.uid())
    and public.is_group_member(group_id)
    and (circle_id is null or public.is_circle_member(circle_id)))
  with check (
    creator_id = (select auth.uid())
    and public.is_group_member(group_id)
    and (circle_id is null or public.is_circle_member(circle_id)));

drop policy "Members read the replies to their group's events" on public.rsvps;
create policy "Members read the replies to their group's events"
  on public.rsvps for select to authenticated
  using (public.can_see_event(event_id));

drop policy "Members answer for themselves" on public.rsvps;
create policy "Members answer for themselves"
  on public.rsvps for insert to authenticated
  with check (user_id = (select auth.uid()) and public.can_see_event(event_id));

drop policy "Members change their own answer" on public.rsvps;
create policy "Members change their own answer"
  on public.rsvps for update to authenticated
  using (user_id = (select auth.uid()) and public.can_see_event(event_id))
  with check (user_id = (select auth.uid()) and public.can_see_event(event_id));

drop policy "Members read their group's chats, less the people they blocked" on public.event_messages;
create policy "Members read their group's chats, less the people they blocked"
  on public.event_messages for select to authenticated
  using (
    public.can_see_event(event_id)
    and (user_id is null
         or not exists (
           select 1 from public.blocks b
            where b.blocker_id = (select auth.uid())
              and b.blocked_id = event_messages.user_id)));

drop policy "People read their own chat state" on public.event_chat_state;
create policy "People read their own chat state"
  on public.event_chat_state for select to authenticated
  using (user_id = (select auth.uid()) and public.can_see_event(event_id));

drop policy "Members read their group's bring lists" on public.slots;
create policy "Members read their group's bring lists"
  on public.slots for select to authenticated
  using (public.can_see_event(event_id));

drop policy "Members read their group's costs" on public.expenses;
create policy "Members read their group's costs"
  on public.expenses for select to authenticated
  using (public.can_see_event(event_id));

drop policy "Members read the shares of their group's costs" on public.expense_shares;
create policy "Members read the shares of their group's costs"
  on public.expense_shares for select to authenticated
  using (exists (
    select 1 from public.expenses x
     where x.id = expense_shares.expense_id
       and public.can_see_event(x.event_id)));

drop policy "Members read their group's Secret Santa switches" on public.secret_santa;
create policy "Members read their group's Secret Santa switches"
  on public.secret_santa for select to authenticated
  using (public.can_see_event(event_id));

drop policy "The host turns Secret Santa on" on public.secret_santa;
create policy "The host turns Secret Santa on"
  on public.secret_santa for insert to authenticated
  with check (exists (
    select 1 from public.events e
     where e.id = secret_santa.event_id
       and e.creator_id = (select auth.uid())
       and public.can_see_event(e.id)));

drop policy "The host turns Secret Santa off" on public.secret_santa;
create policy "The host turns Secret Santa off"
  on public.secret_santa for delete to authenticated
  using (exists (
    select 1 from public.events e
     where e.id = secret_santa.event_id
       and e.creator_id = (select auth.uid())
       and public.can_see_event(e.id)));

drop policy "Members read who's in" on public.ss_participants;
create policy "Members read who's in"
  on public.ss_participants for select to authenticated
  using (public.can_see_event(event_id));

drop policy "Members answer for themselves" on public.ss_participants;
create policy "Members answer for themselves"
  on public.ss_participants for insert to authenticated
  with check (user_id = (select auth.uid()) and public.can_see_event(event_id));

drop policy "Members change their own answer" on public.ss_participants;
create policy "Members change their own answer"
  on public.ss_participants for update to authenticated
  using (user_id = (select auth.uid()) and public.can_see_event(event_id))
  with check (user_id = (select auth.uid()) and public.can_see_event(event_id));

drop policy "Owners and their Santa read a wish list" on public.ss_wishes;
create policy "Owners and their Santa read a wish list"
  on public.ss_wishes for select to authenticated
  using (
    public.can_see_event(event_id)
    and (user_id = (select auth.uid())
         or exists (
           select 1 from public.ss_assignments a
            where a.event_id = ss_wishes.event_id
              and a.giver = (select auth.uid())
              and a.receiver = ss_wishes.user_id)));

drop policy "Members write their own wish list" on public.ss_wishes;
create policy "Members write their own wish list"
  on public.ss_wishes for insert to authenticated
  with check (user_id = (select auth.uid()) and public.can_see_event(event_id));

drop policy "Members change their own wish list" on public.ss_wishes;
create policy "Members change their own wish list"
  on public.ss_wishes for update to authenticated
  using (user_id = (select auth.uid()) and public.can_see_event(event_id))
  with check (user_id = (select auth.uid()) and public.can_see_event(event_id));

drop policy "The host reads the pairs" on public.ss_exclusions;
create policy "The host reads the pairs"
  on public.ss_exclusions for select to authenticated
  using (exists (
    select 1 from public.events e
     where e.id = ss_exclusions.event_id
       and e.creator_id = (select auth.uid())
       and public.can_see_event(e.id)));

-- Still the giver only, the host included; now also only while they can see
-- the event.
drop policy "A giver reads their own match" on public.ss_assignments;
create policy "A giver reads their own match"
  on public.ss_assignments for select to authenticated
  using (giver = (select auth.uid()) and public.can_see_event(event_id));

drop policy "Members read their group's poll days" on public.date_poll_options;
create policy "Members read their group's poll days"
  on public.date_poll_options for select to authenticated
  using (public.can_see_event(event_id));

drop policy "Members read their group's poll answers" on public.date_poll_votes;
create policy "Members read their group's poll answers"
  on public.date_poll_votes for select to authenticated
  using (exists (
    select 1 from public.date_poll_options o
     where o.id = date_poll_votes.option_id
       and public.can_see_event(o.event_id)));

drop policy "People read their own reminders" on public.reminders;
create policy "People read their own reminders"
  on public.reminders for select to authenticated
  using (user_id = (select auth.uid()) and public.can_see_event(event_id));

-- Someone taken out of a circle stops seeing the bell rows about its events.
drop policy "People read their own notifications" on public.notifications;
create policy "People read their own notifications"
  on public.notifications for select to authenticated
  using (
    user_id = (select auth.uid())
    and public.is_group_member(group_id)
    and (event_id is null or public.can_see_event(event_id)));

drop policy "Senders read the nudges they sent" on public.nudges;
create policy "Senders read the nudges they sent"
  on public.nudges for select to authenticated
  using (
    from_user = (select auth.uid())
    and (event_id is null or public.can_see_event(event_id)));


-- create_event: event_circle_id ----------------------------------------------------------
-- A new last parameter makes a new signature, so the old one goes (1.0 never
-- shipped, so no phone calls it).

drop function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean);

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
  event_circle_id uuid default null
)
returns uuid
language plpgsql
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
-- event_circle_id (Sprint 16.5) makes the event for a circle the caller is
-- in, in this group and not deleted: only its people see it. Null is the
-- whole group. Its repeats keep the circle.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     the caller isn't an active member of the group, or
--                          there is no such group
--   RD008 event_id_taken   new_event_id belongs to an event that isn't the
--                          caller's own in this group. The same error whoever
--                          made it and wherever it is
--   RD049 circle_not_found event_circle_id is no circle, is deleted, is
--                          another group's, or the caller isn't in it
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

  if event_circle_id is not null and not exists (
    select 1 from public.circles c
     where c.id = event_circle_id
       and c.group_id = event_group_id
       and c.deleted_at is null
       and public.is_circle_member(c.id)
  ) then
    raise exception using errcode = 'RD049', message = 'circle_not_found';
  end if;

  -- An id already in use, even by an event the caller can't see, makes the
  -- insert do nothing rather than fail with a duplicate key.
  insert into public.events as e
    (id, group_id, creator_id, title, note, starts_at, starts_on, place_name, address,
     time_zone, repeat_unit, repeat_every, bring_list_on, circle_id)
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
    event_circle_id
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

revoke all on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid)
  from public, anon, authenticated;
grant execute on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid)
  to authenticated;
comment on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid) is
  'Makes an event in the caller''s group, with the caller as host, in the phone''s time zone (UTC if none is sent), with its repeat, its Secret Santa row when secret_santa_on, its bring list on when bring_list_on, and for one of the caller''s circles when event_circle_id is set. Takes the phone''s id in new_event_id, or makes one; sending the same id again returns the same event and changes nothing. Returns the event''s id. Errors: RD001 not_signed_in, RD006 not_a_member, RD008 event_id_taken, RD049 circle_not_found, 23514 a bad field.';


-- Server functions that read an event or pick its people ----------------------------------
-- Each as it stood, with only the access check and the people it picks
-- changed. Their grants and comments stay.

-- add_expense: the event is one the caller can see (can_see_event); share_expense
-- refuses anyone outside its circle (RD048).
CREATE OR REPLACE FUNCTION public.add_expense(expense_id uuid, event_id uuid, amount_cents integer, note text, people uuid[])
 RETURNS expenses
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Adds a cost with the caller as payer, split evenly between people (see
-- share_expense), and returns its row. Tells everyone in but the caller
-- (expense_new). people may include the caller or not, and needs someone
-- else; guests (plus ones) are never people.
-- expense_id is the id the phone picked, as create_event's, so a retried
-- send can't add a second cost. Null: the database makes the id.
--   No cost has the id:        the cost is added with it.
--   The caller's own cost on this event has it: a retry. Returns its row
--                              and changes nothing, whatever the other
--                              fields say, even after a cancel.
--   Any other cost has it:     RD032.
-- The event can be any of the caller's group's events that has a day, past
-- ones included.
-- Errors, checked in this order:
--   RD001 not_signed_in         no signed-in caller
--   RD007 event_not_found       no such event, or the caller can't see it
--                               (can_see_event)
--   RD032 expense_id_taken      the id is another cost's
--   RD015 event_cancelled       the event is cancelled
--   RD018 event_polling         the event is a date poll with no day yet
--   23502 not_null_violation    no amount
--   RD047 too_many_writes       the caller has added rate_expenses_max_count
--                               costs in the last rate_window_minutes
--                               (check_rate, Sprint 14.5)
--   23514 check_violation       what it was for is empty once trimmed or
--                               breaks a name rule, or is longer than
--                               expense_note_max_length; the amount is under
--                               1 cent or over expense_amount_max_cents
--   RD035 nobody_to_split_with  nobody but the caller is in
--   RD023 member_not_found      someone in people isn't an active member of
--                               the event's group
--   RD048 not_in_circle         on a circle's event, someone in people isn't
--                               in the circle
--   23514 check_violation       a share would be under 1 cent
-- It takes the event's status lock in shared mode, as a reply does, so an
-- add during a cancel either lands first or waits and is refused. Runs as
-- its owner, because the phone has no grant on the two tables or on
-- notifications; it checks the caller itself. All the writes happen, or
-- none do.
declare
  caller constant uuid := auth.uid();
  event_group_id uuid;
  event_status text;
  made public.expenses;
  told uuid[];
  each_share integer;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id
    into event_group_id
    from public.events e
   where e.id = add_expense.event_id;

  if event_group_id is null or not public.can_see_event(add_expense.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  select x.*
    into made
    from public.expenses x
   where x.id = add_expense.expense_id;

  if found then
    if made.payer_id = caller and made.event_id = add_expense.event_id then
      return made;
    end if;
    raise exception using errcode = 'RD032', message = 'expense_id_taken';
  end if;

  perform pg_catalog.pg_advisory_xact_lock_shared(
    pg_catalog.hashtextextended('event_status:' || add_expense.event_id::text, 0));

  select e.status
    into event_status
    from public.events e
   where e.id = add_expense.event_id;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if event_status = 'polling' then
    raise exception using errcode = 'RD018', message = 'event_polling';
  end if;

  if add_expense.amount_cents is null then
    raise exception using
      errcode = 'not_null_violation',
      message = 'amount_cents is required',
      column = 'amount_cents';
  end if;

  perform public.check_rate('expenses');

  -- An id already in use, even by a cost the caller can't see, makes the
  -- insert do nothing rather than fail with a duplicate key.
  insert into public.expenses as x (id, event_id, payer_id, amount_cents, note)
  values (
    coalesce(add_expense.expense_id, gen_random_uuid()),
    add_expense.event_id,
    caller,
    add_expense.amount_cents,
    pg_catalog.regexp_replace(coalesce(add_expense.note, ''), '^\s+|\s+$', '', 'g'))
  on conflict (id) do nothing
  returning x.* into made;

  if not found then
    -- Two sends of the same cost at once: the second waits for the first,
    -- then finds it here and is a retry.
    select x.*
      into made
      from public.expenses x
     where x.id = add_expense.expense_id;
    if made.payer_id = caller and made.event_id = add_expense.event_id then
      return made;
    end if;
    raise exception using errcode = 'RD032', message = 'expense_id_taken';
  end if;

  perform public.share_expense(made.id, add_expense.people);

  select pg_catalog.array_agg(s.user_id), pg_catalog.min(s.amount_cents)
    into told, each_share
    from public.expense_shares s
   where s.expense_id = made.id
     and s.user_id <> caller;

  perform public.notify_people(
    told, 'expense_new', made.event_id, caller,
    pg_catalog.jsonb_build_object(
      'expense_id', made.id,
      'amount_cents', made.amount_cents,
      'share_cents', each_share,
      'note', made.note));

  return made;
end;
$function$;


-- update_expense: the cost's event and the new event are ones the caller can
-- see; share_expense refuses anyone outside a circle (RD048).
CREATE OR REPLACE FUNCTION public.update_expense(expense_id uuid, event_id uuid, amount_cents integer, note text, people uuid[])
 RETURNS expenses
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Replaces the cost's event, amount, what it was for and who is in, as
-- add_expense takes them, works the shares out again and returns the row.
-- Send every field on every change. Nobody new is told. Anyone taken out
-- loses their expense_new row for it while it is still unread (made after
-- their profiles.inbox_seen_at).
-- The cost may stay on a cancelled event; it can't be moved to a cancelled
-- event or to a date poll.
-- Errors, checked in this order:
--   RD001 not_signed_in         no signed-in caller
--   RD031 expense_not_found     no such cost, or the caller isn't an active
--                               member of its event's group
--   RD033 not_payer             the cost is someone else's
--   RD034 share_paid            someone but the payer has paid their share
--   RD007 event_not_found       no such event, or the caller isn't an active
--                               member of its group
--   RD015 event_cancelled       moved to a cancelled event
--   RD018 event_polling         moved to a date poll
--   23502, 23514, RD035, RD023  as add_expense
-- It locks the cost's row first, so a mark_paid at the same moment either
-- lands first (and this is refused) or waits for it. Runs as its owner; it
-- checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target record;
  new_event record;
  before_people uuid[];
  changed public.expenses;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select x.payer_id, x.event_id, e.group_id
    into target
    from public.expenses x
    join public.events e on e.id = x.event_id
   where x.id = update_expense.expense_id;

  if not found or not public.can_see_event(target.event_id) then
    raise exception using errcode = 'RD031', message = 'expense_not_found';
  end if;

  if target.payer_id <> caller then
    raise exception using errcode = 'RD033', message = 'not_payer';
  end if;

  perform 1 from public.expenses x where x.id = update_expense.expense_id for update;

  if exists (
    select 1 from public.expense_shares s
     where s.expense_id = update_expense.expense_id
       and s.user_id <> caller
       and s.paid_at is not null
  ) then
    raise exception using errcode = 'RD034', message = 'share_paid';
  end if;

  select e.group_id, e.status
    into new_event
    from public.events e
   where e.id = update_expense.event_id;

  if not found or not public.can_see_event(update_expense.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  if update_expense.event_id <> target.event_id then
    perform pg_catalog.pg_advisory_xact_lock_shared(
      pg_catalog.hashtextextended('event_status:' || update_expense.event_id::text, 0));

    select e.status into new_event.status
      from public.events e
     where e.id = update_expense.event_id;

    if new_event.status = 'cancelled' then
      raise exception using errcode = 'RD015', message = 'event_cancelled';
    end if;
    if new_event.status = 'polling' then
      raise exception using errcode = 'RD018', message = 'event_polling';
    end if;
  end if;

  if update_expense.amount_cents is null then
    raise exception using
      errcode = 'not_null_violation',
      message = 'amount_cents is required',
      column = 'amount_cents';
  end if;

  select coalesce(pg_catalog.array_agg(s.user_id), '{}')
    into before_people
    from public.expense_shares s
   where s.expense_id = update_expense.expense_id;

  update public.expenses x
     set event_id = update_expense.event_id,
         amount_cents = update_expense.amount_cents,
         note = pg_catalog.regexp_replace(coalesce(update_expense.note, ''), '^\s+|\s+$', '', 'g')
   where x.id = update_expense.expense_id
  returning x.* into changed;

  perform public.share_expense(update_expense.expense_id, update_expense.people);

  delete from public.notifications n
   using public.profiles p
   where p.id = n.user_id
     and n.kind = 'expense_new'
     and (n.data ->> 'expense_id') = update_expense.expense_id::text
     and n.created_at > coalesce(p.inbox_seen_at, '-infinity'::timestamptz)
     and n.user_id = any (before_people)
     and not exists (
       select 1 from public.expense_shares s
        where s.expense_id = update_expense.expense_id
          and s.user_id = n.user_id);

  return changed;
end;
$function$;


-- delete_expense: the cost's event is one the caller can see.
CREATE OR REPLACE FUNCTION public.delete_expense(expense_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Deletes the cost and its shares, while no share but the payer's is paid,
-- and the expense_new rows about it that are still unread (made after each
-- person's profiles.inbox_seen_at). Nobody is told.
-- Errors, checked in this order:
--   RD001 not_signed_in      no signed-in caller
--   RD031 expense_not_found  no such cost, or the caller isn't an active
--                            member of its event's group. A second delete of
--                            the same cost gets this too
--   RD033 not_payer          the cost is someone else's
--   RD034 share_paid         someone but the payer has paid their share
-- Locks the cost's row first, as update_expense does. Runs as its owner; it
-- checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select x.payer_id, e.group_id, x.event_id
    into target
    from public.expenses x
    join public.events e on e.id = x.event_id
   where x.id = delete_expense.expense_id;

  if not found or not public.can_see_event(target.event_id) then
    raise exception using errcode = 'RD031', message = 'expense_not_found';
  end if;

  if target.payer_id <> caller then
    raise exception using errcode = 'RD033', message = 'not_payer';
  end if;

  perform 1 from public.expenses x where x.id = delete_expense.expense_id for update;

  if exists (
    select 1 from public.expense_shares s
     where s.expense_id = delete_expense.expense_id
       and s.user_id <> caller
       and s.paid_at is not null
  ) then
    raise exception using errcode = 'RD034', message = 'share_paid';
  end if;

  delete from public.notifications n
   using public.profiles p
   where p.id = n.user_id
     and n.kind = 'expense_new'
     and (n.data ->> 'expense_id') = delete_expense.expense_id::text
     and n.created_at > coalesce(p.inbox_seen_at, '-infinity'::timestamptz);

  delete from public.expenses x where x.id = delete_expense.expense_id;
end;
$function$;


-- expense_people: the cost's event is one the caller can see.
CREATE OR REPLACE FUNCTION public.expense_people(expense_id uuid)
 RETURNS TABLE(user_id uuid, display_name text, amount_cents integer, paid_at timestamp with time zone, marked_by uuid)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- One row per share of the cost: the person, their first name (read even
-- after they left), their share, and when and by whom it was marked paid.
-- The payer first when in, then by name.
-- Errors:
--   RD001 not_signed_in      no signed-in caller
--   RD031 expense_not_found  no such cost, or the caller isn't an active
--                            member of its event's group
-- Runs as its owner, so a person who left still has a name.
declare
  caller constant uuid := auth.uid();
  target record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select x.payer_id, e.group_id, x.event_id
    into target
    from public.expenses x
    join public.events e on e.id = x.event_id
   where x.id = expense_people.expense_id;

  if not found or not public.can_see_event(target.event_id) then
    raise exception using errcode = 'RD031', message = 'expense_not_found';
  end if;

  return query
  select s.user_id, p.display_name, s.amount_cents, s.paid_at, s.marked_by
    from public.expense_shares s
    join public.profiles p on p.id = s.user_id
   where s.expense_id = expense_people.expense_id
   order by (s.user_id = target.payer_id) desc, p.display_name, s.user_id;
end;
$function$;


-- share_expense: on a circle's event, everyone in the split is in the circle.
CREATE OR REPLACE FUNCTION public.share_expense(target_expense_id uuid, people uuid[])
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Replaces the cost's shares with one per person in people, each person
-- once, and returns how many. The cost's amount, payer and event are read
-- from its row as it is now.
-- The split, in whole cents: each of the n people owes floor(amount / n);
-- the leftover (amount - n * floor(amount / n), fewer than n cents) goes on
-- the payer's row when the payer is in, so the shares add up to the amount
-- exactly. When the payer is out, the leftover is simply not charged: the
-- shares add up to up to n - 1 cents less than the amount, and nobody owes
-- a cent more than anyone else. The payer's row is born paid, marked by the
-- payer.
-- Errors, checked in this order:
--   RD035 nobody_to_split_with  nobody but the payer is in (people is null,
--                               empty, or only the payer)
--   RD023 member_not_found      someone in people is null or isn't an active
--                               member of the event's group
--   RD048 not_in_circle         the event is a circle's, and someone in
--                               people isn't in circle_members for it
--   23514 check_violation       a share would be under 1 cent: the amount is
--                               fewer cents than the people in
--                               (expense_shares_amount_positive)
-- Runs as its caller, which can only be the database's owner: the server
-- functions here call it.
declare
  target record;
  wanted uuid[];
  head_count integer;
  base_cents integer;
  leftover_cents integer;
begin
  select x.payer_id, x.amount_cents, e.group_id, e.circle_id
    into target
    from public.expenses x
    join public.events e on e.id = x.event_id
   where x.id = share_expense.target_expense_id;

  if not found then
    raise exception 'share_expense: no expense %', share_expense.target_expense_id;
  end if;

  select coalesce(pg_catalog.array_agg(distinct u.person), '{}')
    into wanted
    from pg_catalog.unnest(share_expense.people) as u(person);

  if not exists (
    select 1 from pg_catalog.unnest(wanted) as w(person)
     where w.person is distinct from target.payer_id
  ) then
    raise exception using errcode = 'RD035', message = 'nobody_to_split_with';
  end if;

  if exists (
    select 1 from pg_catalog.unnest(wanted) as w(person)
     where w.person is null
        or not exists (
          select 1 from public.memberships m
           where m.group_id = target.group_id
             and m.user_id = w.person
             and m.left_at is null)
  ) then
    raise exception using errcode = 'RD023', message = 'member_not_found';
  end if;

  if target.circle_id is not null and exists (
    select 1 from pg_catalog.unnest(wanted) as w(person)
     where not exists (
       select 1 from public.circle_members cm
        where cm.circle_id = target.circle_id
          and cm.user_id = w.person)
  ) then
    raise exception using errcode = 'RD048', message = 'not_in_circle';
  end if;

  head_count := pg_catalog.cardinality(wanted);
  -- Integer division of two positive integers rounds down.
  base_cents := target.amount_cents / head_count;
  leftover_cents := target.amount_cents - base_cents * head_count;

  if base_cents < 1 then
    raise exception using
      errcode = 'check_violation',
      message = 'each share must be at least 1 cent',
      table = 'expense_shares',
      column = 'amount_cents',
      constraint = 'expense_shares_amount_positive';
  end if;

  delete from public.expense_shares s
   where s.expense_id = share_expense.target_expense_id;

  insert into public.expense_shares (expense_id, user_id, amount_cents, paid_at, marked_by)
  select share_expense.target_expense_id,
         w.person,
         base_cents + case when w.person = target.payer_id then leftover_cents else 0 end,
         case when w.person = target.payer_id then pg_catalog.now() end,
         case when w.person = target.payer_id then target.payer_id end
    from pg_catalog.unnest(wanted) as w(person);

  return head_count;
end;
$function$;


-- add_slot: the event is one the caller can see.
CREATE OR REPLACE FUNCTION public.add_slot(slot_event_id uuid, slot_label text)
 RETURNS slots
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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

  if event_group_id is null or not public.can_see_event(slot_event_id) then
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
$function$;


-- claim_slot: the slot's event is one the caller can see.
CREATE OR REPLACE FUNCTION public.claim_slot(target_slot_id uuid)
 RETURNS slots
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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

  if slot_event is null or not public.can_see_event(slot_event) then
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
$function$;


-- unclaim_slot: the slot's event is one the caller can see.
CREATE OR REPLACE FUNCTION public.unclaim_slot(target_slot_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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

  if slot_event is null or not public.can_see_event(slot_event) then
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
$function$;


-- remove_slot: the slot's event is one the caller can see.
CREATE OR REPLACE FUNCTION public.remove_slot(target_slot_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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

  if event_group_id is null or not public.can_see_event(
       (select s.event_id from public.slots s where s.id = target_slot_id)) then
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
$function$;


-- send_message: the chat is one the caller can see, and it tells the event's
-- audience (event_audience), not the whole group.
CREATE OR REPLACE FUNCTION public.send_message(event_id uuid, client_id uuid, body text)
 RETURNS event_messages
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Posts a text message, trimmed, and returns its row. Tells every active
-- member of the group but the caller and anyone who has blocked them
-- (chat_message, through notify_people). Works on a scheduled event, an
-- event that is over, and a date poll still picking its day.
-- A retry: when the caller already posted a message with this client_id in
-- this event, that row is returned, nothing is written and nobody is told
-- again. That is checked before the cancel and the text, so a send that
-- landed is always answered with its row; but a cancel deletes the
-- messages, so a retry after a cancel is refused (RD015).
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD007 event_not_found     there is no such event, or the caller isn't an
--                             active member of its group (the same error, so
--                             nothing is revealed)
--   RD030 client_id_taken     the caller used this client_id in another event
--   RD015 event_cancelled     the event is cancelled
--   RD047 too_many_writes     the caller has sent rate_messages_max_count
--                             messages in the last rate_window_minutes
--                             (check_rate, Sprint 14.5)
--   23514 check_violation     the text, once trimmed, is empty, only spaces
--                             or invisible, has a control or text-direction
--                             character, or is longer than
--                             chat_message_max_length
--   23502 not_null_violation  no client_id
-- It takes the event's status lock in shared mode, as a reply does, so a
-- send during a cancel either lands first (and is deleted by it) or waits
-- and is refused; then the event's chat lock, so two sends to one chat take
-- turns (one bell row per person, and a retry that finds the first). Runs
-- as its owner, because the phone has no grant on event_messages or
-- notifications; it checks the caller itself. All the writes happen, or
-- none do.
declare
  caller constant uuid := auth.uid();
  event_group_id uuid;
  event_status text;
  posted public.event_messages;
  people uuid[];
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id
    into event_group_id
    from public.events e
   where e.id = send_message.event_id;

  if event_group_id is null or not public.can_see_event(send_message.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock_shared(
    pg_catalog.hashtextextended('event_status:' || send_message.event_id::text, 0));
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('chat:' || send_message.event_id::text, 0));

  select m.*
    into posted
    from public.event_messages m
   where m.user_id = caller
     and m.client_id = send_message.client_id;

  if found then
    if posted.event_id <> send_message.event_id then
      raise exception using errcode = 'RD030', message = 'client_id_taken';
    end if;
    return posted;
  end if;

  select e.status
    into event_status
    from public.events e
   where e.id = send_message.event_id;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  perform public.check_rate('messages');

  insert into public.event_messages as m (event_id, user_id, kind, body, client_id)
  values (
    send_message.event_id,
    caller,
    'text',
    pg_catalog.regexp_replace(coalesce(send_message.body, ''), '^\s+|\s+$', '', 'g'),
    send_message.client_id)
  returning m.* into posted;

  select pg_catalog.array_agg(a.person)
    into people
    from public.event_audience(send_message.event_id) as a(person);

  perform public.notify_people(
    people, 'chat_message', send_message.event_id, caller,
    pg_catalog.jsonb_build_object('message_id', posted.id));

  return posted;
end;
$function$;


-- report_message: the message's chat is one the caller can see.
CREATE OR REPLACE FUNCTION public.report_message(message_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Writes a report with the sender as reported_user_id, the message's id and
-- a copy of its text, and returns the report's id. Reporting the same
-- message again returns the first report's id and writes nothing. The
-- sender isn't told. The reporter reads the report's message_id, so the
-- phone hides the message for them; nobody else's view changes.
-- Errors, checked in this order:
--   RD001 not_signed_in      no signed-in caller
--   RD027 message_not_found  there is no such message, the caller isn't an
--                            active member of its event's group, or its
--                            sender is someone the caller blocked
--   RD029 not_reportable     the message is the caller's own, or a system
--                            line
--   RD047 too_many_writes    a message not yet reported, and the caller has
--                            made rate_reports_max_count reports in the last
--                            rate_window_minutes (check_rate, Sprint 14.5)
-- Runs as its owner, because the phone has no grant on message_id or
-- message_body; it checks the caller itself. One write, or none.
#variable_conflict use_column
declare
  caller constant uuid := auth.uid();
  target record;
  report_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select m.user_id, m.kind, m.body, e.group_id
    into target
    from public.event_messages m
    join public.events e on e.id = m.event_id
   where m.id = report_message.message_id;

  if not found
     or not public.can_see_event(
       (select m.event_id from public.event_messages m
         where m.id = report_message.message_id))
     or exists (
       select 1 from public.blocks b
        where b.blocker_id = caller
          and b.blocked_id = target.user_id)
  then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  if target.kind <> 'text' or target.user_id = caller then
    raise exception using errcode = 'RD029', message = 'not_reportable';
  end if;

  if not exists (
    select 1 from public.reports r
     where r.reporter_id = caller
       and r.message_id = report_message.message_id
  ) then
    perform public.check_rate('reports');
  end if;

  insert into public.reports as r (reporter_id, reported_user_id, message_id, message_body)
  values (caller, target.user_id, report_message.message_id, target.body)
  on conflict (reporter_id, message_id) where message_id is not null do nothing
  returning r.id into report_id;

  if report_id is null then
    select r.id
      into report_id
      from public.reports r
     where r.reporter_id = caller
       and r.message_id = report_message.message_id;
  end if;

  return report_id;
end;
$function$;


-- delete_message: the message's chat is one the caller can see.
CREATE OR REPLACE FUNCTION public.delete_message(message_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Deletes the caller's own text message. A report of it keeps its copy,
-- with message_id null; a push still waiting for it is never sent.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD027 message_not_found there is no such message, or the caller isn't
--                           an active member of its event's group. A second
--                           delete of the same message gets this too
--   RD028 not_your_message  the message is someone else's, or a system line
-- Runs as its owner, because the phone has no grant to delete. One write.
declare
  caller constant uuid := auth.uid();
  target record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select m.user_id, e.group_id
    into target
    from public.event_messages m
    join public.events e on e.id = m.event_id
   where m.id = delete_message.message_id;

  if not found or not public.can_see_event(
       (select m.event_id from public.event_messages m
         where m.id = delete_message.message_id)) then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  if target.user_id is distinct from caller then
    raise exception using errcode = 'RD028', message = 'not_your_message';
  end if;

  delete from public.event_messages m
   where m.id = delete_message.message_id;
end;
$function$;


-- mark_chat_read: the chat is one the caller can see.
CREATE OR REPLACE FUNCTION public.mark_chat_read(event_id uuid)
 RETURNS timestamp with time zone
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Sets the caller's last_read_at for this chat to now and returns the value
-- it had before (null the first time), so the screen that is opening still
-- draws the New line there. The next message after now starts a new bell
-- row. Two at once take turns on the row.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, or the caller isn't an
--                          active member of its group
-- Runs as its owner, because the phone has no grant to write
-- event_chat_state; it writes only the caller's row. One write.
declare
  caller constant uuid := auth.uid();
  event_group_id uuid;
  previous timestamptz;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id
    into event_group_id
    from public.events e
   where e.id = mark_chat_read.event_id;

  if event_group_id is null or not public.can_see_event(mark_chat_read.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  insert into public.event_chat_state as s (event_id, user_id)
  values (mark_chat_read.event_id, caller)
  on conflict on constraint event_chat_state_pkey do nothing;

  select s.last_read_at
    into previous
    from public.event_chat_state s
   where s.event_id = mark_chat_read.event_id
     and s.user_id = caller
     for no key update;

  update public.event_chat_state s
     set last_read_at = pg_catalog.now()
   where s.event_id = mark_chat_read.event_id
     and s.user_id = caller;

  return previous;
end;
$function$;


-- set_chat_muted: the chat is one the caller can see.
CREATE OR REPLACE FUNCTION public.set_chat_muted(event_id uuid, muted boolean)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Turns the caller's pushes for this chat off (true) or on (false), and
-- returns the value saved. Setting the value it already has succeeds. The
-- bell's list still gets the chat's row either way.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   23502 not_null_violation  muted is null
--   RD007 event_not_found     there is no such event, or the caller isn't an
--                             active member of its group
-- Runs as its owner, because the phone has no grant to write
-- event_chat_state; it writes only the caller's row. One write.
declare
  caller constant uuid := auth.uid();
  event_group_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if set_chat_muted.muted is null then
    raise exception using
      errcode = 'not_null_violation',
      message = 'muted must be true or false',
      column = 'muted';
  end if;

  select e.group_id
    into event_group_id
    from public.events e
   where e.id = set_chat_muted.event_id;

  if event_group_id is null or not public.can_see_event(set_chat_muted.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  insert into public.event_chat_state as s (event_id, user_id, muted)
  values (set_chat_muted.event_id, caller, set_chat_muted.muted)
  on conflict on constraint event_chat_state_pkey do update
    set muted = excluded.muted;

  return set_chat_muted.muted;
end;
$function$;


-- cancel_event: the event is one the caller can see.
CREATE OR REPLACE FUNCTION public.cancel_event(target_event_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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

  if event_group_id is null or not public.can_see_event(target_event_id) then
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
$function$;


-- lock_secret_santa: the event is one the caller can see.
CREATE OR REPLACE FUNCTION public.lock_secret_santa(target_event_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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

  if event_group_id is null or not public.can_see_event(target_event_id) then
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
$function$;


-- send_nudge: the event is one the caller can see, and the person nudged is in
-- its audience.
CREATE OR REPLACE FUNCTION public.send_nudge(nudge_event_id uuid, nudge_to uuid, nudge_kind text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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

  if not found or not public.can_see_event(nudge_event_id) then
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
       select 1 from public.event_audience(nudge_event_id) as a(person)
        where a.person = nudge_to)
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
$function$;


-- pick_poll_day: the event is one the caller can see; the yes-voters it
-- answers for come from its audience.
CREATE OR REPLACE FUNCTION public.pick_poll_day(pick_event_id uuid, pick_option_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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

  if event_group_id is null or not public.can_see_event(pick_event_id) then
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
    from public.event_audience(pick_event_id) as m(user_id)
   where (m.user_id = caller
          or exists (
            select 1 from public.date_poll_votes v
             where v.option_id = pick_option_id
               and v.user_id = m.user_id
               and v.available))
  on conflict (event_id, user_id) do nothing;
end;
$function$;


-- vote_on_poll: the poll's event is one the caller can see.
CREATE OR REPLACE FUNCTION public.vote_on_poll(vote_option_id uuid, vote_available boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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

  if not found or not public.can_see_event(target.event_id) then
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
$function$;


-- rebuild_reminders: one reminder set per person in the event's audience.
CREATE OR REPLACE FUNCTION public.rebuild_reminders(target_event_id uuid, target_user_id uuid DEFAULT NULL::uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Deletes the event's reminders (one person's, when target_user_id is
-- given), sent or not, then makes one for each person in the event's
-- audience (event_audience: its group, cut to its circle) (or that person) whose answer isn't no, at each lead time
-- in their notification_prefs, when the event is scheduled and the
-- reminder is still to come (send_at > now()).
--   an event with a time:  week, day and hours: starts_at less 7 days, 1 day
--                          and 2 hours, on the clock in the event's zone,
--                          so daylight saving between doesn't move them
--   a day with no time:    week and day: 09:00 in the event's zone, 7 days
--                          and 1 day before starts_on
-- Two rebuilds of the same event take turns on a lock keyed on it, so each
-- reads what the one before committed. Returns how many it made.
-- Runs as its caller, which can only be the database's owner: the trigger
-- functions below.
declare
  made integer;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('reminders:' || target_event_id::text, 0));

  delete from public.reminders r
   where r.event_id = target_event_id
     and (target_user_id is null or r.user_id = target_user_id);

  insert into public.reminders (event_id, user_id, kind, send_at)
  select e.id, m.user_id, l.kind, l.send_at
    from public.events e
    cross join public.event_audience(target_event_id) as m(user_id)
    left join public.notification_prefs p
      on p.user_id = m.user_id
   cross join lateral (
     values
       ('week'::text,
        case when e.starts_at is not null
             then ((e.starts_at at time zone e.time_zone) - interval '7 days') at time zone e.time_zone
             else ((e.starts_on - 7) + time '09:00') at time zone e.time_zone end),
       ('day'::text,
        case when e.starts_at is not null
             then ((e.starts_at at time zone e.time_zone) - interval '1 day') at time zone e.time_zone
             else ((e.starts_on - 1) + time '09:00') at time zone e.time_zone end),
       ('hours'::text,
        case when e.starts_at is not null
             then ((e.starts_at at time zone e.time_zone) - interval '2 hours') at time zone e.time_zone end)
   ) as l(kind, send_at)
   where e.id = target_event_id
     and e.status = 'scheduled'
     and (target_user_id is null or m.user_id = target_user_id)
     and l.send_at > now()
     and l.kind = any (coalesce(p.lead_times, array['week', 'day', 'hours']::text[]))
     and not exists (
       select 1
         from public.rsvps x
        where x.event_id = e.id
          and x.user_id = m.user_id
          and x.response = 'no');

  get diagnostics made = row_count;
  return made;
end;
$function$;


-- notify_people: with an event, only people in its audience get a row, whoever
-- the caller named.
CREATE OR REPLACE FUNCTION public.notify_people(recipients uuid[], kind text, event_id uuid, actor_id uuid, data jsonb, target_group_id uuid DEFAULT NULL::uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Writes one notifications row for each recipient, never the actor, never
-- twice, in one group (group_id), and only when the recipient is an active
-- member of that group at this moment:
--   with an event               the event's group, and only people in the
--                               event's audience (event_audience)
--   with no event and a group   target_group_id (balance_paid, balance_nudge)
--   with neither                the oldest active group, by the recipient's
--                               joined_at, that they share with the actor
--                               (birthday); with no actor, their oldest group
-- data is the kind's own fields; the event's title, starts_at or starts_on
-- and time_zone and the actor's name are added from the rows as they are
-- now, so the bell reads the same later. An event that doesn't exist writes
-- nothing. Returns how many rows it wrote or merged into; the insert wakes
-- send-push (wake_send_push).
--
-- chat_message (data is {message_id}, with an event and an actor, the
-- sender) also skips anyone who has blocked the sender, and merges into
-- each recipient's open row for the event instead of inserting: the newest
-- chat_message row created after their event_chat_state.last_read_at. The
-- merge takes the snapshot again, makes the sender the actor and the
-- latest of sender_ids, counts the message and moves created_at to now.
-- A recipient whose chat isn't muted also gets the message added to
-- pending, and the row's pushed_at set back to null so send-push sends it;
-- a muted one gets no pending and keeps pushed_at. A merge that needs a
-- push wakes send-push itself, as an update doesn't fire wake_send_push.
-- The caller holds send_message's lock on the event's chat, so two
-- messages never both start a row for the same person.
-- Only the database's owner runs it: the triggers and functions that tell.
declare
  event_group_id uuid;
  snapshot jsonb := '{}'::jsonb;
  written integer;
  chat_item jsonb;
  person record;
  open_row_id uuid;
  needs_wake boolean := false;
begin
  if notify_people.event_id is not null then
    select e.group_id,
           pg_catalog.jsonb_strip_nulls(pg_catalog.jsonb_build_object(
             'title', e.title,
             'starts_at', pg_catalog.to_char(e.starts_at at time zone 'UTC',
                                             'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
             'starts_on', e.starts_on,
             'time_zone', e.time_zone))
      into event_group_id, snapshot
      from public.events e
     where e.id = notify_people.event_id;

    if not found then
      return 0;
    end if;
  end if;

  if notify_people.actor_id is not null then
    snapshot := snapshot || coalesce(
      (select pg_catalog.jsonb_build_object('actor_name', p.display_name)
         from public.profiles p
        where p.id = notify_people.actor_id),
      '{}'::jsonb);
  end if;

  if notify_people.kind = 'chat_message' then
    if notify_people.event_id is null
       or notify_people.actor_id is null
       or (notify_people.data ->> 'message_id') is null
    then
      raise exception 'chat_message needs an event, an actor and data.message_id';
    end if;

    chat_item := pg_catalog.jsonb_build_object(
      'message_id', notify_people.data -> 'message_id',
      'actor_name', snapshot -> 'actor_name');
    written := 0;

    for person in
      select r.person_id,
             coalesce(s.muted, false) as is_muted,
             s.last_read_at as read_at
        from (select distinct u.person_id
                from pg_catalog.unnest(notify_people.recipients) as u(person_id)) r
        left join public.event_chat_state s
          on s.event_id = notify_people.event_id
         and s.user_id = r.person_id
       where r.person_id is not null
         and r.person_id is distinct from notify_people.actor_id
         and r.person_id in (
           select a.person
             from public.event_audience(notify_people.event_id) as a(person))
         and not exists (
           select 1
             from public.blocks b
            where b.blocker_id = r.person_id
              and b.blocked_id = notify_people.actor_id)
       order by r.person_id
    loop
      select n.id
        into open_row_id
        from public.notifications n
       where n.user_id = person.person_id
         and n.event_id = notify_people.event_id
         and n.kind = 'chat_message'
         and n.created_at > coalesce(person.read_at, '-infinity'::timestamptz)
       order by n.created_at desc, n.id desc
       limit 1
         for update;

      if open_row_id is null then
        insert into public.notifications (user_id, kind, event_id, actor_id, data, group_id)
        values (
          person.person_id,
          'chat_message',
          notify_people.event_id,
          notify_people.actor_id,
          snapshot || pg_catalog.jsonb_build_object(
            'message_count', 1,
            'sender_ids', pg_catalog.jsonb_build_array(notify_people.actor_id),
            'pending', case when person.is_muted then '[]'::jsonb
                            else pg_catalog.jsonb_build_array(chat_item) end),
          event_group_id);
      else
        update public.notifications n
           set actor_id = notify_people.actor_id,
               created_at = pg_catalog.now(),
               group_id = event_group_id,
               data = (n.data - 'starts_at' - 'starts_on') || snapshot
                      || pg_catalog.jsonb_build_object(
                           'message_count',
                           coalesce((n.data ->> 'message_count')::integer, 0) + 1,
                           'sender_ids',
                           pg_catalog.jsonb_build_array(notify_people.actor_id)
                           || coalesce(
                                (select pg_catalog.jsonb_agg(x.sender order by x.place)
                                   from pg_catalog.jsonb_array_elements(n.data -> 'sender_ids')
                                        with ordinality as x(sender, place)
                                  where x.sender <> pg_catalog.to_jsonb(notify_people.actor_id)),
                                '[]'::jsonb),
                           'pending',
                           coalesce(n.data -> 'pending', '[]'::jsonb)
                           || case when person.is_muted then '[]'::jsonb
                                   else pg_catalog.jsonb_build_array(chat_item) end),
               pushed_at = case when person.is_muted then n.pushed_at else null end
         where n.id = open_row_id;

        if not person.is_muted then
          needs_wake := true;
        end if;
      end if;

      written := written + 1;
    end loop;

    if needs_wake then
      perform public.kick_send_push();
    end if;
    return written;
  end if;

  insert into public.notifications (user_id, kind, event_id, actor_id, data, group_id)
  select r.person,
         notify_people.kind,
         notify_people.event_id,
         notify_people.actor_id,
         snapshot || coalesce(notify_people.data, '{}'::jsonb),
         g.group_id
    from (select distinct u.person
            from pg_catalog.unnest(notify_people.recipients) as u(person)) r
    cross join lateral (
      select m.group_id
        from public.memberships m
       where m.user_id = r.person
         and m.left_at is null
         and case
               when event_group_id is not null then m.group_id = event_group_id
               when notify_people.target_group_id is not null
                 then m.group_id = notify_people.target_group_id
               else notify_people.actor_id is null
                    or exists (
                      select 1
                        from public.memberships a
                       where a.group_id = m.group_id
                         and a.user_id = notify_people.actor_id
                         and a.left_at is null)
             end
       order by m.joined_at, m.group_id
       limit 1
    ) g
   where r.person is not null
     and r.person is distinct from notify_people.actor_id
     and (notify_people.event_id is null
          or r.person in (
            select a.person
              from public.event_audience(notify_people.event_id) as a(person)));

  get diagnostics written = row_count;
  return written;
end;
$function$;


-- tell_about_event: a new event or a picked poll day tells the event's audience.
CREATE OR REPLACE FUNCTION public.tell_about_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
declare
  people uuid[];
  changed text[] := '{}';
begin
  if tg_op = 'INSERT' then
    if new.status in ('scheduled', 'polling') then
      select pg_catalog.array_agg(a.person)
        into people
        from public.event_audience(new.id) as a(person);
      perform public.notify_people(
        people,
        case new.status when 'polling' then 'poll_new' else 'event_new' end,
        new.id, new.creator_id, '{}'::jsonb);
    end if;
    return null;
  end if;

  if old.status = 'polling' then
    if new.status = 'scheduled' then
      select pg_catalog.array_agg(a.person)
        into people
        from public.event_audience(new.id) as a(person);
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
$function$;


-- calendar_feed: only events the person is in the audience of.
CREATE OR REPLACE FUNCTION public.calendar_feed(token text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Null for an unknown or replaced token, and for a deleted account's.
-- Otherwise:
--   display_name  the person's first name
--   events        their groups' scheduled events (no open poll, nothing
--                 cancelled) that ended less than 90 days ago or are still to
--                 come, unless they answered no (no answer counts as in),
--                 by end then id: id, title, note, place_name, address,
--                 starts_at (or null), starts_on (or null), ends_at,
--                 time_zone, and updated_at (events have no updated_at, so
--                 their created_at)
--   birthdays     only with ics_birthdays on, else []: their active
--                 crewmates, not themself, not deleted, by month, day and
--                 name: person_id, display_name, birth_month, birth_day.
--                 Never the year someone was born
-- Only the service role may run it (the grants below): the ics edge function
-- calls it with the service key. The grant is the caller check; there is no
-- signed-in caller, the token is the key.
  select pg_catalog.jsonb_build_object(
    'display_name', p.display_name,
    'events', coalesce((
      select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
               'id', e.id,
               'title', e.title,
               'note', e.note,
               'place_name', e.place_name,
               'address', e.address,
               'starts_at', e.starts_at,
               'starts_on', e.starts_on,
               'ends_at', e.ends_at,
               'time_zone', e.time_zone,
               'updated_at', e.created_at)
             order by e.ends_at, e.id)
        from public.events e
       where e.group_id in (
               select m.group_id from public.memberships m
                where m.user_id = p.id and m.left_at is null)
         and p.id in (select a.person from public.event_audience(e.id) as a(person))
         and e.status = 'scheduled'
         and e.ends_at > pg_catalog.now() - interval '90 days'
         and not exists (
               select 1 from public.rsvps r
                where r.event_id = e.id
                  and r.user_id = p.id
                  and r.response = 'no')
    ), '[]'::jsonb),
    'birthdays', case when p.ics_birthdays then coalesce((
      select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
               'person_id', c.id,
               'display_name', c.display_name,
               'birth_month', c.birth_month,
               'birth_day', c.birth_day)
             order by c.birth_month, c.birth_day, c.display_name, c.id)
        from public.profiles c
       where c.id <> p.id
         and c.deleted_at is null
         and exists (
               select 1
                 from public.memberships cm
                 join public.memberships pm on pm.group_id = cm.group_id
                where cm.user_id = c.id and cm.left_at is null
                  and pm.user_id = p.id and pm.left_at is null)
    ), '[]'::jsonb) else '[]'::jsonb end)
    from public.profiles p
   where p.ics_token = calendar_feed.token
     and p.deleted_at is null;
$function$;


-- make_next_repeats: the next one keeps its circle; a circle's series stops when
-- its host is no longer in the circle or the circle is deleted.
CREATE OR REPLACE FUNCTION public.make_next_repeats(at timestamp with time zone DEFAULT now())
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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
       and (e.circle_id is null or exists (
         select 1
           from public.circle_members cm
           join public.circles c on c.id = cm.circle_id
          where cm.circle_id = e.circle_id
            and cm.user_id = e.creator_id
            and c.deleted_at is null))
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
         time_zone, repeat_unit, repeat_every, series_id, bring_list_on, circle_id)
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
        tip.bring_list_on,
        tip.circle_id
      );
      made := made + 1;
    exception when check_violation then
      raise warning 'make_next_repeats skipped the series %: %', tip.series_id, sqlerrm;
    end;
  end loop;

  return made;
end;
$function$;


-- my_groups: waiting_count and next_event_* count only events the caller can see.
CREATE OR REPLACE FUNCTION public.my_groups()
 RETURNS TABLE(group_id uuid, name text, photo_path text, role text, muted boolean, joined_at timestamp with time zone, member_count integer, owner_name text, next_event_id uuid, next_event_title text, next_event_starts_at timestamp with time zone, next_event_starts_on date, waiting_count integer)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- One row per group the caller is an active member of, oldest joined first:
--   group_id, name, photo_path (groups.photo_url, a path in group-photos)
--   role, muted, joined_at    the caller's own membership
--   member_count              the group's active members, the caller included
--   owner_name                the owner's first name
--   next_event_*              the soonest scheduled event to come, as
--                             invite_preview finds it; null when none
--   waiting_count             scheduled events not yet ended that the caller
--                             hasn't answered, plus open date polls (status
--                             polling) they haven't voted in; never an event
--                             the caller hosts
-- Errors: RD001 not_signed_in.
-- Runs as its owner, so it reads the caller's own muted, which nobody has a
-- select grant on; it reads only groups the caller is in.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  return query
  select g.id,
         g.name,
         g.photo_url,
         m.role,
         m.muted,
         m.joined_at,
         (select pg_catalog.count(*)::integer
            from public.memberships c
           where c.group_id = g.id
             and c.left_at is null),
         o.display_name,
         nx.id,
         nx.title,
         nx.starts_at,
         nx.starts_on,
         ((select pg_catalog.count(*)::integer
             from public.events e
            where e.group_id = g.id
              and public.can_see_event(e.id)
              and e.status = 'scheduled'
              and e.ends_at > pg_catalog.now()
              and e.creator_id <> caller
              and not exists (
                select 1 from public.rsvps r
                 where r.event_id = e.id
                   and r.user_id = caller))
          + (select pg_catalog.count(*)::integer
               from public.events e
              where e.group_id = g.id
                and public.can_see_event(e.id)
                and e.status = 'polling'
                and e.creator_id <> caller
                and not exists (
                  select 1
                    from public.date_poll_options po
                    join public.date_poll_votes v on v.option_id = po.id
                   where po.event_id = e.id
                     and v.user_id = caller)))
    from public.memberships m
    join public.groups g on g.id = m.group_id
    left join public.profiles o on o.id = g.owner_id
    left join lateral (
      select e.id, e.title, e.starts_at, e.starts_on
        from public.events e
       where e.group_id = g.id
         and public.can_see_event(e.id)
         and e.status = 'scheduled'
         and (e.starts_at >= pg_catalog.now()
              or e.starts_on >= (pg_catalog.now() at time zone e.time_zone)::date)
       order by coalesce(e.starts_at, e.starts_on::timestamp at time zone e.time_zone),
                e.id
       limit 1
    ) nx on true
   where m.user_id = caller
     and m.left_at is null
   order by m.joined_at, g.id;
end;
$function$;


-- invite_preview: the next event is never a circle's.
CREATE OR REPLACE FUNCTION public.invite_preview(code text)
 RETURNS TABLE(status text, group_id uuid, group_name text, group_photo_path text, inviter_first_name text, inviter_photo_path text, member_count integer, faces jsonb, next_event_title text, next_event_starts_at timestamp with time zone, next_event_starts_on date, next_event_time_zone text, next_event_place_name text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- The code is read as join_group reads it: any case, all whitespace and
-- hyphens ignored. Outcomes, checked in this order:
--   RD046 too_many_preview_tries  the caller's address is over its limit, or
--                                 all addresses together are over theirs.
--                                 Checked before the code is looked at, so
--                                 the right code is refused too. Not a miss
--   status 'unknown'              no invite has that code. Every other column
--                                 null. The miss is recorded
--   status 'expired'              the invite has expired, or was revoked
--                                 (replace_group_invite revokes the old one).
--                                 inviter_first_name only; every other column
--                                 null. Not a miss
--   status 'live'                 every column but the next_event_ ones, which
--                                 are all null when nothing is coming up:
--     group_id, group_name
--     group_photo_path       groups.photo_url, a path in the private bucket
--                            group-photos, or null
--     inviter_first_name     the display_name of whoever made the invite
--     inviter_photo_path     their profiles.avatar_url, a path in the private
--                            bucket profile-photos, or null
--     member_count           the group's active members
--     faces                  a jsonb array of up to 3 active members, each
--                            {"first_name": text, "photo_path": text or null}:
--                            the inviter first while they are a member, then
--                            by joined_at, then by id. [] for no members
--     next_event_            the group's soonest scheduled (not polling, not
--                            cancelled) event that starts now or later: title;
--                            starts_at for a timed event, or starts_on for an
--                            all-day one, which counts from its own day in its
--                            time_zone; time_zone; place_name. Never the
--                            address or note. Ties go to the earlier id
-- No user id is returned, but the photo paths begin with the person's or the
-- group's id: '<id>/<file name>'. Neither bucket lets anyone outside the
-- group sign a path, so the photos can't be fetched before joining.
-- A miss writes one row and commits; a refusal writes nothing.
declare
  normalized constant text :=
    upper(regexp_replace(coalesce(code, ''), '[[:space:]-]+', '', 'g'));
  headers jsonb;
  address text;
  hashed bytea;
  misses_max integer;
  all_misses_max integer;
  misses_window interval;
  invite record;
  inviter record;
  next_event record;
begin
  -- request.headers is unset or empty outside a PostgREST call. The address
  -- is what the gateways in front set, never what the client can: see the
  -- top of this file. cf-connecting-ip, else x-forwarded-for's last entry
  -- (everything up to its last comma dropped), else x-real-ip, else ''.
  headers := coalesce(nullif(current_setting('request.headers', true), ''), '{}')::jsonb;
  address := coalesce(
    nullif(btrim(headers ->> 'cf-connecting-ip'), ''),
    nullif(btrim(regexp_replace(headers ->> 'x-forwarded-for', '^.*,', '')), ''),
    nullif(btrim(headers ->> 'x-real-ip'), ''),
    '');
  hashed := pg_catalog.sha256(convert_to(lower(address), 'UTF8'));

  select (c.value #>> '{}')::integer
    into misses_max
    from public.app_config c
   where c.key = 'invite_preview_misses_max_count';
  select (c.value #>> '{}')::integer
    into all_misses_max
    from public.app_config c
   where c.key = 'invite_preview_misses_all_max_count';
  select make_interval(mins => (c.value #>> '{}')::integer)
    into misses_window
    from public.app_config c
   where c.key = 'invite_preview_misses_window_minutes';
  if misses_max is null or all_misses_max is null or misses_window is null then
    raise exception 'app_config has no value for an invite preview miss limit';
  end if;

  -- One address's calls take turns, so the count and the insert below can't
  -- be split by another call from the same address.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('invite_preview:' || encode(hashed, 'hex'), 0));

  if (
    select count(*)
      from public.invite_preview_misses pm
     where pm.address_hash = hashed
       and pm.missed_at > now() - misses_window
  ) >= misses_max then
    raise exception using errcode = 'RD046', message = 'too_many_preview_tries';
  end if;

  if (
    select count(*)
      from public.invite_preview_misses pm
     where pm.missed_at > now() - misses_window
  ) >= all_misses_max then
    raise exception using errcode = 'RD046', message = 'too_many_preview_tries';
  end if;

  select gi.group_id, gi.created_by, gi.expires_at, gi.revoked_at
    into invite
    from public.group_invites gi
   where gi.code = normalized;

  if not found then
    delete from public.invite_preview_misses pm
     where pm.address_hash = hashed
       and pm.missed_at <= now() - misses_window;
    delete from public.invite_preview_misses pm
     where pm.id in (
       select stale.id
         from public.invite_preview_misses stale
        where stale.missed_at <= now() - misses_window
        limit 100
          for update skip locked);
    insert into public.invite_preview_misses (address_hash) values (hashed);

    status := 'unknown';
    return next;
    return;
  end if;

  select p.display_name, p.avatar_url
    into inviter
    from public.profiles p
   where p.id = invite.created_by;

  inviter_first_name := inviter.display_name;

  if invite.revoked_at is not null or invite.expires_at <= now() then
    status := 'expired';
    return next;
    return;
  end if;

  status := 'live';
  inviter_photo_path := inviter.avatar_url;

  select g.id, g.name, g.photo_url
    into group_id, group_name, group_photo_path
    from public.groups g
   where g.id = invite.group_id;

  select count(*)::integer
    into member_count
    from public.memberships m
   where m.group_id = invite.group_id
     and m.left_at is null;

  select coalesce(
           jsonb_agg(
             jsonb_build_object('first_name', f.display_name,
                                'photo_path', f.avatar_url)
             order by f.ord),
           '[]'::jsonb)
    into faces
    from (
      select p.display_name, p.avatar_url,
             row_number() over (
               order by (m.user_id = invite.created_by) desc,
                        m.joined_at, m.user_id) as ord
        from public.memberships m
        join public.profiles p on p.id = m.user_id
       where m.group_id = invite.group_id
         and m.left_at is null
       order by ord
       limit 3
    ) f;

  select e.title, e.starts_at, e.starts_on, e.time_zone, e.place_name
    into next_event
    from public.events e
   where e.group_id = invite.group_id
     and e.circle_id is null
     and e.status = 'scheduled'
     and (e.starts_at >= now()
          or e.starts_on >= (now() at time zone e.time_zone)::date)
   order by coalesce(e.starts_at, e.starts_on::timestamp at time zone e.time_zone),
            e.id
   limit 1;

  if found then
    next_event_title := next_event.title;
    next_event_starts_at := next_event.starts_at;
    next_event_starts_on := next_event.starts_on;
    next_event_time_zone := next_event.time_zone;
    next_event_place_name := next_event.place_name;
  end if;

  return next;
end;
$function$;


-- draw_secret_santa: draws only from people in the event's audience.
CREATE OR REPLACE FUNCTION public.draw_secret_santa(target_event_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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
    join public.event_audience(target_event_id) as m(user_id)
      on m.user_id = p.user_id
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
$function$;


-- add_ss_exclusion: both people are in the event's audience.
CREATE OR REPLACE FUNCTION public.add_ss_exclusion(target_event_id uuid, person_a uuid, person_b uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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
       select 1 from public.event_audience(target_event_id) as a(person)
        where a.person = person_a)
     or not exists (
       select 1 from public.event_audience(target_event_id) as a(person)
        where a.person = person_b)
  then
    raise exception using errcode = 'RD013', message = 'not_in_group';
  end if;

  -- The same person twice is refused by ss_exclusions_different_people,
  -- which Postgres checks before ss_exclusions_ordered (by name).
  insert into public.ss_exclusions (event_id, a, b)
  values (target_event_id, least(person_a, person_b), greatest(person_a, person_b))
  on conflict (event_id, a, b) do nothing;
end;
$function$;


-- The three that split a cost now say RD048 too.
comment on function public.share_expense(uuid, uuid[]) is
  'Replaces a cost''s shares with an even split between people: floor(amount / n) each, the leftover cents on the payer''s row when the payer is in (not charged when the payer is out), the payer''s row born paid. Returns how many shares. Errors: RD035 nobody_to_split_with, RD023 member_not_found, RD048 not_in_circle, 23514 a share under 1 cent. Internal: only the database''s owner runs it.';
comment on function public.add_expense(uuid, uuid, integer, text, uuid[]) is
  'Adds a cost the caller paid to an event they can see that has a day, split evenly between people (floor each, the leftover cents on the payer when in; the payer''s share born paid), and tells everyone in but the caller (expense_new). On a circle''s event everyone in the split is in the circle. Takes the phone''s id; sending it again returns the same row. Returns the expenses row. Errors: RD001 not_signed_in, RD007 event_not_found, RD032 expense_id_taken, RD015 event_cancelled, RD018 event_polling, 23502 no amount, RD047 too_many_writes, 23514 a bad field or a share under 1 cent, RD035 nobody_to_split_with, RD023 member_not_found, RD048 not_in_circle.';
comment on function public.update_expense(uuid, uuid, integer, text, uuid[]) is
  'The payer replaces their cost''s event, amount, what it was for and who is in, while no share but theirs is paid; the shares are worked out again. On a circle''s event everyone in the split is in the circle. Tells nobody; removes the unread expense_new rows of anyone taken out. Returns the expenses row. Errors: RD001 not_signed_in, RD031 expense_not_found, RD033 not_payer, RD034 share_paid, RD007 event_not_found, RD015 event_cancelled, RD018 event_polling, 23502 no amount, 23514 a bad field or a share under 1 cent, RD035 nobody_to_split_with, RD023 member_not_found, RD048 not_in_circle.';
