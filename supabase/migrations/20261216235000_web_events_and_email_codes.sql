-- The website and a web guest's answer in the app (Sprint 18, Part A): a
-- one-off made on roundsapp.net, limits on how many, and a 6-digit code sent
-- to an email so a guest's web answer follows them into a new app account.
--
-- Adds:
--   email_codes                a 6-digit code sent to an email, kept only as
--                              a sha256 (with the row's id), with its expiry
--                              and a count of tries, for a web guest row
--                              (guest) or a signed-in account (account).
--                              Nobody reads or writes it through the API
--   event_guests.proven_email  the email a web guest proved with a code, in
--                              lower case. Null until a code checks out, and
--                              again once the row is claimed. Granted to
--                              nobody: only the server functions read it
--   rate_counts kinds          web_events_account, web_events_address,
--                              email_codes_email, email_codes_address and
--                              guest_preview_misses, each counted by a sha256
--                              in address_hash (see count_by_hash)
--   count_by_hash(kind, subject)   counts one of those, or refuses it
--   clean_email(email)         an email trimmed and in lower case, or 23514
--   email_code_send, email_code_check   make a code and check one
--   claim_guest_row(guest_id)  claim_guest's move of one guest row to the
--                              caller, shared by claim_guest and the two
--                              claims below (answer, plus-ones, bring-list
--                              thing, or a delete when the caller already
--                              reaches the event)
--   claim_web_answers()        after a sign-in: every web guest row whose
--                              proven_email is the account's confirmed email
--                              becomes the caller's
--   claim_web_answers_with_code(email, code)   "Answered an invite on the
--                              web?": the same, for an email the caller
--                              proves with a code sent by account_send_code
--   For the service role only (the guest and host Edge Functions):
--   guest_send_code, guest_check_code   a web guest proves an email
--   account_send_code          a code for a signed-in account's claim
--   web_create_event           the website makes a one-off for a signed-in
--                              host, within the limits
--   guest_preview              the event's name only, for a link preview
--
-- Changed:
--   claim_guest       its move of the row is now claim_guest_row; what it
--                     does is unchanged, and the row's proven_email is
--                     cleared with the token
--   guest_event       the guest object gains proven_email, for the token's
--                     holder only
--   join_group        counts and prunes only its own kind (join_misses) by
--                     address. It counted every kind kept by address, so an
--                     address's guest answers (Sprint 17) counted as wrong
--                     invite codes, and its prune would cut the web limits'
--                     day-long windows short
--   guest_address_limit   prunes only guest_misses and guest_answers, for
--                     the same reason
--
-- Limits, in app_config:
--   web_events_account_max_count   5   one-offs a day made on the web by
--   web_events_address_max_count  10   one account, and from one address
--   web_events_window_minutes    1440
--   email_codes_email_max_count    3   codes an hour sent to one email, and
--   email_codes_address_max_count 10   asked for from one address
--   email_codes_window_minutes     60
--   email_code_minutes            10   how long a code works
--   email_code_tries_max           5   tries at one code
--   guest_preview_misses_max_count 200 unknown or ended codes asked for a
--   guest_preview_misses_window_minutes 60  preview, from every address
--                                      together: the previews come from
--                                      Cloudflare's servers, not the visitor
-- The web's limits are its own: a one-off made through web_create_event is
-- not counted by check_rate (it doesn't run as authenticated), and the app's
-- create_event is not counted here.
--
-- Errors: no new SQLSTATE.
--   RD047 too_many_writes   reused for the new limits, detail the kind:
--                           web_events_account, web_events_address,
--                           email_codes_email or email_codes_address
--   23514 check_violation   an email that can't be one (invalid_email)
--   RD001, RD002, RD052, RD055 as before
-- A wrong code, an expired code, a used one, a code for another email and a
-- code with no tries left all read the same: {"status": "wrong_code"}. That
-- is a result, not an error, so the count of tries commits.
-- The next free code is still RD061.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema.


-- app_config -------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('web_events_account_max_count', '5'),
  ('web_events_address_max_count', '10'),
  ('web_events_window_minutes', '1440'),
  ('email_codes_email_max_count', '3'),
  ('email_codes_address_max_count', '10'),
  ('email_codes_window_minutes', '60'),
  ('email_code_minutes', '10'),
  ('email_code_tries_max', '5'),
  ('guest_preview_misses_max_count', '200'),
  ('guest_preview_misses_window_minutes', '60');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; crew_chat_keep_days and crew_pushes_min_app_version; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_reactions_max_count, rate_events_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days; circle_name_max_length; slot_label_max_length and slots_max_per_event; guest_name_max_length, guest_misses_max_count, guest_misses_window_minutes, guest_answers_max_count and guest_answers_window_minutes; auto_nudge_max_count and auto_nudge_hour; mention_breakthrough_minutes, how long after a mention has broken through someone''s mute or switch, the same sender''s next mentions of them in the same chat don''t push; web_events_account_max_count, web_events_address_max_count and web_events_window_minutes; email_codes_email_max_count, email_codes_address_max_count, email_codes_window_minutes, email_code_minutes and email_code_tries_max; guest_preview_misses_max_count and guest_preview_misses_window_minutes. Readable without signing in.';


-- rate_counts: the web's limits ---------------------------------------------------------
-- The user_id kinds are the chat pieces' list as it stands (reactions from
-- chat-1, answers from chat-2); this adds the web's address kinds.

alter table public.rate_counts
  drop constraint rate_counts_kind_known,
  drop constraint rate_counts_address_by_kind,
  add constraint rate_counts_kind_known
    check (kind in ('messages', 'reactions', 'answers', 'events', 'expenses', 'devices', 'reports',
                    'join_misses', 'guest_misses', 'guest_answers',
                    'web_events_account', 'web_events_address',
                    'email_codes_email', 'email_codes_address', 'guest_preview_misses')),
  add constraint rate_counts_address_by_kind
    check ((kind in ('join_misses', 'guest_misses', 'guest_answers',
                     'web_events_account', 'web_events_address',
                     'email_codes_email', 'email_codes_address', 'guest_preview_misses'))
           = (address_hash is not null));

comment on table public.rate_counts is
  'One row per counted write. By user_id: messages, reactions, answers, events, expenses, devices and reports (check_rate). By a sha256 in address_hash: join_group''s wrong codes (join_misses) and the guest pages'' unknown or ended codes (guest_misses) and answers (guest_answers), of the network address; the web''s one-offs by account (web_events_account, of ''account:'' and the account''s id) and by address (web_events_address); codes sent to an email (email_codes_email, of the email) and asked for from an address (email_codes_address) (count_by_hash); and link previews of unknown or ended codes from every address together (guest_preview_misses, of ''guest_preview''). Read and written only by check_rate, join_group, count_by_hash and the guest_ functions; nobody reads it through the API. Each counter prunes only its own kinds'' rows older than their window.';


-- email_codes --------------------------------------------------------------------------

create table public.email_codes (
  id uuid primary key default gen_random_uuid(),
  purpose text not null,
  guest_id uuid references public.event_guests (id) on delete cascade,
  user_id uuid references auth.users (id) on delete cascade,
  email_hash bytea not null,
  code_hash bytea not null,
  tries integer not null default 0,
  expires_at timestamptz not null,
  created_at timestamptz not null default now(),

  constraint email_codes_purpose_known check (purpose in ('guest', 'account')),
  constraint email_codes_one_target
    check ((purpose = 'guest') = (guest_id is not null)
           and (purpose = 'account') = (user_id is not null)),
  constraint email_codes_email_hash_sha256 check (octet_length(email_hash) = 32),
  constraint email_codes_code_hash_sha256 check (octet_length(code_hash) = 32),
  constraint email_codes_tries_not_negative check (tries >= 0)
);

-- One live code per guest row and per account: a new one replaces it.
create unique index email_codes_one_per_guest on public.email_codes (guest_id)
  where guest_id is not null;
create unique index email_codes_one_per_account on public.email_codes (user_id)
  where user_id is not null;
create index email_codes_expires_at_idx on public.email_codes (expires_at);

alter table public.email_codes enable row level security;
revoke all on table public.email_codes from public, anon, authenticated, service_role;

create policy "Nobody reads or writes email codes from the app"
  on public.email_codes
  for all
  to anon, authenticated
  using (false)
  with check (false);

comment on table public.email_codes is
  'A 6-digit code sent to an email: for a web guest row to prove an email for the app (purpose guest, guest_id), or for a signed-in account to claim the web answers of an email it proves (purpose account, user_id). One per guest row and per account; a new one replaces it, and one that checks out is deleted. Nobody reads or writes it through the API, the service role included: only email_code_send and email_code_check, as their owner.';
comment on column public.email_codes.email_hash is
  'sha256 of the email the code was sent to, trimmed and in lower case. The email itself is not kept here.';
comment on column public.email_codes.code_hash is
  'sha256 of the row''s id, a colon and the code. The code itself is never kept.';
comment on column public.email_codes.tries is
  'Wrong tries at this code. At email_code_tries_max it no longer checks out.';
comment on column public.email_codes.expires_at is
  'email_code_minutes after it was sent. After that it no longer checks out.';


-- event_guests: a proven email ---------------------------------------------------------
-- No grant: the table's columns are granted one by one (Sprint 17), so the
-- host, other guests and the service role can't read it through the API.

alter table public.event_guests
  add column proven_email text,
  add constraint event_guests_proven_email_web_only
    check (proven_email is null or user_id is null),
  add constraint event_guests_proven_email_clean
    check (proven_email is null
           or (proven_email = lower(proven_email) and proven_email = btrim(proven_email)
               and pg_catalog.length(proven_email) <= 254));

create index event_guests_proven_email_idx on public.event_guests (proven_email)
  where proven_email is not null;

comment on column public.event_guests.proven_email is
  'The email a web guest proved with a code (guest_check_code), trimmed and in lower case, so their answer follows them into the app account with that email (claim_web_answers, claim_web_answers_with_code). Null until then, and cleared when the row is claimed. Granted to nobody: never shown to the host or to other guests; guest_event shows it to the guest token''s holder.';


-- Counting by address: each counter prunes only its own kinds --------------------------
-- The text of each before this migration, with only those lines changed.

CREATE OR REPLACE FUNCTION public.join_group(invite_code text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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
         and r.kind = 'join_misses'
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
         and r.kind = 'join_misses'
         and r.counted_at <= now() - address_misses_window;
      delete from public.rate_counts r
       where r.id in (
         select stale.id
           from public.rate_counts stale
          where stale.kind = 'join_misses'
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
$function$;

CREATE OR REPLACE FUNCTION public.guest_address_limit(address text, kind text)
 RETURNS bytea
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Returns the sha256 of the address (trimmed, lower case; null is ''),
-- after checking its limits, with the address's guest calls taking turns on
-- a lock keyed on it:
--   RD052 too_many_guest_tries    guest_misses_max_count unknown or ended
--                                 codes from the address in the last
--                                 guest_misses_window_minutes. Every guest
--                                 call from it is refused, the right code
--                                 included
--   RD053 too_many_guest_answers  kind guest_answers only: the address
--                                 already has guest_answers_max_count
--                                 answers in guest_answers_window_minutes
-- kind guest_answers also counts this answer: one rate_counts row, after
-- the address's rows that left their window, and up to 100 of anyone's,
-- are deleted. kind guest_misses counts nothing here: the caller records
-- the miss when the code is wrong.
-- Only the database's owner runs it: the guest_ functions.
declare
  hashed constant bytea :=
    pg_catalog.sha256(convert_to(lower(btrim(coalesce(address, ''))), 'UTF8'));
  misses_max integer;
  misses_window interval;
  answers_max integer;
  answers_window interval;
begin
  if kind is null or kind not in ('guest_misses', 'guest_answers') then
    raise exception 'guest_address_limit has no limit for kind %', kind;
  end if;

  select (c.value #>> '{}')::integer into misses_max
    from public.app_config c where c.key = 'guest_misses_max_count';
  select pg_catalog.make_interval(mins => (c.value #>> '{}')::integer) into misses_window
    from public.app_config c where c.key = 'guest_misses_window_minutes';
  select (c.value #>> '{}')::integer into answers_max
    from public.app_config c where c.key = 'guest_answers_max_count';
  select pg_catalog.make_interval(mins => (c.value #>> '{}')::integer) into answers_window
    from public.app_config c where c.key = 'guest_answers_window_minutes';
  if misses_max is null or misses_window is null
     or answers_max is null or answers_window is null then
    raise exception 'app_config has no value for a guest address limit';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('guest:' || encode(hashed, 'hex'), 0));

  if (
    select count(*)
      from public.rate_counts r
     where r.address_hash = hashed
       and r.kind = 'guest_misses'
       and r.counted_at > pg_catalog.now() - misses_window
  ) >= misses_max then
    raise exception using errcode = 'RD052', message = 'too_many_guest_tries';
  end if;

  if kind = 'guest_answers' then
    if (
      select count(*)
        from public.rate_counts r
       where r.address_hash = hashed
         and r.kind = 'guest_answers'
         and r.counted_at > pg_catalog.now() - answers_window
    ) >= answers_max then
      raise exception using errcode = 'RD053', message = 'too_many_guest_answers';
    end if;

    delete from public.rate_counts r
     where r.address_hash = hashed
       and r.kind = 'guest_answers'
       and r.counted_at <= pg_catalog.now() - answers_window;
    delete from public.rate_counts r
     where r.id in (
       select stale.id
         from public.rate_counts stale
        where stale.kind in ('guest_misses', 'guest_answers')
          and stale.counted_at <= pg_catalog.now() - greatest(misses_window, answers_window)
        limit 100
          for update skip locked);
    insert into public.rate_counts (kind, address_hash) values ('guest_answers', hashed);
  end if;

  return hashed;
end;
$function$;


-- count_by_hash --------------------------------------------------------------------------

create function public.count_by_hash(kind text, subject bytea)
 returns void
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Counts one write of a kind kept by a sha256 (subject), or refuses it.
-- kind, and its app_config limit and window:
--   web_events_account   web_events_account_max_count, web_events_window_minutes
--   web_events_address   web_events_address_max_count, web_events_window_minutes
--   email_codes_email    email_codes_email_max_count, email_codes_window_minutes
--   email_codes_address  email_codes_address_max_count, email_codes_window_minutes
-- Outcomes:
--   RD047 too_many_writes  subject already has the limit's count of this kind
--                          in the window. detail is the kind. The raise rolls
--                          back the caller's whole write
--   returns                one row is counted, after this subject's rows of
--                          this kind that left the window, and up to 100 of
--                          anyone's of this kind, are deleted
-- One subject's counts of one kind take turns on an advisory lock. The
-- account kind is kept by a hash, not in user_id, so check_rate's prune of
-- user_id rows (an hour) never cuts its day short.
-- Only the database's owner runs it: the server functions below.
declare
  family text;
  max_count integer;
  count_window interval;
begin
  if kind in ('web_events_account', 'web_events_address') then
    family := 'web_events';
  elsif kind in ('email_codes_email', 'email_codes_address') then
    family := 'email_codes';
  else
    raise exception 'count_by_hash has no limit for kind %', kind;
  end if;
  if subject is null or octet_length(subject) <> 32 then
    raise exception 'count_by_hash needs a sha256 subject';
  end if;

  select (c.value #>> '{}')::integer into max_count
    from public.app_config c where c.key = kind || '_max_count';
  select pg_catalog.make_interval(mins => (c.value #>> '{}')::integer) into count_window
    from public.app_config c where c.key = family || '_window_minutes';
  if max_count is null or count_window is null then
    raise exception 'app_config has no value for the % limit', kind;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('count_by_hash:' || kind || ':' || encode(subject, 'hex'), 0));

  if (
    select count(*)
      from public.rate_counts r
     where r.address_hash = subject
       and r.kind = count_by_hash.kind
       and r.counted_at > pg_catalog.now() - count_window
  ) >= max_count then
    raise exception using errcode = 'RD047', message = 'too_many_writes', detail = kind;
  end if;

  delete from public.rate_counts r
   where r.address_hash = subject
     and r.kind = count_by_hash.kind
     and r.counted_at <= pg_catalog.now() - count_window;
  delete from public.rate_counts r
   where r.id in (
     select stale.id
       from public.rate_counts stale
      where stale.kind = count_by_hash.kind
        and stale.counted_at <= pg_catalog.now() - count_window
      limit 100
        for update skip locked);
  insert into public.rate_counts (kind, address_hash) values (kind, subject);
end;
$function$;

revoke all on function public.count_by_hash(text, bytea) from public, anon, authenticated, service_role;
comment on function public.count_by_hash(text, bytea) is
  'Counts one web one-off (web_events_account, web_events_address) or one email code sent (email_codes_email, email_codes_address) against a sha256 subject, or refuses it with RD047 too_many_writes (detail: the kind). Nobody may call it from the app or an Edge Function.';


-- Emails and codes -----------------------------------------------------------------------

create function public.clean_email(email text)
 returns text
 language plpgsql
 immutable
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The email trimmed and in lower case. One that can't be an email (no single
-- @, no dot after it, a space or control character inside, or over 254
-- characters) is refused with 23514 invalid_email. Mailboxes are matched in
-- lower case: an address that differs only in case is the same person.
declare
  cleaned constant text := lower(btrim(coalesce(email, '')));
begin
  if pg_catalog.length(cleaned) > 254
     or cleaned !~ '^[^@[:space:][:cntrl:]]+@[^@[:space:][:cntrl:]]+\.[^@[:space:][:cntrl:]]+$'
  then
    raise exception using errcode = '23514', message = 'invalid_email';
  end if;
  return cleaned;
end;
$function$;

revoke all on function public.clean_email(text) from public, anon, authenticated, service_role;
comment on function public.clean_email(text) is
  'An email trimmed and in lower case, or 23514 invalid_email. Used by the email code functions.';

create function public.email_code_send(target_guest uuid, target_account uuid, email text,
                                       address_hash bytea)
 returns text
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Makes the code for a guest row (target_guest) or an account
-- (target_account), whichever is set, to send to email (already clean), and
-- returns it: 6 digits, from random bytes. Before that it counts the send
-- against the email (email_codes_email) and the address's sha256
-- (email_codes_address), so RD047 too_many_writes can refuse it. The
-- target's earlier code goes, and up to 100 of anyone's expired ones. Only
-- the code's sha256 with the row's id is kept, with the email's sha256.
-- Only the database's owner runs it.
declare
  new_id constant uuid := gen_random_uuid();
  made_code constant text := lpad(
    ((('x' || encode(extensions.gen_random_bytes(4), 'hex'))::bit(32)::bigint) % 1000000)::text,
    6, '0');
  minutes integer;
begin
  if (target_guest is null) = (target_account is null) then
    raise exception 'email_code_send needs a guest row or an account';
  end if;

  select (c.value #>> '{}')::integer into minutes
    from public.app_config c where c.key = 'email_code_minutes';
  if minutes is null then
    raise exception 'app_config has no value for email_code_minutes';
  end if;

  perform public.count_by_hash('email_codes_email',
                               pg_catalog.sha256(convert_to(email, 'UTF8')));
  perform public.count_by_hash('email_codes_address', address_hash);

  delete from public.email_codes c
   where c.guest_id = target_guest
      or c.user_id = target_account;
  delete from public.email_codes c
   where c.id in (
     select stale.id
       from public.email_codes stale
      where stale.expires_at <= pg_catalog.now()
      limit 100
        for update skip locked);

  insert into public.email_codes (id, purpose, guest_id, user_id, email_hash, code_hash, expires_at)
  values (
    new_id,
    case when target_guest is not null then 'guest' else 'account' end,
    target_guest,
    target_account,
    pg_catalog.sha256(convert_to(email, 'UTF8')),
    pg_catalog.sha256(convert_to(new_id::text || ':' || made_code, 'UTF8')),
    pg_catalog.now() + pg_catalog.make_interval(mins => minutes));

  return made_code;
end;
$function$;

revoke all on function public.email_code_send(uuid, uuid, text, bytea) from public, anon, authenticated, service_role;
comment on function public.email_code_send(uuid, uuid, text, bytea) is
  'Makes a 6-digit code for a guest row or an account, sent to a clean email, replacing the earlier one, and returns it; counted per email and per address (RD047 too_many_writes). Nobody may call it from the app or an Edge Function.';

create function public.email_code_check(target_guest uuid, target_account uuid, email text,
                                        email_code text)
 returns boolean
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- True when the target's code was sent to email (already clean), is
-- email_code, hasn't expired and has tries left: the code is used up
-- (deleted). False for anything else, the same whatever went wrong; a code
-- that is there but doesn't match, or was sent to another email, counts a
-- try. Its caller returns rather than raises, so the try commits.
-- Only the database's owner runs it.
declare
  found_code public.email_codes;
  tries_max integer;
begin
  select (c.value #>> '{}')::integer into tries_max
    from public.app_config c where c.key = 'email_code_tries_max';
  if tries_max is null then
    raise exception 'app_config has no value for email_code_tries_max';
  end if;

  select * into found_code
    from public.email_codes c
   where c.guest_id = target_guest
      or c.user_id = target_account
     for update;
  if not found
     or found_code.expires_at <= pg_catalog.now()
     or found_code.tries >= tries_max then
    return false;
  end if;

  if found_code.email_hash <> pg_catalog.sha256(convert_to(coalesce(email, ''), 'UTF8'))
     or found_code.code_hash <> pg_catalog.sha256(convert_to(
          found_code.id::text || ':' || coalesce(email_code, ''), 'UTF8')) then
    update public.email_codes c set tries = c.tries + 1 where c.id = found_code.id;
    return false;
  end if;

  delete from public.email_codes c where c.id = found_code.id;
  return true;
end;
$function$;

revoke all on function public.email_code_check(uuid, uuid, text, text) from public, anon, authenticated, service_role;
comment on function public.email_code_check(uuid, uuid, text, text) is
  'True, and the code used up, when a guest row''s or an account''s code was sent to the email, matches, is live and has tries left; false for anything else, a wrong try counted. Nobody may call it from the app or an Edge Function.';


-- Claiming a guest row ---------------------------------------------------------------------

create function public.claim_guest_row(guest_id uuid)
 returns uuid
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Makes one web guest row the caller's (auth.uid(), whom the callers have
-- checked, with their profile held), as claim_guest always has, and returns
-- the event's id; null when the row is gone or already claimed.
--   The caller doesn't reach the event yet: the row gets user_id, its
--   answer and plus-ones move into rsvps (not on a cancelled event) with
--   updated_at the time the guest last answered, so make_round reads when
--   they answered, not when they claimed; the thing the guest held becomes
--   the caller's; the token and the proven email are cleared, and the row's
--   email code goes.
--   The caller already reaches the event (a member, its host, a guest on
--   another row): the guest row is deleted. Their own answer stays; with
--   none, the guest's answer is theirs. The guest's thing becomes theirs
--   when they hold none on the event.
-- Holds the event's row, then the guest row. Only the database's owner runs
-- it: claim_guest, claim_web_answers and claim_web_answers_with_code.
declare
  caller constant uuid := auth.uid();
  target_event uuid;
  event_status text;
  guest public.event_guests;
begin
  select g.event_id into target_event
    from public.event_guests g
   where g.id = claim_guest_row.guest_id;
  if not found then
    return null;
  end if;

  select e.status into event_status
    from public.events e
   where e.id = target_event
     for no key update;

  select * into guest
    from public.event_guests g
   where g.id = claim_guest_row.guest_id
     and g.user_id is null
     for update;
  if not found then
    return null;
  end if;

  if public.can_see_event(target_event) then
    if event_status <> 'cancelled' then
      insert into public.rsvps (event_id, user_id, response, plus_ones, updated_at)
      values (target_event, caller, guest.answer, guest.plus_ones, guest.updated_at)
      on conflict (event_id, user_id) do nothing;
    end if;
    if not exists (
      select 1 from public.slots s
       where s.event_id = target_event
         and s.claimed_by = caller
    ) then
      update public.slots s
         set claimed_by = caller,
             claimed_by_guest = null
       where s.claimed_by_guest = guest.id;
    end if;
    delete from public.event_guests g where g.id = guest.id;
    return target_event;
  end if;

  update public.event_guests g
     set user_id = caller,
         answer = null,
         plus_ones = 0,
         token_hash = null,
         proven_email = null
   where g.id = guest.id;
  delete from public.email_codes c where c.guest_id = guest.id;

  if event_status <> 'cancelled' then
    delete from public.rsvps r
     where r.event_id = target_event
       and r.user_id = caller;
    insert into public.rsvps (event_id, user_id, response, plus_ones, updated_at)
    values (target_event, caller, guest.answer, guest.plus_ones, guest.updated_at);
  end if;

  update public.slots s
     set claimed_by = caller,
         claimed_by_guest = null
   where s.claimed_by_guest = guest.id;

  return target_event;
end;
$function$;

revoke all on function public.claim_guest_row(uuid) from public, anon, authenticated, service_role;
comment on function public.claim_guest_row(uuid) is
  'Moves one web guest row to the caller as claim_guest does (answer, plus-ones, bring-list thing; or a delete when the caller already reaches the event) and returns the event''s id, or null when the row is gone or claimed. Nobody may call it from the app or an Edge Function.';

create or replace function public.claim_guest(link_code text, guest_token text)
 returns uuid
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The app, opened from the guest page (rounds://e/<code>?g=<token>), makes
-- the browser's guest row the caller's. The code is read as join_group
-- reads one (any case, spaces and hyphens ignored); an ended link still
-- names its event, since the token is the proof. Returns the event's id.
--   The token matches a guest row on the link's event: claim_guest_row
--   moves it (Sprint 18 shares that with claim_web_answers).
--   No row matches, and the caller reaches the event: sent again, nothing
--   changes.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD002 no_profile       the caller has no profile row yet
--   RD055 guest_not_found  no link has that code, or no guest row on its
--                          event has that token and the caller doesn't
--                          reach the event: the same error, so a guessed
--                          code learns nothing without a token
-- Holds the caller's profile, then the event's row. All or nothing.
declare
  caller constant uuid := auth.uid();
  normalized constant text :=
    upper(regexp_replace(coalesce(link_code, ''), '[[:space:]-]+', '', 'g'));
  target_event uuid;
  guest_row uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1 from public.profiles p
   where p.id = caller and p.deleted_at is null
     for no key update;
  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  select l.event_id into target_event
    from public.event_links l
   where l.code = normalized;
  if not found then
    raise exception using errcode = 'RD055', message = 'guest_not_found';
  end if;

  select g.id into guest_row
    from public.event_guests g
   where g.event_id = target_event
     and g.token_hash = pg_catalog.sha256(convert_to(coalesce(guest_token, ''), 'UTF8'));

  if guest_row is not null and public.claim_guest_row(guest_row) is not null then
    return target_event;
  end if;

  if public.can_see_event(target_event) then
    return target_event;
  end if;
  raise exception using errcode = 'RD055', message = 'guest_not_found';
end;
$function$;


-- The app's two claims of web answers ------------------------------------------------------

create function public.claim_web_answers()
 returns uuid[]
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- After every sign-in: each web guest row whose proven_email is the
-- caller's account email (confirmed, trimmed and in lower case) becomes the
-- caller's, oldest first, through claim_guest_row. Returns the ids of the
-- events claimed, once each, in that order; empty when there were none or
-- the account has no confirmed email. Sending it again claims nothing new.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD002 no_profile     the caller has no profile row yet: the app tries
--                        again at the next sign-in
-- Holds the caller's profile row. All or nothing.
declare
  caller constant uuid := auth.uid();
  account_email text;
  guest_row uuid;
  claimed_event uuid;
  claimed uuid[] := '{}';
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1 from public.profiles p
   where p.id = caller and p.deleted_at is null
     for no key update;
  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  select lower(btrim(u.email)) into account_email
    from auth.users u
   where u.id = caller
     and u.email_confirmed_at is not null;
  if account_email is null or account_email = '' then
    return claimed;
  end if;

  for guest_row in
    select g.id
      from public.event_guests g
     where g.proven_email = account_email
       and g.user_id is null
     order by g.created_at, g.id
  loop
    claimed_event := public.claim_guest_row(guest_row);
    if claimed_event is not null and not claimed_event = any (claimed) then
      claimed := claimed || claimed_event;
    end if;
  end loop;

  return claimed;
end;
$function$;

revoke all on function public.claim_web_answers() from public, anon, authenticated;
grant execute on function public.claim_web_answers() to authenticated;
comment on function public.claim_web_answers() is
  'After a sign-in: every web guest row whose proven email is the caller''s confirmed account email becomes the caller''s, as claim_guest does. Returns the claimed events'' ids (empty for none). Errors: RD001 not_signed_in, RD002 no_profile.';

create function public.claim_web_answers_with_code(email text, code text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- "Answered an invite on the web?": the caller proves an email with the
-- code account_send_code sent them (the guest function's account_code), and
-- every web guest row whose proven_email is that email becomes theirs, as in
-- claim_web_answers. For someone signed in with another address, such as
-- Apple's Hide My Email.
-- Outcomes, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD002 no_profile           the caller has no profile row yet
--   23514 invalid_email        the email can't be one
--   {"status": "wrong_code"}   no live code for the caller, sent to that
--                              email, with that number and tries left. The
--                              same for every reason; a wrong number counts
--                              a try (email_code_tries_max). Nothing claimed
--   {"status": "claimed", "event_ids": [...]}   the code is used up; the
--                              ids of the events claimed, once each, oldest
--                              row first, and [] when the email has none
-- Holds the caller's profile row. A wrong code returns, so its try commits.
declare
  caller constant uuid := auth.uid();
  cleaned text;
  guest_row uuid;
  claimed_event uuid;
  claimed uuid[] := '{}';
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1 from public.profiles p
   where p.id = caller and p.deleted_at is null
     for no key update;
  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  cleaned := public.clean_email(email);

  if not public.email_code_check(null, caller, cleaned, code) then
    return pg_catalog.jsonb_build_object('status', 'wrong_code');
  end if;

  for guest_row in
    select g.id
      from public.event_guests g
     where g.proven_email = cleaned
       and g.user_id is null
     order by g.created_at, g.id
  loop
    claimed_event := public.claim_guest_row(guest_row);
    if claimed_event is not null and not claimed_event = any (claimed) then
      claimed := claimed || claimed_event;
    end if;
  end loop;

  return pg_catalog.jsonb_build_object(
    'status', 'claimed',
    'event_ids', pg_catalog.to_jsonb(claimed));
end;
$function$;

revoke all on function public.claim_web_answers_with_code(text, text) from public, anon, authenticated;
grant execute on function public.claim_web_answers_with_code(text, text) to authenticated;
comment on function public.claim_web_answers_with_code(text, text) is
  'With the code sent to an email (account_send_code), every web guest row whose proven email is that email becomes the caller''s, as claim_guest does: {status claimed, event_ids}, or {status wrong_code} for a wrong, expired or used code (a try counted). Errors: RD001 not_signed_in, RD002 no_profile, 23514 invalid_email.';


-- The web's code functions, for the service role ---------------------------------------------
-- The guest Edge Function calls these with the service key and emails the
-- code they return, which it never passes back to the browser or the app.

create function public.guest_send_code(code text, guest_token text, email text, address text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- "Keep this for the app": a code for the browser's guest row, to send to
-- email. Outcomes, checked in this order:
--   RD052 too_many_guest_tries  the address is over its miss limit
--                               (guest_address_limit)
--   RD055 guest_not_found       no live link has that code, or no web guest
--                               on its event has that token
--   23514 invalid_email         the email can't be one
--   RD047 too_many_writes       detail email_codes_email or
--                               email_codes_address (count_by_hash)
--   {"status": "sent", "email_code": "<6 digits>", "event_title": ...}
--                               the code to email, and the event's name,
--                               the one thing the email says about it. Any
--                               earlier code for the row stops working
declare
  normalized constant text :=
    upper(regexp_replace(coalesce(code, ''), '[[:space:]-]+', '', 'g'));
  hashed bytea;
  target_event uuid;
  guest_row uuid;
  cleaned text;
  title text;
begin
  hashed := public.guest_address_limit(address, 'guest_misses');

  select l.event_id into target_event
    from public.event_links l
   where l.code = normalized
     and l.ended_at is null;
  if found then
    select g.id into guest_row
      from public.event_guests g
     where g.event_id = target_event
       and g.user_id is null
       and g.token_hash = pg_catalog.sha256(convert_to(coalesce(guest_token, ''), 'UTF8'));
  end if;
  if guest_row is null then
    raise exception using errcode = 'RD055', message = 'guest_not_found';
  end if;

  cleaned := public.clean_email(email);
  select e.title into title from public.events e where e.id = target_event;

  return pg_catalog.jsonb_build_object(
    'status', 'sent',
    'email_code', public.email_code_send(guest_row, null, cleaned, hashed),
    'event_title', title);
end;
$function$;

revoke all on function public.guest_send_code(text, text, text, text) from public, anon, authenticated;
grant execute on function public.guest_send_code(text, text, text, text) to service_role;
comment on function public.guest_send_code(text, text, text, text) is
  'A web guest (link code and guest token) asks for a code to prove an email: {status sent, email_code, event_title} for the guest Edge Function to email. Errors: RD052 too_many_guest_tries, RD055 guest_not_found, 23514 invalid_email, RD047 too_many_writes. Service role only.';

create function public.guest_check_code(code text, guest_token text, email text,
                                        email_code text, address text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The guest types the code. Outcomes, checked in this order:
--   RD052 too_many_guest_tries  the address is over its miss limit
--   RD055 guest_not_found       as guest_send_code
--   23514 invalid_email         the email can't be one
--   {"status": "wrong_code"}    a wrong, expired or used code, one sent to
--                               another email, or no tries left: the same
--                               for each. A wrong number counts a try
--   {"status": "proven"}        the row's proven_email is the email (in
--                               place of any earlier one); the code is used
--                               up. No account is made
declare
  normalized constant text :=
    upper(regexp_replace(coalesce(code, ''), '[[:space:]-]+', '', 'g'));
  target_event uuid;
  guest_row uuid;
  cleaned text;
begin
  perform public.guest_address_limit(address, 'guest_misses');

  select l.event_id into target_event
    from public.event_links l
   where l.code = normalized
     and l.ended_at is null;
  if found then
    select g.id into guest_row
      from public.event_guests g
     where g.event_id = target_event
       and g.user_id is null
       and g.token_hash = pg_catalog.sha256(convert_to(coalesce(guest_token, ''), 'UTF8'))
       for update;
  end if;
  if guest_row is null then
    raise exception using errcode = 'RD055', message = 'guest_not_found';
  end if;

  cleaned := public.clean_email(email);

  if not public.email_code_check(guest_row, null, cleaned, email_code) then
    return pg_catalog.jsonb_build_object('status', 'wrong_code');
  end if;

  update public.event_guests g
     set proven_email = cleaned
   where g.id = guest_row;
  return pg_catalog.jsonb_build_object('status', 'proven');
end;
$function$;

revoke all on function public.guest_check_code(text, text, text, text, text) from public, anon, authenticated;
grant execute on function public.guest_check_code(text, text, text, text, text) to service_role;
comment on function public.guest_check_code(text, text, text, text, text) is
  'A web guest types the code sent to an email: {status proven} and the row''s proven_email set, or {status wrong_code} (a try counted). Errors: RD052 too_many_guest_tries, RD055 guest_not_found, 23514 invalid_email. Service role only.';

create function public.account_send_code(account_id uuid, email text, address text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- "Answered an invite on the web?": a code for a signed-in account, to send
-- to the email the person used on the page. account_id is the caller the
-- guest Edge Function found from their access token. The code is made
-- whether or not any guest row has that email, so an email learns nothing.
-- Outcomes, checked in this order:
--   RD052 too_many_guest_tries  the address is over its miss limit
--   RD001 not_signed_in         no such account
--   23514 invalid_email         the email can't be one
--   RD047 too_many_writes       detail email_codes_email or
--                               email_codes_address
--   {"status": "sent", "email_code": "<6 digits>"}   the code to email. Any
--                               earlier code for the account stops working
declare
  hashed bytea;
begin
  hashed := public.guest_address_limit(address, 'guest_misses');

  if account_id is null or not exists (select 1 from auth.users u where u.id = account_id) then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  return pg_catalog.jsonb_build_object(
    'status', 'sent',
    'email_code', public.email_code_send(null, account_id, public.clean_email(email), hashed));
end;
$function$;

revoke all on function public.account_send_code(uuid, text, text) from public, anon, authenticated;
grant execute on function public.account_send_code(uuid, text, text) to service_role;
comment on function public.account_send_code(uuid, text, text) is
  'A code for a signed-in account to prove an email for claim_web_answers_with_code: {status sent, email_code} for the guest Edge Function to email. Errors: RD052 too_many_guest_tries, RD001 not_signed_in, 23514 invalid_email, RD047 too_many_writes. Service role only.';


-- The website makes a one-off, for the service role -----------------------------------------

create function public.web_create_event(
  host_id uuid,
  host_name text,
  host_birth_month smallint,
  host_birth_day smallint,
  address text,
  event_title text,
  event_starts_at timestamptz,
  event_time_zone text,
  event_place_name text default null,
  event_address text default null,
  event_note text default null,
  bring_list_on boolean default false,
  new_event_id uuid default null)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- roundsapp.net's Create and share the link. The host Edge Function has
-- found host_id from the host's access token and checked Turnstile; address
-- is the browser's network address. The event is made by create_event, as
-- the app makes a one-off (null group, taking guests, its first link), run
-- as the host: auth.uid() is host_id inside it. It has a start time only
-- (event_starts_at; no all-day event), in event_time_zone.
-- new_event_id is the id the page picked, so a send that is retried can't
-- make a second event: the host's own one-off with that id is returned, and
-- nothing is counted.
-- A host with no profile yet (signed up on the web) gets one, as the app's
-- profile step makes it: host_name as their display name and their birthday
-- (host_birth_month, host_birth_day; a profile can't be without one). An
-- existing profile keeps its name and birthday, and those three are ignored.
-- The year of birth is left for the app to ask, as ever.
-- Outcomes, checked in this order:
--   RD052 too_many_guest_tries  the address is over the guest pages' miss
--                               limit (guest_address_limit)
--   RD001 not_signed_in         no such account
--   {"status": "made", ...}     a retry of new_event_id: as below
--   RD002 no_profile            the profile was deleted, or there is none and
--                               host_name is empty
--   23514 check_violation       a new profile's name breaks a display-name
--                               rule, or its birthday is missing or not a
--                               day
--   RD047 too_many_writes       detail web_events_account (the account made
--                               web_events_account_max_count in the window)
--                               or web_events_address
--   RD008, 23514                as create_event: an id in use, a bad field,
--                               no start time, an unknown zone
--   {"status": "made", "event_id": ..., "code": ...}   the event and its
--                               live link code, for <web>/e/<code>
-- All the writes happen, or none do.
declare
  hashed bytea;
  profile_deleted timestamptz;
  made_event uuid;
  live_code text;
  old_claims constant text := current_setting('request.jwt.claims', true);
  old_sub constant text := current_setting('request.jwt.claim.sub', true);
begin
  hashed := public.guest_address_limit(address, 'guest_misses');

  if host_id is null or not exists (select 1 from auth.users u where u.id = host_id) then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if new_event_id is not null then
    select l.code into live_code
      from public.events e
      join public.event_links l on l.event_id = e.id and l.ended_at is null
     where e.id = new_event_id
       and e.creator_id = host_id
       and e.group_id is null;
    if found then
      return pg_catalog.jsonb_build_object(
        'status', 'made', 'event_id', new_event_id, 'code', live_code);
    end if;
  end if;

  select p.deleted_at into profile_deleted
    from public.profiles p
   where p.id = host_id
     for no key update;
  if found then
    if profile_deleted is not null then
      raise exception using errcode = 'RD002', message = 'no_profile';
    end if;
  else
    if regexp_replace(coalesce(host_name, ''), '^\s+|\s+$', '', 'g') = '' then
      raise exception using errcode = 'RD002', message = 'no_profile';
    end if;
    insert into public.profiles (id, display_name, birth_month, birth_day)
    values (host_id, regexp_replace(host_name, '^\s+|\s+$', '', 'g'),
            host_birth_month, host_birth_day);
  end if;

  perform public.count_by_hash('web_events_account',
                               pg_catalog.sha256(convert_to('account:' || host_id::text, 'UTF8')));
  perform public.count_by_hash('web_events_address', hashed);

  -- create_event and event_link read the host from the request's claims.
  perform set_config('request.jwt.claims',
                     pg_catalog.jsonb_build_object('sub', host_id, 'role', 'authenticated')::text,
                     true);
  perform set_config('request.jwt.claim.sub', host_id::text, true);

  made_event := public.create_event(
    event_group_id => null,
    event_title => event_title,
    event_starts_at => event_starts_at,
    event_starts_on => null,
    event_place_name => event_place_name,
    event_address => event_address,
    event_note => event_note,
    secret_santa_on => false,
    new_event_id => new_event_id,
    event_time_zone => event_time_zone,
    bring_list_on => coalesce(web_create_event.bring_list_on, false),
    event_guests_on => true);
  live_code := public.event_link(made_event);

  perform set_config('request.jwt.claims', coalesce(old_claims, ''), true);
  perform set_config('request.jwt.claim.sub', coalesce(old_sub, ''), true);

  return pg_catalog.jsonb_build_object(
    'status', 'made', 'event_id', made_event, 'code', live_code);
end;
$function$;

revoke all on function public.web_create_event(uuid, text, smallint, smallint, text, text, timestamptz, text, text, text, text, boolean, uuid)
  from public, anon, authenticated;
grant execute on function public.web_create_event(uuid, text, smallint, smallint, text, text, timestamptz, text, text, text, text, boolean, uuid)
  to service_role;
comment on function public.web_create_event(uuid, text, smallint, smallint, text, text, timestamptz, text, text, text, text, boolean, uuid) is
  'The website makes a one-off for a signed-in host (create_event as the host: null group, guests on, a start time only), making their profile from host_name and the birthday when they have none, within web_events_account_max_count per account and web_events_address_max_count per address a day. Returns {status made, event_id, code}; a retry of new_event_id returns the same and counts nothing. Errors: RD052 too_many_guest_tries, RD001 not_signed_in, RD002 no_profile, RD047 too_many_writes, RD008 event_id_taken, 23514 a bad field. Service role only: the host Edge Function.';


-- A link preview: the name only, for the service role --------------------------------------

create function public.guest_preview(code text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- What a link preview of <web>/e/<code> may show: the event's name, and
-- nothing else (no date, place, host or guests). Asked by the site's Pages
-- Function from Cloudflare's servers, so there is no visitor's address to
-- count by: unknown and ended codes are counted from every address together
-- (guest_preview_misses), and over guest_preview_misses_max_count in the
-- window no code is looked up at all. Outcomes:
--   {"status": "live", "title": ...}   a live link to an event that isn't
--                                      cancelled or over
--   {"status": "plain"}                anything else: the plain Rounds
--                                      preview. An unknown or ended code
--                                      counts a miss
declare
  normalized constant text :=
    upper(regexp_replace(coalesce(code, ''), '[[:space:]-]+', '', 'g'));
  everyone constant bytea := pg_catalog.sha256(convert_to('guest_preview', 'UTF8'));
  misses_max integer;
  misses_window interval;
  link record;
  ev record;
begin
  select (c.value #>> '{}')::integer into misses_max
    from public.app_config c where c.key = 'guest_preview_misses_max_count';
  select pg_catalog.make_interval(mins => (c.value #>> '{}')::integer) into misses_window
    from public.app_config c where c.key = 'guest_preview_misses_window_minutes';
  if misses_max is null or misses_window is null then
    raise exception 'app_config has no value for the guest preview limit';
  end if;

  if (
    select count(*)
      from public.rate_counts r
     where r.address_hash = everyone
       and r.kind = 'guest_preview_misses'
       and r.counted_at > pg_catalog.now() - misses_window
  ) >= misses_max then
    return pg_catalog.jsonb_build_object('status', 'plain');
  end if;

  select l.event_id, l.ended_at into link
    from public.event_links l
   where l.code = normalized;
  if not found or link.ended_at is not null then
    delete from public.rate_counts r
     where r.id in (
       select stale.id
         from public.rate_counts stale
        where stale.kind = 'guest_preview_misses'
          and stale.counted_at <= pg_catalog.now() - misses_window
        limit 100
          for update skip locked);
    insert into public.rate_counts (kind, address_hash) values ('guest_preview_misses', everyone);
    return pg_catalog.jsonb_build_object('status', 'plain');
  end if;

  select e.title, e.status, e.ends_at into ev
    from public.events e
   where e.id = link.event_id;
  if ev.status = 'cancelled' or ev.ends_at <= pg_catalog.now() then
    return pg_catalog.jsonb_build_object('status', 'plain');
  end if;

  return pg_catalog.jsonb_build_object('status', 'live', 'title', ev.title);
end;
$function$;

revoke all on function public.guest_preview(text) from public, anon, authenticated;
grant execute on function public.guest_preview(text) to service_role;
comment on function public.guest_preview(text) is
  'A link preview of <web>/e/<code>: {status live, title} for a live link to an event that isn''t cancelled or over, else {status plain}. Unknown and ended codes are counted from every address together (guest_preview_misses); over the limit every preview is plain. Service role only: the guest Edge Function.';


-- guest_event: the guest sees the email they proved -----------------------------------------
-- Its text before this migration, with only the guest object changed.

CREATE OR REPLACE FUNCTION public.guest_event(code text, guest_token text, address text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- The guest page. The code is read as join_group reads one: any case,
-- spaces and hyphens ignored. Outcomes, checked in this order:
--   RD052 too_many_guest_tries  the address is over its miss limit
--                               (guest_address_limit). Not a miss
--   {"status": "unknown"}       no link has that code. A miss is recorded
--   {"status": "ended"}         the link was replaced. A miss is recorded
--   {"status": "live", ...}     the link works:
--     event   title, note, starts_at, starts_on, ends_at, time_zone,
--             place_name, address, status (scheduled, polling, cancelled),
--             bring_list_on, host_first_name (the first word of the host's
--             display_name; every first_name here is a first word).
--             Never its id, its group or anything else of the group
--     counts  {going, maybe}: the people with that answer, plus-ones
--             included, members and guests together
--     guest   when guest_token matches a web guest row on the event: {id,
--             name, answer, plus_ones, proven_email (Sprint 18: the email
--             the guest proved for the app, or null; only ever shown to the
--             token's holder)}; else null, and so are people and slots
--     people  who's coming: [{first_name, answer, plus_ones, is_host,
--             is_you}] for each going or maybe, host first, then going
--             before maybe, then by when they answered
--     slots   with the bring list on: [{id, label, claimer_first_name,
--             mine}] by when each was added; else []
-- An unknown or ended code returns a status rather than raising, so the
-- miss it records commits. A miss writes one row; a refusal writes nothing.
declare
  normalized constant text :=
    upper(regexp_replace(coalesce(code, ''), '[[:space:]-]+', '', 'g'));
  hashed bytea;
  link record;
  ev record;
  guest public.event_guests;
  counts jsonb;
  people_list jsonb;
  slot_list jsonb;
begin
  hashed := public.guest_address_limit(address, 'guest_misses');

  select l.event_id, l.ended_at into link
    from public.event_links l
   where l.code = normalized;
  if not found or link.ended_at is not null then
    perform public.guest_count_miss(hashed);
    return pg_catalog.jsonb_build_object(
      'status', case when link.event_id is null then 'unknown' else 'ended' end);
  end if;

  select e.id, e.title, e.note, e.starts_at, e.starts_on, e.ends_at, e.time_zone,
         e.place_name, e.address, e.status, e.bring_list_on, e.creator_id,
         pg_catalog.split_part(p.display_name, ' ', 1) as host_name
    into ev
    from public.events e
    join public.profiles p on p.id = e.creator_id
   where e.id = link.event_id;

  select * into guest
    from public.event_guests g
   where g.event_id = ev.id
     and g.user_id is null
     and g.token_hash = pg_catalog.sha256(convert_to(coalesce(guest_token, ''), 'UTF8'));

  with answers as (
    select r.user_id as person, null::uuid as guest_id,
           pg_catalog.split_part(p.display_name, ' ', 1) as first_name,
           r.response as answer, r.plus_ones, r.user_id = ev.creator_id as is_host,
           r.updated_at as answered_at
      from public.rsvps r
      join public.profiles p on p.id = r.user_id
     where r.event_id = ev.id
       and r.user_id in (select a.person from public.event_audience(ev.id) as a(person))
    union all
    select null, g.id, pg_catalog.split_part(g.name, ' ', 1), g.answer, g.plus_ones, false,
           g.updated_at
      from public.event_guests g
     where g.event_id = ev.id
       and g.user_id is null
  )
  select pg_catalog.jsonb_build_object(
           'going', coalesce(sum(1 + a.plus_ones) filter (where a.answer = 'going'), 0),
           'maybe', coalesce(sum(1 + a.plus_ones) filter (where a.answer = 'maybe'), 0)),
         case when guest.id is null then null
              else coalesce(pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
                     'first_name', a.first_name,
                     'answer', a.answer,
                     'plus_ones', a.plus_ones,
                     'is_host', a.is_host,
                     'is_you', a.guest_id is not distinct from guest.id)
                   order by a.is_host desc, a.answer, a.answered_at,
                            coalesce(a.person, a.guest_id))
                   filter (where a.answer in ('going', 'maybe')), '[]'::jsonb) end
    into counts, people_list
    from answers a;

  if guest.id is not null then
    select coalesce(pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
             'id', s.id,
             'label', s.label,
             'claimer_first_name',
               pg_catalog.split_part(coalesce(cp.display_name, cg.name), ' ', 1),
             'mine', s.claimed_by_guest is not distinct from guest.id)
           order by s.created_at, s.id), '[]'::jsonb)
      into slot_list
      from public.slots s
      left join public.profiles cp on cp.id = s.claimed_by
      left join public.event_guests cg on cg.id = s.claimed_by_guest
     where s.event_id = ev.id
       and ev.bring_list_on;
  end if;

  return pg_catalog.jsonb_build_object(
    'status', 'live',
    'event', pg_catalog.jsonb_build_object(
      'title', ev.title,
      'note', ev.note,
      'starts_at', ev.starts_at,
      'starts_on', ev.starts_on,
      'ends_at', ev.ends_at,
      'time_zone', ev.time_zone,
      'place_name', ev.place_name,
      'address', ev.address,
      'status', ev.status,
      'bring_list_on', ev.bring_list_on,
      'host_first_name', ev.host_name),
    'counts', counts,
    'guest', case when guest.id is null then null
                  else pg_catalog.jsonb_build_object(
                         'id', guest.id,
                         'name', guest.name,
                         'answer', guest.answer,
                         'plus_ones', guest.plus_ones,
                         'proven_email', guest.proven_email) end,
    'people', people_list,
    'slots', slot_list);
end;
$function$;
