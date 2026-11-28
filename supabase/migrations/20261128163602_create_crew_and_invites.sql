-- Crew and invites (Sprint 1): profiles, groups, memberships, group_invites.
--
-- Who can do what:
--   Signed out (anon): nothing. No privilege on the four tables, and no
--   function to call.
--   Signed in (authenticated):
--     - reads the group they are an active member of, its memberships and its
--       invites, and the profiles of the people who share that group with
--       them, plus their own profile;
--     - inserts and updates their own profile row, and never reads anyone's
--       birth_year, their own included (see the grants on profiles);
--     - never writes groups, memberships or group_invites directly. Starting
--       a group, joining by code and getting an invite run in the server
--       functions below, which check the caller themselves.
--
-- Every policy asks one helper, public.is_group_member, whether the caller
-- has a row in memberships with no left_at.
--
-- Limits the app also shows live in app_config and are checked by a trigger:
-- display_name_max_length and group_name_max_length.
--
-- Errors the server functions raise. The app tells outcomes apart by the
-- SQLSTATE (PostgREST returns it as "code"); the message is a stable key,
-- never words to show. Each function lists the ones it can raise.
--   RD001  not_signed_in          no signed-in caller (auth.uid() is null)
--   RD002  no_profile             the caller has no profile row yet
--   RD003  already_in_a_group     the caller is already in an active group
--   RD004  invite_code_not_found  no invite has that code. Says nothing about any group
--   RD005  invite_code_expired    the code's invite has expired or was revoked
--   RD006  not_a_member           the caller is not an active member of that group,
--                                 or there is no such group (the same error, so
--                                 nothing is revealed)
--   23514  check_violation        a name is empty, untrimmed, more than one line,
--                                 has no visible character, has a text-direction
--                                 control, or is too long
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema. An empty search_path is
-- not enough: Postgres still looks up type names in the caller's own temp
-- schema first, so a caller's temp type named uuid or text could run their
-- code as a security definer function's owner. Listing pg_temp last stops
-- that (supabase/tests/definer_search_path_test.sql).


-- Limits ---------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('display_name_max_length', '40'),
  ('group_name_max_length', '40');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform, poll_max_days, display_name_max_length and group_name_max_length. Readable without signing in.';

-- A before-insert-or-update trigger that refuses a text column longer than an
-- app_config value. Arguments: the column, then the app_config key.
-- An update that leaves the value as it was isn't checked, so lowering a
-- limit never stops someone saving their other fields with a form that
-- sends every field.
-- Nobody calls it directly; it only runs as a trigger.
create function public.enforce_max_length()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
declare
  column_name constant text := tg_argv[0];
  config_key constant text := tg_argv[1];
  max_length integer;
begin
  if tg_op = 'UPDATE' then
    if (to_jsonb(old) ->> column_name) is not distinct from (to_jsonb(new) ->> column_name) then
      return new;
    end if;
  end if;

  select (c.value #>> '{}')::integer
    into max_length
    from public.app_config c
   where c.key = config_key;

  if max_length is null then
    raise exception 'app_config has no value for %', config_key;
  end if;

  if char_length(to_jsonb(new) ->> column_name) > max_length then
    raise exception using
      errcode = 'check_violation',
      message = format('%s is longer than %s characters', column_name, max_length),
      table = tg_table_name,
      column = column_name,
      constraint = config_key;
  end if;

  return new;
end;
$$;

revoke all on function public.enforce_max_length() from public, anon, authenticated;


-- Tables ---------------------------------------------------------------------

-- Only Sprint 1's columns. Birthday reminders, pay links, the photo, the
-- calendar token, the bell's seen time and deleted_at come with their own
-- sprints (Sprint 1 note, decisions 6 and 10).
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null,
  birth_month smallint not null,
  birth_day smallint not null,
  birth_year smallint,
  created_at timestamptz not null default now(),

  -- The four name rules, the same for groups.name. Check constraints run in
  -- order of name, so a blank name reports _trimmed before _visible.
  -- Starts and ends with a character that isn't a space, so it is never
  -- empty or untrimmed. The app trims before saving.
  constraint profiles_display_name_trimmed
    check (display_name ~ '^\S(.*\S)?$'),
  -- No control character, and none of Unicode's line and paragraph
  -- separators (U+2028, U+2029), which [[:cntrl:]] doesn't cover.
  constraint profiles_display_name_one_line
    check (display_name !~ '[[:cntrl:]  ]'),
  -- No text-direction embedding, override or isolate (U+202A to U+202E,
  -- U+2066 to U+2069), which can flip the text shown after a name.
  constraint profiles_display_name_no_direction_override
    check (display_name !~ '[‪-‮⁦-⁩]'),
  -- At least one character that shows: not a space, an invisible format or
  -- filler character (zero-width space and joiners, word joiner, BOM, soft
  -- hyphen, Hangul fillers, braille blank and the like), a variation
  -- selector, a tag, or a combining mark on its own.
  constraint profiles_display_name_visible
    check (display_name ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]'),
  constraint profiles_birth_month_range
    check (birth_month between 1 and 12),
  -- Feb 29 is allowed.
  constraint profiles_birth_day_in_month
    check (
      birth_day >= 1
      and birth_day <= case
        when birth_month = 2 then 29
        when birth_month in (4, 6, 9, 11) then 30
        else 31
      end
    ),
  -- With a year, Feb 29 needs a leap year.
  constraint profiles_birth_feb_29_leap_year
    check (
      birth_year is null
      or not (birth_month = 2 and birth_day = 29)
      or (birth_year % 4 = 0 and (birth_year % 100 <> 0 or birth_year % 400 = 0))
    ),
  -- From 1900, and not after the year the profile was made. Read against
  -- created_at, not the clock, so the check never changes its mind about a
  -- row. The app can't write created_at.
  constraint profiles_birth_year_plausible
    check (
      birth_year is null
      or (
        birth_year >= 1900
        and birth_year <= extract(year from created_at at time zone 'UTC')
      )
    )
);

comment on table public.profiles is
  'One row per auth user: first name and birthday. A person reads their own row and those of people who share an active group with them. Nobody reads birth_year.';
comment on column public.profiles.birth_year is
  'Optional. Never readable through the API, by anyone: a birth year or age is never shown to other people.';

create trigger profiles_display_name_max_length
  before insert or update of display_name on public.profiles
  for each row
  execute function public.enforce_max_length('display_name', 'display_name_max_length');

create table public.groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  -- No action on delete: an owner hands the group over before their profile
  -- goes. Transfer ownership and delete account come with later sprints.
  owner_id uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),

  -- The same four name rules as profiles.display_name; see there.
  constraint groups_name_trimmed check (name ~ '^\S(.*\S)?$'),
  constraint groups_name_one_line check (name !~ '[[:cntrl:]  ]'),
  constraint groups_name_no_direction_override
    check (name !~ '[‪-‮⁦-⁩]'),
  constraint groups_name_visible
    check (name ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]')
);

comment on table public.groups is
  'One row in v1. Read by its active members. Written only by start_group.';

create index groups_owner_id_idx on public.groups (owner_id);

create trigger groups_name_max_length
  before insert or update of name on public.groups
  for each row
  execute function public.enforce_max_length('name', 'group_name_max_length');

create table public.memberships (
  group_id uuid not null references public.groups (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role text not null,
  joined_at timestamptz not null default now(),
  left_at timestamptz,

  primary key (group_id, user_id),
  constraint memberships_role_known check (role in ('owner', 'member')),
  constraint memberships_left_after_joined check (left_at is null or left_at >= joined_at)
);

comment on table public.memberships is
  'The anchor for every access rule: an active member has a row with no left_at. Written only by start_group and join_group.';

-- One group per person (Sprint 1 note, decision 9).
create unique index memberships_one_active_group_per_person
  on public.memberships (user_id)
  where left_at is null;

create table public.group_invites (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups (id) on delete cascade,
  code text not null,
  created_by uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  revoked_at timestamptz,

  -- Unique across every invite ever made, so an old code reads as expired
  -- and never as another group's code.
  constraint group_invites_code_key unique (code),
  -- Six characters that can't be misread: no 0, O, 1, I or L (decision 4).
  -- Stored upper case.
  constraint group_invites_code_format
    check (code ~ '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{6}$'),
  constraint group_invites_expires_after_created check (expires_at > created_at)
);

comment on table public.group_invites is
  'One live invite per group, good for 7 days. Read by the group''s active members. Written only by group_invite.';

-- One live invite per group. A partial index can't read the clock, so it
-- allows one unrevoked invite per group; group_invite revokes an expired one
-- before it makes the next.
create unique index group_invites_one_unrevoked_per_group
  on public.group_invites (group_id)
  where revoked_at is null;


-- The membership helper ------------------------------------------------------

-- True when the caller has a row in memberships for this group with no
-- left_at. Security definer, so a policy that calls it doesn't recurse into
-- memberships' own row-level security. It only ever answers for the caller.
create function public.is_group_member(group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
  select exists (
    select 1
      from public.memberships m
     where m.group_id = is_group_member.group_id
       and m.user_id = auth.uid()
       and m.left_at is null
  );
$$;

revoke all on function public.is_group_member(uuid) from public, anon, authenticated;
grant execute on function public.is_group_member(uuid) to authenticated;


-- Access rules ---------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.groups enable row level security;
alter table public.memberships enable row level security;
alter table public.group_invites enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back, then give back only what each role needs.
revoke all on table
  public.profiles, public.groups, public.memberships, public.group_invites
  from public, anon, authenticated;

-- profiles: no select on birth_year for anyone, the owner included. A birth
-- year or age is never shown to other people (build notes, Crew), and the
-- Sprint 1 app never reads it back: Your profile is only ever made once.
-- The edit form in a later sprint gets its own way to show the owner their
-- year. Because of this the app names its columns: select * is refused.
-- id can be inserted (it must be the caller's) but never changed, and
-- created_at is never written from the app. Nobody deletes a profile.
grant select (id, display_name, birth_month, birth_day, created_at)
  on public.profiles to authenticated;
grant insert (id, display_name, birth_month, birth_day, birth_year)
  on public.profiles to authenticated;
grant update (display_name, birth_month, birth_day, birth_year)
  on public.profiles to authenticated;

-- groups, memberships and group_invites: reading only. Every write goes
-- through a server function.
grant select on table public.groups, public.memberships, public.group_invites
  to authenticated;

create policy "People read their own profile and their crewmates'"
  on public.profiles
  for select
  to authenticated
  using (
    id = (select auth.uid())
    or exists (
      -- The other person's active memberships, in a group the caller is in.
      select 1
        from public.memberships m
       where m.user_id = profiles.id
         and m.left_at is null
         and public.is_group_member(m.group_id)
    )
  );

create policy "People make their own profile"
  on public.profiles
  for insert
  to authenticated
  with check (id = (select auth.uid()));

create policy "People change their own profile"
  on public.profiles
  for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy "Members read their group"
  on public.groups
  for select
  to authenticated
  using (public.is_group_member(id));

create policy "Members read their group's memberships"
  on public.memberships
  for select
  to authenticated
  using (public.is_group_member(group_id));

create policy "Members read their group's invites"
  on public.group_invites
  for select
  to authenticated
  using (public.is_group_member(group_id));


-- Server functions -----------------------------------------------------------

-- start_group: makes a group with the caller as its owner, and returns its id.
create function public.start_group(group_name text)
returns uuid
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD002 no_profile          the caller has no profile row yet
--   RD003 already_in_a_group  the caller is already in an active group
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

  if exists (
    select 1 from public.memberships m
     where m.user_id = caller and m.left_at is null
  ) then
    raise exception using errcode = 'RD003', message = 'already_in_a_group';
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
  'Makes a group owned by the caller, with their owner membership. Errors: RD001 not_signed_in, RD002 no_profile, RD003 already_in_a_group, 23514 bad name.';

revoke all on function public.start_group(text) from public, anon, authenticated;
grant execute on function public.start_group(text) to authenticated;

-- join_group: joins the caller, as a member, to the group whose invite has
-- this code, and returns the group's id.
create function public.join_group(invite_code text)
returns uuid
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The code is read in any case, with all whitespace and hyphens ignored.
-- Outcomes, checked in this order:
--   RD001 not_signed_in            no signed-in caller
--   RD002 no_profile               the caller has no profile row yet
-- For a caller already in an active group (decision 9):
--   returns the group's id         the code is one of their own group's
--                                  invites, live or not. Nothing changes
--   RD003 already_in_a_group       any other code, real or not. Checked before
--                                  any other group's invite is looked at, so
--                                  someone in a group learns nothing about codes
-- For a caller in no group:
--   RD004 invite_code_not_found    no invite has that code. No detail or hint:
--                                  it says nothing about any group
--   RD005 invite_code_expired      the invite has expired or was revoked
--   returns the group's id         joined as 'member'. Someone who left this
--                                  group and comes back gets their row back
-- Joining uses no invite up: the code keeps working for others until it
-- expires. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  normalized constant text :=
    upper(regexp_replace(coalesce(invite_code, ''), '[[:space:]-]+', '', 'g'));
  active_group_id uuid;
  invite record;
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

  select m.group_id
    into active_group_id
    from public.memberships m
   where m.user_id = caller
     and m.left_at is null;

  if active_group_id is not null then
    if exists (
      select 1 from public.group_invites gi
       where gi.code = normalized
         and gi.group_id = active_group_id
    ) then
      return active_group_id;
    end if;
    raise exception using errcode = 'RD003', message = 'already_in_a_group';
  end if;

  select gi.group_id, gi.expires_at, gi.revoked_at
    into invite
    from public.group_invites gi
   where gi.code = normalized;
  if not found then
    raise exception using errcode = 'RD004', message = 'invite_code_not_found';
  end if;

  if invite.revoked_at is not null or invite.expires_at <= now() then
    raise exception using errcode = 'RD005', message = 'invite_code_expired';
  end if;

  insert into public.memberships as m (group_id, user_id, role)
  values (invite.group_id, caller, 'member')
  on conflict (group_id, user_id) do update
    set role = 'member', joined_at = now(), left_at = null
    where m.left_at is not null;

  return invite.group_id;
end;
$$;

comment on function public.join_group(text) is
  'Joins the caller to the group with this invite code, as a member. Someone already in a group gets it back for one of its own codes, and RD003 already_in_a_group for any other. Errors: RD001 not_signed_in, RD002 no_profile, RD003 already_in_a_group, RD004 invite_code_not_found, RD005 invite_code_expired.';

revoke all on function public.join_group(text) from public, anon, authenticated;
grant execute on function public.join_group(text) to authenticated;

-- new_invite_code: six random characters from the invite alphabet, drawn
-- from pgcrypto's cryptographic source. Only group_invite calls it.
create function public.new_invite_code()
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
  while char_length(result) < 6 loop
    random_bytes := extensions.gen_random_bytes(16);
    for i in 0 .. 15 loop
      b := get_byte(random_bytes, i);
      -- 248 is 8 * 31. A byte from 248 up would favour the first 8
      -- characters, so it is skipped.
      if b < 248 then
        result := result || substr(alphabet, b % 31 + 1, 1);
        exit when char_length(result) = 6;
      end if;
    end loop;
  end loop;
  return result;
end;
$$;

revoke all on function public.new_invite_code() from public, anon, authenticated;

-- group_invite: the group's live invite, made fresh when there is none.
create function public.group_invite(group_id uuid)
returns table (code text, expires_at timestamptz)
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Any active member can invite. Returns the live invite (not revoked, not
-- expired). When there is none, it revokes the stale one, if it isn't
-- already, and makes a fresh one good for 7 days.
-- Errors:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   the caller isn't an active member of the group, or
--                        there is no such group
-- Two members calling at the same moment take turns on the group's row, so
-- both get the same code. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  current_invite record;
  attempts integer := 0;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(group_invite.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  perform 1 from public.groups g where g.id = group_invite.group_id for no key update;

  select gi.id, gi.code, gi.expires_at
    into current_invite
    from public.group_invites gi
   where gi.group_id = group_invite.group_id
     and gi.revoked_at is null;

  if found and current_invite.expires_at > now() then
    code := current_invite.code;
    expires_at := current_invite.expires_at;
    return next;
    return;
  end if;

  if found then
    update public.group_invites gi
       set revoked_at = now()
     where gi.id = current_invite.id;
  end if;

  -- A new code that happens to match an old one is drawn again.
  loop
    attempts := attempts + 1;
    if attempts > 10 then
      raise exception 'could not draw an unused invite code';
    end if;

    insert into public.group_invites as gi (group_id, code, created_by, expires_at)
    values (group_invite.group_id, public.new_invite_code(), caller, now() + interval '7 days')
    on conflict on constraint group_invites_code_key do nothing
    returning gi.code, gi.expires_at into code, expires_at;

    exit when found;
  end loop;

  return next;
end;
$$;

comment on function public.group_invite(uuid) is
  'The group''s live invite code and when it expires, made fresh when none is live. Errors: RD001 not_signed_in, RD006 not_a_member.';

revoke all on function public.group_invite(uuid) from public, anon, authenticated;
grant execute on function public.group_invite(uuid) to authenticated;
