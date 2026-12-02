-- Event chat (Sprint 9): event_messages and event_chat_state; reports gain
-- the reported message; the chat_message push and its one bell row per
-- chat; grey system lines for plan changes; and the 7-day clear.
--
-- One flat thread per event, text only. Every active member of the event's
-- group reads and posts, whatever their reply, on a scheduled event and on
-- a date poll still picking its day (Caleb, Dec 1). The chat stays open
-- after the event, until it is cleared.
--
-- event_messages gains one column beyond the data model:
--   data  for a system line, a snapshot the phone words it from, never a
--         written-out time. '{}' for a text message. Every system line has
--           change      edited, picked or cancelled
--           actor_id    who did it: the caller, or the host when the change
--           actor_name  has no signed-in caller (the database's owner)
--         edited adds changed (["time"], ["place"] or ["time", "place"]),
--         the event's starts_at (UTC ISO 8601) or starts_on, time_zone,
--         place_name and address after the edit (either may be null: the
--         place was cleared). picked adds the picked day's starts_at or
--         starts_on and time_zone. cancelled adds nothing.
--         A system line has no user_id and an empty body.
--
-- The life of a message:
--   send_message      the phone sends it with its own client_id. A retried
--                     send with the same client_id returns the row already
--                     posted, never a second one (Caleb, Dec 1, decision 3).
--   delete_message    the sender deletes their own text message, for
--                     everyone.
--   report_message    a member reports someone else's text message: a row in
--                     reports with the message's id and a copy of its text.
--                     The reporter reads which messages they reported, and
--                     the phone shows "You reported this message" for them.
--                     When the message goes, reports.message_id goes null
--                     and the copy stays.
--   cancel_event      cancelling deletes every message of the event at once,
--                     then writes one cancelled line. Posting is then
--                     refused (RD015); reading stays allowed.
--   clear_old_chats   pg_cron, every 15 minutes: every message of an event
--                     whose ends_at (a cancelled poll's cancelled_at, as it
--                     has no ends_at) is chat_keep_days (7) days or more
--                     past is deleted, the cancelled line included. A poll
--                     still picking its day has neither, so its chat is
--                     never cleared until its day is picked.
--
-- System lines (chat_follows_event, after an update of events), for plan
-- changes only:
--   edited     a scheduled event's starts_at or starts_on (time), or
--              place_name or address (place), changed. One line per edit,
--              for either or both. A title, note or zone edit alone writes
--              none, as tell_about_event tells nobody of it
--   picked     a date poll's day was picked (polling to scheduled)
--   cancelled  the event or poll was cancelled, after its messages are
--              deleted
--
-- The push and the bell (kind chat_message, Caleb, Dec 1, decision 2):
-- every new message is pushed once to each recipient: every active member
-- of the event's group but the sender and anyone who has blocked the
-- sender. The push is titled with the event, and says the sender's name and
-- the message. The bell, though, has one row per person per chat, not one
-- per message: notify_people merges each message into the person's open row
-- for the event, the newest chat_message row written after their
-- event_chat_state.last_read_at, or starts a new one when there is none (so
-- once they read the chat, the next message starts a new row). Each merge
-- moves the row's created_at to now, so the row comes back to the top of
-- the bell and counts as New again. notifications.data for chat_message:
--   title, starts_at or starts_on, time_zone  the event's snapshot, as for
--                                             every kind, taken again at
--                                             each merge
--   actor_name     the latest sender's name; actor_id is the latest sender
--   sender_ids     every sender in the row, latest first, each once. The
--                  bell reads "Priya and 2 others wrote in the Friendsgiving
--                  chat": actor_name, and cardinality less one others
--   message_count  how many messages the row covers
--   pending        messages still to push: [{message_id, actor_name}]
--   sending        the last batch send-push claimed, in the same shape
-- Never a message's text: a deleted message's words must not live on in
-- anyone's bell. send-push reads each pending message's text when it sends
-- it, so a message deleted before its push is never pushed.
-- How a push still goes once per message: a merge that adds to pending sets
-- the row's pushed_at back to null and wakes send-push. send-push claims the
-- row by setting pushed_at, as for every row; claim_chat_pushes, a before
-- trigger on that update, moves pending to sending in the same update, so
-- the claim returns exactly the messages not yet pushed, and a message that
-- lands after the claim waits in pending for the next one. send-push sends
-- one push per message in sending.
-- No push and no bell row for a message from someone the person blocked
-- (decision 5). A muted chat (event_chat_state.muted) still gets its bell
-- row, but nothing is added to pending, so nothing is pushed: the bell in
-- the chat's top bar mutes pushes, as the build notes word it, and the
-- bell's list fills even with pushes off, as for every other kind.
-- notification_prefs.chat_messages off stops the push in send-push, as the
-- other switches do; the bell row is written either way.
--
-- Who can do what:
--   Signed out (anon): nothing. No privilege on the two tables, and no
--   function to call.
--   Signed in, as an active member of the event's group:
--     - event_messages: reads every message of the group's event chats,
--       except those sent by someone they have blocked. The hiding is in the
--       select policy itself, so Realtime and every read obey it. Writes
--       only through send_message, delete_message (their own text messages)
--       and report_message;
--     - event_chat_state: reads their own rows, for events of their group,
--       and writes them only through set_chat_muted and mark_chat_read;
--     - chat_summary: the Chat card's last visible message and unread count.
--   Someone outside the group, someone who has left it, and someone with no
--   profile read and write nothing in the two tables.
--   Nobody writes either table from the phone: there is no insert, update
--   or delete grant. Only the server functions and triggers write them.
--   Nobody but the database's owner (pg_cron) runs clear_old_chats.
--
-- Every policy asks Sprint 1's one helper, public.is_group_member, whether
-- the caller has a row in memberships for the event's group with no left_at.
--
-- Live: event_messages joins the supabase_realtime publication. Realtime
-- applies the select policy to each insert, so only the group's active
-- members who haven't blocked the sender hear it. A delete reaches
-- subscribers with the row's id alone, and can't be filtered by event.
-- A change only signals; the phone reads again.
--
-- Limits the app also shows live in app_config: chat_message_max_length
-- (1000, checked by Sprint 1's enforce_max_length) and chat_keep_days (7,
-- read by clear_old_chats; the phone's countdown reads the same number).
--
-- Errors the server functions raise. The app tells outcomes apart by the
-- SQLSTATE (PostgREST returns it as "code"); the message is a stable key,
-- never words to show. RD001 to RD026 are listed at the top of the earlier
-- migrations. New here:
--   RD027  message_not_found  no message has that id, or the caller can't
--                             read it: not an active member of its event's
--                             group, or its sender is someone they blocked
--                             (delete_message, report_message)
--   RD028  not_your_message   delete_message: the message is someone else's,
--                             or a system line
--   RD029  not_reportable     report_message: the message is the caller's
--                             own, or a system line
--   RD030  client_id_taken    send_message: the caller already used this
--                             client_id for a message in another event
-- Used again here: RD001 not_signed_in, RD007 event_not_found (send_message,
-- set_chat_muted, mark_chat_read, chat_summary: no such event, or the caller
-- isn't an active member of its group), RD015 event_cancelled
-- (send_message).
--   23514  check_violation     a message that is empty or only spaces once
--                              trimmed (event_messages_body_trimmed), has no
--                              character that shows
--                              (event_messages_body_visible), has a control
--                              character other than a tab or a line break
--                              (event_messages_body_no_control) or a
--                              text-direction control
--                              (event_messages_body_no_direction_override),
--                              or is longer than chat_message_max_length
--                              (the constraint is that key)
--   23502  not_null_violation  send_message without a client_id,
--                              set_chat_muted without muted
-- The next free code is RD031.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema, as Sprint 1's do (see the
-- top of 20261128163602_create_crew_and_invites.sql for why).


-- Limits ---------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('chat_message_max_length', '1000'),
  ('chat_keep_days', '7');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; chat_message_max_length and chat_keep_days. Readable without signing in.';


-- Tables ---------------------------------------------------------------------

create table public.event_messages (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events (id) on delete cascade,
  -- Null for a system line.
  user_id uuid references public.profiles (id) on delete cascade,
  kind text not null,
  body text not null default '',
  -- From the phone for a text message; the server's own for a system line.
  client_id uuid not null default gen_random_uuid(),
  created_at timestamptz not null default now(),
  -- New beyond the data model: a system line's snapshot.
  data jsonb not null default '{}'::jsonb,

  constraint event_messages_kind_known check (kind in ('text', 'system')),
  constraint event_messages_system_has_no_user check ((kind = 'system') = (user_id is null)),
  -- A unique constraint treats nulls as different, so system lines never
  -- clash.
  constraint event_messages_one_send unique (user_id, client_id),
  constraint event_messages_data_object check (jsonb_typeof(data) = 'object'),
  -- A text message follows events.note's rules, character for character
  -- (see events in 20261129033235_create_events_and_rsvps.sql): it may run
  -- to several lines, it is trimmed, it has a character that shows, and no
  -- control character but a tab or a line break, and no text-direction
  -- control. A system line's body is empty; the phone words it from data.
  constraint event_messages_body_trimmed
    check (kind <> 'text' or body ~ '^\S(.*\S)?$'),
  constraint event_messages_body_no_control
    check (kind <> 'text' or translate(body, E'\t\n\r', '') !~ '[[:cntrl:]]'),
  constraint event_messages_body_no_direction_override
    check (kind <> 'text' or body !~ '[‪-‮⁦-⁩]'),
  constraint event_messages_body_visible
    check (kind <> 'text' or body ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]'),
  constraint event_messages_system_body_empty check (kind <> 'system' or body = '')
);

comment on table public.event_messages is
  'One event''s chat: text messages and grey system lines for plan changes. Read by the active members of the event''s group, less the messages of anyone the reader blocked. Written only by send_message, delete_message, chat_follows_event (system lines, and the delete on cancel) and clear_old_chats. In Realtime.';
comment on column public.event_messages.user_id is
  'Who sent it. Null for a system line.';
comment on column public.event_messages.kind is
  'text or system.';
comment on column public.event_messages.body is
  'The message, trimmed, at most chat_message_max_length characters. Empty for a system line.';
comment on column public.event_messages.client_id is
  'The phone''s own id for the send, so a retried send returns the first row and never posts twice. Unique per sender.';
comment on column public.event_messages.created_at is
  'When it was posted. Messages after event_chat_state.last_read_at are new.';
comment on column public.event_messages.data is
  'New beyond the data model. A system line''s snapshot: change (edited, picked, cancelled), actor_id, actor_name; edited adds changed (time, place) and starts_at (UTC ISO 8601) or starts_on, time_zone, place_name, address; picked adds starts_at or starts_on and time_zone. Exact moments, never written-out times. {} for a text message.';

create index event_messages_event_id_created_at_idx
  on public.event_messages (event_id, created_at, id);
create index event_messages_user_id_idx on public.event_messages (user_id);

create trigger event_messages_body_max_length
  before insert or update of body on public.event_messages
  for each row
  when (new.kind = 'text')
  execute function public.enforce_max_length('body', 'chat_message_max_length');

create table public.event_chat_state (
  event_id uuid not null references public.events (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  muted boolean not null default false,
  last_read_at timestamptz,

  primary key (event_id, user_id)
);

comment on table public.event_chat_state is
  'One row per person per chat, made the first time they mute it or read it: the mute bell, and where the New line starts. Read by its owner while an active member of the event''s group. Written only by set_chat_muted and mark_chat_read.';
comment on column public.event_chat_state.muted is
  'The chat''s bell is off: its messages still reach the bell''s list, but are not pushed.';
comment on column public.event_chat_state.last_read_at is
  'When the person last read the chat. Messages after it are new, and the next message after it starts a new bell row. Null: never.';

create index event_chat_state_user_id_idx on public.event_chat_state (user_id);


-- reports: the reported message ----------------------------------------------

-- Sprint 8 left message_id without a foreign key. Nothing could write it
-- from the app, so every value is still null.
alter table public.reports
  add constraint reports_message_id_fkey
    foreign key (message_id) references public.event_messages (id) on delete set null;

-- One report per person per message: report_message returns the first on a
-- second try. Also the foreign key's index.
create unique index reports_one_per_message
  on public.reports (reporter_id, message_id)
  where message_id is not null;
create index reports_message_id_idx on public.reports (message_id);

comment on table public.reports is
  'A reported member, or a reported chat message. A member is reported by an insert; a message only through report_message. Read from the app by its reporter only (id, the people, message_id and created_at), so a reported message stays hidden for them. Caleb reads every report in the dashboard and resolves it with resolve_report.';
comment on column public.reports.message_id is
  'The reported chat message, set by report_message. Goes null when the message is deleted (by its sender, on cancel or by the 7-day clear); message_body keeps its words.';
comment on column public.reports.message_body is
  'A copy of the reported message''s text, set by report_message and kept after the chat is deleted. Not readable from the app.';


-- notifications: the chat kind -------------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known check (kind in (
    'event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge', 'santa_nudge',
    'santa_drawn', 'reminder', 'poll_new', 'poll_nudge', 'poll_picked', 'birthday',
    'chat_message'));

comment on column public.notifications.kind is
  'event_new, event_changed, event_cancelled, rsvp_nudge, santa_nudge, santa_drawn, reminder, poll_new, poll_nudge, poll_picked, birthday or chat_message.';
comment on column public.notifications.data is
  'Snapshots, so the row reads the same later: title, starts_at (UTC ISO 8601) or starts_on, time_zone, actor_name; changed (time, place) for event_changed; lead (week, day, hours) for reminder. A poll has no day, so poll_new and poll_nudge carry neither starts_at nor starts_on; poll_picked carries the picked one. birthday has no event: actor_name (the birthday person''s first name) and year (the calendar year of the birthday), never a year of birth or age. chat_message is one row per chat until it is read: actor_name (the latest sender), sender_ids (latest first), message_count, and pending and sending ([{message_id, actor_name}], for send-push), never a message''s text. Exact moments, never written-out times.';
comment on column public.notifications.created_at is
  'When it was written. After profiles.inbox_seen_at is New. A chat_message row''s moves to each message merged into it.';
comment on column public.notifications.pushed_at is
  'When send-push claimed it. Null: not sent yet. A chat_message row''s goes back to null when a message to push is merged into it.';
comment on column public.notifications.actor_id is
  'Who did it: the host for an event, a nudge or a draw; the birthday person for birthday; the latest sender for chat_message. Null for a reminder.';

create index notifications_chat_rows_idx
  on public.notifications (user_id, event_id, created_at desc)
  where kind = 'chat_message';


-- Access rules ---------------------------------------------------------------

alter table public.event_messages enable row level security;
alter table public.event_chat_state enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back, then give back reading only. Every write goes through
-- a server function or a trigger. The service role keeps Supabase's table
-- privileges, for send-push, which reads a message's text as it pushes it.
revoke all on table public.event_messages, public.event_chat_state
  from public, anon, authenticated;

grant select on table public.event_messages, public.event_chat_state to authenticated;

-- The block check reads blocks as the caller, whose own policy shows only
-- the blocks they made: so it hides exactly the senders the reader blocked,
-- and the blocked person reads everything as before.
create policy "Members read their group's chats, less the people they blocked"
  on public.event_messages
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.events e
       where e.id = event_messages.event_id
         and public.is_group_member(e.group_id)
    )
    and (
      user_id is null
      or not exists (
        select 1
          from public.blocks b
         where b.blocker_id = (select auth.uid())
           and b.blocked_id = event_messages.user_id
      )
    )
  );

create policy "People read their own chat state"
  on public.event_chat_state
  for select
  to authenticated
  using (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.events e
       where e.id = event_chat_state.event_id
         and public.is_group_member(e.group_id)
    )
  );

-- Realtime applies the select policy to each insert. The phone reads the
-- row again on a signal, and a delete carries only the id, so the default
-- replica identity (the primary key) is enough.
alter publication supabase_realtime add table public.event_messages;


-- Internal functions ---------------------------------------------------------

-- notify_people: as Sprint 6 made it, and now merging chat_message into one
-- bell row per person per chat.
create or replace function public.notify_people(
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
        insert into public.notifications (user_id, kind, event_id, actor_id, data)
        values (
          person.person_id,
          'chat_message',
          notify_people.event_id,
          notify_people.actor_id,
          snapshot || pg_catalog.jsonb_build_object(
            'message_count', 1,
            'sender_ids', pg_catalog.jsonb_build_array(notify_people.actor_id),
            'pending', case when person.is_muted then '[]'::jsonb
                            else pg_catalog.jsonb_build_array(chat_item) end));
      else
        update public.notifications n
           set actor_id = notify_people.actor_id,
               created_at = pg_catalog.now(),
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
  'The one writer of notifications: a row per recipient who is an active member of the event''s group, never the actor, with the event''s and actor''s snapshot added to data. chat_message also skips anyone who blocked the sender, and merges into the recipient''s open row for the chat (pending only when not muted). Returns how many it wrote or merged. Internal: only the database''s owner runs it.';

revoke all on function public.notify_people(uuid[], text, uuid, uuid, jsonb)
  from public, anon, authenticated, service_role;

-- clear_old_chats: the 7-day clear. Run by pg_cron (below). Returns how
-- many messages it deleted.
create function public.clear_old_chats(at timestamptz default now())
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
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  keep_days integer;
  cleared integer;
begin
  select (c.value #>> '{}')::integer
    into keep_days
    from public.app_config c
   where c.key = 'chat_keep_days';

  if keep_days is null then
    raise exception 'app_config has no value for chat_keep_days';
  end if;

  delete from public.event_messages m
   using public.events e
   where e.id = m.event_id
     and coalesce(e.ends_at, e.cancelled_at)
         + pg_catalog.make_interval(days => keep_days) <= clear_old_chats.at;

  get diagnostics cleared = row_count;
  return cleared;
end;
$$;

comment on function public.clear_old_chats(timestamptz) is
  'Deletes every message of each event whose ends_at (a cancelled poll''s cancelled_at) is chat_keep_days or more days before at (now() by default). Run by pg_cron every 15 minutes; nobody else may run it. Returns how many messages it deleted.';

revoke all on function public.clear_old_chats(timestamptz)
  from public, anon, authenticated, service_role;


-- Trigger functions ----------------------------------------------------------

-- An after-update trigger on events that writes the chat's grey line for a
-- plan change:
--   scheduled, time or place moved:  edited, with changed and the new time
--                                    and place
--   polling to scheduled:            picked, with the picked day
--   to cancelled:                    every message of the event deleted
--                                    first, then cancelled
-- A title, note or zone edit alone writes nothing. The actor is the caller,
-- or the host when there is no signed-in caller. Runs as its owner, because
-- nobody has a grant to write event_messages.
-- Nobody calls it directly; it only runs as a trigger.
create function public.chat_follows_event()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
declare
  actor uuid := coalesce(auth.uid(), new.creator_id);
  line jsonb;
  changed text[] := '{}';
  new_day jsonb;
begin
  new_day := pg_catalog.jsonb_strip_nulls(pg_catalog.jsonb_build_object(
    'starts_at', pg_catalog.to_char(new.starts_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
    'starts_on', new.starts_on,
    'time_zone', new.time_zone));

  if new.status = 'cancelled' and old.status <> 'cancelled' then
    delete from public.event_messages m where m.event_id = new.id;
    line := pg_catalog.jsonb_build_object('change', 'cancelled');
  elsif old.status = 'polling' and new.status = 'scheduled' then
    line := pg_catalog.jsonb_build_object('change', 'picked') || new_day;
  elsif old.status = 'scheduled' and new.status = 'scheduled' then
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
    if pg_catalog.cardinality(changed) = 0 then
      return null;
    end if;
    line := pg_catalog.jsonb_build_object(
              'change', 'edited',
              'changed', pg_catalog.to_jsonb(changed),
              'place_name', new.place_name,
              'address', new.address)
            || new_day;
  else
    return null;
  end if;

  insert into public.event_messages (event_id, kind, body, data)
  values (
    new.id,
    'system',
    '',
    pg_catalog.jsonb_build_object(
      'actor_id', actor,
      'actor_name', (select p.display_name from public.profiles p where p.id = actor))
    || line);
  return null;
end;
$$;

revoke all on function public.chat_follows_event() from public, anon, authenticated;

-- A before-update trigger on notifications, when send-push claims a
-- chat_message row (pushed_at from null to a time): moves pending to
-- sending in the same update, so the claim returns exactly the messages not
-- yet pushed. Runs as its caller (send-push's service role); it only
-- changes the row being updated.
-- Nobody calls it directly; it only runs as a trigger.
create function public.claim_chat_pushes()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
begin
  new.data := (new.data - 'pending')
              || pg_catalog.jsonb_build_object(
                   'sending', coalesce(old.data -> 'pending', '[]'::jsonb));
  return new;
end;
$$;

revoke all on function public.claim_chat_pushes() from public, anon, authenticated;


-- Triggers -------------------------------------------------------------------

create trigger events_chat_lines
  after update of starts_at, starts_on, place_name, address, status on public.events
  for each row
  execute function public.chat_follows_event();

create trigger notifications_claim_chat_pushes
  before update of pushed_at on public.notifications
  for each row
  when (old.pushed_at is null and new.pushed_at is not null and new.kind = 'chat_message')
  execute function public.claim_chat_pushes();


-- Server functions -----------------------------------------------------------

-- send_message: the caller posts in an event's chat.
create function public.send_message(event_id uuid, client_id uuid, body text)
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
  'Posts the caller''s text message, trimmed, in an event''s chat and returns its row; tells the group (chat_message). A retry with the same client_id returns the first row and writes nothing. Errors: RD001 not_signed_in, RD007 event_not_found, RD030 client_id_taken, RD015 event_cancelled, 23514 a bad text, 23502 no client_id.';

revoke all on function public.send_message(uuid, uuid, text) from public, anon, authenticated;
grant execute on function public.send_message(uuid, uuid, text) to authenticated;

-- delete_message: the sender deletes their own message, for everyone.
create function public.delete_message(message_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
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

  if not found or not public.is_group_member(target.group_id) then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  if target.user_id is distinct from caller then
    raise exception using errcode = 'RD028', message = 'not_your_message';
  end if;

  delete from public.event_messages m
   where m.id = delete_message.message_id;
end;
$$;

comment on function public.delete_message(uuid) is
  'Deletes the caller''s own text message, for everyone. Errors: RD001 not_signed_in, RD027 message_not_found, RD028 not_your_message.';

revoke all on function public.delete_message(uuid) from public, anon, authenticated;
grant execute on function public.delete_message(uuid) to authenticated;

-- report_message: the caller reports someone else's message.
create function public.report_message(message_id uuid)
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
  'Reports someone else''s text message: a report with the sender, the message''s id and a copy of its text. Returns the report''s id; a second report of the same message returns the first. Errors: RD001 not_signed_in, RD027 message_not_found, RD029 not_reportable.';

revoke all on function public.report_message(uuid) from public, anon, authenticated;
grant execute on function public.report_message(uuid) to authenticated;

-- set_chat_muted: the chat's bell.
create function public.set_chat_muted(event_id uuid, muted boolean)
returns boolean
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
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

  if event_group_id is null or not public.is_group_member(event_group_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  insert into public.event_chat_state as s (event_id, user_id, muted)
  values (set_chat_muted.event_id, caller, set_chat_muted.muted)
  on conflict on constraint event_chat_state_pkey do update
    set muted = excluded.muted;

  return set_chat_muted.muted;
end;
$$;

comment on function public.set_chat_muted(uuid, boolean) is
  'Mutes (true) or unmutes (false) the caller''s pushes for one event''s chat and returns the value saved. Errors: RD001 not_signed_in, 23502 null muted, RD007 event_not_found.';

revoke all on function public.set_chat_muted(uuid, boolean) from public, anon, authenticated;
grant execute on function public.set_chat_muted(uuid, boolean) to authenticated;

-- mark_chat_read: the caller has read the chat.
create function public.mark_chat_read(event_id uuid)
returns timestamptz
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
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

  if event_group_id is null or not public.is_group_member(event_group_id) then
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
$$;

comment on function public.mark_chat_read(uuid) is
  'Sets the caller''s last_read_at for one event''s chat to now and returns the value before (null the first time), where the New line starts. Errors: RD001 not_signed_in, RD007 event_not_found.';

revoke all on function public.mark_chat_read(uuid) from public, anon, authenticated;
grant execute on function public.mark_chat_read(uuid) to authenticated;

-- chat_summary: what the event page's Chat card shows.
create function public.chat_summary(event_id uuid)
returns table (
  last_message_id uuid,
  last_message_kind text,
  last_message_user_id uuid,
  last_message_body text,
  last_message_data jsonb,
  last_message_at timestamptz,
  unread_count integer,
  chat_muted boolean,
  chat_read_at timestamptz
)
language plpgsql
stable
security invoker
set search_path = pg_catalog, pg_temp
as $$
-- One row for one event:
--   last_message_*  the newest message the caller can see: not from someone
--                   they blocked, and not one they reported. All null when
--                   there is none
--   unread_count    the messages after their last_read_at (all of them if
--                   they never read it) that they can see, not counting
--                   their own, nor a system line for a change they made
--   chat_muted      their mute bell (false with no row)
--   chat_read_at    their last_read_at (null with no row)
-- Errors:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, or the caller isn't an
--                          active member of its group
-- Runs as the caller, so it reads through the same access rules as a
-- direct read: blocks and membership hide exactly what they hide there.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not exists (select 1 from public.events e where e.id = chat_summary.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  return query
  with state as (
    select s.muted, s.last_read_at
      from public.event_chat_state s
     where s.event_id = chat_summary.event_id
       and s.user_id = caller
  ),
  shown as (
    select m.id, m.kind, m.user_id, m.body, m.data, m.created_at
      from public.event_messages m
     where m.event_id = chat_summary.event_id
       and not exists (
         select 1 from public.reports r
          where r.reporter_id = caller
            and r.message_id = m.id)
  ),
  latest as (
    select v.*
      from shown v
     order by v.created_at desc, v.id desc
     limit 1
  )
  select l.id, l.kind, l.user_id, l.body, l.data, l.created_at,
         (select pg_catalog.count(*)::integer
            from shown v
           where v.created_at > coalesce((select st.last_read_at from state st),
                                         '-infinity'::timestamptz)
             and v.user_id is distinct from caller
             and not (v.kind = 'system'
                      and (v.data ->> 'actor_id') = caller::text)),
         coalesce((select st.muted from state st), false),
         (select st.last_read_at from state st)
    from (select 1) as one
    left join latest l on true;
end;
$$;

comment on function public.chat_summary(uuid) is
  'The Chat card for one event, as the caller sees it: the newest message they can see (none from someone they blocked or that they reported), how many they haven''t read (not their own, nor a line for their own change), and their mute and last_read_at. Errors: RD001 not_signed_in, RD007 event_not_found.';

revoke all on function public.chat_summary(uuid) from public, anon, authenticated;
grant execute on function public.chat_summary(uuid) to authenticated;


-- Schedule -------------------------------------------------------------------

-- pg_cron runs a job as the role that scheduled it, the database's owner
-- here. Every 15 minutes, so a chat is gone within 15 minutes of its 7
-- days. cron.schedule with a job name replaces a job of that name, so this
-- can run again safely.
select cron.schedule(
  'clear_old_chats',
  '*/15 * * * *',
  'select public.clear_old_chats()'
);
