-- Chat piece 2 (chat-2): fixes from the /rls-audit of Part A's two
-- migrations (20261213230057_crew_chat, 20261213230058_headcounts_and_chat_polls).
-- Those are committed, so the fixes are made here.
--
--   group_messages' read policy   also hides a grey line whose data.actor_id
--                                 is someone the reader blocked (the
--                                 headcount_event line has no user_id)
--   headcount_to_event            a circle's event puts no grey line and no
--                                 event card in the crew chat, which the
--                                 whole group reads: its title stays inside
--                                 the circle
--   resolve_report                the fallback group (the crew message is
--                                 gone) is picked in a fixed order: the one
--                                 the reporter joined first, then group id
--   notify_people                 chat_reaction on a crew message also skips
--                                 anyone who muted the whole group
--                                 (memberships.muted), as its comment says
--   send_message,                 refuse a reply (RD062) to a poll line or a
--   send_group_message            card whose asker the caller blocked
--
-- Nothing new is added: no table, function, grant or error code.


-- group_messages: hide a blocked maker's grey line ------------------------------------

alter policy "Members read their crew chat, less the people they blocked"
  on public.group_messages
  using (
    public.is_group_member(group_id)
    and not exists (
      select 1
        from public.blocks b
       where b.blocker_id = (select auth.uid())
         and (b.blocked_id = group_messages.user_id
              or (group_messages.user_id is null
                  and b.blocked_id::text = group_messages.data ->> 'actor_id')))
  );


-- headcount_to_event: nothing in the crew chat for a circle's event ----------------

CREATE OR REPLACE FUNCTION public.headcount_to_event(headcount_id uuid, event_title text, event_starts_at timestamp with time zone DEFAULT NULL::timestamp with time zone, event_starts_on date DEFAULT NULL::date, event_place_name text DEFAULT NULL::text, event_address text DEFAULT NULL::text, event_note text DEFAULT NULL::text, secret_santa_on boolean DEFAULT false, new_event_id uuid DEFAULT NULL::uuid, event_time_zone text DEFAULT NULL::text, event_repeat_unit text DEFAULT NULL::text, event_repeat_every integer DEFAULT NULL::integer, bring_list_on boolean DEFAULT false, event_circle_id uuid DEFAULT NULL::uuid, event_guests_on boolean DEFAULT false)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Makes an event from an open headcount, in the headcount's group, and
-- returns its id. Anyone in the group may; whoever does hosts it. The event
-- goes through create_event, so it is checked exactly as one from the New
-- event form, with the same arguments but the group. Then:
--   everyone who answered In, is still in the group and is reached by the
--   event (a circle's people, for a circle's event) is marked Going, but
--   not anyone who blocked the maker or whom the maker blocked: they get
--   the invite like everyone else
--   the headcount is closed, and names the event
--   the crew chat gets a grey line (data.line headcount_event, with the
--   maker, the event's title and id) and an event card (kind event, by the
--   maker, data.event_id). Neither is pushed: the new event tells the group
--   itself (event_new). A circle's event gets neither (chat-2 audit): the
--   whole group reads the crew chat, and the title of an event for a
--   circle must not reach anyone outside it. The headcount still names the
--   event, which only its circle can read (can_see_event), so to anyone
--   else the card is simply closed
-- A retry: when the headcount already became the caller's event with this
-- new_event_id, that id is returned and nothing is written.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD066 card_not_found   there is no such headcount, the caller isn't an
--                          active member of its group, or they blocked its
--                          asker
--   RD065 already_an_event the headcount is already an event: someone made
--                          it first. No second event is made
--   RD067 card_closed      its asker closed it
--   RD070 nobody_in        nobody has answered In
--   RD008 event_id_taken   new_event_id is already an event's
--   RD047 too_many_writes  the caller has made rate_events_max_count events
--                          in the last rate_window_minutes
--   and create_event's own: RD049 circle_not_found, 23514 a bad field
-- It holds the headcount's row, so two at once take turns and the second
-- is refused with RD065. Runs as its owner, as the phone has no grant to
-- write rsvps for others or the crew chat; it checks the caller itself.
-- All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target public.headcounts;
  made_event_id uuid;
  made_title text;
  made_circle_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select h.*
    into target
    from public.headcounts h
   where h.id = headcount_to_event.headcount_id
     for update;

  if not found
     or not public.is_group_member(target.group_id)
     or exists (
       select 1 from public.blocks b
        where b.blocker_id = caller
          and b.blocked_id = target.asker_id)
  then
    raise exception using errcode = 'RD066', message = 'card_not_found';
  end if;

  if target.event_id is not null then
    if target.event_id = headcount_to_event.new_event_id
       and exists (
         select 1 from public.events e
          where e.id = target.event_id
            and e.creator_id = caller)
    then
      return target.event_id;
    end if;
    raise exception using errcode = 'RD065', message = 'already_an_event';
  end if;

  if target.closed_at is not null then
    raise exception using errcode = 'RD067', message = 'card_closed';
  end if;

  if not exists (
    select 1
      from public.headcount_answers a
      join public.memberships m
        on m.group_id = target.group_id
       and m.user_id = a.user_id
       and m.left_at is null
     where a.headcount_id = target.id
       and a.answer = 'in')
  then
    raise exception using errcode = 'RD070', message = 'nobody_in';
  end if;

  -- create_event would take an id already in use by the caller as a retry
  -- of that other event; here it is refused.
  if exists (select 1 from public.events e where e.id = headcount_to_event.new_event_id) then
    raise exception using errcode = 'RD008', message = 'event_id_taken';
  end if;

  -- This runs as the owner, so the events insert trigger's rate check
  -- (which counts only the phone's own inserts) doesn't: count it here.
  perform public.check_rate('events');

  made_event_id := public.create_event(
    event_group_id => target.group_id,
    event_title => headcount_to_event.event_title,
    event_starts_at => headcount_to_event.event_starts_at,
    event_starts_on => headcount_to_event.event_starts_on,
    event_place_name => headcount_to_event.event_place_name,
    event_address => headcount_to_event.event_address,
    event_note => headcount_to_event.event_note,
    secret_santa_on => headcount_to_event.secret_santa_on,
    new_event_id => headcount_to_event.new_event_id,
    event_time_zone => headcount_to_event.event_time_zone,
    event_repeat_unit => headcount_to_event.event_repeat_unit,
    event_repeat_every => headcount_to_event.event_repeat_every,
    bring_list_on => headcount_to_event.bring_list_on,
    event_circle_id => headcount_to_event.event_circle_id,
    event_guests_on => headcount_to_event.event_guests_on);

  insert into public.rsvps as r (event_id, user_id, response)
  select made_event_id, a.user_id, 'going'
    from public.headcount_answers a
    join public.memberships m
      on m.group_id = target.group_id
     and m.user_id = a.user_id
     and m.left_at is null
   where a.headcount_id = target.id
     and a.answer = 'in'
     and a.user_id in (
       select x.person from public.event_audience(made_event_id) as x(person))
     and not public.blocked_either_way(a.user_id, caller)
  on conflict on constraint rsvps_pkey do update
    set response = 'going';

  update public.headcounts h
     set closed_at = pg_catalog.now(),
         event_id = made_event_id
   where h.id = target.id;

  select e.title, e.circle_id
    into made_title, made_circle_id
    from public.events e
   where e.id = made_event_id;

  if made_circle_id is not null then
    return made_event_id;
  end if;

  insert into public.group_messages (group_id, user_id, kind, data, created_at)
  values (
    target.group_id,
    null,
    'system',
    pg_catalog.jsonb_build_object(
      'line', 'headcount_event',
      'actor_id', caller,
      'actor_name', (select p.display_name from public.profiles p where p.id = caller),
      'title', made_title,
      'event_id', made_event_id,
      'headcount_id', target.id),
    pg_catalog.clock_timestamp());

  insert into public.group_messages (group_id, user_id, kind, data, created_at)
  values (
    target.group_id,
    caller,
    'event',
    pg_catalog.jsonb_build_object('event_id', made_event_id, 'headcount_id', target.id),
    pg_catalog.clock_timestamp());

  return made_event_id;
end;
$function$;

comment on function public.headcount_to_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean) is
  'Makes an event from an open headcount, through create_event''s rules, in its group, hosted by the caller; marks the In people Going (not across a block with the caller), closes the headcount, and puts a grey line and an event card in the crew chat, unless the event is for a circle. Once only: a second call is refused with RD065. Returns the event''s id. Errors: RD001 not_signed_in, RD066 card_not_found, RD065 already_an_event, RD067 card_closed, RD070 nobody_in, RD008 event_id_taken, RD047 too_many_writes, and create_event''s.';


-- resolve_report: a fixed order for the fallback group ---------------------------------

CREATE OR REPLACE FUNCTION public.resolve_report(report_id uuid, action text)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- action:
--   dismiss        nothing else changes
--   remove_member  the reported person is removed from the group they share
--                  with the reporter, as the owner's remove does
--                  (remove_from_group: left_at set, the live invite revoked).
--                  A crew message's group (chat-2), when the reported
--                  person is still in it; else the reported person's active
--                  group, provided the reporter is or was a member of it.
--                  With more than one, the one the reporter joined first,
--                  then by group id (chat-2 audit)
-- A report of a line in a one-off's chat, or a guest's line on a group
-- event (Sprint 17), has no group to remove them from: remove_member
-- takes the reported person off that event, as the host's remove_guest
-- does (their guest row). The one-off's host stands where a group's owner
-- does: they can't be taken off it (RD022); they can remove a guest
-- themselves with remove_guest.
-- Then the report's resolved_at is set, with resolution dismissed or
-- member_removed. Removing a message comes with chat (Sprint 9).
-- Errors, checked in this order:
--   23514 check_violation      action isn't dismiss or remove_member
--   RD025 report_not_found     no report has that id
--   RD026 report_resolved      the report is already resolved
--   RD023 member_not_found     remove_member, and the reported person isn't
--                              an active member of a group the reporter is
--                              or was in
--   RD022 owner_must_transfer  remove_member, and the reported person owns
--                              that group: ownership has to move first
-- Runs as its caller, which can only be the database's owner (the grants
-- below). All the writes happen, or none do.
declare
  report record;
  reported_event record;
  target_group_id uuid;
  current_owner uuid;
begin
  if action is null or action not in ('dismiss', 'remove_member') then
    raise exception using
      errcode = 'check_violation',
      message = 'action must be dismiss or remove_member',
      constraint = 'resolve_report_action_known';
  end if;

  select r.reporter_id, r.reported_user_id, r.resolved_at, r.message_id
    into report
    from public.reports r
   where r.id = resolve_report.report_id
     for update;

  if not found then
    raise exception using errcode = 'RD025', message = 'report_not_found';
  end if;

  if report.resolved_at is not null then
    raise exception using errcode = 'RD026', message = 'report_resolved';
  end if;

  if action = 'remove_member' then
    select e.id, e.group_id, e.creator_id
      into reported_event
      from public.event_messages m
      join public.events e on e.id = m.event_id
     where m.id = report.message_id;

    if reported_event.id is not null
       and (reported_event.group_id is null
            or exists (
              select 1 from public.event_guests g
               where g.event_id = reported_event.id
                 and g.user_id = report.reported_user_id))
    then
      if reported_event.group_id is null
         and reported_event.creator_id = report.reported_user_id then
        raise exception using errcode = 'RD022', message = 'owner_must_transfer';
      end if;
      delete from public.event_guests g
       where g.event_id = reported_event.id
         and g.user_id = report.reported_user_id;
      if not found then
        raise exception using errcode = 'RD023', message = 'member_not_found';
      end if;
      update public.reports r
         set resolved_at = now(), resolution = 'member_removed'
       where r.id = resolve_report.report_id;
      return;
    end if;

    -- A crew message (chat-2): the group of its crew chat.
    select gm.group_id into target_group_id
      from public.group_messages gm
      join public.memberships m
        on m.group_id = gm.group_id
       and m.user_id = report.reported_user_id
       and m.left_at is null
     where gm.id = report.message_id;

    if target_group_id is null then
      select m.group_id into target_group_id
        from public.memberships m
       where m.user_id = report.reported_user_id
         and m.left_at is null
         and exists (
           select 1 from public.memberships x
            where x.group_id = m.group_id
              and x.user_id = report.reporter_id)
       order by (select x.joined_at
                   from public.memberships x
                  where x.group_id = m.group_id
                    and x.user_id = report.reporter_id),
                m.group_id
       limit 1;
    end if;

    if target_group_id is null then
      raise exception using errcode = 'RD023', message = 'member_not_found';
    end if;

    select g.owner_id into current_owner
      from public.groups g
     where g.id = target_group_id
       for no key update;

    if current_owner = report.reported_user_id then
      raise exception using errcode = 'RD022', message = 'owner_must_transfer';
    end if;

    perform public.remove_from_group(target_group_id, report.reported_user_id);
  end if;

  update public.reports r
     set resolved_at = now(),
         resolution = case action when 'dismiss' then 'dismissed' else 'member_removed' end
   where r.id = resolve_report.report_id;
end;
$function$;


-- notify_people: a crew reaction skips a muted group -----------------------------------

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
-- Only the database's owner runs it: the triggers and functions that tell.
declare
  event_group_id uuid;
  snapshot jsonb := '{}'::jsonb;
  written integer;
  chat_item jsonb;
  person record;
  open_row_id uuid;
  needs_wake boolean := false;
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


-- send_message: no reply to a blocked asker's poll line --------------------------------

CREATE OR REPLACE FUNCTION public.send_message(event_id uuid, client_id uuid, body text, reply_to_id uuid DEFAULT NULL::uuid, mentions uuid[] DEFAULT NULL::uuid[])
 RETURNS event_messages
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Posts a text message, trimmed, and returns its row. Tells every person
-- the event reaches but the caller and anyone who has blocked them
-- (chat_message, through notify_people). Works on a scheduled event, an
-- event that is over, and a date poll still picking its day.
-- reply_to_id (chat-1): the text message of this chat it answers, which the
-- caller can read, or (chat-2) a poll's grey line. It is kept in
-- reply_to_id, and as text in data.reply_to.
-- mentions (chat-1): up to 20 people the event reaches, kept once each, in
-- the order given, as text in data.mentions. Each gets a chat_mention push,
-- even with the chat muted, in place of the chat_message one; never the
-- caller. Someone blocked either way with the caller is dropped from the
-- mentions, without an error, so nothing tells the sender of a block
-- (chat-2). Null or empty: no mentions.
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
--   RD062 bad_reply           reply_to_id isn't a text message or a poll's
--                             line of this chat the caller can read, or
--                             it is the line of a poll whose asker the
--                             caller blocked (data.actor_id; chat-2 audit)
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
       and (o.kind = 'text'
            or (o.kind = 'system' and coalesce(o.data ->> 'line', '') = 'poll'))
       and not exists (
         select 1
           from public.blocks b
          where b.blocker_id = caller
            and (b.blocked_id = o.user_id
                 or b.blocked_id::text = o.data ->> 'actor_id'
                 or exists (
                   select 1
                     from public.chat_polls p
                    where p.event_message_id = o.id
                      and p.asker_id = b.blocked_id)));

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
         where not public.blocked_either_way(u.person, caller)
         group by u.person
      ) x;

    if mentioned is not null then
      message_data := message_data || pg_catalog.jsonb_build_object('mentions', mentioned);
    end if;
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
$function$;


-- send_group_message: no reply to a blocked asker's card -------------------------------

CREATE OR REPLACE FUNCTION public.send_group_message(group_id uuid, client_id uuid, body text, reply_to_id uuid DEFAULT NULL::uuid, mentions uuid[] DEFAULT NULL::uuid[])
 RETURNS group_messages
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Posts a text message, trimmed, in the group's crew chat, and returns its
-- row. Tells every active member of the group but the caller and anyone
-- who has blocked them (crew_message, through notify_people).
-- reply_to_id: a text message or a card (headcount, poll) of this crew chat
-- that the caller can read. It is kept in reply_to_id, and as text in
-- data.reply_to.
-- mentions: up to 20 active members of the group, kept once each, in the
-- order given, as text in data.mentions. Each gets a chat_mention push, even
-- with the crew chat muted, in place of the crew_message one; never the
-- caller. Someone blocked either way with the caller is dropped, without an
-- error. Null or empty: no mentions.
-- A retry: when the caller already posted a message with this client_id in
-- this group, that row is returned, nothing is written and nobody is told
-- again.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD006 not_a_member        there is no such group, or the caller isn't
--                             an active member of it
--   RD030 client_id_taken     the caller used this client_id for another
--                             message
--   RD062 bad_reply           reply_to_id isn't a text message or a card of
--                             this crew chat the caller can read, or it is
--                             a card whose asker the caller blocked
--                             (chat-2 audit)
--   RD063 bad_mentions        more than 20 mentions, an empty one, or
--                             someone who isn't an active member
--   RD047 too_many_writes     the caller has sent rate_messages_max_count
--                             messages in the last rate_window_minutes
--   23514 check_violation     the text, once trimmed, is empty, only spaces
--                             or invisible, has a control or text-direction
--                             character, or is longer than
--                             chat_message_max_length
--   23502 not_null_violation  no client_id
-- It takes the crew chat's lock, so two sends to one chat take turns (one
-- bell row per person, and a retry that finds the first). Runs as its owner,
-- because the phone has no grant on group_messages or notifications; it
-- checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  mentions_max constant integer := 20;
  posted public.group_messages;
  people uuid[];
  mentioned jsonb;
  message_data jsonb := '{}'::jsonb;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(send_group_message.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('group_chat:' || send_group_message.group_id::text, 0));

  select m.*
    into posted
    from public.group_messages m
   where m.user_id = caller
     and m.client_id = send_group_message.client_id;

  if found then
    if posted.group_id <> send_group_message.group_id or posted.kind <> 'text' then
      raise exception using errcode = 'RD030', message = 'client_id_taken';
    end if;
    return posted;
  end if;

  if send_group_message.reply_to_id is not null then
    perform 1
      from public.group_messages o
     where o.id = send_group_message.reply_to_id
       and o.group_id = send_group_message.group_id
       and o.kind in ('text', 'headcount', 'poll')
       and not exists (
         select 1
           from public.blocks b
          where b.blocker_id = caller
            and (b.blocked_id = o.user_id
                 or b.blocked_id::text = o.data ->> 'actor_id'
                 or exists (
                   select 1
                     from public.chat_polls p
                    where p.group_message_id = o.id
                      and p.asker_id = b.blocked_id)
                 or exists (
                   select 1
                     from public.headcounts hc
                    where hc.message_id = o.id
                      and hc.asker_id = b.blocked_id)));

    if not found then
      raise exception using errcode = 'RD062', message = 'bad_reply';
    end if;

    message_data := message_data
      || pg_catalog.jsonb_build_object('reply_to', send_group_message.reply_to_id::text);
  end if;

  if coalesce(pg_catalog.cardinality(send_group_message.mentions), 0) > 0 then
    if pg_catalog.cardinality(send_group_message.mentions) > mentions_max
       or exists (
         select 1
           from pg_catalog.unnest(send_group_message.mentions) as u(person)
          where u.person is null
             or not exists (
                  select 1
                    from public.memberships m
                   where m.group_id = send_group_message.group_id
                     and m.user_id = u.person
                     and m.left_at is null))
    then
      raise exception using errcode = 'RD063', message = 'bad_mentions';
    end if;

    select pg_catalog.jsonb_agg(x.person::text order by x.place)
      into mentioned
      from (
        select u.person, min(u.place) as place
          from pg_catalog.unnest(send_group_message.mentions) with ordinality as u(person, place)
         where not public.blocked_either_way(u.person, caller)
         group by u.person
      ) x;

    if mentioned is not null then
      message_data := message_data || pg_catalog.jsonb_build_object('mentions', mentioned);
    end if;
  end if;

  perform public.check_rate('messages');

  insert into public.group_messages as m (group_id, user_id, kind, body, client_id, reply_to_id, data)
  values (
    send_group_message.group_id,
    caller,
    'text',
    pg_catalog.regexp_replace(coalesce(send_group_message.body, ''), '^\s+|\s+$', '', 'g'),
    send_group_message.client_id,
    send_group_message.reply_to_id,
    message_data)
  returning m.* into posted;

  select pg_catalog.array_agg(m.user_id)
    into people
    from public.memberships m
   where m.group_id = send_group_message.group_id
     and m.left_at is null;

  perform public.notify_people(
    people, 'crew_message', null, caller,
    pg_catalog.jsonb_build_object('message_id', posted.id)
    || case when mentioned is null then '{}'::jsonb
            else pg_catalog.jsonb_build_object('mentions', mentioned) end,
    send_group_message.group_id);

  if mentioned is not null then
    perform public.notify_people(
      array(select pg_catalog.jsonb_array_elements_text(mentioned)::uuid),
      'chat_mention', null, caller,
      pg_catalog.jsonb_build_object('message_id', posted.id),
      send_group_message.group_id);
  end if;

  return posted;
end;
$function$;
