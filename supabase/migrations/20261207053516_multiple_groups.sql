-- Sprint 16 · Multiple groups: one person can be in several groups.
--
-- The contract is docs/sprints/sprint-16.md, "The contract" -> "Server".
-- The v1 app on the live project keeps working once this is pushed: every
-- v1 function keeps its signature and behaviour, and the group-scoped ones
-- are new overloads beside them.
--
--   memberships       the one-active-group index goes; muted is added
--   notifications     group_id is added, set by notify_people and backfilled;
--                     a row is read by its owner while an active member of
--                     its group
--   group_invites     a code is 6 or 8 characters; new ones are 8
--   start_group       no longer refuses someone already in a group
--   join_group        adds a group and keeps the others; misses count for
--                     everyone
--   set_group_muted   new: mutes or unmutes the caller's own membership
--   my_groups         new: the caller's groups, oldest joined first
--   money_balances, money_activity, balance_items, mark_paid,
--   undo_mark_paid, send_balance_nudge
--                     new overloads that take target_group_id and read or
--                     settle that group's costs only
--   create_poll       a new overload that takes target_group_id; the v1 one
--                     sends to the caller's oldest group
--
-- Errors used here, as before:
--   RD001 not_signed_in    no signed-in caller
--   RD002 no_profile       the caller has no profile row yet
--   RD005 invite_code_expired
--   RD006 not_a_member     the caller isn't an active member of the group
--   RD014 too_many_code_tries


-- memberships: several groups, and muted ----------------------------------------

drop index public.memberships_one_active_group_per_person;

alter table public.memberships
  add column muted boolean not null default false;

comment on table public.memberships is
  'The anchor for every access rule: an active member has a row with no left_at. A person may be an active member of several groups (Sprint 16). Read by the group''s active members, and by each person for their own rows always. Written only by start_group, join_group, remove_member, leave_group, transfer_ownership, resolve_report and set_group_muted.';
comment on column public.memberships.muted is
  'The person has muted this group: send-push sends none of its pushes, though the bell still gets every row. A birthday push is held back only when every group shared with the birthday person is muted. Set only by set_group_muted; false again on coming back.';

-- Who is in a group, for my_groups and the policies' helper.
create index if not exists memberships_user_id_active_idx
  on public.memberships (user_id, joined_at)
  where left_at is null;


-- notifications: group_id --------------------------------------------------------

alter table public.notifications
  add column group_id uuid references public.groups (id) on delete cascade;

comment on column public.notifications.group_id is
  'The group it belongs to: the event''s group for a row with an event; the group passed in for balance_paid and balance_nudge; for birthday, the oldest active group the person told shares with the birthday person, by their own joined_at. Set by notify_people. Read by the owner only while an active member of it.';
comment on table public.notifications is
  'The list behind the bell: one row per thing a person is told, each in one group (group_id). Written only by notify_people, before any push is sent, so the list fills even with pushes off. Read by its owner while an active member of its group. pushed_at is set by send-push, which skips a muted group''s rows.';

create index notifications_group_id_idx on public.notifications (group_id);

-- Backfill. A row with an event belongs to the event's group.
update public.notifications n
   set group_id = e.group_id
  from public.events e
 where e.id = n.event_id
   and n.group_id is null;

-- A balance row that names a cost belongs to that cost's group.
update public.notifications n
   set group_id = e.group_id
  from public.expenses x
  join public.events e on e.id = x.event_id
 where n.group_id is null
   and n.event_id is null
   and n.kind in ('balance_paid', 'balance_nudge')
   and x.id::text = (n.data ->> 'expense_id');

-- Any other row with no event (birthday, and balance rows over several
-- costs): the oldest group the person told shares with the actor, by their
-- own joined_at, active memberships first. In v1 everyone had one group.
update public.notifications n
   set group_id = (
     select m.group_id
       from public.memberships m
       join public.memberships a
         on a.group_id = m.group_id
        and a.user_id = n.actor_id
      where m.user_id = n.user_id
      order by (m.left_at is null and a.left_at is null) desc,
               m.joined_at, m.group_id
      limit 1)
 where n.group_id is null
   and n.event_id is null
   and n.actor_id is not null;

drop policy "People read their own notifications" on public.notifications;

create policy "People read their own notifications"
  on public.notifications
  for select
  to authenticated
  using (
    user_id = (select auth.uid())
    and public.is_group_member(group_id)
  );


-- group_invites: 6 or 8 characters -----------------------------------------------

alter table public.group_invites
  drop constraint group_invites_code_format,
  -- Eight characters that can't be misread from Sprint 16, from the same
  -- alphabet; six-character codes made before keep working until they
  -- expire. Stored upper case.
  add constraint group_invites_code_format
    check (code ~ '^([23456789ABCDEFGHJKMNPQRSTUVWXYZ]{6}|[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8})$');

-- new_invite_code: eight random characters from the invite alphabet, drawn
-- from pgcrypto's cryptographic source. Only group_invite calls it.
create or replace function public.new_invite_code()
returns text
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
declare
  -- 31 characters: 2 to 9, and A to Z without I, L and O.
  alphabet constant text := '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
  result text := '';
  random_bytes bytea;
  b integer;
begin
  while char_length(result) < 8 loop
    random_bytes := extensions.gen_random_bytes(16);
    for i in 0 .. 15 loop
      b := get_byte(random_bytes, i);
      -- 248 is 8 * 31. A byte from 248 up would favour the first 8
      -- characters, so it is skipped.
      if b < 248 then
        result := result || substr(alphabet, b % 31 + 1, 1);
        exit when char_length(result) = 8;
      end if;
    end loop;
  end loop;
  return result;
end;
$$;

comment on function public.new_invite_code() is
  'Eight random characters from the invite alphabet (2-9 and A-Z without I, L and O). Only group_invite calls it.';

revoke all on function public.new_invite_code() from public, anon, authenticated;


-- start_group: a group more ---------------------------------------------------------

create or replace function public.start_group(group_name text)
returns uuid
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Makes a group with the caller as its owner, and returns its id. The
-- caller's other groups are kept (Sprint 16).
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD002 no_profile          the caller has no profile row yet
--   23514 check_violation     the name is empty once trimmed, or longer than
--                             group_name_max_length
-- The name is trimmed here. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  new_group_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  -- Lock the caller's profile row, so a start and a join by the same person
  -- at the same moment take turns.
  perform 1 from public.profiles p where p.id = caller for no key update;
  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  insert into public.groups (name, owner_id)
  values (regexp_replace(coalesce(group_name, ''), '^\s+|\s+$', '', 'g'), caller)
  returning id into new_group_id;

  insert into public.memberships (group_id, user_id, role)
  values (new_group_id, caller, 'owner');

  return new_group_id;
end;
$$;

comment on function public.start_group(text) is
  'Makes a group owned by the caller, with their owner membership, keeping their other groups. Errors: RD001 not_signed_in, RD002 no_profile, 23514 bad name.';

revoke all on function public.start_group(text) from public, anon, authenticated;
grant execute on function public.start_group(text) to authenticated;


-- join_group: a group more ------------------------------------------------------------

-- As 20261206060533_hardening.sql made it, but someone already in a group
-- joins another and keeps the first, and misses count for everyone.
create or replace function public.join_group(invite_code text)
returns uuid
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The code is read in any case, with all whitespace and hyphens ignored.
-- Outcomes, checked in this order:
--   RD001 not_signed_in            no signed-in caller
--   RD002 no_profile               the caller has no profile row yet. Nothing
--                                  is counted: someone with no profile can't
--                                  learn anything about a code
--   returns the group's id         the code is one of the invites, live or
--                                  not, of a group the caller is already an
--                                  active member of. Nothing changes, nothing
--                                  is counted: a member reads their group's
--                                  invites anyway
--   RD014 too_many_code_tries      they have missed invite_code_misses_max_count
--                                  times in the last
--                                  invite_code_misses_window_minutes, or their
--                                  network address has missed
--                                  invite_code_address_misses_max_count times
--                                  in the last
--                                  invite_code_address_misses_window_minutes,
--                                  from any accounts. Checked before the code
--                                  is looked at, so the right code is refused
--                                  too. Not counted as a miss
--   returns null                   no invite has that code. The miss is
--                                  recorded for the caller and for their
--                                  address, after the misses older than the
--                                  window are deleted
--   RD005 invite_code_expired      the invite has expired or was revoked. Not
--                                  counted: the code is a real one a friend
--                                  once shared, and it opens nothing
--   returns the group's id         joined as 'member', keeping every other
--                                  group. Someone who left this group and
--                                  comes back gets their row back, unmuted.
--                                  Their earlier misses are left as they are
-- The address is read as invite_preview reads it: cf-connecting-ip, else the
-- last x-forwarded-for entry, else x-real-ip. With none of them (a session
-- straight to the database, never the API) it isn't counted by address.
-- Joining uses no invite up: the code keeps working for others until it
-- expires. All the writes happen, or none do. One person's calls take turns
-- on their profile row, and one address's calls on an advisory lock, so two
-- guesses at once can't both slip under either limit.
declare
  caller constant uuid := auth.uid();
  normalized constant text :=
    upper(regexp_replace(coalesce(invite_code, ''), '[[:space:]-]+', '', 'g'));
  own_group_id uuid;
  invite record;
  misses_max integer;
  misses_window interval;
  headers jsonb;
  address text;
  hashed bytea;
  address_misses_max integer;
  address_misses_window interval;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  -- Lock the caller's profile row, so a start and a join by the same person
  -- at the same moment take turns, and so do two of their joins.
  perform 1 from public.profiles p where p.id = caller for no key update;
  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  select gi.group_id
    into own_group_id
    from public.group_invites gi
    join public.memberships m
      on m.group_id = gi.group_id
     and m.user_id = caller
     and m.left_at is null
   where gi.code = normalized;

  if own_group_id is not null then
    return own_group_id;
  end if;

  select (c.value #>> '{}')::integer
    into misses_max
    from public.app_config c
   where c.key = 'invite_code_misses_max_count';
  select make_interval(mins => (c.value #>> '{}')::integer)
    into misses_window
    from public.app_config c
   where c.key = 'invite_code_misses_window_minutes';
  if misses_max is null or misses_window is null then
    raise exception 'app_config has no value for an invite code miss limit';
  end if;

  if (
    select count(*)
      from public.invite_code_attempts a
     where a.user_id = caller
       and a.attempted_at > now() - misses_window
  ) >= misses_max then
    raise exception using errcode = 'RD014', message = 'too_many_code_tries';
  end if;

  -- request.headers is unset or empty outside a PostgREST call. The address
  -- is what the gateways in front set, never what the client can: see the
  -- top of 20261204215400_finish_getting_in.sql.
  headers := coalesce(nullif(current_setting('request.headers', true), ''), '{}')::jsonb;
  address := coalesce(
    nullif(btrim(headers ->> 'cf-connecting-ip'), ''),
    nullif(btrim(regexp_replace(headers ->> 'x-forwarded-for', '^.*,', '')), ''),
    nullif(btrim(headers ->> 'x-real-ip'), ''),
    '');

  if address <> '' then
    hashed := pg_catalog.sha256(convert_to(lower(address), 'UTF8'));

    select (c.value #>> '{}')::integer
      into address_misses_max
      from public.app_config c
     where c.key = 'invite_code_address_misses_max_count';
    select make_interval(mins => (c.value #>> '{}')::integer)
      into address_misses_window
      from public.app_config c
     where c.key = 'invite_code_address_misses_window_minutes';
    if address_misses_max is null or address_misses_window is null then
      raise exception 'app_config has no value for an invite code address miss limit';
    end if;

    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('join_group:' || encode(hashed, 'hex'), 0));

    if (
      select count(*)
        from public.rate_counts r
       where r.address_hash = hashed
         and r.counted_at > now() - address_misses_window
    ) >= address_misses_max then
      raise exception using errcode = 'RD014', message = 'too_many_code_tries';
    end if;
  end if;

  select gi.group_id, gi.expires_at, gi.revoked_at
    into invite
    from public.group_invites gi
   where gi.code = normalized;
  if not found then
    delete from public.invite_code_attempts a
     where a.user_id = caller
       and a.attempted_at <= now() - misses_window;
    insert into public.invite_code_attempts (user_id) values (caller);

    if hashed is not null then
      delete from public.rate_counts r
       where r.address_hash = hashed
         and r.counted_at <= now() - address_misses_window;
      delete from public.rate_counts r
       where r.id in (
         select stale.id
           from public.rate_counts stale
          where stale.address_hash is not null
            and stale.counted_at <= now() - address_misses_window
          limit 100
            for update skip locked);
      insert into public.rate_counts (kind, address_hash) values ('join_misses', hashed);
    end if;

    return null;
  end if;

  if invite.revoked_at is not null or invite.expires_at <= now() then
    raise exception using errcode = 'RD005', message = 'invite_code_expired';
  end if;

  insert into public.memberships as m (group_id, user_id, role)
  values (invite.group_id, caller, 'member')
  on conflict (group_id, user_id) do update
    set role = 'member', joined_at = now(), left_at = null, muted = false
    where m.left_at is not null;

  return invite.group_id;
end;
$$;

comment on function public.join_group(text) is
  'Joins the caller to the group with this invite code, as a member, keeping their other groups. Returns the group''s id at once, changing nothing, for a code of a group the caller is already in. Returns null, and records a miss for the caller and their network address, when no invite has that code. Errors: RD001 not_signed_in, RD002 no_profile, RD005 invite_code_expired, RD014 too_many_code_tries (the caller or their address is over its miss limit).';

revoke all on function public.join_group(text) from public, anon, authenticated;
grant execute on function public.join_group(text) to authenticated;


-- set_group_muted ---------------------------------------------------------------------

create function public.set_group_muted(target_group_id uuid, mute boolean)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Mutes (true) or unmutes (false) the caller's own active membership of
-- target_group_id. Nobody else's row is ever touched.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   23502 not_null_violation  mute is null
--   RD006 not_a_member     the caller isn't an active member of the group
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if set_group_muted.mute is null then
    raise exception using
      errcode = 'not_null_violation',
      message = 'mute is null',
      table = 'memberships',
      column = 'muted';
  end if;

  update public.memberships m
     set muted = set_group_muted.mute
   where m.group_id = set_group_muted.target_group_id
     and m.user_id = caller
     and m.left_at is null;

  if not found then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;
end;
$$;

comment on function public.set_group_muted(uuid, boolean) is
  'Mutes or unmutes the caller''s own active membership of a group: send-push sends none of a muted group''s pushes. Errors: RD001 not_signed_in, 23502 a null mute, RD006 not_a_member.';

revoke all on function public.set_group_muted(uuid, boolean) from public, anon, authenticated;
grant execute on function public.set_group_muted(uuid, boolean) to authenticated;


-- my_groups ---------------------------------------------------------------------------

create function public.my_groups()
returns table (
  group_id uuid,
  name text,
  photo_path text,
  role text,
  muted boolean,
  joined_at timestamptz,
  member_count integer,
  owner_name text,
  next_event_id uuid,
  next_event_title text,
  next_event_starts_at timestamptz,
  next_event_starts_on date,
  waiting_count integer
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- One row per group the caller is an active member of, oldest joined first:
--   group_id, name, photo_path (groups.photo_url, a path in group-photos)
--   role, muted, joined_at    the caller's own membership
--   member_count              the group's active members, the caller included
--   owner_name                the owner's first name
--   next_event_*              the soonest scheduled event to come, as
--                             invite_preview finds it; null when none
--   waiting_count             scheduled events not yet ended that the caller
--                             hasn't answered, plus open date polls (status
--                             polling) they haven't voted in
-- Errors: RD001 not_signed_in.
-- Runs as its owner; it reads only groups the caller is in.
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
              and e.status = 'scheduled'
              and e.ends_at > pg_catalog.now()
              and not exists (
                select 1 from public.rsvps r
                 where r.event_id = e.id
                   and r.user_id = caller))
          + (select pg_catalog.count(*)::integer
               from public.events e
              where e.group_id = g.id
                and e.status = 'polling'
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
$$;

comment on function public.my_groups() is
  'The caller''s active groups, oldest joined first: group_id, name, photo_path, role, muted, joined_at, member_count, owner_name, next_event_id, next_event_title, next_event_starts_at, next_event_starts_on and waiting_count (upcoming events with no answer from the caller plus open date polls they haven''t voted in). Errors: RD001 not_signed_in.';

revoke all on function public.my_groups() from public, anon, authenticated;
grant execute on function public.my_groups() to authenticated;


-- notify_people: group_id --------------------------------------------------------------

-- As 20261202003445_create_event_chat.sql made it, with a sixth parameter,
-- target_group_id, and group_id written on every row. The five-argument one
-- is dropped, so every caller (they pass five) reaches this one.
drop function public.notify_people(uuid[], text, uuid, uuid, jsonb);

create function public.notify_people(
  recipients uuid[],
  kind text,
  event_id uuid,
  actor_id uuid,
  data jsonb,
  target_group_id uuid default null
)
returns integer
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Writes one notifications row for each recipient, never the actor, never
-- twice, in one group (group_id), and only when the recipient is an active
-- member of that group at this moment:
--   with an event               the event's group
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
         and exists (
           select 1
             from public.memberships m
            where m.user_id = r.person_id
              and m.left_at is null
              and m.group_id = event_group_id)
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
     and r.person is distinct from notify_people.actor_id;

  get diagnostics written = row_count;
  return written;
end;
$$;

comment on function public.notify_people(uuid[], text, uuid, uuid, jsonb, uuid) is
  'The one writer of notifications: a row per recipient, never the actor, in one group (group_id): the event''s; else target_group_id (balance_paid, balance_nudge); else the oldest active group, by the recipient''s joined_at, that they share with the actor (birthday). Only recipients who are active members of that group. The event''s and actor''s snapshot is added to data. chat_message also skips anyone who blocked the sender, and merges into the recipient''s open row for the chat (pending only when not muted). Returns how many it wrote or merged. Internal: only the database''s owner runs it.';

revoke all on function public.notify_people(uuid[], text, uuid, uuid, jsonb, uuid)
  from public, anon, authenticated, service_role;


-- create_poll: to one group ---------------------------------------------------------------

-- No defaults: every argument is passed, nulls allowed, so a positional
-- call of the v1 one, which has defaults, is never ambiguous.
create function public.create_poll(
  target_group_id uuid,
  poll_event_id uuid,
  poll_title text,
  poll_days date[],
  poll_time time,
  poll_time_zone text,
  poll_place_name text,
  poll_address text,
  poll_note text
)
returns uuid
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- As the v1 create_poll (20261201025648_create_date_polls.sql), but sent to
-- target_group_id, a group the caller is an active member of. Makes an
-- event with status polling there, with the caller as host, one
-- date_poll_options row per day, and the host's Can on every one of them.
-- poll_event_id is the id the phone picked, so a send that is retried can't
-- make a second poll. Null: the database makes the id.
--   No event has the id:      the poll is made with it.
--   The caller's own event in this group has it: a retry. Returns the id
--                             and changes nothing, whatever the other fields
--                             say.
--   Any other event has it:   RD008.
-- poll_days are the offered dates, poll_time the one time for all of them,
-- poll_time_zone the phone's IANA zone. Each day plus the time is turned
-- into a moment on the clock in that zone. A null poll_time stores the
-- plain dates.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     the caller isn't an active member of the group
--   RD008 event_id_taken   poll_event_id belongs to an event that isn't the
--                          caller's own in this group
--   23514 check_violation  the zone is null or not an IANA name; a day is
--                          null; a day is offered twice; fewer days than
--                          poll_min_days or more than poll_max_days; the
--                          title, place name, address or note breaks its rule
--                          or limit, as create_event. A retry returns before
--                          any field is read
--   RD020 day_passed       a day is before today in poll_time_zone
-- Text is trimmed and blanks become null, as in create_event. Runs as its
-- owner, because the phone has no grant on status or on the two poll
-- tables; it checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  caller_group constant uuid := create_poll.target_group_id;
  min_days integer;
  max_days integer;
  made_event_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if caller_group is null or not public.is_group_member(caller_group) then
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

comment on function public.create_poll(uuid, uuid, text, date[], time, text, text, text, text) is
  'Sends a date poll to target_group_id, a group of the caller''s: an event with status polling, one option per day (each day at poll_time in poll_time_zone as an exact moment, or the plain date when poll_time is null), and the host''s Can on every day. Takes the phone''s id in poll_event_id, or makes one; sending the same id again returns the same poll and changes nothing. Returns the event''s id. Errors: RD001 not_signed_in, RD006 not_a_member, RD008 event_id_taken, 23514 a bad field or day count, RD020 day_passed.';

revoke all on function public.create_poll(uuid, uuid, text, date[], time, text, text, text, text)
  from public, anon, authenticated;
grant execute on function public.create_poll(uuid, uuid, text, date[], time, text, text, text, text)
  to authenticated;

-- The v1 create_poll: the same signature and errors, sent to the caller's
-- oldest group (by joined_at), which in v1 was their one group.
create or replace function public.create_poll(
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
-- Errors: RD001 not_signed_in; RD006 not_a_member when the caller is in no
-- group; then as the target_group_id overload.
declare
  caller constant uuid := auth.uid();
  caller_group uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select m.group_id
    into caller_group
    from public.memberships m
   where m.user_id = caller
     and m.left_at is null
   order by m.joined_at, m.group_id
   limit 1;

  if caller_group is null then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return public.create_poll(
    target_group_id => caller_group,
    poll_event_id => poll_event_id,
    poll_title => poll_title,
    poll_days => poll_days,
    poll_time => poll_time,
    poll_time_zone => poll_time_zone,
    poll_place_name => poll_place_name,
    poll_address => poll_address,
    poll_note => poll_note);
end;
$$;

comment on function public.create_poll(uuid, text, date[], time, text, text, text, text) is
  'v1: sends a date poll to the caller''s oldest group (by joined_at), as create_poll(target_group_id, ...) does. Errors: RD001 not_signed_in, RD006 not_a_member, RD008 event_id_taken, 23514 a bad field or day count, RD020 day_passed.';


-- Money, per group ------------------------------------------------------------------------
--
-- Each overload below is its v1 namesake in 20261202053619_create_money.sql
-- with target_group_id: it reads or settles only the costs on that group's
-- events, and refuses a group the caller isn't an active member of with
-- RD006 not_a_member. The v1 ones, across every group, stay for the v1 app.

create function public.money_balances(target_group_id uuid)
returns table (
  person_id uuid,
  display_name text,
  i_owe_cents bigint,
  they_owe_cents bigint,
  nudged_at timestamptz
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- One row per other person with an unpaid share between them and the
-- caller, on this group's events: person_id, display_name (read even after
-- they left), i_owe_cents, they_owe_cents (never netted) and nudged_at (the
-- caller's last balance nudge to them, from any group). Ordered by name.
-- Errors: RD001 not_signed_in, RD006 not_a_member.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if money_balances.target_group_id is null
     or not public.is_group_member(money_balances.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  with owing as (
    select case when s.user_id = caller then x.payer_id else s.user_id end as other,
           case when s.user_id = caller then s.amount_cents else 0 end as mine,
           case when x.payer_id = caller then s.amount_cents else 0 end as theirs
      from public.expense_shares s
      join public.expenses x on x.id = s.expense_id
      join public.events e on e.id = x.event_id
     where s.paid_at is null
       and s.user_id <> x.payer_id
       and (s.user_id = caller or x.payer_id = caller)
       and e.group_id = money_balances.target_group_id
  )
  select o.other,
         p.display_name,
         pg_catalog.sum(o.mine)::bigint,
         pg_catalog.sum(o.theirs)::bigint,
         (select pg_catalog.max(n.sent_at)
            from public.nudges n
           where n.from_user = caller
             and n.to_user = o.other
             and n.kind = 'balance')
    from owing o
    join public.profiles p on p.id = o.other
   group by o.other, p.display_name
   order by 2, 1;
end;
$$;

comment on function public.money_balances(uuid) is
  'Per other person, the caller''s unpaid balances with them on one group''s events: person_id, display_name, i_owe_cents, they_owe_cents (never netted) and nudged_at. Errors: RD001 not_signed_in, RD006 not_a_member.';

revoke all on function public.money_balances(uuid) from public, anon, authenticated;
grant execute on function public.money_balances(uuid) to authenticated;


create function public.balance_items(person_id uuid, target_group_id uuid)
returns table (
  expense_id uuid,
  event_id uuid,
  event_title text,
  note text,
  expense_cents integer,
  people_count integer,
  share_cents integer,
  direction text,
  created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Every unpaid share between the caller and person_id on this group's
-- events, oldest cost first, with the same columns as balance_items(uuid).
-- Errors: RD001 not_signed_in, RD006 not_a_member.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if balance_items.target_group_id is null
     or not public.is_group_member(balance_items.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  select x.id,
         x.event_id,
         e.title,
         x.note,
         x.amount_cents,
         (select pg_catalog.count(*)::integer
            from public.expense_shares c
           where c.expense_id = x.id),
         s.amount_cents,
         case when s.user_id = caller then 'i_owe' else 'they_owe' end,
         x.created_at
    from public.expense_shares s
    join public.expenses x on x.id = s.expense_id
    join public.events e on e.id = x.event_id
   where s.paid_at is null
     and balance_items.person_id is distinct from caller
     and ((s.user_id = caller and x.payer_id = balance_items.person_id)
          or (s.user_id = balance_items.person_id and x.payer_id = caller))
     and e.group_id = balance_items.target_group_id
   order by x.created_at, x.id;
end;
$$;

comment on function public.balance_items(uuid, uuid) is
  'Every unpaid share between the caller and one person on one group''s events, each way: expense_id, event_id, event_title, note, expense_cents, people_count, share_cents, direction (i_owe or they_owe) and created_at, oldest first. Errors: RD001 not_signed_in, RD006 not_a_member.';

revoke all on function public.balance_items(uuid, uuid) from public, anon, authenticated;
grant execute on function public.balance_items(uuid, uuid) to authenticated;


create function public.money_activity(target_group_id uuid)
returns table (
  expense_id uuid,
  event_id uuid,
  event_title text,
  payer_id uuid,
  payer_name text,
  amount_cents integer,
  note text,
  created_at timestamptz,
  people_count integer,
  my_share_cents integer,
  my_paid_at timestamptz,
  owed_to_me_cents bigint,
  unpaid_user_ids uuid[]
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Every cost on this group's events the caller is in, as its payer or with
-- a share, newest first, settled ones included, with the same columns as
-- money_activity().
-- Errors: RD001 not_signed_in, RD006 not_a_member.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if money_activity.target_group_id is null
     or not public.is_group_member(money_activity.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  select x.id,
         x.event_id,
         e.title,
         x.payer_id,
         p.display_name,
         x.amount_cents,
         x.note,
         x.created_at,
         (select pg_catalog.count(*)::integer
            from public.expense_shares c
           where c.expense_id = x.id),
         mine.amount_cents,
         mine.paid_at,
         case when x.payer_id = caller then
           coalesce((select pg_catalog.sum(c.amount_cents)
                       from public.expense_shares c
                      where c.expense_id = x.id
                        and c.paid_at is null), 0)::bigint
         else 0::bigint end,
         case when x.payer_id = caller then
           coalesce((select pg_catalog.array_agg(c.user_id order by c.user_id)
                       from public.expense_shares c
                      where c.expense_id = x.id
                        and c.paid_at is null), '{}')
         else '{}'::uuid[] end
    from public.expenses x
    join public.events e on e.id = x.event_id
    join public.profiles p on p.id = x.payer_id
    left join public.expense_shares mine
      on mine.expense_id = x.id
     and mine.user_id = caller
   where (x.payer_id = caller or mine.user_id is not null)
     and e.group_id = money_activity.target_group_id
   order by x.created_at desc, x.id desc;
end;
$$;

comment on function public.money_activity(uuid) is
  'Every cost on one group''s events the caller paid or has a share in, newest first, settled ones included: expense_id, event_id, event_title, payer_id, payer_name, amount_cents, note, created_at, people_count, my_share_cents, my_paid_at, owed_to_me_cents and unpaid_user_ids (both for the payer only). Errors: RD001 not_signed_in, RD006 not_a_member.';

revoke all on function public.money_activity(uuid) from public, anon, authenticated;
grant execute on function public.money_activity(uuid) to authenticated;


create function public.mark_paid(person_id uuid, direction text, target_group_id uuid)
returns jsonb
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- As mark_paid(uuid, text), but only shares on this group's events: marks
-- each paid now, by the caller, and tells person_id (balance_paid, in this
-- group) if still an active member of it. Returns the same object:
-- {person_id, direction, paid_at, amount_cents, share_count, event_titles}.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   23514 check_violation  direction isn't i_owe or they_owe
--   RD006 not_a_member     the caller isn't an active member of the group
--   RD036 nothing_to_mark  person_id is null or the caller, or there is no
--                          unpaid share that way between the two here
-- Takes the pair's lock, as mark_paid(uuid, text) does, and holds each cost
-- in share mode while it marks. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  debtor uuid;
  creditor uuid;
  marked_count integer;
  marked_cents bigint;
  cost_count integer;
  one_cost uuid;
  marked_costs uuid[];
  titles jsonb;
  paid_moment text;
  told jsonb;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if mark_paid.direction is null or mark_paid.direction not in ('i_owe', 'they_owe') then
    raise exception using
      errcode = 'check_violation',
      message = 'direction must be i_owe or they_owe',
      constraint = 'mark_paid_direction_known';
  end if;

  if mark_paid.target_group_id is null
     or not public.is_group_member(mark_paid.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if mark_paid.person_id is null or mark_paid.person_id = caller then
    raise exception using errcode = 'RD036', message = 'nothing_to_mark';
  end if;

  if mark_paid.direction = 'i_owe' then
    debtor := caller;
    creditor := mark_paid.person_id;
  else
    debtor := mark_paid.person_id;
    creditor := caller;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'money_pair:' || debtor::text || ':' || creditor::text, 0));

  perform 1
     from public.expenses x
     join public.events e on e.id = x.event_id
    where x.payer_id = creditor
      and e.group_id = mark_paid.target_group_id
      and exists (
        select 1 from public.expense_shares s
         where s.expense_id = x.id
           and s.user_id = debtor
           and s.paid_at is null)
    order by x.id
      for share of x;

  with marked as (
    update public.expense_shares s
       set paid_at = pg_catalog.now(),
           marked_by = caller
      from public.expenses x
      join public.events e on e.id = x.event_id
     where s.expense_id = x.id
       and x.payer_id = creditor
       and s.user_id = debtor
       and s.paid_at is null
       and e.group_id = mark_paid.target_group_id
    returning s.expense_id, s.amount_cents
  )
  select pg_catalog.count(*)::integer,
         pg_catalog.sum(m.amount_cents),
         pg_catalog.count(distinct m.expense_id)::integer,
         (pg_catalog.array_agg(m.expense_id))[1],
         pg_catalog.array_agg(m.expense_id)
    into marked_count, marked_cents, cost_count, one_cost, marked_costs
    from marked m;

  if marked_count = 0 then
    raise exception using errcode = 'RD036', message = 'nothing_to_mark';
  end if;

  paid_moment := pg_catalog.to_char(pg_catalog.now() at time zone 'UTC',
                                    'YYYY-MM-DD"T"HH24:MI:SS.US"Z"');

  select pg_catalog.jsonb_agg(t.title order by t.newest desc, t.title, t.event_id)
    into titles
    from (select e.id as event_id, e.title, pg_catalog.max(x.created_at) as newest
            from public.expenses x
            join public.events e on e.id = x.event_id
           where x.id = any (marked_costs)
           group by e.id, e.title) t;

  told := pg_catalog.jsonb_build_object(
    'side', case mark_paid.direction when 'i_owe' then 'debtor' else 'creditor' end,
    'debtor_id', debtor,
    'creditor_id', creditor,
    'amount_cents', marked_cents,
    'share_count', marked_count,
    'paid_at', paid_moment);

  if cost_count = 1 then
    told := told || (
      select pg_catalog.jsonb_build_object('expense_id', x.id, 'note', x.note, 'title', e.title)
        from public.expenses x
        join public.events e on e.id = x.event_id
       where x.id = one_cost);
  end if;

  perform public.notify_people(
    array[mark_paid.person_id], 'balance_paid', null, caller, told,
    mark_paid.target_group_id);

  return pg_catalog.jsonb_build_object(
    'person_id', mark_paid.person_id,
    'direction', mark_paid.direction,
    'paid_at', paid_moment,
    'amount_cents', marked_cents,
    'share_count', marked_count,
    'event_titles', titles);
end;
$$;

comment on function public.mark_paid(uuid, text, uuid) is
  'Marks paid every unpaid share between the caller and person_id one way, on one group''s events only, and tells person_id (balance_paid, in that group). Returns {person_id, direction, paid_at, amount_cents, share_count, event_titles}; Undo sends person_id, direction, paid_at and the group back. Errors: RD001 not_signed_in, 23514 a bad direction, RD006 not_a_member, RD036 nothing_to_mark.';

revoke all on function public.mark_paid(uuid, text, uuid) from public, anon, authenticated;
grant execute on function public.mark_paid(uuid, text, uuid) to authenticated;


create function public.undo_mark_paid(
  person_id uuid,
  direction text,
  paid_at timestamptz,
  target_group_id uuid
)
returns integer
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- As undo_mark_paid(uuid, text, timestamptz), but only shares on this
-- group's events, and only this group's balance_paid row is deleted.
-- Returns how many shares it put back. Tells nobody.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   23514 check_violation  direction isn't i_owe or they_owe
--   RD006 not_a_member     the caller isn't an active member of the group
--   RD037 nothing_to_undo  person_id or paid_at is null, person_id is the
--                          caller, or no such share is still paid here
-- Takes the pair's lock, as mark_paid does. All the writes happen, or none.
declare
  caller constant uuid := auth.uid();
  debtor uuid;
  creditor uuid;
  undone integer;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if undo_mark_paid.direction is null or undo_mark_paid.direction not in ('i_owe', 'they_owe') then
    raise exception using
      errcode = 'check_violation',
      message = 'direction must be i_owe or they_owe',
      constraint = 'mark_paid_direction_known';
  end if;

  if undo_mark_paid.target_group_id is null
     or not public.is_group_member(undo_mark_paid.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if undo_mark_paid.person_id is null
     or undo_mark_paid.person_id = caller
     or undo_mark_paid.paid_at is null
  then
    raise exception using errcode = 'RD037', message = 'nothing_to_undo';
  end if;

  if undo_mark_paid.direction = 'i_owe' then
    debtor := caller;
    creditor := undo_mark_paid.person_id;
  else
    debtor := undo_mark_paid.person_id;
    creditor := caller;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'money_pair:' || debtor::text || ':' || creditor::text, 0));

  update public.expense_shares s
     set paid_at = null,
         marked_by = null
    from public.expenses x
    join public.events e on e.id = x.event_id
   where s.expense_id = x.id
     and x.payer_id = creditor
     and s.user_id = debtor
     and s.user_id <> x.payer_id
     and s.marked_by = caller
     and s.paid_at = undo_mark_paid.paid_at
     and e.group_id = undo_mark_paid.target_group_id;

  get diagnostics undone = row_count;

  if undone = 0 then
    raise exception using errcode = 'RD037', message = 'nothing_to_undo';
  end if;

  delete from public.notifications n
   where n.user_id = undo_mark_paid.person_id
     and n.kind = 'balance_paid'
     and n.actor_id = caller
     and n.group_id = undo_mark_paid.target_group_id
     and (n.data ->> 'debtor_id') = debtor::text
     and (n.data ->> 'creditor_id') = creditor::text
     and (n.data ->> 'paid_at')::timestamptz = undo_mark_paid.paid_at;

  return undone;
end;
$$;

comment on function public.undo_mark_paid(uuid, text, timestamptz, uuid) is
  'The person who marked puts back to unpaid exactly the shares one mark_paid(person_id, direction, target_group_id) made in that group, and deletes its balance_paid row. Tells nobody. Returns how many shares. Errors: RD001 not_signed_in, 23514 a bad direction, RD006 not_a_member, RD037 nothing_to_undo.';

revoke all on function public.undo_mark_paid(uuid, text, timestamptz, uuid) from public, anon, authenticated;
grant execute on function public.undo_mark_paid(uuid, text, timestamptz, uuid) to authenticated;


create function public.send_balance_nudge(person_id uuid, target_group_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- As send_balance_nudge(uuid), but about what person_id owes the caller on
-- this group's events, while both are active members of it: a nudges row
-- of kind balance with no event, and a balance_nudge to them in this group
-- with that sum. Once in 24 hours per sender and person, whatever group.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD006 not_a_member      the caller isn't an active member of the group
--   RD017 nothing_to_nudge  person_id is null or the caller, or owes the
--                           caller nothing unpaid here, or isn't an active
--                           member of the group
--   RD016 nudge_too_soon    the caller nudged person_id about money in the
--                           last 24 hours
-- Two nudges of the same pair at once take turns on a lock. All the writes
-- happen, or none do.
declare
  caller constant uuid := auth.uid();
  owed bigint;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if send_balance_nudge.target_group_id is null
     or not public.is_group_member(send_balance_nudge.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if send_balance_nudge.person_id is null or send_balance_nudge.person_id = caller then
    raise exception using errcode = 'RD017', message = 'nothing_to_nudge';
  end if;

  select pg_catalog.sum(s.amount_cents)
    into owed
    from public.expense_shares s
    join public.expenses x on x.id = s.expense_id
    join public.events e on e.id = x.event_id
   where s.user_id = send_balance_nudge.person_id
     and x.payer_id = caller
     and s.paid_at is null
     and e.group_id = send_balance_nudge.target_group_id
     and exists (
       select 1 from public.memberships m
        where m.group_id = e.group_id
          and m.user_id = send_balance_nudge.person_id
          and m.left_at is null);

  if owed is null then
    raise exception using errcode = 'RD017', message = 'nothing_to_nudge';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'nudge:balance:' || caller::text || ':' || send_balance_nudge.person_id::text, 0));

  if exists (
    select 1 from public.nudges n
     where n.from_user = caller
       and n.to_user = send_balance_nudge.person_id
       and n.kind = 'balance'
       and n.event_id is null
       and n.sent_at > pg_catalog.now() - interval '24 hours'
  ) then
    raise exception using errcode = 'RD016', message = 'nudge_too_soon';
  end if;

  insert into public.nudges (from_user, to_user, kind, event_id)
  values (caller, send_balance_nudge.person_id, 'balance', null);

  perform public.notify_people(
    array[send_balance_nudge.person_id], 'balance_nudge', null, caller,
    pg_catalog.jsonb_build_object('amount_cents', owed),
    send_balance_nudge.target_group_id);
end;
$$;

comment on function public.send_balance_nudge(uuid, uuid) is
  'Nudges someone who owes the caller something unpaid on one group''s events (balance_nudge in that group, with that sum). Once in 24 hours per sender and person, whatever the group. Errors: RD001 not_signed_in, RD006 not_a_member, RD017 nothing_to_nudge, RD016 nudge_too_soon.';

revoke all on function public.send_balance_nudge(uuid, uuid) from public, anon, authenticated;
grant execute on function public.send_balance_nudge(uuid, uuid) to authenticated;


-- queue_birthday_pushes: unchanged, but a person told may share several
-- groups with the birthday person. notify_people keeps one of each and puts
-- the row in the oldest group they share.
comment on function public.queue_birthday_pushes(timestamptz) is
  'Writes a birthday notification, once a year, to every other active member of any group of each person with birthday_reminders on, seven days before their birthday, from 09:00 in the zone of the person told (latest phone''s, else UTC). One row per person told, in the oldest group they share with the birthday person, by their own joined_at. Feb 29 is counted from Feb 28 in other years. Deleted profiles are skipped. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many notifications it wrote.';
