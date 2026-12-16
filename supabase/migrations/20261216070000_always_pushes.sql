-- Notifications piece 1 (notify-1): what always gets through.
-- Plan: docs/sprints/notify-1-plan.md, approved by Caleb on Dec 16, 2026.
--
-- One rule decides every push, in send-push (always.ts, send_pending.ts):
-- a mention, and a change or cancel of a plan someone said Going or Maybe
-- to, get past every Rounds mute and switch. This migration is the
-- database's half:
--
--   notify_people   redefined. Copied from 20261213233320_chat_2_audit_fixes
--                   (the latest definition) with two changes only:
--                   1. A one-off's mute (events.host_muted, or the guest's
--                      event_guests.muted) no longer writes a chat_mention,
--                      event_changed or event_cancelled row already pushed,
--                      so send-push sees it and applies the always list.
--                      Every other kind still is.
--                   2. The mention limit: a chat_mention that would reach
--                      someone only through the always list (they muted that
--                      chat, the crew chat, the group or the one-off, or
--                      switched chat_messages off) is written already pushed
--                      when the same actor mentioned them in the same chat
--                      in the last mention_breakthrough_minutes, whether
--                      that mention pushed or not. Someone who muted nothing
--                      gets every mention, as before. Only the database
--                      knows about a muted chat, so the limit lives here.
--                   Who is told stays the same: tell_about_event, the
--                   chats' send functions and the chat mute are untouched.
--
--   app_config      gains mention_breakthrough_minutes (10).
--
-- No new table, server function, push kind or error code.


-- app_config: the mention limit --------------------------------------------------------

insert into public.app_config (key, value) values
  ('mention_breakthrough_minutes', '10');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; crew_chat_keep_days and crew_pushes_min_app_version; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_reactions_max_count, rate_events_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days; circle_name_max_length; slot_label_max_length and slots_max_per_event; guest_name_max_length, guest_misses_max_count, guest_misses_window_minutes, guest_answers_max_count and guest_answers_window_minutes; auto_nudge_max_count and auto_nudge_hour; mention_breakthrough_minutes, how long after a mention has broken through someone''s mute or switch, the same sender''s next mentions of them in the same chat don''t push. Readable without signing in.';


-- notify_people: the always list's half, and the mention limit -------------------------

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
--                               pushed, pushed_at now, so no push is sent;
--                               but not a chat_mention, event_changed or
--                               event_cancelled row (notify-1): those are
--                               on send-push's always list, which decides
--                               them
-- and with no event, in one group (group_id) the recipient is an active
-- member of:
--   with no event and a group   target_group_id (balance_paid, balance_nudge,
--                               and the crew chat's kinds)
--   with neither                the oldest active group, by the recipient's
--                               joined_at, that they share with the actor
--                               (birthday); with no actor, their oldest group
-- data is the kind's own fields; the event's title, starts_at or starts_on
-- and time_zone and the actor's name are added from the rows as they are
-- now, so the bell reads the same later; a crew chat's rows (crew_message,
-- and chat_reaction and chat_mention with no event) add the group's name as
-- group_name. An event that doesn't exist writes nothing. Returns how many
-- rows it wrote or merged into; the insert wakes send-push (wake_send_push).
--
-- chat_message (data is {message_id, mentions?, card?}, with an event and
-- an actor, the sender) also skips anyone who has blocked the sender, and
-- merges into each recipient's open row for the event instead of
-- inserting: the newest chat_message row created after their
-- event_chat_state.last_read_at. The merge takes the snapshot again, makes
-- the sender the actor and the latest of sender_ids, counts the message
-- and moves created_at to now. A recipient whose chat isn't muted also gets
-- the message added to pending ({message_id, actor_name, card?}: card is
-- poll for a poll, chat-2), and the row's pushed_at set back to null so
-- send-push sends it; a muted one gets no pending and keeps pushed_at.
-- Muting the one-off or the guest row counts as muting the chat. Someone
-- in data.mentions who gets the chat_mention push (neither of the two
-- blocked the other) is treated as muted here, so the mention is their one
-- push for the message (chat-1). A merge that needs a push wakes send-push
-- itself, as an update doesn't fire wake_send_push. The caller holds
-- send_message's lock on the event's chat, so two messages never both
-- start a row for the same person.
--
-- crew_message (chat-2; data is {message_id, mentions?, card?}, with no
-- event, target_group_id the group and an actor, the sender) works as
-- chat_message does, for the group's crew chat: only the group's active
-- members, never anyone who has blocked the sender, merged into the open
-- crew_message row of that group (after group_chat_state.last_read_at).
-- Muted, so no pending and no push, when the person muted the crew chat
-- (group_chat_state.muted) or the whole group (memberships.muted), or gets
-- the chat_mention push instead. card is headcount or poll for a card. The
-- caller holds the crew chat's lock.
--
-- chat_reaction and chat_mention (data has message_id, with an actor, and
-- an event, or for a crew message no event and target_group_id) skip anyone
-- who blocked the actor or whom the actor blocked; chat_reaction also skips
-- anyone who muted the chat, the one-off or their guest row (a crew
-- message: the crew chat, or the whole group, memberships.muted). Then they are written as any other kind. The
-- phone never reads them (the notifications read policy): they are pushes
-- only.
--
-- The mention limit (notify-1): a chat_mention that would reach someone
-- only through send-push's always list (they muted that chat, the crew
-- chat, the group or the one-off, or switched chat_messages off) is born
-- pushed when the same actor mentioned them in the same chat (the event's,
-- or the crew chat of target_group_id) in the last
-- app_config.mention_breakthrough_minutes, whether that one pushed or not.
-- Someone who muted nothing gets every mention. A mention is push only, so
-- held means born pushed and nothing else; the message still counts in
-- their chat_message or crew_message row.
-- Only the database's owner runs it: the triggers and functions that tell.
declare
  event_group_id uuid;
  snapshot jsonb := '{}'::jsonb;
  written integer;
  chat_item jsonb;
  person record;
  open_row_id uuid;
  needs_wake boolean := false;
  breakthrough_minutes integer;
  crew_row constant boolean :=
    notify_people.event_id is null
    and notify_people.target_group_id is not null
    and notify_people.kind in ('crew_message', 'chat_reaction', 'chat_mention');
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

  if crew_row then
    select pg_catalog.jsonb_build_object('group_name', g.name)
      into snapshot
      from public.groups g
     where g.id = notify_people.target_group_id;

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

  if notify_people.kind in ('chat_message', 'crew_message') then
    if (notify_people.kind = 'chat_message' and notify_people.event_id is null)
       or (notify_people.kind = 'crew_message' and not crew_row)
       or notify_people.actor_id is null
       or (notify_people.data ->> 'message_id') is null
    then
      raise exception '% needs %, an actor and data.message_id', notify_people.kind,
        case when notify_people.kind = 'chat_message' then 'an event' else 'a group and no event' end;
    end if;

    chat_item := pg_catalog.jsonb_build_object(
      'message_id', notify_people.data -> 'message_id',
      'actor_name', snapshot -> 'actor_name')
      || case when notify_people.data ? 'card'
              then pg_catalog.jsonb_build_object('card', notify_people.data -> 'card')
              else '{}'::jsonb end;
    written := 0;

    for person in
      select r.person_id,
             (case when notify_people.kind = 'crew_message'
                   then coalesce(cs.muted, false) or coalesce(cm.muted, false)
                   else coalesce(s.muted, false)
                        or exists (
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
                             and mg.muted)
              end
               or (r.person_id::text in (
                     select pg_catalog.jsonb_array_elements_text(
                       coalesce(notify_people.data -> 'mentions', '[]'::jsonb)))
                   and not public.blocked_either_way(r.person_id, notify_people.actor_id)))
               as is_muted,
             case when notify_people.kind = 'crew_message'
                  then cm.group_id
                  else (select m.group_id
                          from public.memberships m
                         where m.group_id = event_group_id
                           and m.user_id = r.person_id
                           and m.left_at is null)
             end as person_group,
             case when notify_people.kind = 'crew_message'
                  then cs.last_read_at
                  else s.last_read_at
             end as read_at
        from (select distinct u.person_id
                from pg_catalog.unnest(notify_people.recipients) as u(person_id)) r
        left join public.event_chat_state s
          on s.event_id = notify_people.event_id
         and s.user_id = r.person_id
        left join public.memberships cm
          on notify_people.kind = 'crew_message'
         and cm.group_id = notify_people.target_group_id
         and cm.user_id = r.person_id
         and cm.left_at is null
        left join public.group_chat_state cs
          on notify_people.kind = 'crew_message'
         and cs.group_id = notify_people.target_group_id
         and cs.user_id = r.person_id
       where r.person_id is not null
         and r.person_id is distinct from notify_people.actor_id
         and case when notify_people.kind = 'crew_message'
                  then cm.user_id is not null
                  else r.person_id in (
                         select a.person
                           from public.event_audience(notify_people.event_id) as a(person))
             end
         and not exists (
           select 1
             from public.blocks b
            where b.blocker_id = r.person_id
              and b.blocked_id = notify_people.actor_id)
       order by r.person_id
    loop
      if notify_people.kind = 'crew_message' then
        select n.id
          into open_row_id
          from public.notifications n
         where n.user_id = person.person_id
           and n.kind = 'crew_message'
           and n.event_id is null
           and n.group_id = notify_people.target_group_id
           and n.created_at > coalesce(person.read_at, '-infinity'::timestamptz)
         order by n.created_at desc, n.id desc
         limit 1
           for update;
      else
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
      end if;

      if open_row_id is null then
        insert into public.notifications (user_id, kind, event_id, actor_id, data, group_id)
        values (
          person.person_id,
          notify_people.kind,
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
    if (notify_people.event_id is null and not crew_row)
       or notify_people.actor_id is null
       or (notify_people.data ->> 'message_id') is null
    then
      raise exception '% needs an event or a group, an actor and data.message_id', notify_people.kind;
    end if;

    if notify_people.kind = 'chat_mention' then
      select (c.value #>> '{}')::integer
        into breakthrough_minutes
        from public.app_config c
       where c.key = 'mention_breakthrough_minutes';
      if breakthrough_minutes is null then
        raise exception 'app_config has no value for mention_breakthrough_minutes';
      end if;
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
                    from public.group_chat_state cs
                   where crew_row
                     and cs.group_id = notify_people.target_group_id
                     and cs.user_id = u.person
                     and cs.muted)
                or exists (
                  select 1
                    from public.memberships mm
                   where crew_row
                     and mm.group_id = notify_people.target_group_id
                     and mm.user_id = u.person
                     and mm.left_at is null
                     and mm.muted)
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
         case when notify_people.kind = 'chat_mention'
                   and (exists (
                          select 1
                            from public.event_chat_state s
                           where s.event_id = notify_people.event_id
                             and s.user_id = r.person
                             and s.muted)
                        or exists (
                          select 1
                            from public.group_chat_state cs
                           where crew_row
                             and cs.group_id = notify_people.target_group_id
                             and cs.user_id = r.person
                             and cs.muted)
                        or exists (
                          select 1
                            from public.memberships mm
                           where mm.group_id = case when crew_row then notify_people.target_group_id
                                                    else event_group_id end
                             and mm.user_id = r.person
                             and mm.left_at is null
                             and mm.muted)
                        or exists (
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
                             and mg.muted)
                        or exists (
                          select 1
                            from public.notification_prefs np
                           where np.user_id = r.person
                             and not np.chat_messages))
                   and exists (
                     select 1
                       from public.notifications pm
                      where pm.user_id = r.person
                        and pm.kind = 'chat_mention'
                        and pm.actor_id = notify_people.actor_id
                        and case when crew_row
                                 then pm.event_id is null
                                      and pm.group_id = notify_people.target_group_id
                                 else pm.event_id = notify_people.event_id end
                        and pm.created_at > pg_catalog.now()
                              - pg_catalog.make_interval(mins => breakthrough_minutes))
              then pg_catalog.now()
              when notify_people.event_id is not null
                   and notify_people.kind not in ('chat_mention', 'event_changed', 'event_cancelled')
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
  'The one writer of notifications: a row per recipient, never the actor, in one group (group_id): the event''s; else target_group_id (balance_paid, balance_nudge, the crew chat''s kinds); else the oldest active group, by the recipient''s joined_at, that they share with the actor (birthday). Only recipients who are active members of that group. The event''s (or crew group''s) and actor''s snapshot is added to data. chat_message and crew_message also skip anyone who blocked the sender, and merge into the recipient''s open row for the chat (pending only when not muted, and not for someone it mentions, who gets chat_mention instead; crew_message is also muted by the group''s mute). chat_reaction and chat_mention skip a block either way; chat_reaction also skips a muted chat. A one-off''s mute writes a row already pushed, except a chat_mention, event_changed or event_cancelled row, which send-push''s always list decides (notify-1). A chat_mention that would reach someone only through the always list (a muted chat, crew chat, group or one-off, or chat_messages off) is written already pushed when the same actor mentioned them in the same chat in the last mention_breakthrough_minutes (notify-1). Returns how many it wrote or merged. Internal: only the database''s owner runs it.';
