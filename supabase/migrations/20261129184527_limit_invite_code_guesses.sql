-- A limit on wrong invite-code guesses (Sprint 4, decision 5; Sprint 1,
-- decision 13): invite_code_attempts, and join_group replaced to use it.
--
-- Why: an invite code is 6 characters from 31, and nothing slowed a script
-- down. Sprint 1's audit measured about 4,400 guesses a second against the
-- local stack, so a code could be found in about a day. Once anyone can
-- sign up, each account now gets invite_code_misses_max_count wrong codes
-- (10) in any invite_code_misses_window_minutes (60), and then every call
-- to join_group is refused until the oldest miss is more than an hour old.
--
-- Who can do what:
--   Signed out (anon): nothing. No privilege on invite_code_attempts.
--   Signed in (authenticated): nothing on invite_code_attempts either, their
--     own rows included. It is read and written only inside join_group,
--     which runs as its owner. Row-level security is on, with one policy
--     that refuses everything, in case a grant is ever added by mistake.
--
-- A wrong code is no longer an error. join_group returns null for it.
--   An error rolls back everything the call wrote, so a miss recorded in
--   the same call as raising RD004 would vanish with it, and the limit could
--   never trip. join_group now records the miss and returns null, which the
--   app reads as "no invite has that code", where it read RD004 before.
--   RD004 invite_code_not_found is no longer raised by anything. Its code
--   stays taken, so it is never given a new meaning.
--
-- Errors join_group raises. The app tells outcomes apart by the SQLSTATE
-- (PostgREST returns it as "code"); the message is a stable key, never words
-- to show. RD001 to RD013 are listed at the top of
-- 20261128163602_create_crew_and_invites.sql and
-- 20261129155158_create_secret_santa.sql. New here:
--   RD014  too_many_code_tries   the caller, in no group, has missed
--                                invite_code_misses_max_count times in the
--                                last invite_code_misses_window_minutes. Every
--                                code is refused, the right one included, and
--                                the refusal is not counted as a miss. No
--                                detail or hint
-- The next free code is RD015.
--
-- Limits the app also shows live in app_config. These two aren't checked by
-- a trigger, as the length limits are: the limit is a count of rows in a
-- window of time, not a value in the row being written, so join_group reads
-- them itself.
--
-- Old rows are pruned in join_group: each new miss first deletes the
-- caller's own misses that have left the window. Only the caller's, so two
-- people missing at once never wait on, or deadlock over, each other's rows.
-- Nobody ever has more than invite_code_misses_max_count rows. Someone who
-- stops missing keeps theirs until their next miss, or until their profile
-- goes (on delete cascade).
--
-- join_group sets search_path to pg_catalog, then pg_temp last, and names
-- every table and function with its schema, as every function here does
-- (see the top of 20261128163602_create_crew_and_invites.sql for why).


-- Limits ---------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('invite_code_misses_max_count', '10'),
  ('invite_code_misses_window_minutes', '60');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes. Readable without signing in.';


-- Table ----------------------------------------------------------------------

-- One row per wrong invite code typed by someone in no group. The code
-- typed isn't kept: only who missed, and when.
create table public.invite_code_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  attempted_at timestamptz not null default now()
);

comment on table public.invite_code_attempts is
  'One row per wrong invite code, by whom and when. Read and written only by join_group; nobody reads it through the API, its own person included.';

-- join_group counts one person's misses in the window.
create index invite_code_attempts_user_id_attempted_at_idx
  on public.invite_code_attempts (user_id, attempted_at);


-- Access rules ---------------------------------------------------------------

alter table public.invite_code_attempts enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back and give none back: only join_group touches this table.
revoke all on table public.invite_code_attempts from public, anon, authenticated;

create policy "Nobody reads or writes code attempts from the app"
  on public.invite_code_attempts
  for all
  to anon, authenticated
  using (false)
  with check (false);


-- Server functions -----------------------------------------------------------

-- join_group: joins the caller, as a member, to the group whose invite has
-- this code, and returns the group's id. Replaces Sprint 1's: the only
-- changes are the limit (RD014) and a wrong code returning null where it
-- raised RD004. Everything else, the order of the checks included, is as it
-- was.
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
-- For a caller already in an active group (decision 9):
--   returns the group's id         the code is one of their own group's
--                                  invites, live or not. Nothing changes
--   RD003 already_in_a_group       any other code, real or not. Checked before
--                                  any other group's invite is looked at, so
--                                  someone in a group learns nothing about codes,
--                                  and nothing is counted or refused for the limit
-- For a caller in no group:
--   RD014 too_many_code_tries      they have missed invite_code_misses_max_count
--                                  times in the last
--                                  invite_code_misses_window_minutes. Checked
--                                  before the code is looked at, so the right
--                                  code is refused too. Not counted as a miss
--   returns null                   no invite has that code. The miss is
--                                  recorded, after the caller's misses older
--                                  than the window are deleted
--   RD005 invite_code_expired      the invite has expired or was revoked. Not
--                                  counted: the code is a real one a friend
--                                  once shared, and it opens nothing
--   returns the group's id         joined as 'member'. Someone who left this
--                                  group and comes back gets their row back.
--                                  Their earlier misses are left as they are
-- Joining uses no invite up: the code keeps working for others until it
-- expires. All the writes happen, or none do. One person's calls take turns
-- on their profile row, so two of their guesses at once can't both slip
-- under the limit.
declare
  caller constant uuid := auth.uid();
  normalized constant text :=
    upper(regexp_replace(coalesce(invite_code, ''), '[[:space:]-]+', '', 'g'));
  active_group_id uuid;
  invite record;
  misses_max integer;
  misses_window interval;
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

  select gi.group_id, gi.expires_at, gi.revoked_at
    into invite
    from public.group_invites gi
   where gi.code = normalized;
  if not found then
    delete from public.invite_code_attempts a
     where a.user_id = caller
       and a.attempted_at <= now() - misses_window;
    insert into public.invite_code_attempts (user_id) values (caller);
    return null;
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
  'Joins the caller to the group with this invite code, as a member. Returns null, and records a miss, when no invite has that code. Someone already in a group gets it back for one of its own codes, and RD003 already_in_a_group for any other. Errors: RD001 not_signed_in, RD002 no_profile, RD003 already_in_a_group, RD005 invite_code_expired, RD014 too_many_code_tries.';

-- create or replace keeps the grants, but they are stated again so this file
-- reads on its own.
revoke all on function public.join_group(text) from public, anon, authenticated;
grant execute on function public.join_group(text) to authenticated;
