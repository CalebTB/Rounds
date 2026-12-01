-- Pushes and the bell (Sprint 6): device_tokens, notifications,
-- notification_prefs, reminders and nudges, and profiles.inbox_seen_at.
--
-- How a push happens:
--   1. Something happens: an event is made, changed or cancelled, names are
--      drawn, the host nudges someone, or a reminder comes due.
--   2. One internal writer, notify_people, writes a row in notifications for
--      each person who should hear about it: an active member of the
--      event's group, never the person who did it. That row is the bell's
--      list, so the list fills even with pushes turned off on the phone.
--   3. A statement-level trigger on notifications wakes the Edge Function
--      send-push (kick_send_push, through pg_net), which reads the rows
--      with no pushed_at as the service role, sends them through FCM to
--      each of the person's device_tokens, and sets pushed_at. The
--      every-minute pg_cron job wakes it again while any row is unpushed.
--   kick_send_push reads the function's URL and a shared secret from
--   Supabase Vault ('send_push_url', 'send_push_secret'). With either
--   missing it does nothing: the rows still land, and nothing is sent.
--
-- Who is told what (Sprint 6 decisions):
--   event_new        an event is made (create_event, or the next of a repeat
--                    from make_next_repeats): every active member but the host
--   event_changed    a scheduled event's starts_at or starts_on (changed
--                    'time') or place_name or address (changed 'place')
--                    changes: everyone who has replied, any answer, but the
--                    host. A title, note or time_zone edit alone tells
--                    nobody: update_event saves the phone's zone on every
--                    edit, and a zone doesn't move the moment or day anyone
--                    sees. A zone change still rebuilds the reminders
--   event_cancelled  the event is cancelled: everyone who has replied, but
--                    the host
--   santa_drawn      names are drawn: everyone who said "I'm in", but the
--                    host. Never who drew whom
--   rsvp_nudge       the host nudges someone who hasn't replied
--   santa_nudge      the host nudges someone who hasn't answered Secret Santa
--   reminder         a reminder comes due (queue_due_reminders, every minute)
-- Someone who has left the group gets nothing: notify_people and
-- queue_due_reminders both check active membership as they write.
--
-- notifications.data holds snapshots, so a row reads the same later. Exact
-- moments only, never a written-out time; each phone writes the time in its
-- own zone. Every row about an event has:
--   title       the event's title
--   starts_at   the event's moment, ISO 8601 in UTC ("2030-01-16T02:00:00Z"),
--   or starts_on  or its day ("2030-06-20"), whichever the event has
--   time_zone   the event's zone
--   actor_name  the display_name of whoever did it, when someone did
-- event_changed adds changed: ["time"], ["place"] or ["time", "place"].
-- reminder adds lead: "week", "day" or "hours".
--
-- Reminders: one row per person, event and lead time, rebuilt by
-- rebuild_reminders whenever the event's time, zone or status changes, the
-- person's answer turns to or from no, they join or leave the group, or
-- their lead times change. Every active member whose answer isn't no
-- (Going, Maybe and No reply yet) gets them, at the lead times in their
-- notification_prefs (all three until Settings, Sprint 11):
--   an event with a time  7 days, 1 day and 2 hours before, counted on the
--                         clock in the event's zone, so a daylight-saving
--                         change in between doesn't move them an hour
--   a day with no time    week and day only, at 09:00 in the event's zone,
--                         7 days and 1 day before
-- Only reminders still to come are made; a cancelled event has none.
--
-- Who can do what:
--   Signed out (anon): nothing. No privilege on the five tables, and no
--   function to call.
--   Signed in (authenticated):
--     - reads their own device_tokens and notification_prefs rows;
--     - reads their own notifications, reminders and the nudges they sent,
--       for events in a group they are still an active member of. Nobody
--       reads anyone else's;
--     - registers and forgets their phone (register_device, forget_device),
--       reads and moves their bell's seen time (inbox_seen_at,
--       mark_inbox_seen). Nobody reads profiles.inbox_seen_at directly;
--     - as an event's host, while an active member, nudges someone who
--       hasn't answered (send_nudge), once in 24 hours per person, kind and
--       event.
--   Nobody writes the five tables from the phone: there is no insert,
--   update or delete grant. Only the server functions and triggers write.
--   Nobody but the database's owner (pg_cron) runs notify_people,
--   rebuild_reminders, queue_due_reminders or kick_send_push. The service
--   role keeps Supabase's table privileges, for send-push.
--
-- Every policy on a table about an event asks Sprint 1's one helper,
-- public.is_group_member, whether the caller has a row in memberships for
-- the event's group with no left_at.
--
-- Errors the server functions raise. The app tells outcomes apart by the
-- SQLSTATE (PostgREST returns it as "code"); the message is a stable key,
-- never words to show. RD001 to RD015 are listed at the top of the earlier
-- migrations. New here:
--   RD016  nudge_too_soon     this person already had a nudge of this kind
--                             about this event in the last 24 hours
--   RD017  nothing_to_nudge   there is nothing to nudge them about: they have
--                             answered, they aren't an active member of the
--                             group, they are the host, or the event is past
-- Used again here: RD001 not_signed_in, RD002 no_profile (register_device,
-- mark_inbox_seen), RD007 event_not_found, RD009 already_drawn, RD012
-- secret_santa_off, RD015 event_cancelled (send_nudge).
--   23514  check_violation    a device token that is empty, has a space or
--                             is too long, a platform that isn't ios or
--                             android, a time zone that isn't an IANA name,
--                             or a nudge kind that isn't rsvp or santa
-- The next free code is RD018.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema, as Sprint 1's do (see the
-- top of 20261128163602_create_crew_and_invites.sql for why).


-- Extensions -----------------------------------------------------------------

-- pg_net posts to send-push. Its functions live in the net schema whatever
-- the extension's own schema is; extensions keeps it out of public.
create extension if not exists pg_net with schema extensions;


-- profiles: the bell's seen time ---------------------------------------------

alter table public.profiles add column inbox_seen_at timestamptz;

comment on table public.profiles is
  'One row per auth user: first name and birthday. A person reads their own row and those of people who share an active group with them. Nobody reads birth_year or inbox_seen_at directly.';
comment on column public.profiles.inbox_seen_at is
  'When the person last opened Notifications: rows created after it are New, the rest Earlier. No select grant; read with inbox_seen_at() and moved with mark_inbox_seen().';


-- Tables ---------------------------------------------------------------------

create table public.device_tokens (
  token text primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  platform text not null,
  time_zone text not null,
  updated_at timestamptz not null default now(),

  constraint device_tokens_token_sane
    check (token ~ '^\S+$' and char_length(token) <= 4096),
  constraint device_tokens_platform_known check (platform in ('ios', 'android'))
);

comment on table public.device_tokens is
  'One row per phone that can get pushes: its FCM token, whose it is, and the phone''s time zone. Read by its owner. Written only by register_device and forget_device; read by send-push as the service role.';
comment on column public.device_tokens.token is
  'The FCM registration token. One phone, one row: a token registered by someone else moves to them.';
comment on column public.device_tokens.platform is
  'ios or android.';
comment on column public.device_tokens.time_zone is
  'The phone''s IANA zone name, refreshed whenever the app opens, so a time written in a push matches the phone it lands on. Checked against pg_timezone_names by register_device.';
comment on column public.device_tokens.updated_at is
  'When the phone last registered.';

create index device_tokens_user_id_idx on public.device_tokens (user_id);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null,
  event_id uuid references public.events (id) on delete cascade,
  actor_id uuid references public.profiles (id) on delete set null,
  data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  pushed_at timestamptz,

  constraint notifications_kind_known check (kind in (
    'event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge', 'santa_nudge',
    'santa_drawn', 'reminder')),
  constraint notifications_data_object check (jsonb_typeof(data) = 'object')
);

comment on table public.notifications is
  'The list behind the bell: one row per thing a person is told. Written only by notify_people, before any push is sent, so the list fills even with pushes off. Read by its owner while an active member of the event''s group. pushed_at is set by send-push.';
comment on column public.notifications.kind is
  'event_new, event_changed, event_cancelled, rsvp_nudge, santa_nudge, santa_drawn or reminder.';
comment on column public.notifications.event_id is
  'The event it is about. Tapping the row or the push opens it.';
comment on column public.notifications.actor_id is
  'Who did it: the host for an event, a nudge or a draw. Null for a reminder.';
comment on column public.notifications.data is
  'Snapshots, so the row reads the same later: title, starts_at (UTC ISO 8601) or starts_on, time_zone, actor_name; changed (time, place) for event_changed; lead (week, day, hours) for reminder. Exact moments, never written-out times.';
comment on column public.notifications.created_at is
  'When it was written. After profiles.inbox_seen_at is New.';
comment on column public.notifications.pushed_at is
  'When send-push sent it. Null: not sent yet.';

create index notifications_user_id_created_at_idx
  on public.notifications (user_id, created_at desc);
create index notifications_unpushed_idx
  on public.notifications (created_at)
  where pushed_at is null;
create index notifications_event_id_idx on public.notifications (event_id);
create index notifications_actor_id_idx on public.notifications (actor_id);

create table public.notification_prefs (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  event_reminders boolean not null default true,
  rsvp_nudges boolean not null default true,
  chat_messages boolean not null default true,
  balance_reminders boolean not null default true,
  lead_times text[] not null default '{week,day,hours}',

  -- Containment treats a null element as unequal to everything, so a null
  -- in the list fails this too.
  constraint notification_prefs_lead_times_known
    check (lead_times <@ array['week', 'day', 'hours']::text[])
);

comment on table public.notification_prefs is
  'One row per profile, made with it: the person''s notification switches and reminder lead times. All on by default. Read by its owner; not changed from the app until Settings (Sprint 11).';
comment on column public.notification_prefs.event_reminders is
  'Event reminders on. Settings (Sprint 11) uses it.';
comment on column public.notification_prefs.rsvp_nudges is
  'RSVP nudges on. Settings (Sprint 11) uses it.';
comment on column public.notification_prefs.chat_messages is
  'Chat message pushes on. Settings (Sprint 11) uses it.';
comment on column public.notification_prefs.balance_reminders is
  'Balance reminders on. Settings (Sprint 11) uses it.';
comment on column public.notification_prefs.lead_times is
  'Which reminders the person gets: any of week (7 days), day (1 day) and hours (2 hours) before. A change rebuilds their reminders.';

create table public.reminders (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  send_at timestamptz not null,
  kind text not null,
  sent_at timestamptz,

  constraint reminders_kind_known check (kind in ('week', 'day', 'hours')),
  constraint reminders_one_per_lead unique (event_id, user_id, kind)
);

comment on table public.reminders is
  'One row per person, event and lead time. Written only by rebuild_reminders, which runs when the event''s time, zone or status, the person''s answer, membership or lead times change. Turned into notifications by queue_due_reminders. Read by its owner while an active member of the event''s group.';
comment on column public.reminders.send_at is
  'When it is due: 7 days, 1 day or 2 hours before the event on the clock in its zone; for a day with no time, 09:00 in its zone 7 days or 1 day before.';
comment on column public.reminders.kind is
  'week, day or hours: which lead time it is.';
comment on column public.reminders.sent_at is
  'When queue_due_reminders handled it, whether or not anyone was told.';

create index reminders_due_idx on public.reminders (send_at) where sent_at is null;
create index reminders_user_id_idx on public.reminders (user_id);

create table public.nudges (
  id uuid primary key default gen_random_uuid(),
  -- No action on delete, as for events.creator_id: deleting an account
  -- keeps the profile row (data model).
  from_user uuid not null references public.profiles (id),
  to_user uuid not null references public.profiles (id),
  kind text not null,
  event_id uuid references public.events (id) on delete cascade,
  sent_at timestamptz not null default now(),

  -- santa is new beyond the data model: Secret Santa host setup's Nudge.
  constraint nudges_kind_known check (kind in ('balance', 'rsvp', 'poll', 'santa'))
);

comment on table public.nudges is
  'One row per nudge sent. At most one per person, kind and event in 24 hours; send_nudge refuses a second. Read by its sender while an active member of the event''s group, so the guest list can show Nudged. Written only by send_nudge.';
comment on column public.nudges.kind is
  'balance, rsvp, poll or santa. rsvp (the guest list) and santa (Secret Santa host setup) from Sprint 6; the others come with their sprints.';
comment on column public.nudges.sent_at is
  'When it was sent. The 24-hour rule counts from here.';

create index nudges_recent_idx on public.nudges (event_id, to_user, kind, sent_at desc);
create index nudges_from_user_idx on public.nudges (from_user);
create index nudges_to_user_idx on public.nudges (to_user);


-- Access rules ---------------------------------------------------------------

alter table public.device_tokens enable row level security;
alter table public.notifications enable row level security;
alter table public.notification_prefs enable row level security;
alter table public.reminders enable row level security;
alter table public.nudges enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back, then give back reading only. Every write goes through
-- a server function or a trigger.
revoke all on table
  public.device_tokens, public.notifications, public.notification_prefs,
  public.reminders, public.nudges
  from public, anon, authenticated;

grant select on table
  public.device_tokens, public.notifications, public.notification_prefs,
  public.reminders, public.nudges
  to authenticated;

-- device_tokens and notification_prefs belong to a person, not a group.
create policy "People read their own phones"
  on public.device_tokens
  for select
  to authenticated
  using (user_id = (select auth.uid()));

create policy "People read their own notification settings"
  on public.notification_prefs
  for select
  to authenticated
  using (user_id = (select auth.uid()));

-- A row with no event (a kind from a later sprint) reads for its owner alone.
create policy "People read their own notifications"
  on public.notifications
  for select
  to authenticated
  using (
    user_id = (select auth.uid())
    and (
      event_id is null
      or exists (
        select 1
          from public.events e
         where e.id = notifications.event_id
           and public.is_group_member(e.group_id)
      )
    )
  );

create policy "People read their own reminders"
  on public.reminders
  for select
  to authenticated
  using (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = reminders.event_id
         and public.is_group_member(e.group_id)
    )
  );

create policy "Senders read the nudges they sent"
  on public.nudges
  for select
  to authenticated
  using (
    from_user = (select auth.uid())
    and (
      event_id is null
      or exists (
        select 1
          from public.events e
         where e.id = nudges.event_id
           and public.is_group_member(e.group_id)
      )
    )
  );


-- Internal functions ---------------------------------------------------------

-- notify_people: the one writer of notifications. Every push starts here.
create function public.notify_people(
  recipients uuid[],
  kind text,
  event_id uuid,
  actor_id uuid,
  data jsonb
)
returns integer
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Writes one notifications row for each recipient who is an active member
-- of the event's group at this moment, never the actor, never twice. With
-- no event, a recipient needs an active membership in some group. data is
-- the kind's own fields; the event's title, starts_at or starts_on and
-- time_zone and the actor's name are added from the rows as they are now,
-- so the bell reads the same later. An event that doesn't exist writes
-- nothing. Returns how many rows it wrote; the insert wakes send-push
-- (wake_send_push).
-- Only the database's owner runs it: the triggers and functions below.
declare
  event_group_id uuid;
  snapshot jsonb := '{}'::jsonb;
  written integer;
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

  insert into public.notifications (user_id, kind, event_id, actor_id, data)
  select r.person,
         notify_people.kind,
         notify_people.event_id,
         notify_people.actor_id,
         snapshot || coalesce(notify_people.data, '{}'::jsonb)
    from (select distinct u.person
            from pg_catalog.unnest(notify_people.recipients) as u(person)) r
   where r.person is not null
     and r.person is distinct from notify_people.actor_id
     and exists (
       select 1
         from public.memberships m
        where m.user_id = r.person
          and m.left_at is null
          and (event_group_id is null or m.group_id = event_group_id));

  get diagnostics written = row_count;
  return written;
end;
$$;

comment on function public.notify_people(uuid[], text, uuid, uuid, jsonb) is
  'The one writer of notifications: a row per recipient who is an active member of the event''s group, never the actor, with the event''s and actor''s snapshot added to data. Returns how many it wrote. Internal: only the database''s owner runs it.';

revoke all on function public.notify_people(uuid[], text, uuid, uuid, jsonb)
  from public, anon, authenticated, service_role;

-- kick_send_push: wakes the Edge Function send-push.
create function public.kick_send_push()
returns boolean
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- Posts an empty JSON body to the URL in the Vault secret send_push_url,
-- with the Vault secret send_push_secret in the x-send-push-secret header.
-- pg_net sends it after the transaction commits, and never if it rolls
-- back. Once per transaction: a second call in the same one returns true
-- and posts nothing more, since one wake sends every unpushed row.
-- Returns false and does nothing when either secret is missing or empty
-- (the state locally and on live until send-push is deployed), true when a
-- wake is queued.
-- Runs as its caller, which can only be the database's owner.
declare
  push_url text;
  push_secret text;
begin
  select s.decrypted_secret into push_url
    from vault.decrypted_secrets s
   where s.name = 'send_push_url';
  select s.decrypted_secret into push_secret
    from vault.decrypted_secrets s
   where s.name = 'send_push_secret';

  if coalesce(push_url, '') = '' or coalesce(push_secret, '') = '' then
    return false;
  end if;

  if pg_catalog.current_setting('rounds.send_push_kicked', true) = 'on' then
    return true;
  end if;

  perform net.http_post(
    url := push_url,
    body := '{}'::jsonb,
    headers := pg_catalog.jsonb_build_object(
      'Content-Type', 'application/json',
      'x-send-push-secret', push_secret),
    timeout_milliseconds := 5000);

  perform pg_catalog.set_config('rounds.send_push_kicked', 'on', true);
  return true;
end;
$$;

comment on function public.kick_send_push() is
  'Wakes send-push through pg_net, with the URL and shared secret from the Vault secrets send_push_url and send_push_secret; once per transaction. Returns false and does nothing when either is missing. Internal: only the database''s owner runs it.';

revoke all on function public.kick_send_push()
  from public, anon, authenticated, service_role;

-- rebuild_reminders: remakes an event's reminders, for everyone or for one
-- person.
create function public.rebuild_reminders(target_event_id uuid, target_user_id uuid default null)
returns integer
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- Deletes the event's reminders (one person's, when target_user_id is
-- given), sent or not, then makes one for each active member of the
-- event's group (or that person) whose answer isn't no, at each lead time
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
    join public.memberships m
      on m.group_id = e.group_id
     and m.left_at is null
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
$$;

comment on function public.rebuild_reminders(uuid, uuid) is
  'Deletes and remakes an event''s reminders, for everyone or one person: each active member whose answer isn''t no, at their lead times, on a scheduled event, only those still to come. Returns how many it made. Internal: only the database''s owner runs it.';

revoke all on function public.rebuild_reminders(uuid, uuid)
  from public, anon, authenticated, service_role;


-- Trigger functions ----------------------------------------------------------

-- An after-insert trigger on profiles that makes the person's
-- notification_prefs row, all on. Runs as its owner, because the phone has
-- no grant on notification_prefs.
-- Nobody calls it directly; it only runs as a trigger.
create function public.make_notification_prefs()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
begin
  insert into public.notification_prefs (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return null;
end;
$$;

revoke all on function public.make_notification_prefs() from public, anon, authenticated;

-- An after-insert-or-update trigger on events that remakes all its
-- reminders: when it is made, and when its time, day, zone or status
-- changes. Runs as its owner, because create_event and update_event run as
-- the caller, who has no grant on reminders.
-- Nobody calls it directly; it only runs as a trigger.
create function public.reminders_follow_event()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
begin
  perform public.rebuild_reminders(new.id, null);
  return null;
end;
$$;

revoke all on function public.reminders_follow_event() from public, anon, authenticated;

-- An after-insert-update-or-delete trigger on rsvps that remakes the
-- person's reminders for the event when their answer turns to or from no.
-- Going, maybe and no reply yet all get reminders, so nothing else changes
-- them. Runs as its owner.
-- Nobody calls it directly; it only runs as a trigger.
create function public.reminders_follow_rsvp()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
begin
  if tg_op = 'DELETE' then
    if old.response = 'no' then
      perform public.rebuild_reminders(old.event_id, old.user_id);
    end if;
  elsif tg_op = 'INSERT' then
    if new.response = 'no' then
      perform public.rebuild_reminders(new.event_id, new.user_id);
    end if;
  elsif (old.response = 'no') <> (new.response = 'no') then
    perform public.rebuild_reminders(new.event_id, new.user_id);
  end if;
  return null;
end;
$$;

revoke all on function public.reminders_follow_rsvp() from public, anon, authenticated;

-- An after trigger on memberships (joining, coming back, leaving) and on
-- notification_prefs (lead times) that remakes the person's reminders for
-- every scheduled event that hasn't ended in any group they have been in.
-- Someone who left gets none; someone who joined gets them for what is
-- coming up. Runs as its owner, because join_group's write doesn't reach
-- reminders otherwise.
-- Nobody calls it directly; it only runs as a trigger.
create function public.reminders_follow_person()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
declare
  upcoming record;
begin
  for upcoming in
    select e.id
      from public.events e
     where e.group_id in (
             select m.group_id from public.memberships m where m.user_id = new.user_id)
       and e.status = 'scheduled'
       and e.ends_at > now()
     order by e.id
  loop
    perform public.rebuild_reminders(upcoming.id, new.user_id);
  end loop;
  return null;
end;
$$;

revoke all on function public.reminders_follow_person() from public, anon, authenticated;

-- An after-insert-or-update trigger on events that tells people:
--   made, scheduled:              event_new, to every active member
--   scheduled to cancelled:       event_cancelled, to everyone who replied
--   scheduled, time or place moved: event_changed, to everyone who replied,
--                                 with changed: time (starts_at or
--                                 starts_on), place (place_name or address)
-- never to the host, who did it. A title, note or zone edit alone tells
-- nobody.
-- Runs as its owner, because the caller has no grant on notifications.
-- Nobody calls it directly; it only runs as a trigger.
create function public.tell_about_event()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
declare
  people uuid[];
  changed text[] := '{}';
begin
  if tg_op = 'INSERT' then
    if new.status = 'scheduled' then
      select pg_catalog.array_agg(m.user_id)
        into people
        from public.memberships m
       where m.group_id = new.group_id
         and m.left_at is null;
      perform public.notify_people(people, 'event_new', new.id, new.creator_id, '{}'::jsonb);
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
$$;

revoke all on function public.tell_about_event() from public, anon, authenticated;

-- An after-update trigger on secret_santa, when drawn_at is first set (only
-- draw_secret_santa sets it, in the same transaction as the pairs): tells
-- everyone who said "I'm in" that names are drawn, but the host. Never who
-- drew whom: the row carries only the event's snapshot. A draw that fails
-- rolls this back with it. Runs as its owner.
-- Nobody calls it directly; it only runs as a trigger.
create function public.tell_names_drawn()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
declare
  people uuid[];
  host uuid;
begin
  select e.creator_id into host
    from public.events e
   where e.id = new.event_id;

  select pg_catalog.array_agg(p.user_id)
    into people
    from public.ss_participants p
   where p.event_id = new.event_id
     and p.joined;

  perform public.notify_people(people, 'santa_drawn', new.event_id, host, '{}'::jsonb);
  return null;
end;
$$;

revoke all on function public.tell_names_drawn() from public, anon, authenticated;

-- An after-insert statement trigger on notifications that wakes send-push.
-- Runs as its owner, so it can run kick_send_push whoever inserted.
-- Nobody calls it directly; it only runs as a trigger.
create function public.wake_send_push()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
begin
  perform public.kick_send_push();
  return null;
end;
$$;

revoke all on function public.wake_send_push() from public, anon, authenticated;


-- Triggers -------------------------------------------------------------------

create trigger profiles_make_notification_prefs
  after insert on public.profiles
  for each row
  execute function public.make_notification_prefs();

create trigger events_reminders_made
  after insert on public.events
  for each row
  execute function public.reminders_follow_event();

create trigger events_reminders_moved
  after update of starts_at, starts_on, time_zone, status on public.events
  for each row
  when (old.starts_at is distinct from new.starts_at
        or old.starts_on is distinct from new.starts_on
        or old.time_zone is distinct from new.time_zone
        or old.status is distinct from new.status)
  execute function public.reminders_follow_event();

create trigger events_tell_people
  after insert or update of starts_at, starts_on, time_zone, place_name, address, status
  on public.events
  for each row
  execute function public.tell_about_event();

create trigger rsvps_reminders_follow
  after insert or update of response or delete on public.rsvps
  for each row
  execute function public.reminders_follow_rsvp();

create trigger memberships_reminders_joined
  after insert on public.memberships
  for each row
  execute function public.reminders_follow_person();

create trigger memberships_reminders_moved
  after update of left_at on public.memberships
  for each row
  when (old.left_at is distinct from new.left_at)
  execute function public.reminders_follow_person();

create trigger notification_prefs_reminders_moved
  after update of lead_times on public.notification_prefs
  for each row
  when (old.lead_times is distinct from new.lead_times)
  execute function public.reminders_follow_person();

create trigger secret_santa_tell_drawn
  after update of drawn_at on public.secret_santa
  for each row
  when (old.drawn_at is null and new.drawn_at is not null)
  execute function public.tell_names_drawn();

create trigger notifications_wake_send_push
  after insert on public.notifications
  for each statement
  execute function public.wake_send_push();


-- Backfill -------------------------------------------------------------------

-- Everyone already here gets their settings, all on.
insert into public.notification_prefs (user_id)
select p.id from public.profiles p
on conflict (user_id) do nothing;

-- Every scheduled event still to come gets its reminders.
do $$
declare
  upcoming record;
begin
  for upcoming in
    select e.id from public.events e
     where e.status = 'scheduled' and e.ends_at > now()
     order by e.id
  loop
    perform public.rebuild_reminders(upcoming.id, null);
  end loop;
end;
$$;


-- Server functions -----------------------------------------------------------

-- register_device: the phone registers for pushes, with its zone.
create function public.register_device(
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
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD002 no_profile       the caller has no profile row yet
--   23514 check_violation  the token is empty, has a space or is too long;
--                          the platform isn't ios or android; the zone isn't
--                          a zone name Postgres knows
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
  'Saves the phone''s FCM token for the caller, with its platform and IANA time zone; a token someone else had moves to the caller. Errors: RD001 not_signed_in, RD002 no_profile, 23514 a bad token, platform or zone.';

revoke all on function public.register_device(text, text, text) from public, anon, authenticated;
grant execute on function public.register_device(text, text, text) to authenticated;

-- forget_device: the phone signs out and stops getting the caller's pushes.
create function public.forget_device(device_token text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Deletes the caller's own row for this token. A token that isn't theirs,
-- or isn't there, changes nothing and succeeds.
-- Errors:
--   RD001 not_signed_in  no signed-in caller
-- Runs as its owner, because the phone has no grant on device_tokens.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  delete from public.device_tokens d
   where d.token = forget_device.device_token
     and d.user_id = caller;
end;
$$;

comment on function public.forget_device(text) is
  'Deletes the caller''s own row for this FCM token, on sign-out. Anyone else''s, or none, changes nothing. Errors: RD001 not_signed_in.';

revoke all on function public.forget_device(text) from public, anon, authenticated;
grant execute on function public.forget_device(text) to authenticated;

-- inbox_seen_at: when the caller last opened Notifications.
create function public.inbox_seen_at()
returns timestamptz
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Null when they never have, or have no profile. Drives the bell's red
-- dot: a notification created after it is new.
-- Errors:
--   RD001 not_signed_in  no signed-in caller
-- Runs as its owner, because nobody has a select grant on the column.
declare
  caller constant uuid := auth.uid();
  seen timestamptz;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select p.inbox_seen_at into seen
    from public.profiles p
   where p.id = caller;
  return seen;
end;
$$;

comment on function public.inbox_seen_at() is
  'When the caller last opened Notifications; null if never. Errors: RD001 not_signed_in.';

revoke all on function public.inbox_seen_at() from public, anon, authenticated;
grant execute on function public.inbox_seen_at() to authenticated;

-- mark_inbox_seen: the caller opens Notifications.
create function public.mark_inbox_seen()
returns timestamptz
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Sets the caller's inbox_seen_at to now and returns the value it had
-- before, so the list that is opening still splits New from Earlier by it,
-- while the dot clears. Two opens at once take turns on the profile row.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD002 no_profile     the caller has no profile row yet
-- Runs as its owner, because nobody has a grant on the column. One write.
declare
  caller constant uuid := auth.uid();
  previous timestamptz;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select p.inbox_seen_at into previous
    from public.profiles p
   where p.id = caller
     for no key update;

  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  update public.profiles p
     set inbox_seen_at = now()
   where p.id = caller;

  return previous;
end;
$$;

comment on function public.mark_inbox_seen() is
  'Sets the caller''s inbox_seen_at to now and returns the value before, which splits the opening list into New and Earlier. Errors: RD001 not_signed_in, RD002 no_profile.';

revoke all on function public.mark_inbox_seen() from public, anon, authenticated;
grant execute on function public.mark_inbox_seen() to authenticated;

-- send_nudge: the host nudges someone who hasn't answered.
create function public.send_nudge(nudge_event_id uuid, nudge_to uuid, nudge_kind text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- nudge_kind:
--   rsvp   the guest list's Nudge: nudge_to has no reply to the event
--   santa  Secret Santa host setup's Nudge: nudge_to has no "I'm in" or
--          "Not this year" yet, before the draw
-- Writes the nudges row and tells them (rsvp_nudge or santa_nudge).
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   23514 check_violation   nudge_kind isn't rsvp or santa
--   RD007 event_not_found   no such event, or the caller isn't its host and
--                           an active member of its group (the same error,
--                           so nothing is revealed)
--   RD015 event_cancelled   the event is cancelled
--   RD012 secret_santa_off  santa, and the event has no Secret Santa
--   RD009 already_drawn     santa, and names are drawn
--   RD017 nothing_to_nudge  the event has ended; or nudge_to is the caller,
--                           isn't an active member of the group, or has
--                           answered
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

  if nudge_kind is null or nudge_kind not in ('rsvp', 'santa') then
    raise exception using
      errcode = 'check_violation',
      message = 'nudge_kind must be rsvp or santa',
      constraint = 'send_nudge_kind_known';
  end if;

  select e.group_id, e.status, e.ends_at
    into target
    from public.events e
   where e.id = nudge_event_id
     and e.creator_id = caller;

  if not found or not public.is_group_member(target.group_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  if target.status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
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

  if target.ends_at <= now()
     or nudge_to is null
     or nudge_to = caller
     or not exists (
       select 1 from public.memberships m
        where m.group_id = target.group_id
          and m.user_id = nudge_to
          and m.left_at is null)
     or (nudge_kind = 'rsvp' and exists (
       select 1 from public.rsvps r
        where r.event_id = nudge_event_id
          and r.user_id = nudge_to))
     or (nudge_kind = 'santa' and exists (
       select 1 from public.ss_participants p
        where p.event_id = nudge_event_id
          and p.user_id = nudge_to))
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
    case nudge_kind when 'rsvp' then 'rsvp_nudge' else 'santa_nudge' end,
    nudge_event_id,
    caller,
    '{}'::jsonb);
end;
$$;

comment on function public.send_nudge(uuid, uuid, text) is
  'The host nudges an active member who hasn''t answered: rsvp (no reply) or santa (no Secret Santa answer, before the draw). Once in 24 hours per person, kind and event. Writes the nudge and their notification. Errors: RD001 not_signed_in, 23514 a bad kind, RD007 event_not_found, RD015 event_cancelled, RD012 secret_santa_off, RD009 already_drawn, RD017 nothing_to_nudge, RD016 nudge_too_soon.';

revoke all on function public.send_nudge(uuid, uuid, text) from public, anon, authenticated;
grant execute on function public.send_nudge(uuid, uuid, text) to authenticated;

-- queue_due_reminders: turns due reminders into notifications. Run by
-- pg_cron (below). Returns how many notifications it wrote.
create function public.queue_due_reminders(at timestamptz default now())
returns integer
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- Every reminder with send_at <= at and no sent_at is marked sent (now()),
-- and becomes a reminder notification, with lead its kind, when:
--   the event is still scheduled, and hasn't started by at (a reminder
--   that comes due late, after the event began, is dropped);
--   the person's answer still isn't no;
--   the person is still an active member of the event's group
--   (notify_people checks that).
-- Two runs at once take turns on one lock, so a reminder is handled once.
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  made integer;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('queue_due_reminders', 0));

  with due as (
    update public.reminders r
       set sent_at = now()
     where r.send_at <= queue_due_reminders.at
       and r.sent_at is null
    returning r.event_id, r.user_id, r.kind
  ),
  batches as (
    select d.event_id, d.kind, pg_catalog.array_agg(d.user_id order by d.user_id) as people
      from due d
      join public.events e on e.id = d.event_id
     where e.status = 'scheduled'
       and coalesce(e.starts_at, e.starts_on::timestamp at time zone e.time_zone)
           > queue_due_reminders.at
       and not exists (
         select 1 from public.rsvps x
          where x.event_id = d.event_id
            and x.user_id = d.user_id
            and x.response = 'no')
     group by d.event_id, d.kind
  )
  select coalesce(sum(public.notify_people(b.people, 'reminder', b.event_id, null,
                                           pg_catalog.jsonb_build_object('lead', b.kind))), 0)::integer
    into made
    from batches b;

  return made;
end;
$$;

comment on function public.queue_due_reminders(timestamptz) is
  'Marks every reminder due by at (now() by default) sent, and writes a reminder notification for each whose event is still scheduled and not started, whose person still hasn''t said no and is still an active member. Run by pg_cron every minute; nobody else may run it. Returns how many notifications it wrote.';

revoke all on function public.queue_due_reminders(timestamptz)
  from public, anon, authenticated, service_role;


-- Schedule -------------------------------------------------------------------

-- pg_cron runs a job as the role that scheduled it, the database's owner
-- here. Every minute: due reminders become notifications, then send-push
-- is woken if any row is still unpushed (the insert's trigger already woke
-- it if this run wrote any; kick_send_push posts once per transaction).
-- cron.schedule with a job name replaces a job of that name, so this can
-- run again safely.
select cron.schedule(
  'queue_due_reminders',
  '* * * * *',
  'select public.queue_due_reminders(); select public.kick_send_push() where exists (select 1 from public.notifications n where n.pushed_at is null)'
);
