-- Hardening, the database half (Sprint 14.5, approved Dec 5): limits on how
-- often things can be written, a cap on the photos in a folder, a miss
-- limit per network address on join_group, bounded scheduled jobs, and two
-- indexes and a unique rule found by the Dec 5 review.
--
-- Why: the project URL and publishable key are public in the web invite
-- page, so anyone can call the API. Nothing stopped one signed-in account
-- from posting thousands of messages, events, costs, phones or reports, or
-- filling a photo folder, and nothing but the per-account limit stopped a
-- script guessing codes from many accounts at one address.
--
-- Who can do what:
--   rate_counts: nobody, through the API. No privilege, row-level security
--     on, one policy that refuses everything, as invite_preview_misses. Read
--     and written only inside check_rate and join_group, which run as their
--     owner.
--   check_rate: nobody from the app. It runs inside send_message,
--     add_expense, register_device, report_message, and the insert triggers
--     on events and reports. Its execute privilege is revoked from everyone but its owner.
--   check_rate_on_insert, clear_old_cron_runs: trigger and pg_cron only.
--   photo_folder_has_room: called by the storage insert policies, so
--     authenticated may execute it. It answers false for any folder the
--     caller may not add to, so it tells nobody anything about others.
--
-- The write limits, per person, in any rate_window_minutes (60):
--   messages  rate_messages_max_count  (300)  send_message
--   events    rate_events_max_count    (20)   create_event and a direct
--                                             insert, through one
--                                             after-insert trigger on events
--                                             that fires for rows the app
--                                             inserts as authenticated
--   expenses  rate_expenses_max_count  (30)   add_expense
--   devices   rate_devices_max_count   (10)   register_device, when the token
--                                             is new or moves from someone
--                                             else. Re-registering a phone the
--                                             caller already has (every app
--                                             open) isn't counted
--   reports   rate_reports_max_count   (10)   report_message, which calls
--                                             check_rate itself, and a direct
--                                             insert, through the same kind of
--                                             trigger on reports
-- create_event runs as its caller and inserts one event, so the trigger
-- counts it once; create_event isn't changed here. report_message runs as
-- its owner, so the trigger doesn't fire for its insert and nothing is
-- counted twice. An after trigger fires only for a row that was written,
-- and report_message, send_message, add_expense and register_device count
-- nothing on a retry, so a retry isn't counted. Rows written by a server
-- function running as its owner without its own check (create_poll,
-- pg_cron's make_next_repeats) or from the dashboard aren't counted.
--
-- Errors check_rate raises. The app tells outcomes apart by the SQLSTATE
-- (PostgREST returns it as "code"); the message is a stable key. New here:
--   RD047  too_many_writes  the caller has made rate_<kind>_max_count writes
--                           of this kind in the last rate_window_minutes.
--                           detail is the kind: messages, events, expenses,
--                           devices or reports. Nothing is written
-- The next free code is RD048.
--
-- join_group, per network address: invite_code_address_misses_max_count
-- wrong codes (10) from one address in any
-- invite_code_address_misses_window_minutes (60), from any number of
-- accounts, and every code from that address is refused with RD014
-- too_many_code_tries, the right one included, as the per-account limit
-- (invite_code_misses_max_count, still in force) refuses it. The same
-- SQLSTATE, so the app needs no change. The address is read as
-- invite_preview reads it (cf-connecting-ip, else the last x-forwarded-for
-- entry, else x-real-ip) and only its sha256 is kept, in rate_counts with
-- kind join_misses. Unlike invite_preview, a call with none of the three
-- headers isn't counted by address: join_group needs a signed-in caller, the
-- per-account limit still holds, and only a session straight to the
-- database, never the API, lacks them.
--
-- Photos: an insert into profile-photos (<user id>/<file>) or group-photos
-- (<group id>/<file>) is refused when that folder already holds
-- photo_folder_max_count objects (5). The app deletes the old photo after a
-- new one, so a person never comes near it.
--
-- Old rate_counts rows are pruned where they are written: each new count
-- deletes the caller's (or the address's) rows of that kind that have left
-- the window, and up to 100 of anyone's, skipping rows another call holds.
-- One caller's counts of one kind take turns on an advisory lock, so two
-- writes at once can't both slip under the limit.
--
-- Scheduled jobs:
--   clear_old_chats looks only at events that ended (a cancelled poll: was
--     cancelled) in the chat_clear_lookback_days (3) before the chat's clear
--     time, through indexes, instead of every event ever. It runs every 15
--     minutes, so an event never slips past the window unseen.
--   queue_birthday_pushes finds the birthday people through an index on
--     (birth_month, birth_day): the few dates that are 7 days ahead in
--     someone's zone first, then the profiles born on them.
--   clear_old_cron_runs (new, daily) deletes cron.job_run_details rows older
--     than cron_runs_keep_days (7).
--
-- Reports: at most one open member report per reporter and reported person
-- (reports_one_open_per_person, where message_id is null and resolved_at is
-- null). Message reports are left out: report_message already allows one
-- per message, and the reporter's phone hides each reported message by its
-- report, so a second message from the same sender needs its own row. Open
-- duplicates already there are resolved first: the oldest (created_at, then
-- id) stays open, the others get resolved_at now() and resolution
-- 'dismissed'. Nothing is deleted.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema (see the top of
-- 20261128163602_create_crew_and_invites.sql for why).


-- Limits ---------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('rate_messages_max_count', '300'),
  ('rate_events_max_count', '20'),
  ('rate_expenses_max_count', '30'),
  ('rate_devices_max_count', '10'),
  ('rate_reports_max_count', '10'),
  ('rate_window_minutes', '60'),
  ('invite_code_address_misses_max_count', '10'),
  ('invite_code_address_misses_window_minutes', '60'),
  ('photo_folder_max_count', '5'),
  ('chat_clear_lookback_days', '3'),
  ('cron_runs_keep_days', '7');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_events_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days. Readable without signing in.';


-- Table ----------------------------------------------------------------------

-- One row per counted write: who (a user) or where from (a hash of a network
-- address), what kind, and when. Nothing about the write itself.
create table public.rate_counts (
  id bigint generated always as identity primary key,
  kind text not null,
  user_id uuid references auth.users (id) on delete cascade,
  address_hash bytea,
  counted_at timestamptz not null default now(),

  constraint rate_counts_kind_known
    check (kind in ('messages', 'events', 'expenses', 'devices', 'reports', 'join_misses')),
  constraint rate_counts_one_subject
    check ((user_id is null) <> (address_hash is null)),
  constraint rate_counts_address_by_kind
    check ((kind = 'join_misses') = (address_hash is not null)),
  constraint rate_counts_address_hash_sha256
    check (address_hash is null or octet_length(address_hash) = 32)
);

comment on table public.rate_counts is
  'One row per counted write: messages, events, expenses, devices and reports by user_id (check_rate), and join_group''s wrong codes by a sha256 of the network address (join_misses). Read and written only by check_rate and join_group; nobody reads it through the API. Rows older than their window are pruned as new ones are written.';

-- check_rate counts one person's writes of one kind in the window.
create index rate_counts_user_idx
  on public.rate_counts (user_id, kind, counted_at)
  where user_id is not null;

-- join_group counts one address's misses in the window.
create index rate_counts_address_idx
  on public.rate_counts (address_hash, counted_at)
  where address_hash is not null;

-- And both prune anyone's old ones.
create index rate_counts_counted_at_idx
  on public.rate_counts (counted_at);


-- Access rules ---------------------------------------------------------------

alter table public.rate_counts enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back and give none back: only check_rate and join_group
-- touch it.
revoke all on table public.rate_counts from public, anon, authenticated;

create policy "Nobody reads or writes rate counts from the app"
  on public.rate_counts
  for all
  to anon, authenticated
  using (false)
  with check (false);


-- Indexes --------------------------------------------------------------------

-- clear_old_chats: events that ended in a bounded window. The existing
-- events_repeat_ends_at_idx covers repeating events only.
create index events_ends_at_idx on public.events (ends_at);

-- clear_old_chats: a cancelled poll has no ends_at and clears from its
-- cancelled_at. Few rows.
create index events_cancelled_at_no_end_idx
  on public.events (cancelled_at)
  where ends_at is null and cancelled_at is not null;

-- queue_birthday_pushes: the people born on a day.
create index profiles_birth_month_day_idx
  on public.profiles (birth_month, birth_day);

-- The foreign key's index: deleting a profile, and finding a person's
-- invites.
create index group_invites_created_by_idx on public.group_invites (created_by);


-- Reports: one open member report per reporter and person ---------------------

-- Open duplicates already there: the oldest stays open, the rest are
-- dismissed. resolve_report isn't used: it is one report at a time and
-- refuses nothing here, but it isn't needed to set two columns.
update public.reports r
   set resolved_at = now(),
       resolution = 'dismissed'
  from (
    select x.id,
           row_number() over (
             partition by x.reporter_id, x.reported_user_id
             order by x.created_at, x.id) as n
      from public.reports x
     where x.message_id is null
       and x.resolved_at is null
  ) d
 where d.id = r.id
   and d.n > 1;

create unique index reports_one_open_per_person
  on public.reports (reporter_id, reported_user_id)
  where message_id is null and resolved_at is null;


-- Server functions -----------------------------------------------------------

-- check_rate: counts one write of this kind by the caller, or refuses it.
create function public.check_rate(kind text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- kind is messages, events, expenses, devices or reports. Reads
-- rate_<kind>_max_count and rate_window_minutes from app_config.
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
     or check_rate.kind not in ('messages', 'events', 'expenses', 'devices', 'reports')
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
$$;

comment on function public.check_rate(text) is
  'Counts one write of kind (messages, events, expenses, devices, reports) by the caller, or refuses it with RD047 too_many_writes (detail: the kind) when they already have rate_<kind>_max_count in the last rate_window_minutes. No caller: counts nothing. Called by send_message, add_expense, register_device, report_message and check_rate_on_insert; nobody may call it from the app.';

revoke all on function public.check_rate(text) from public, anon, authenticated, service_role;


-- photo_folder_has_room: for the storage insert policies.
create function public.photo_folder_has_room(object_bucket_id text, object_name text)
returns boolean
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- True when the object's folder is one the caller may add to (their own in
-- profile-photos, a group they own in group-photos) and it holds fewer than
-- photo_folder_max_count objects. False for anything else, so it says
-- nothing about a folder that isn't the caller's. Two uploads to one folder
-- take turns on an advisory lock, so they can't both take the last place.
-- Runs as its owner, because the caller may not read every object in the
-- folder (or, in a group they own, may read them only through policies).
declare
  caller constant uuid := auth.uid();
  folder uuid;
  max_count integer;
begin
  if caller is null then
    return false;
  end if;

  if object_bucket_id = 'profile-photos' then
    folder := public.profile_photo_user_id(object_name);
    if folder is distinct from caller then
      return false;
    end if;
  elsif object_bucket_id = 'group-photos' then
    folder := public.group_photo_group_id(object_name);
    if folder is null or not public.is_group_owner(folder) then
      return false;
    end if;
  else
    return false;
  end if;

  select (c.value #>> '{}')::integer
    into max_count
    from public.app_config c
   where c.key = 'photo_folder_max_count';
  if max_count is null then
    raise exception 'app_config has no value for photo_folder_max_count';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('photo_folder:' || object_bucket_id || ':' || folder::text, 0));

  return (
    select count(*)
      from storage.objects o
     where o.bucket_id = object_bucket_id
       and o.name like folder::text || '/%'
  ) < max_count;
end;
$$;

comment on function public.photo_folder_has_room(text, text) is
  'For the storage insert policies: true when the object''s folder is the caller''s own (profile-photos) or a group they own (group-photos) and holds fewer than photo_folder_max_count objects; false otherwise.';

revoke all on function public.photo_folder_has_room(text, text) from public, anon, authenticated;
grant execute on function public.photo_folder_has_room(text, text) to authenticated;


-- send_message: as 20261202003445_create_event_chat.sql made it, and now
-- counted just before the insert, so a retry that returns the first row isn't counted.
create or replace function public.send_message(event_id uuid, client_id uuid, body text)
returns public.event_messages
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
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

  if event_group_id is null or not public.is_group_member(event_group_id) then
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

  select pg_catalog.array_agg(m.user_id)
    into people
    from public.memberships m
   where m.group_id = event_group_id
     and m.left_at is null;

  perform public.notify_people(
    people, 'chat_message', send_message.event_id, caller,
    pg_catalog.jsonb_build_object('message_id', posted.id));

  return posted;
end;
$$;

comment on function public.send_message(uuid, uuid, text) is
  'Posts the caller''s text message, trimmed, in an event''s chat and returns its row; tells the group (chat_message). A retry with the same client_id returns the first row and writes nothing. Errors: RD001 not_signed_in, RD007 event_not_found, RD030 client_id_taken, RD015 event_cancelled, RD047 too_many_writes, 23514 a bad text, 23502 no client_id.';

revoke all on function public.send_message(uuid, uuid, text) from public, anon, authenticated;
grant execute on function public.send_message(uuid, uuid, text) to authenticated;


-- add_expense: as 20261202053619_create_money.sql made it, and now
-- counted just before the insert, so a retry that returns the first row isn't counted.
create or replace function public.add_expense(
  expense_id uuid,
  event_id uuid,
  amount_cents integer,
  note text,
  people uuid[]
)
returns public.expenses
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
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
--   RD007 event_not_found       no such event, or the caller isn't an active
--                               member of its group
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

  if event_group_id is null or not public.is_group_member(event_group_id) then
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
$$;

comment on function public.add_expense(uuid, uuid, integer, text, uuid[]) is
  'Adds a cost the caller paid to an event of their group that has a day, split evenly between people (floor each, the leftover cents on the payer when in; the payer''s share born paid), and tells everyone in but the caller (expense_new). Takes the phone''s id; sending it again returns the same row. Returns the expenses row. Errors: RD001 not_signed_in, RD007 event_not_found, RD032 expense_id_taken, RD015 event_cancelled, RD018 event_polling, 23502 no amount, RD047 too_many_writes, 23514 a bad field or a share under 1 cent, RD035 nobody_to_split_with, RD023 member_not_found.';

revoke all on function public.add_expense(uuid, uuid, integer, text, uuid[])
  from public, anon, authenticated;
grant execute on function public.add_expense(uuid, uuid, integer, text, uuid[]) to authenticated;


-- register_device: as 20261201002555_create_pushes.sql made it, and now
-- counted when the token is new or moves from someone else.
create or replace function public.register_device(
  device_token text,
  device_platform text,
  device_time_zone text
)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Called whenever the app opens with pushes allowed. Saves the token for
-- the caller with the phone's platform and IANA zone, and the time. A token
-- someone else registered moves to the caller: a phone that changed hands,
-- or two test people on one phone, pushes only to whoever signed in last.
-- A token that is new, or moves to the caller, is counted (devices); the
-- caller re-registering their own token, as every app open does, isn't.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD002 no_profile       the caller has no profile row yet
--   23514 check_violation  the token is empty, has a space or is too long;
--                          the platform isn't ios or android; the zone isn't
--                          a zone name Postgres knows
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

  if device_time_zone is null
     or not exists (
       select 1 from pg_catalog.pg_timezone_names z where z.name = device_time_zone)
  then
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

  insert into public.device_tokens as d (token, user_id, platform, time_zone, updated_at)
  values (device_token, caller, device_platform, device_time_zone, now())
  on conflict (token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        time_zone = excluded.time_zone,
        updated_at = excluded.updated_at;
end;
$$;

comment on function public.register_device(text, text, text) is
  'Saves the phone''s FCM token for the caller, with its platform and IANA time zone; a token someone else had moves to the caller. A new or moved token counts against rate_devices_max_count. Errors: RD001 not_signed_in, RD002 no_profile, 23514 a bad token, platform or zone, RD047 too_many_writes.';

revoke all on function public.register_device(text, text, text) from public, anon, authenticated;
grant execute on function public.register_device(text, text, text) to authenticated;


-- report_message: as 20261202003445_create_event_chat.sql made it, and now
-- counted (reports) when the message isn't one the caller already reported.
create or replace function public.report_message(message_id uuid)
returns uuid
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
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
     or not public.is_group_member(target.group_id)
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
$$;

comment on function public.report_message(uuid) is
  'Reports someone else''s text message: a report with the sender, the message''s id and a copy of its text. Returns the report''s id; a second report of the same message returns the first. Errors: RD001 not_signed_in, RD027 message_not_found, RD029 not_reportable, RD047 too_many_writes.';

revoke all on function public.report_message(uuid) from public, anon, authenticated;
grant execute on function public.report_message(uuid) to authenticated;


-- join_group: as 20261129184527_limit_invite_code_guesses.sql made it, and
-- now with a miss limit per network address beside the one per account.
-- Everything else, the order of the checks included, is as it was.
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
--   returns the group's id         joined as 'member'. Someone who left this
--                                  group and comes back gets their row back.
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
  active_group_id uuid;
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
    set role = 'member', joined_at = now(), left_at = null
    where m.left_at is not null;

  return invite.group_id;
end;
$$;

comment on function public.join_group(text) is
  'Joins the caller to the group with this invite code, as a member. Returns null, and records a miss for the caller and their network address, when no invite has that code. Someone already in a group gets it back for one of its own codes, and RD003 already_in_a_group for any other. Errors: RD001 not_signed_in, RD002 no_profile, RD003 already_in_a_group, RD005 invite_code_expired, RD014 too_many_code_tries (the caller or their address is over its miss limit).';

revoke all on function public.join_group(text) from public, anon, authenticated;
grant execute on function public.join_group(text) to authenticated;


-- clear_old_chats: as 20261202003445_create_event_chat.sql made it, but looking only at events whose
-- clear time fell in the last chat_clear_lookback_days, through
-- events_ends_at_idx and events_cancelled_at_no_end_idx.
create or replace function public.clear_old_chats(at timestamptz default now())
returns integer
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- Deletes every message, system lines included, of each event whose
-- ends_at, or for a cancelled poll (no ends_at) its cancelled_at, is
-- chat_keep_days days or more before at: 7 days of 24 hours. A poll still
-- picking its day has neither and keeps its chat. reports keep their copy;
-- their message_id goes null.
-- Only events whose clear time is within chat_clear_lookback_days before at
-- are looked at; older ones were cleared by an earlier run (pg_cron runs it
-- every 15 minutes).
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  keep_days integer;
  lookback_days integer;
  cut timestamptz;
  oldest timestamptz;
  cleared integer;
begin
  select (c.value #>> '{}')::integer
    into keep_days
    from public.app_config c
   where c.key = 'chat_keep_days';

  if keep_days is null then
    raise exception 'app_config has no value for chat_keep_days';
  end if;

  select (c.value #>> '{}')::integer
    into lookback_days
    from public.app_config c
   where c.key = 'chat_clear_lookback_days';

  if lookback_days is null then
    raise exception 'app_config has no value for chat_clear_lookback_days';
  end if;

  cut := clear_old_chats.at - pg_catalog.make_interval(hours => keep_days * 24);
  oldest := cut - pg_catalog.make_interval(hours => lookback_days * 24);

  delete from public.event_messages m
   using public.events e
   where e.id = m.event_id
     and (
       (e.ends_at <= cut and e.ends_at > oldest)
       or (e.ends_at is null
           and e.cancelled_at <= cut and e.cancelled_at > oldest)
     );

  get diagnostics cleared = row_count;
  return cleared;
end;
$$;

comment on function public.clear_old_chats(timestamptz) is
  'Deletes every message of each event whose ends_at (a cancelled poll''s cancelled_at) is chat_keep_days or more days before at (now() by default), looking back no further than chat_clear_lookback_days beyond that. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many messages it deleted.';

revoke all on function public.clear_old_chats(timestamptz)
  from public, anon, authenticated, service_role;


-- queue_birthday_pushes: as 20261203005248_finish_you.sql made it, but finding the birthday
-- people through profiles_birth_month_day_idx.
create or replace function public.queue_birthday_pushes(at timestamptz default now())
returns integer
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- For each active member (the person told): the local time at at in their
-- zone, which is the zone of their most recently registered phone, or UTC
-- with none. When that local time is 09:00 or later, every other active
-- member of their group with birthday_reminders on whose birthday is seven
-- days after that local date gets them a birthday notification, actor the
-- birthday person, data year the birthday's year and days_before 7, unless
-- they already have one for that person and year. A Feb 29 birthday is Feb
-- 28 in a year without a Feb 29, so it is told on Feb 21. Deleted profiles
-- are never told nor told about.
-- The few dates seven days ahead (one or two, three at most across every
-- zone) are found first, then the profiles born on each, by month and day,
-- so the birthday people come from the index, not from every profile.
-- notify_people adds actor_name and checks active membership again.
-- Two runs at once take turns on one lock, so nobody is told twice.
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  made integer;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('queue_birthday_pushes', 0));

  with told as (
    select m.user_id, m.group_id,
           (queue_birthday_pushes.at at time zone coalesce(
              (select d.time_zone
                 from public.device_tokens d
                where d.user_id = m.user_id
                order by d.updated_at desc, d.token
                limit 1),
              'UTC')) as local_time
      from public.memberships m
      join public.profiles p on p.id = m.user_id
     where m.left_at is null
       and p.deleted_at is null
  ),
  ahead as (
    select t.user_id, t.group_id, (t.local_time::date + 7) as birthday
      from told t
     where t.local_time::time >= time '09:00'
  ),
  days as (
    select distinct a.birthday
      from ahead a
  ),
  -- The month and day of a birthday kept on each date: its own, and Feb 29
  -- on a Feb 28 in a year without a Feb 29.
  born_on as (
    select d.birthday,
           pg_catalog.date_part('month', d.birthday)::smallint as birth_month,
           pg_catalog.date_part('day', d.birthday)::smallint as birth_day
      from days d
    union all
    select d.birthday, 2::smallint, 29::smallint
      from days d
     where pg_catalog.date_part('month', d.birthday) = 2
       and pg_catalog.date_part('day', d.birthday) = 28
       -- No Feb 29 that year: the day before Mar 1 is the 28th.
       and pg_catalog.date_part('day',
             pg_catalog.make_date(pg_catalog.date_part('year', d.birthday)::integer, 3, 1)
             - 1) = 28
  ),
  due as (
    select a.user_id as person_told,
           b.user_id as birthday_person,
           pg_catalog.date_part('year', a.birthday)::integer as birthday_year
      from born_on o
      join public.profiles bp
        on bp.birth_month = o.birth_month
       and bp.birth_day = o.birth_day
      join public.memberships b
        on b.user_id = bp.id
       and b.left_at is null
      join ahead a
        on a.group_id = b.group_id
       and a.birthday = o.birthday
       and a.user_id <> b.user_id
     where bp.birthday_reminders
       and bp.deleted_at is null
       and not exists (
         select 1 from public.notifications n
          where n.kind = 'birthday'
            and n.user_id = a.user_id
            and n.actor_id = b.user_id
            and (n.data ->> 'year') = pg_catalog.date_part('year', a.birthday)::integer::text)
  ),
  batches as (
    select d.birthday_person, d.birthday_year,
           pg_catalog.array_agg(d.person_told order by d.person_told) as people
      from due d
     group by d.birthday_person, d.birthday_year
  )
  select coalesce(sum(public.notify_people(
           b.people, 'birthday', null, b.birthday_person,
           pg_catalog.jsonb_build_object('year', b.birthday_year, 'days_before', 7))), 0)::integer
    into made
    from batches b;

  return made;
end;
$$;

comment on function public.queue_birthday_pushes(timestamptz) is
  'Writes a birthday notification, once a year, to every other active member of the group of each person with birthday_reminders on, seven days before their birthday, from 09:00 in the zone of the person told (latest phone''s, else UTC). Feb 29 is counted from Feb 28 in other years. Deleted profiles are skipped. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many notifications it wrote.';

revoke all on function public.queue_birthday_pushes(timestamptz)
  from public, anon, authenticated, service_role;


-- clear_old_cron_runs: pg_cron's log, kept a week. Run by pg_cron (below).
create function public.clear_old_cron_runs(at timestamptz default now())
returns integer
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- Deletes every cron.job_run_details row that ended (or, never ended,
-- started) cron_runs_keep_days days of 24 hours or more before at. pg_cron
-- writes a row for every run of every job, about 300 a day here, and keeps
-- them all. Returns how many rows it deleted.
-- Runs as its caller, which can only be the database's owner (the grants
-- below).
declare
  keep_days integer;
  cleared integer;
begin
  select (c.value #>> '{}')::integer
    into keep_days
    from public.app_config c
   where c.key = 'cron_runs_keep_days';

  if keep_days is null then
    raise exception 'app_config has no value for cron_runs_keep_days';
  end if;

  delete from cron.job_run_details r
   where coalesce(r.end_time, r.start_time)
         <= clear_old_cron_runs.at - pg_catalog.make_interval(hours => keep_days * 24);

  get diagnostics cleared = row_count;
  return cleared;
end;
$$;

comment on function public.clear_old_cron_runs(timestamptz) is
  'Deletes cron.job_run_details rows that ended cron_runs_keep_days or more days before at (now() by default). Run by pg_cron daily; nobody else may run it. Returns how many rows it deleted.';

revoke all on function public.clear_old_cron_runs(timestamptz)
  from public, anon, authenticated, service_role;


-- Trigger functions ----------------------------------------------------------

-- An after-insert trigger on events and reports that counts a row the app
-- inserts against the inserting person's limit (check_rate, kind from the
-- trigger's argument). After, so a row skipped by on conflict do nothing
-- isn't counted. Runs as its owner, because nobody else may run check_rate.
-- Nobody calls it directly; it only runs as a trigger.
create function public.check_rate_on_insert()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
begin
  perform public.check_rate(tg_argv[0]);
  return null;
end;
$$;

comment on function public.check_rate_on_insert() is
  'After-insert trigger on events (events) and reports (reports): counts the row against the inserting person''s limit through check_rate, which refuses it with RD047 too_many_writes when over.';

revoke all on function public.check_rate_on_insert() from public, anon, authenticated;

-- Only for a row the app inserts itself (current_user is authenticated:
-- a direct insert, or create_event, which runs as its caller). A server
-- function that runs as its owner and inserts (report_message) calls
-- check_rate itself, so nothing is counted twice; pg_cron's
-- make_next_repeats and the dashboard aren't counted.
create trigger events_check_rate
  after insert on public.events
  for each row
  when (current_user = 'authenticated')
  execute function public.check_rate_on_insert('events');

create trigger reports_check_rate
  after insert on public.reports
  for each row
  when (current_user = 'authenticated')
  execute function public.check_rate_on_insert('reports');


-- Storage: at most photo_folder_max_count objects per folder -------------------

-- The insert policies, as 20261201060013_finish_crew.sql and 20261203005248_finish_you.sql made them, and now with room in
-- the folder. Replacing and deleting are unchanged.
drop policy "People add their own photo" on storage.objects;

create policy "People add their own photo"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'profile-photos'
    and public.profile_photo_user_id(name) = (select auth.uid())
    and public.photo_folder_has_room(bucket_id, name)
  );

drop policy "Owners add their group's photo" on storage.objects;

create policy "Owners add their group's photo"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'group-photos'
    and public.is_group_owner(public.group_photo_group_id(name))
    and public.photo_folder_has_room(bucket_id, name)
  );


-- Schedule -------------------------------------------------------------------

-- pg_cron runs a job as the role that scheduled it, the database's owner
-- here. Daily at 03:17 UTC, a quiet minute. cron.schedule with a job name
-- replaces a job of that name, so this can run again safely.
select cron.schedule(
  'clear_old_cron_runs',
  '17 3 * * *',
  'select public.clear_old_cron_runs()'
);
