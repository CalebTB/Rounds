-- Chat piece 1 (chat-1), Part B: reactions, replies and mentions.
--
-- New here:
--   event_messages.reply_to_id  the message a text message answers: a text
--                               message in the same chat, set to null when
--                               that one goes. The reply also keeps the
--                               original's id as text in data.reply_to, which
--                               stays when the original goes, so the phone
--                               tells "Message deleted" (data.reply_to set,
--                               reply_to_id null) from "Message hidden"
--                               (reply_to_id set, but the reader can't read
--                               that row).
--   event_messages.data         a text message's data holds only reply_to
--                               (the original's id, as text) and mentions (a
--                               JSON array of 1 to 20 profile ids, as text,
--                               each someone the event reaches). A system
--                               line's data is as before.
--   message_reactions           one row per person per message: like, love,
--                               dislike, haha, wow or question. It goes with
--                               its message (a delete, a cancel, the 7-day
--                               clear) and with its person.
--   react_to_message            reacts, or swaps the caller's reaction
--   take_back_reaction          takes the caller's reaction back
--   send_message                gains reply_to_id and mentions, both
--                               optional: the three-argument call of the
--                               phones out there works as before
--   chat_reaction               a push to the message's writer on a new
--                               reaction: not for a swap, not to yourself,
--                               not when they muted the chat, never across a
--                               block either way, once per person per
--                               message. No bell row: the phone can't read
--                               the row (the notifications read policy)
--   chat_mention                a push to each person mentioned, even with
--                               the chat muted, in place of their
--                               chat_message push for that message (their
--                               chat's bell row still counts the message).
--                               Never across a block either way, never to
--                               the sender. Muting the whole group, the
--                               one-off or the guest row still silences it,
--                               as does Settings' chat switch
--                               (notification_prefs.chat_messages)
--   blocked_either_way          internal: whether one of two people blocked
--                               the other
--
-- Access: message_reactions has row-level security, and the phone may only
-- read it: a row of an event the reader reaches (my_event_ids, the one
-- helper the policies call), on a message the reader can read (the
-- event_messages policy, so not on a message from someone they blocked),
-- and not by someone the reader blocked. As with messages, the blocked
-- person still reads the reactions of whoever blocked them, so a block
-- isn't revealed. Every write goes through react_to_message,
-- take_back_reaction and the cascades.
--
-- Live: message_reactions joins the supabase_realtime publication, with
-- replica identity full. Realtime applies the select policy to each insert
-- and update, so a subscriber may filter those by event_id. A delete
-- reaches every subscriber with the primary key alone (message_id,
-- user_id) and can't be filtered: Realtime sends only the key of a deleted
-- row of a table with row-level security.
--
-- Limits the app also shows live in app_config: rate_reactions_max_count
-- (300 in rate_window_minutes, through check_rate, kind reactions).
--
-- Errors the server functions raise. The app tells outcomes apart by the
-- SQLSTATE (PostgREST returns it as "code"); the message is a stable key.
-- New here:
--   RD062  bad_reply        send_message: reply_to_id isn't a text message
--                           of the same chat that the caller can read
--   RD063  bad_mentions     send_message: more than 20 mentions, an empty
--                           one, or someone the event doesn't reach
--   RD064  not_reactable    react_to_message: the message is a grey system
--                           line
-- Used again here: RD001 not_signed_in, RD007 event_not_found, RD015
-- event_cancelled, RD027 message_not_found, RD030 client_id_taken, RD047
-- too_many_writes.
-- The next free code is RD065.


-- blocked_either_way -------------------------------------------------------------------

create function public.blocked_either_way(person_a uuid, person_b uuid)
returns boolean
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  select exists (
    select 1
      from public.blocks b
     where (b.blocker_id = blocked_either_way.person_a
            and b.blocked_id = blocked_either_way.person_b)
        or (b.blocker_id = blocked_either_way.person_b
            and b.blocked_id = blocked_either_way.person_a));
$$;

comment on function public.blocked_either_way(uuid, uuid) is
  'True when person_a blocked person_b or person_b blocked person_a. Internal: for notify_people, which runs as the database''s owner; nobody may call it from the app, as it would tell who blocked whom.';

revoke all on function public.blocked_either_way(uuid, uuid) from public, anon, authenticated;


-- event_messages: replies and mentions --------------------------------------------------

alter table public.event_messages
  add column reply_to_id uuid references public.event_messages (id) on delete set null,
  add constraint event_messages_reply_is_text
    check (kind = 'text' or reply_to_id is null),
  add constraint event_messages_reply_not_itself
    check (reply_to_id is distinct from id),
  add constraint event_messages_text_data_known
    check (kind <> 'text'
           or ((data - 'reply_to' - 'mentions') = '{}'::jsonb
               and (not (data ? 'reply_to') or jsonb_typeof(data -> 'reply_to') = 'string')
               and (not (data ? 'mentions')
                    or (jsonb_typeof(data -> 'mentions') = 'array'
                        and jsonb_array_length(data -> 'mentions') between 1 and 20))));

-- The set null on a delete looks the replies up by it.
create index event_messages_reply_to_id_idx
  on public.event_messages (reply_to_id)
  where reply_to_id is not null;

comment on table public.event_messages is
  'One event''s chat: text messages, which may answer another (reply_to_id) and mention people (data.mentions), and grey system lines for plan changes. Read by the people the event reaches, less the messages of anyone the reader blocked. Written only by send_message, delete_message, chat_follows_event (system lines, and the delete on cancel) and clear_old_chats. In Realtime.';
comment on column public.event_messages.reply_to_id is
  'The text message of the same chat this one answers; null when it answers none, or when that message has gone (data.reply_to still holds its id). chat-1.';
comment on column public.event_messages.data is
  'A system line''s snapshot. A text message''s: reply_to, the id (as text) of the message it answers, kept when that one goes; mentions, the ids (as text) of the 1 to 20 people it mentions. Empty when it has neither.';


-- message_reactions ---------------------------------------------------------------------

create table public.message_reactions (
  message_id uuid not null references public.event_messages (id) on delete cascade,
  -- The message's event, copied, for the Realtime filter and the policy.
  event_id uuid not null references public.events (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  reaction text not null,
  created_at timestamptz not null default now(),

  primary key (message_id, user_id),
  constraint message_reactions_reaction_known
    check (reaction in ('like', 'love', 'dislike', 'haha', 'wow', 'question'))
);

create index message_reactions_event_id_idx on public.message_reactions (event_id);
create index message_reactions_user_id_idx on public.message_reactions (user_id);

comment on table public.message_reactions is
  'One reaction per person per text message. Read by the people who can read the message, less the reactions of anyone the reader blocked. Written only by react_to_message and take_back_reaction; goes with its message (delete_message, a cancel, clear_old_chats) and its person. In Realtime. chat-1.';
comment on column public.message_reactions.event_id is
  'The message''s event, copied from it, so a phone can listen to one chat''s reactions.';
comment on column public.message_reactions.reaction is
  'like, love, dislike, haha, wow or question: the Rounds reaction pack.';
comment on column public.message_reactions.created_at is
  'When the person reacted, or last swapped their reaction.';

alter table public.message_reactions enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back, then give back reading only. The service role keeps
-- Supabase's table privileges.
revoke all on table public.message_reactions from public, anon, authenticated;
grant select on table public.message_reactions to authenticated;

-- The message check reads event_messages as the caller, so its policy
-- applies: a reaction shows only on a message the reader can read. The
-- block check reads blocks as the caller, whose own policy shows only the
-- blocks they made: it hides the reactions of the people the reader
-- blocked, and the blocked person reads everything as before.
create policy "Members read reactions, less the people they blocked"
  on public.message_reactions
  for select
  to authenticated
  using (
    event_id = any ((select public.my_event_ids())::uuid[])
    and exists (
      select 1
        from public.event_messages m
       where m.id = message_reactions.message_id)
    and not exists (
      select 1
        from public.blocks b
       where b.blocker_id = (select auth.uid())
         and b.blocked_id = message_reactions.user_id)
  );

-- Realtime applies the select policy to each insert and update. Replica
-- identity full keeps the whole old row on an update; a delete reaches
-- subscribers with the primary key alone, as the table has row-level
-- security.
alter table public.message_reactions replica identity full;
alter publication supabase_realtime add table public.message_reactions;


-- Rate limit: reactions -----------------------------------------------------------------

insert into public.app_config (key, value) values
  ('rate_reactions_max_count', '300');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_reactions_max_count, rate_events_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days; circle_name_max_length; slot_label_max_length and slots_max_per_event; guest_name_max_length, guest_misses_max_count, guest_misses_window_minutes, guest_answers_max_count and guest_answers_window_minutes. Readable without signing in.';

alter table public.rate_counts
  drop constraint rate_counts_kind_known,
  add constraint rate_counts_kind_known
    check (kind in ('messages', 'reactions', 'events', 'expenses', 'devices', 'reports',
                    'join_misses', 'guest_misses', 'guest_answers'));

comment on table public.rate_counts is
  'One row per counted write: messages, reactions, events, expenses, devices and reports by user_id (check_rate); join_group''s wrong codes (join_misses), and the guest pages'' unknown or ended codes (guest_misses) and answers (guest_answers), by a sha256 of the network address. Read and written only by check_rate, join_group and the guest_ functions; nobody reads it through the API. Rows older than their window are pruned as new ones are written.';

create or replace function public.check_rate(kind text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- kind is messages, reactions, events, expenses, devices or reports. Reads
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
     or check_rate.kind not in ('messages', 'reactions', 'events', 'expenses', 'devices', 'reports')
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
  'Counts one write of kind (messages, reactions, events, expenses, devices, reports) by the caller, or refuses it with RD047 too_many_writes (detail: the kind) when they already have rate_<kind>_max_count in the last rate_window_minutes. No caller: counts nothing. Called by send_message, react_to_message, add_expense, register_device, report_message and check_rate_on_insert; nobody may call it from the app.';

revoke all on function public.check_rate(text) from public, anon, authenticated, service_role;


-- notifications: chat_reaction and chat_mention ------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known
    check (kind in ('event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge',
                    'santa_nudge', 'santa_drawn', 'reminder', 'poll_new', 'poll_nudge',
                    'poll_picked', 'birthday', 'chat_message', 'expense_new',
                    'balance_paid', 'balance_nudge', 'slot_removed', 'guest_answered',
                    'chat_reaction', 'chat_mention'));

-- A chat_reaction or chat_mention row is a push only, never a bell row: the
-- phone can't read it. send-push reads it as the service role.
alter policy "People read their own notifications" on public.notifications
  using (user_id = (select auth.uid())
         and kind not in ('chat_reaction', 'chat_mention')
         and case when event_id is null then public.is_group_member(group_id)
                  else event_id = any ((select public.my_event_ids())::uuid[]) end);

CREATE OR REPLACE FUNCTION public.notify_people(recipients uuid[], kind text, event_id uuid, actor_id uuid, data jsonb, target_group_id uuid DEFAULT NULL::uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Writes one notifications row for each recipient, never the actor, never
-- twice, and only when the recipient may still hear of it at this moment:
--   with an event               only people in the event's audience
--                               (event_audience). group_id is the event's
--                               group for an active member of it, and null
--                               for a one-off's rows and a guest's rows
--                               (Sprint 17). Someone who muted the one-off
--                               (events.host_muted) or their guest row
--                               (event_guests.muted) gets the row born
--                               pushed, pushed_at now, so no push is sent
-- and with no event, in one group (group_id) the recipient is an active
-- member of:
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
-- chat_message (data is {message_id, mentions?}, with an event and an
-- actor, the sender) also skips anyone who has blocked the sender, and
-- merges into each recipient's open row for the event instead of
-- inserting: the newest chat_message row created after their
-- event_chat_state.last_read_at. The merge takes the snapshot again, makes
-- the sender the actor and the latest of sender_ids, counts the message
-- and moves created_at to now. A recipient whose chat isn't muted also gets
-- the message added to pending, and the row's pushed_at set back to null
-- so send-push sends it; a muted one gets no pending and keeps pushed_at.
-- Muting the one-off or the guest row counts as muting the chat. Someone
-- in data.mentions who gets the chat_mention push (neither of the two
-- blocked the other) is treated as muted here, so the mention is their one
-- push for the message (chat-1). A merge that needs a push wakes send-push
-- itself, as an update doesn't fire wake_send_push. The caller holds
-- send_message's lock on the event's chat, so two messages never both
-- start a row for the same person.
--
-- chat_reaction and chat_mention (data has message_id, with an event and an
-- actor) skip anyone who blocked the actor or whom the actor blocked;
-- chat_reaction also skips anyone who muted the chat, the one-off or their
-- guest row. Then they are written as any other kind. The phone never
-- reads them (the notifications read policy): they are pushes only.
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
             (coalesce(s.muted, false)
               or (exists (
                 select 1
                   from public.events me
                  where me.id = notify_people.event_id
                    and me.group_id is null
                    and me.creator_id = r.person_id
                    and me.host_muted)
               or exists (
                 select 1
                   from public.event_guests mg
                  where mg.event_id = notify_people.event_id
                    and mg.user_id = r.person_id
                    and mg.left_at is null
                    and mg.muted))
               or (r.person_id::text in (
                     select pg_catalog.jsonb_array_elements_text(
                       coalesce(notify_people.data -> 'mentions', '[]'::jsonb)))
                   and not public.blocked_either_way(r.person_id, notify_people.actor_id)))
               as is_muted,
             (select m.group_id
                from public.memberships m
               where m.group_id = event_group_id
                 and m.user_id = r.person_id
                 and m.left_at is null) as person_group,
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
          person.person_group);
      else
        update public.notifications n
           set actor_id = notify_people.actor_id,
               created_at = pg_catalog.now(),
               group_id = person.person_group,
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

  if notify_people.kind in ('chat_reaction', 'chat_mention') then
    if notify_people.event_id is null
       or notify_people.actor_id is null
       or (notify_people.data ->> 'message_id') is null
    then
      raise exception '% needs an event, an actor and data.message_id', notify_people.kind;
    end if;

    recipients := array(
      select distinct u.person
        from pg_catalog.unnest(notify_people.recipients) as u(person)
       where u.person is not null
         and not public.blocked_either_way(u.person, notify_people.actor_id)
         and (notify_people.kind <> 'chat_reaction'
              or not (
                exists (
                  select 1
                    from public.event_chat_state s
                   where s.event_id = notify_people.event_id
                     and s.user_id = u.person
                     and s.muted)
                or exists (
                  select 1
                    from public.events me
                   where me.id = notify_people.event_id
                     and me.group_id is null
                     and me.creator_id = u.person
                     and me.host_muted)
                or exists (
                  select 1
                    from public.event_guests mg
                   where mg.event_id = notify_people.event_id
                     and mg.user_id = u.person
                     and mg.left_at is null
                     and mg.muted))));
  end if;

  insert into public.notifications (user_id, kind, event_id, actor_id, data, group_id, pushed_at)
  select r.person,
         notify_people.kind,
         notify_people.event_id,
         notify_people.actor_id,
         snapshot || coalesce(notify_people.data, '{}'::jsonb),
         g.group_id,
         case when notify_people.event_id is not null
                   and (exists (
                 select 1
                   from public.events me
                  where me.id = notify_people.event_id
                    and me.group_id is null
                    and me.creator_id = r.person
                    and me.host_muted)
               or exists (
                 select 1
                   from public.event_guests mg
                  where mg.event_id = notify_people.event_id
                    and mg.user_id = r.person
                    and mg.left_at is null
                    and mg.muted))
              then pg_catalog.now() end
    from (select distinct u.person
            from pg_catalog.unnest(notify_people.recipients) as u(person)) r
    left join lateral (
      select m.group_id
        from public.memberships m
       where m.user_id = r.person
         and m.left_at is null
         and case
               when notify_people.event_id is not null then m.group_id = event_group_id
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
    ) g on true
   where r.person is not null
     and r.person is distinct from notify_people.actor_id
     and case when notify_people.event_id is not null
              then r.person in (
                     select a.person
                       from public.event_audience(notify_people.event_id) as a(person))
              else g.group_id is not null end;

  get diagnostics written = row_count;
  return written;
end;
$function$;

comment on function public.notify_people(uuid[], text, uuid, uuid, jsonb, uuid) is
  'The one writer of notifications: a row per recipient, never the actor, in one group (group_id): the event''s; else target_group_id (balance_paid, balance_nudge); else the oldest active group, by the recipient''s joined_at, that they share with the actor (birthday). Only recipients who are active members of that group. The event''s and actor''s snapshot is added to data. chat_message also skips anyone who blocked the sender, and merges into the recipient''s open row for the chat (pending only when not muted, and not for someone it mentions, who gets chat_mention instead). chat_reaction and chat_mention skip a block either way; chat_reaction also skips a muted chat. Returns how many it wrote or merged. Internal: only the database''s owner runs it.';


-- send_message: a reply and mentions ----------------------------------------------------

-- Dropped and made again, as the new arguments change its signature. The
-- phones out there call it by name with three arguments, which the defaults
-- keep working.
drop function public.send_message(uuid, uuid, text);

create function public.send_message(
  event_id uuid,
  client_id uuid,
  body text,
  reply_to_id uuid default null,
  mentions uuid[] default null)
returns public.event_messages
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Posts a text message, trimmed, and returns its row. Tells every person
-- the event reaches but the caller and anyone who has blocked them
-- (chat_message, through notify_people). Works on a scheduled event, an
-- event that is over, and a date poll still picking its day.
-- reply_to_id (chat-1): the text message of this chat it answers, which the
-- caller can read. It is kept in reply_to_id, and as text in data.reply_to.
-- mentions (chat-1): up to 20 people the event reaches, kept once each, in
-- the order given, as text in data.mentions. Each gets a chat_mention push,
-- even with the chat muted, in place of the chat_message one; never the
-- caller, nor across a block either way. Null or empty: no mentions.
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
--   RD062 bad_reply           reply_to_id isn't a text message of this chat
--                             the caller can read
--   RD063 bad_mentions        more than 20 mentions, an empty one, or
--                             someone the event doesn't reach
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
  mentions_max constant integer := 20;
  event_status text;
  posted public.event_messages;
  people uuid[];
  mentioned jsonb;
  message_data jsonb := '{}'::jsonb;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1
    from public.events e
   where e.id = send_message.event_id;

  if not found or not public.can_see_event(send_message.event_id) then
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

  if send_message.reply_to_id is not null then
    perform 1
      from public.event_messages o
     where o.id = send_message.reply_to_id
       and o.event_id = send_message.event_id
       and o.kind = 'text'
       and not exists (
         select 1
           from public.blocks b
          where b.blocker_id = caller
            and b.blocked_id = o.user_id);

    if not found then
      raise exception using errcode = 'RD062', message = 'bad_reply';
    end if;

    message_data := message_data
      || pg_catalog.jsonb_build_object('reply_to', send_message.reply_to_id::text);
  end if;

  if coalesce(pg_catalog.cardinality(send_message.mentions), 0) > 0 then
    if pg_catalog.cardinality(send_message.mentions) > mentions_max
       or exists (
         select 1
           from pg_catalog.unnest(send_message.mentions) as u(person)
          where u.person is null
             or u.person not in (
                  select a.person
                    from public.event_audience(send_message.event_id) as a(person)))
    then
      raise exception using errcode = 'RD063', message = 'bad_mentions';
    end if;

    select pg_catalog.jsonb_agg(x.person::text order by x.place)
      into mentioned
      from (
        select u.person, min(u.place) as place
          from pg_catalog.unnest(send_message.mentions) with ordinality as u(person, place)
         group by u.person
      ) x;

    message_data := message_data || pg_catalog.jsonb_build_object('mentions', mentioned);
  end if;

  perform public.check_rate('messages');

  insert into public.event_messages as m (event_id, user_id, kind, body, client_id, reply_to_id, data)
  values (
    send_message.event_id,
    caller,
    'text',
    pg_catalog.regexp_replace(coalesce(send_message.body, ''), '^\s+|\s+$', '', 'g'),
    send_message.client_id,
    send_message.reply_to_id,
    message_data)
  returning m.* into posted;

  select pg_catalog.array_agg(a.person)
    into people
    from public.event_audience(send_message.event_id) as a(person);

  perform public.notify_people(
    people, 'chat_message', send_message.event_id, caller,
    pg_catalog.jsonb_build_object('message_id', posted.id)
    || case when mentioned is null then '{}'::jsonb
            else pg_catalog.jsonb_build_object('mentions', mentioned) end);

  if mentioned is not null then
    perform public.notify_people(
      array(select pg_catalog.jsonb_array_elements_text(mentioned)::uuid),
      'chat_mention', send_message.event_id, caller,
      pg_catalog.jsonb_build_object('message_id', posted.id));
  end if;

  return posted;
end;
$$;

comment on function public.send_message(uuid, uuid, text, uuid, uuid[]) is
  'Posts the caller''s text message, trimmed, in an event''s chat and returns its row; tells the group (chat_message). Optionally answers a text message of the same chat (reply_to_id, and data.reply_to) and mentions up to 20 people the event reaches (data.mentions), who get chat_mention in place of chat_message, even with the chat muted. A retry with the same client_id returns the first row and writes nothing. Errors: RD001 not_signed_in, RD007 event_not_found, RD030 client_id_taken, RD015 event_cancelled, RD062 bad_reply, RD063 bad_mentions, RD047 too_many_writes, 23514 a bad text, 23502 no client_id.';

revoke all on function public.send_message(uuid, uuid, text, uuid, uuid[]) from public, anon, authenticated;
grant execute on function public.send_message(uuid, uuid, text, uuid, uuid[]) to authenticated;


-- react_to_message ----------------------------------------------------------------------

create function public.react_to_message(message_id uuid, reaction text)
returns public.message_reactions
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Puts the caller's reaction on a text message they can read, or swaps the
-- one they had, and returns the row. On a new reaction to someone else's
-- message, tells its writer (chat_reaction, through notify_people): not
-- when they muted the chat, never across a block either way, and only the
-- first time this person reacts to this message, so taking a reaction back
-- and giving it again pushes nothing more. A swap tells nobody.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD027 message_not_found   there is no such message, the caller doesn't
--                             reach its event, or its writer is someone the
--                             caller blocked (the same error, so nothing is
--                             revealed)
--   RD064 not_reactable       the message is a grey system line
--   RD015 event_cancelled     the event is cancelled
--   RD047 too_many_writes     the caller has made rate_reactions_max_count
--                             reactions in the last rate_window_minutes
--   23514 check_violation     reaction isn't like, love, dislike, haha, wow
--                             or question
--   23502 not_null_violation  no reaction
-- It takes the event's status lock in shared mode, as send_message does, so
-- a reaction during a cancel either lands first (and goes with the
-- messages) or waits and is refused. Runs as its owner, because the phone
-- has no grant to write message_reactions or notifications; it checks the
-- caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target public.event_messages;
  event_status text;
  saved public.message_reactions;
  is_new boolean;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select m.*
    into target
    from public.event_messages m
   where m.id = react_to_message.message_id;

  if not found
     or not public.can_see_event(target.event_id)
     or exists (
       select 1
         from public.blocks b
        where b.blocker_id = caller
          and b.blocked_id = target.user_id)
  then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  if target.kind <> 'text' then
    raise exception using errcode = 'RD064', message = 'not_reactable';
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

  -- Deleted while this waited for the lock.
  perform 1 from public.event_messages m where m.id = target.id;
  if not found then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  perform public.check_rate('reactions');

  insert into public.message_reactions as r (message_id, event_id, user_id, reaction)
  values (target.id, target.event_id, caller, react_to_message.reaction)
  on conflict on constraint message_reactions_pkey do update
    set reaction = excluded.reaction,
        created_at = pg_catalog.now()
  returning (r.xmax = 0) into is_new;

  select r.*
    into saved
    from public.message_reactions r
   where r.message_id = target.id
     and r.user_id = caller;

  if is_new
     and target.user_id <> caller
     and not exists (
       select 1
         from public.notifications n
        where n.user_id = target.user_id
          and n.kind = 'chat_reaction'
          and n.actor_id = caller
          and n.event_id = target.event_id
          and (n.data ->> 'message_id') = target.id::text)
  then
    perform public.notify_people(
      array[target.user_id], 'chat_reaction', target.event_id, caller,
      pg_catalog.jsonb_build_object('message_id', target.id, 'reaction', saved.reaction));
  end if;

  return saved;
end;
$$;

comment on function public.react_to_message(uuid, text) is
  'Puts the caller''s reaction (like, love, dislike, haha, wow, question) on a text message they can read, or swaps the one they had, and returns the row. A new reaction to someone else''s message pushes to its writer once (chat_reaction): not when they muted the chat, never across a block. No bell row. Errors: RD001 not_signed_in, RD027 message_not_found, RD064 not_reactable, RD015 event_cancelled, RD047 too_many_writes, 23514 an unknown reaction, 23502 no reaction.';

revoke all on function public.react_to_message(uuid, text) from public, anon, authenticated;
grant execute on function public.react_to_message(uuid, text) to authenticated;


-- take_back_reaction --------------------------------------------------------------------

create function public.take_back_reaction(message_id uuid)
returns void
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Takes the caller's reaction off a message. Succeeds, doing nothing, when
-- they have none there. Sends nothing; a chat_reaction push for it that
-- send-push hasn't claimed yet is dropped.
-- Errors:
--   RD001 not_signed_in  no signed-in caller
-- Runs as its owner, because the phone has no grant to write
-- message_reactions or notifications; it writes only the caller's rows.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  delete from public.message_reactions r
   where r.message_id = take_back_reaction.message_id
     and r.user_id = caller;

  delete from public.notifications n
   where n.kind = 'chat_reaction'
     and n.actor_id = caller
     and n.pushed_at is null
     and (n.data ->> 'message_id') = take_back_reaction.message_id::text;
end;
$$;

comment on function public.take_back_reaction(uuid) is
  'Takes the caller''s reaction off a message; nothing to take back is fine. Sends nothing, and drops a chat_reaction push for it not yet sent. Errors: RD001 not_signed_in.';

revoke all on function public.take_back_reaction(uuid) from public, anon, authenticated;
grant execute on function public.take_back_reaction(uuid) to authenticated;
