-- Write limits: how much one person, one web guest or one event can ask of
-- the database and of people's inboxes before the server says wait.
--
-- Limits, in app_config, each person's in rate_window_minutes (60):
--   rate_event_edits_max_count    30   changes to events they host
--   rate_groups_max_count         10   groups started
--   rate_links_max_count          20   group invites and event links replaced
--   and, with the limits there already: a poll counts as an event (events,
--   20), and an RSVP as an answer (answers, 300)
-- and for the web's guest page:
--   web_guests_per_event_max     200   web guests on one event
--   guest_answer_pushes_max_count 10   answers to one event that push to its
--                                      host in the window; the rest are in
--                                      the bell only
--   email_codes_target_max_count   5   codes an hour for one web guest or one
--   email_codes_all_max_count     30   account, and for everyone together
--
-- Also:
--   known_time_zone(zone)   the time zone check, without reading every zone
--                           file on each app open
--   storage policies        other people's photos can be opened by name but
--                           not listed
--
-- Errors:
--   RD047 too_many_writes   reused, detail the kind: event_edits, groups,
--                           links, email_codes_target or email_codes_all
--   RD080 too_many_guests   guest_answer: a new web guest on an event that
--                           has web_guests_per_event_max
-- The next free code is RD081.
--
-- Signatures, grants and what each function returns are unchanged. Every
-- function here sets search_path to pg_catalog, then pg_temp last, and names
-- every table and function with its schema.


-- app_config -------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('rate_event_edits_max_count', '30'),
  ('rate_groups_max_count', '10'),
  ('rate_links_max_count', '20'),
  ('web_guests_per_event_max', '200'),
  ('guest_answer_pushes_max_count', '10'),
  ('email_codes_target_max_count', '5'),
  ('email_codes_all_max_count', '30');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; crew_chat_keep_days and crew_pushes_min_app_version; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_reactions_max_count, rate_events_max_count, rate_event_edits_max_count, rate_groups_max_count, rate_links_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days; circle_name_max_length; slot_label_max_length and slots_max_per_event; guest_name_max_length, guest_misses_max_count, guest_misses_window_minutes, guest_answers_max_count and guest_answers_window_minutes; web_guests_per_event_max, and guest_answer_pushes_max_count, how many guest answers to one event push to its host in rate_window_minutes; auto_nudge_max_count and auto_nudge_hour; mention_breakthrough_minutes, how long after a mention has broken through someone''s mute or switch, the same sender''s next mentions of them in the same chat don''t push; web_events_account_max_count, web_events_address_max_count and web_events_window_minutes; email_codes_email_max_count, email_codes_address_max_count, email_codes_target_max_count, email_codes_all_max_count, email_codes_window_minutes, email_code_minutes and email_code_tries_max; guest_preview_misses_max_count and guest_preview_misses_window_minutes; birthday_plan_days (how many days ahead a birthday plan opens), birthday_plan_after_days (how many days after the day it stays open), birthday_note_max_length, and birthday_plan_min_app_version (the first app version that opens a birthday plan: its pushes go only to phones at or above it, and the week-ahead birthday push only to people whose latest phone is below it). Readable without signing in.';


-- rate_counts --------------------------------------------------------------------------

alter table public.rate_counts
  drop constraint rate_counts_kind_known,
  drop constraint rate_counts_address_by_kind,
  add constraint rate_counts_kind_known
    check (kind in ('messages', 'reactions', 'answers', 'events', 'event_edits', 'groups',
                    'links', 'expenses', 'devices', 'reports',
                    'join_misses', 'guest_misses', 'guest_answers',
                    'web_events_account', 'web_events_address',
                    'email_codes_email', 'email_codes_address', 'email_codes_target',
                    'email_codes_all', 'guest_preview_misses')),
  add constraint rate_counts_address_by_kind
    check ((kind in ('join_misses', 'guest_misses', 'guest_answers',
                     'web_events_account', 'web_events_address',
                     'email_codes_email', 'email_codes_address', 'email_codes_target',
                     'email_codes_all', 'guest_preview_misses'))
           = (address_hash is not null));

comment on table public.rate_counts is
  'One row per counted write. By user_id: messages, reactions, answers, events, event_edits, groups, links, expenses, devices and reports (check_rate). By a sha256 in address_hash: join_group''s wrong codes (join_misses) and the guest pages'' unknown or ended codes (guest_misses) and answers (guest_answers), of the network address; the web''s one-offs by account (web_events_account, of ''account:'' and the account''s id) and by address (web_events_address); codes sent to an email (email_codes_email, of the email) asked for from an address (email_codes_address), asked for by one web guest or account (email_codes_target, of ''guest:'' or ''account:'' and its id) and all of them together (email_codes_all) (count_by_hash); and link previews of unknown or ended codes from every address together (guest_preview_misses, of ''guest_preview''). Read and written only by check_rate, join_group, count_by_hash and the guest_ functions; nobody reads it through the API. Each counter prunes only its own kinds'' rows older than their window.';


-- check_rate: three more kinds --------------------------------------------------------

create or replace function public.check_rate(kind text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- kind is messages, reactions, answers, events, event_edits, groups, links,
-- expenses, devices or reports. Reads rate_<kind>_max_count and rate_window_minutes from
-- app_config.
-- No signed-in caller: returns and counts nothing (pg_cron, the dashboard).
-- The callers check sign-in themselves first.
-- Outcomes:
--   RD047 too_many_writes  the caller already has rate_<kind>_max_count
--                          counts of this kind in the window. detail is the
--                          kind. The raise rolls back the whole write
--   returns                the write is counted: one row, after the caller's
--                          rows of this kind that left the window, and up to
--                          100 of anyone's, are deleted
-- One caller's counts of one kind take turns on an advisory lock, so the
-- count and the insert can't be split by another of their writes.
declare
  caller constant uuid := auth.uid();
  max_count integer;
  rate_window interval;
begin
  if caller is null then
    return;
  end if;

  if check_rate.kind is null
     or check_rate.kind not in ('messages', 'reactions', 'answers', 'events', 'event_edits',
                                'groups', 'links', 'expenses', 'devices', 'reports')
  then
    raise exception 'check_rate has no limit for kind %', check_rate.kind;
  end if;

  select (c.value #>> '{}')::integer
    into max_count
    from public.app_config c
   where c.key = 'rate_' || check_rate.kind || '_max_count';
  select pg_catalog.make_interval(mins => (c.value #>> '{}')::integer)
    into rate_window
    from public.app_config c
   where c.key = 'rate_window_minutes';
  if max_count is null or rate_window is null then
    raise exception 'app_config has no value for the % rate limit', check_rate.kind;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('check_rate:' || check_rate.kind || ':' || caller::text, 0));

  if (
    select count(*)
      from public.rate_counts r
     where r.user_id = caller
       and r.kind = check_rate.kind
       and r.counted_at > now() - rate_window
  ) >= max_count then
    raise exception using
      errcode = 'RD047',
      message = 'too_many_writes',
      detail = check_rate.kind;
  end if;

  delete from public.rate_counts r
   where r.user_id = caller
     and r.kind = check_rate.kind
     and r.counted_at <= now() - rate_window;
  delete from public.rate_counts r
   where r.id in (
     select stale.id
       from public.rate_counts stale
      where stale.user_id is not null
        and stale.counted_at <= now() - rate_window
      limit 100
        for update skip locked);

  insert into public.rate_counts (kind, user_id) values (check_rate.kind, caller);
end;
$function$;

comment on function public.check_rate(text) is
  'Counts one write of kind (messages, reactions, answers, events, event_edits, groups, links, expenses, devices, reports) by the caller, or refuses it with RD047 too_many_writes (detail: the kind) when they already have rate_<kind>_max_count in the last rate_window_minutes. No caller: counts nothing. Called by send_message, send_group_message, ask_headcount, start_chat_poll, react_to_message, react_to_group_message, answer_headcount, vote_in_chat_poll, headcount_to_event, create_poll, start_group, replace_group_invite, replace_event_link, add_expense, register_device, report_message, report_group_message and check_rate_on_insert; nobody may call it from the app.';


-- event edits and answers from the app ------------------------------------------------

-- As events_check_rate: only a write the app makes itself, through the API or
-- update_event, which runs as the caller. The server's own writes run as
-- their owner and aren't counted.
create trigger events_check_edit_rate
  after update on public.events
  for each row
  when (current_user = 'authenticated')
  execute function public.check_rate_on_insert('event_edits');

create trigger rsvps_check_rate
  after insert or update on public.rsvps
  for each row
  when (current_user = 'authenticated')
  execute function public.check_rate_on_insert('answers');

comment on function public.check_rate_on_insert() is
  'After-write trigger on events (events for a new one, event_edits for a change), rsvps (answers) and reports (reports): counts the row against the writing person''s limit through check_rate, which refuses it with RD047 too_many_writes when over.';


-- groups and links --------------------------------------------------------------------

create or replace function public.start_group(group_name text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Makes a group with the caller as its owner, and returns its id. The
-- caller's other groups are kept (Sprint 16).
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD002 no_profile          the caller has no profile row yet
--   23514 check_violation     the name is empty once trimmed, or longer than
--                             group_name_max_length
--   RD047 too_many_writes     the caller has started rate_groups_max_count
--                             groups in the last rate_window_minutes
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

  perform public.check_rate('groups');

  return new_group_id;
end;
$function$;

create or replace function public.replace_group_invite(group_id uuid)
 RETURNS TABLE(code text, expires_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Any active member can, as any member can invite. Revokes the group's
-- unrevoked invite, live or not, and makes a fresh one good for 7 days.
-- From then on join_group refuses the old code (RD005 invite_code_expired).
-- Returns the new code and when it expires.
-- Errors:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   the caller isn't an active member of the group, or
--                        there is no such group
--   RD047 too_many_writes  the caller has replaced rate_links_max_count
--                        invites and event links in the last
--                        rate_window_minutes
-- Holds the group's row, so it takes turns with group_invite and another
-- replace. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  attempts integer := 0;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(replace_group_invite.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  perform public.check_rate('links');

  perform 1 from public.groups g where g.id = replace_group_invite.group_id for no key update;

  update public.group_invites gi
     set revoked_at = now()
   where gi.group_id = replace_group_invite.group_id
     and gi.revoked_at is null;

  -- A new code that happens to match an old one is drawn again.
  loop
    attempts := attempts + 1;
    if attempts > 10 then
      raise exception 'could not draw an unused invite code';
    end if;

    insert into public.group_invites as gi (group_id, code, created_by, expires_at)
    values (replace_group_invite.group_id, public.new_invite_code(), caller,
            now() + interval '7 days')
    on conflict on constraint group_invites_code_key do nothing
    returning gi.code, gi.expires_at into code, expires_at;

    exit when found;
  end loop;

  return next;
end;
$function$;

create or replace function public.replace_event_link(event_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Ends the event's live link, if any, and returns a new code. The old code
-- answers nothing on the web from now on; guests who already answered keep
-- their rows and tokens.
-- Errors, checked in this order: RD001 not_signed_in, RD007 event_not_found,
-- RD056 not_host, RD057 guests_off, as event_link; then RD047
-- too_many_writes, when the caller has replaced rate_links_max_count invites
-- and event links in the last rate_window_minutes.
-- Holds the event's row while it changes the link. All or nothing.
declare
  caller constant uuid := auth.uid();
  target record;
  new_code text;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.creator_id, e.guests_on
    into target
    from public.events e
   where e.id = replace_event_link.event_id
     for no key update;

  if not found or not public.can_see_event(replace_event_link.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;
  if target.creator_id <> caller then
    raise exception using errcode = 'RD056', message = 'not_host';
  end if;
  if not target.guests_on then
    raise exception using errcode = 'RD057', message = 'guests_off';
  end if;

  perform public.check_rate('links');

  update public.event_links l
     set ended_at = pg_catalog.now()
   where l.event_id = replace_event_link.event_id
     and l.ended_at is null;

  loop
    insert into public.event_links (event_id, code, created_by)
    values (replace_event_link.event_id, public.new_invite_code(), caller)
    on conflict (code) do nothing
    returning code into new_code;
    exit when new_code is not null;
  end loop;
  return new_code;
end;
$function$;


-- time zones --------------------------------------------------------------------------

-- pg_timezone_names reads every zone file each time it is asked (51 ms on
-- average inside register_device on live), and every app open asked it.
create index device_tokens_time_zone_idx on public.device_tokens (time_zone);

create function public.known_time_zone(zone text)
 returns boolean
 language plpgsql
 stable
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- True when zone is a name in pg_timezone_names, spelled exactly. A zone
-- saved on a phone was checked when it was saved, so it answers at once, and
-- a zone Postgres can't use at all is refused without the slow read.
-- Only the database's owner runs it: register_device, create_poll and
-- set_ends_at.
begin
  if zone is null then
    return false;
  end if;
  if exists (select 1 from public.device_tokens d where d.time_zone = zone) then
    return true;
  end if;
  begin
    perform now() at time zone zone;
  exception when invalid_parameter_value then
    return false;
  end;
  return exists (select 1 from pg_catalog.pg_timezone_names z where z.name = zone);
end;
$function$;

revoke all on function public.known_time_zone(text) from public, anon, authenticated, service_role;
comment on function public.known_time_zone(text) is
  'True when the text is a time zone name Postgres knows. Asks the zones already saved on phones before pg_timezone_names, which is slow. Nobody runs it through the API.';


-- register_device, set_ends_at and create_poll ----------------------------------------

create or replace function public.register_device(device_token text, device_platform text, device_time_zone text, device_app_version text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Called whenever the app opens with pushes allowed. Saves the token for
-- the caller with the phone's platform and IANA zone, its app version
-- (chat-2; null from a build that doesn't send one, which is what a 1.5
-- phone's three-argument call saves), and the time. A token someone else
-- registered moves to the caller: a phone that changed hands, or two test
-- people on one phone, pushes only to whoever signed in last.
-- A token that is new, or moves to the caller, is counted (devices); the
-- caller re-registering their own token, as every app open does, isn't.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD002 no_profile       the caller has no profile row yet
--   23514 check_violation  the token is empty, has a space or is too long;
--                          the platform isn't ios or android; the zone isn't
--                          a zone name Postgres knows; the app version isn't
--                          major.minor.patch
--   RD047 too_many_writes  a new token, and the caller has added
--                          rate_devices_max_count in the last
--                          rate_window_minutes (check_rate, Sprint 14.5)
-- Runs as its owner, because the phone has no grant on device_tokens; it
-- writes only the caller's row. One write.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not exists (select 1 from public.profiles p where p.id = caller) then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  if not public.known_time_zone(device_time_zone) then
    raise exception using
      errcode = 'check_violation',
      message = 'time_zone is not a known time zone name',
      table = 'device_tokens',
      column = 'time_zone',
      constraint = 'device_tokens_time_zone_known';
  end if;

  if not exists (
    select 1 from public.device_tokens d
     where d.token = device_token
       and d.user_id = caller
  ) then
    perform public.check_rate('devices');
  end if;

  insert into public.device_tokens as d (token, user_id, platform, time_zone, app_version, updated_at)
  values (device_token, caller, device_platform, device_time_zone, device_app_version, now())
  on conflict (token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        time_zone = excluded.time_zone,
        app_version = excluded.app_version,
        updated_at = excluded.updated_at;
end;
$function$;

create or replace function public.set_ends_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Runs as its owner so it may ask known_time_zone. It reads and writes only
-- the row being saved.
begin
  if new.time_zone is not null
     and (tg_op = 'INSERT' or new.time_zone is distinct from old.time_zone)
     and not public.known_time_zone(new.time_zone)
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
$function$;

create or replace function public.create_poll(target_group_id uuid, poll_event_id uuid, poll_title text, poll_days date[], poll_time time without time zone, poll_time_zone text, poll_place_name text, poll_address text, poll_note text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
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
--   RD047 too_many_writes  the caller has made rate_events_max_count events
--                          and polls in the last rate_window_minutes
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

  if not public.known_time_zone(poll_time_zone) then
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

  perform public.check_rate('events');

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
$function$;


-- guest_answer: a cap on web guests, and on their pushes ------------------------------

create or replace function public.guest_answer(code text, guest_token text, name text, answer text, plus_ones integer, address text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- A guest answers on the web. Outcomes, checked in this order:
--   RD052 too_many_guest_tries    the address is over its miss limit
--   RD053 too_many_guest_answers  the address is over its answer limit.
--                                 Every other call counts one answer
--   {"status": "unknown"|"ended"} as guest_event; a miss is recorded
--   RD015 event_cancelled         the event is cancelled
--   {"status": "over"}            the event has ended (ends_at passed):
--                                 nobody answers a finished event. Not a
--                                 miss; the answer was counted
--   23514 check_violation         the name breaks a display-name rule or is
--                                 longer than guest_name_max_length; the
--                                 answer isn't going, maybe or no;
--                                 plus_ones is over plus_ones_max or below 0
--   RD080 too_many_guests         a new answer, and the event already has
--                                 web_guests_per_event_max web guests
--   {"status": "saved", "guest_id": ..., "token": ...}
--     guest_token matches a web guest row on the event: that row's name,
--     answer and plus-ones change, and token is guest_token. Otherwise a new
--     row is made with a new token (64 hex characters from 32 random bytes;
--     only its sha256 is kept), for the browser to keep.
-- The name is trimmed. plus_ones is 0 unless the answer is going; null is
-- 0. A new row, or a change of answer or plus-ones, tells the host
-- (guest_answered, with actor_name the guest's name), as a push. Past
-- guest_answer_pushes_max_count of them for one event in
-- rate_window_minutes, the row is born pushed: it's in the host's bell, and
-- no push goes out.
declare
  normalized constant text :=
    upper(regexp_replace(coalesce(code, ''), '[[:space:]-]+', '', 'g'));
  hashed bytea;
  link record;
  ev record;
  guest public.event_guests;
  clean_name constant text := regexp_replace(coalesce(name, ''), '^\s+|\s+$', '', 'g');
  clean_plus_ones constant integer :=
    case when answer = 'going' then coalesce(plus_ones, 0) else 0 end;
  token text := guest_token;
  changed boolean := true;
  guests_max integer;
  pushes_max integer;
  pushes_window interval;
begin
  hashed := public.guest_address_limit(address, 'guest_answers');

  select l.id, l.event_id, l.ended_at into link
    from public.event_links l
   where l.code = normalized;
  if not found or link.ended_at is not null then
    perform public.guest_count_miss(hashed);
    return pg_catalog.jsonb_build_object(
      'status', case when link.event_id is null then 'unknown' else 'ended' end);
  end if;

  select e.id, e.status, e.creator_id, e.ends_at into ev
    from public.events e
   where e.id = link.event_id
     for no key update;
  if ev.status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;
  if ev.ends_at <= pg_catalog.now() then
    return pg_catalog.jsonb_build_object('status', 'over');
  end if;

  select * into guest
    from public.event_guests g
   where g.event_id = ev.id
     and g.user_id is null
     and g.token_hash = pg_catalog.sha256(convert_to(coalesce(guest_token, ''), 'UTF8'))
     for update;

  if found then
    changed := guest.answer is distinct from guest_answer.answer
               or guest.plus_ones is distinct from clean_plus_ones;
    update public.event_guests g
       set name = clean_name,
           answer = guest_answer.answer,
           plus_ones = clean_plus_ones
     where g.id = guest.id;
  else
    -- The event's row is held, so two answers can't both take the last place.
    select (c.value #>> '{}')::integer into guests_max
      from public.app_config c where c.key = 'web_guests_per_event_max';
    if guests_max is null then
      raise exception 'app_config has no value for web_guests_per_event_max';
    end if;
    if (
      select count(*)
        from public.event_guests g
       where g.event_id = ev.id
         and g.user_id is null
    ) >= guests_max then
      raise exception using errcode = 'RD080', message = 'too_many_guests';
    end if;

    token := encode(extensions.gen_random_bytes(32), 'hex');
    insert into public.event_guests (event_id, name, answer, plus_ones, token_hash, link_id)
    values (ev.id, clean_name, guest_answer.answer, clean_plus_ones,
            pg_catalog.sha256(convert_to(token, 'UTF8')), link.id)
    returning * into guest;
  end if;

  if changed then
    perform public.notify_people(
      array[ev.creator_id], 'guest_answered', ev.id, null,
      pg_catalog.jsonb_build_object(
        'guest_id', guest.id,
        'actor_name', clean_name,
        'answer', guest_answer.answer,
        'plus_ones', clean_plus_ones));

    select (c.value #>> '{}')::integer into pushes_max
      from public.app_config c where c.key = 'guest_answer_pushes_max_count';
    select pg_catalog.make_interval(mins => (c.value #>> '{}')::integer) into pushes_window
      from public.app_config c where c.key = 'rate_window_minutes';
    if pushes_max is null or pushes_window is null then
      raise exception 'app_config has no value for guest_answer_pushes_max_count or rate_window_minutes';
    end if;
    if (
      select count(*)
        from public.notifications n
       where n.user_id = ev.creator_id
         and n.event_id = ev.id
         and n.kind = 'guest_answered'
         and n.created_at > pg_catalog.now() - pushes_window
    ) > pushes_max then
      update public.notifications n
         set pushed_at = pg_catalog.now()
       where n.user_id = ev.creator_id
         and n.event_id = ev.id
         and n.kind = 'guest_answered'
         and n.data ->> 'guest_id' = guest.id::text
         and n.created_at = pg_catalog.now()
         and n.pushed_at is null;
    end if;
  end if;

  return pg_catalog.jsonb_build_object(
    'status', 'saved',
    'guest_id', guest.id,
    'token', token);
end;
$function$;


-- emailed codes: a cap for each guest or account, and one for all ---------------------

create or replace function public.count_by_hash(kind text, subject bytea)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Counts one write of a kind kept by a sha256 (subject), or refuses it.
-- kind, and its app_config limit and window:
--   web_events_account   web_events_account_max_count, web_events_window_minutes
--   web_events_address   web_events_address_max_count, web_events_window_minutes
--   email_codes_email    email_codes_email_max_count, email_codes_window_minutes
--   email_codes_address  email_codes_address_max_count, email_codes_window_minutes
--   email_codes_target   email_codes_target_max_count, email_codes_window_minutes
--   email_codes_all      email_codes_all_max_count, email_codes_window_minutes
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
  elsif kind in ('email_codes_email', 'email_codes_address',
                 'email_codes_target', 'email_codes_all') then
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

create or replace function public.email_code_send(target_guest uuid, target_account uuid, email text, address_hash bytea)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Makes the code for a guest row (target_guest) or an account
-- (target_account), whichever is set, to send to email (already clean), and
-- returns it: 6 digits, from random bytes. Before that it counts the send
-- against the guest row or account (email_codes_target), the email
-- (email_codes_email), the address's sha256 (email_codes_address) and every
-- code together (email_codes_all), so RD047 too_many_writes can refuse it.
-- The last keeps a flood from using up the mail that sign-in needs. The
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

  perform public.count_by_hash('email_codes_target',
                               pg_catalog.sha256(convert_to(
                                 case when target_guest is not null
                                      then 'guest:' || target_guest::text
                                      else 'account:' || target_account::text end, 'UTF8')));
  perform public.count_by_hash('email_codes_email',
                               pg_catalog.sha256(convert_to(email, 'UTF8')));
  perform public.count_by_hash('email_codes_address', address_hash);
  perform public.count_by_hash('email_codes_all',
                               pg_catalog.sha256(convert_to('email_codes', 'UTF8')));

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

create or replace function public.guest_send_code(code text, guest_token text, email text, address text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- "Keep this for the app": a code for the browser's guest row, to send to
-- email. Outcomes, checked in this order:
--   RD052 too_many_guest_tries  the address is over its miss limit
--                               (guest_address_limit)
--   RD055 guest_not_found       no live link has that code, or no web guest
--                               on its event has that token
--   23514 invalid_email         the email can't be one
--   RD047 too_many_writes       detail email_codes_target,
--                               email_codes_email, email_codes_address or
--                               email_codes_all (count_by_hash)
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

create or replace function public.account_send_code(account_id uuid, email text, address text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- "Answered an invite on the web?": a code for a signed-in account, to send
-- to the email the person used on the page. account_id is the caller the
-- guest Edge Function found from their access token. The code is made
-- whether or not any guest row has that email, so an email learns nothing.
-- Outcomes, checked in this order:
--   RD052 too_many_guest_tries  the address is over its miss limit
--   RD001 not_signed_in         no such account
--   23514 invalid_email         the email can't be one
--   RD047 too_many_writes       detail email_codes_target,
--                               email_codes_email, email_codes_address or
--                               email_codes_all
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


-- photos: read one by its name, never list them ---------------------------------------

-- One read rule served opening a photo and listing the bucket, so a list ran
-- the shared-crew check on every photo there is. Other people's photos now
-- answer only the Storage calls that name their files; the check on the call
-- runs once a query, and first. Your own folder is as before. The names are
-- Storage's (https://supabase.com/docs/guides/storage/security/permissions).
alter policy "People read their own and their crewmates' photos" on storage.objects
  using (bucket_id = 'profile-photos'
         and (public.profile_photo_user_id(name) = (select auth.uid())
              or ((select coalesce(storage.operation(), '') in (
                     'storage.object.sign', 'storage.object.sign_many',
                     'storage.object.get_authenticated',
                     'object.get_authenticated_info', 'object.head_authenticated_info'))
                  and (public.shares_group_with(public.profile_photo_user_id(name))
                       or public.shares_event_with(public.profile_photo_user_id(name))))));

-- An owner's upload and remove read the row too, so those calls stay in.
alter policy "Members read their group's photos" on storage.objects
  using (bucket_id = 'group-photos'
         and (select coalesce(storage.operation(), '') in (
                'storage.object.sign', 'storage.object.sign_many',
                'storage.object.get_authenticated',
                'object.get_authenticated_info', 'object.head_authenticated_info',
                'storage.object.upload', 'storage.object.upload_update',
                'storage.object.delete', 'storage.object.delete_many'))
         and public.is_group_member(public.group_photo_group_id(name)));
