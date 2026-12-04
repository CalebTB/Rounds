-- Getting in, finished (Sprint 13): invite_preview, what an invite link shows
-- before anyone signs in, and invite_preview_misses, its limit on wrong codes
-- per network address (approved Dec 4).
--
-- Why: an invite link, https://<domain>/join/<CODE> or rounds://join/<CODE>,
-- opens on a preview of the group (boards MvpInvite and MvpInviteExpired)
-- before the friend has an account. The app, and a static web page using the
-- publishable key, call invite_preview as anon. Nothing about a group is
-- readable without signing in, so the preview is one security definer
-- function that returns only what the boards draw.
--
-- Who can do what:
--   Signed out (anon) and signed in (authenticated): call invite_preview.
--     Nothing else here.
--   invite_preview_misses: nobody, through the API. No privilege, row-level
--     security on, one policy that refuses everything, as invite_code_attempts.
--     Read and written only inside invite_preview, which runs as its owner.
--
-- The limits: a code nobody has is a miss, counted against the caller's
-- network address. invite_preview_misses_max_count misses (10) from one
-- address in any invite_preview_misses_window_minutes (60), and every lookup
-- from that address is refused, the right code included, until the oldest
-- miss leaves the window. And invite_preview_misses_all_max_count misses
-- (200) from all addresses together in the same window, and every lookup from
-- anywhere is refused: a brake on a script that spreads its guesses over many
-- addresses. Friends tapping links never miss, so they never come near it;
-- the cost is that such a script can hold every preview shut for an hour, and
-- join_group, behind sign-in, still works with a typed code. The same for
-- anon and signed-in callers: the address is the key, not the account. An
-- expired or replaced code isn't a miss (it is a real code a friend once
-- shared, and it opens nothing), as in join_group; nor is a refusal.
--
-- The address is read from the request headers PostgREST passes in
-- request.headers, in this order, each trimmed and lower-cased:
--   1. cf-connecting-ip: set by Cloudflare, in front of the hosted API, from
--      the connection itself. A client's own value is overwritten
--   2. the LAST entry of x-forwarded-for: the one the API gateway appends
--      from the connection. The first entry is whatever the client sent, so
--      keying on it would let a script name a new address on every call
--   3. x-real-ip
-- With none of them (a call that didn't come through the API gateway), every
-- such caller shares one count, keyed on the empty address: the limit fails
-- closed, never open. Only a sha256 of the address is stored, never the
-- address.
--
-- Old rows are pruned in invite_preview: each new miss deletes its own
-- address's misses that have left the window, and up to 100 of anyone's,
-- skipping rows another call holds, so two callers never wait on or deadlock
-- over each other's rows and an address that stops missing doesn't keep its
-- rows for good. One address's calls take turns on an advisory lock, so two
-- guesses at once from one address can't both slip under its limit. Calls
-- from different addresses don't wait on each other, so at the moment the
-- limit for all is reached a few calls at once can each add one more miss.
--
-- Errors invite_preview raises. The app tells outcomes apart by the SQLSTATE
-- (PostgREST returns it as "code"); the message is a stable key. New here:
--   RD046  too_many_preview_tries  the caller's address has missed
--                                  invite_preview_misses_max_count times, or
--                                  all addresses together
--                                  invite_preview_misses_all_max_count times,
--                                  in the last
--                                  invite_preview_misses_window_minutes. Every
--                                  code is refused. No detail or hint
-- The next free code is RD047.
--
-- invite_preview sets search_path to pg_catalog, then pg_temp last, and names
-- every table and function with its schema, as every function here does (see
-- the top of 20261128163602_create_crew_and_invites.sql for why).


-- Limits ---------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('invite_preview_misses_max_count', '10'),
  ('invite_preview_misses_all_max_count', '200'),
  ('invite_preview_misses_window_minutes', '60');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length and chat_keep_days; expense_amount_max_cents, expense_note_max_length and pay_link_max_length. Readable without signing in.';


-- Table ----------------------------------------------------------------------

-- One row per invite_preview call with a code nobody has. Neither the code
-- nor the address is kept: only a hash of the address, and when.
create table public.invite_preview_misses (
  id uuid primary key default gen_random_uuid(),
  address_hash bytea not null,
  missed_at timestamptz not null default now(),

  constraint invite_preview_misses_address_hash_sha256
    check (octet_length(address_hash) = 32)
);

comment on table public.invite_preview_misses is
  'One row per invite_preview call with an unknown code: a sha256 of the caller''s network address, and when. Read and written only by invite_preview; nobody reads it through the API.';

-- invite_preview counts one address's misses in the window.
create index invite_preview_misses_address_hash_missed_at_idx
  on public.invite_preview_misses (address_hash, missed_at);

-- And prunes anyone's old ones.
create index invite_preview_misses_missed_at_idx
  on public.invite_preview_misses (missed_at);


-- Access rules ---------------------------------------------------------------

alter table public.invite_preview_misses enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back and give none back: only invite_preview touches it.
revoke all on table public.invite_preview_misses from public, anon, authenticated;

create policy "Nobody reads or writes preview misses from the app"
  on public.invite_preview_misses
  for all
  to anon, authenticated
  using (false)
  with check (false);


-- Server functions -----------------------------------------------------------

-- invite_preview: what an invite link shows. One row, always (or RD046).
create function public.invite_preview(code text)
returns table (
  status text,
  group_id uuid,
  group_name text,
  group_photo_path text,
  inviter_first_name text,
  inviter_photo_path text,
  member_count integer,
  faces jsonb,
  next_event_title text,
  next_event_starts_at timestamptz,
  next_event_starts_on date,
  next_event_time_zone text,
  next_event_place_name text
)
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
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
$$;

comment on function public.invite_preview(text) is
  'What an invite link shows, for anyone, signed in or not. One row: status live, expired or unknown. live: group_id, group_name, group_photo_path, inviter_first_name, inviter_photo_path, member_count, faces (up to 3 of {first_name, photo_path}, the inviter first, then by joined_at) and the soonest scheduled event to come (next_event_title, next_event_starts_at or next_event_starts_on, next_event_time_zone, next_event_place_name; null when none). expired (expired or revoked): inviter_first_name only. unknown: nothing, and a miss is counted against the caller''s network address (cf-connecting-ip, else the last x-forwarded-for entry, else x-real-ip). Errors: RD046 too_many_preview_tries, when the address, or all addresses together, are over their miss limit.';

revoke all on function public.invite_preview(text) from public, anon, authenticated;
grant execute on function public.invite_preview(text) to anon, authenticated;
