-- Chat piece 4 (chat-4), Part A: making a plan from a message, and the grey
-- line that says so.
--
-- Hold a message, pick an action, and the usual form opens filled in. Once
-- the thing is made, a grey line sits under the message it came from. The
-- plan is docs/sprints/chat-4-plan.md; the names and the line's shape were
-- agreed for every part of pieces 4 to 6 in chat-4-6-together.md.
--
-- New here:
--   bring_from_message      adds an item to the event's bring list from a
--                           message, as add_slot does; with bring_it set it
--                           also claims the item for the caller and gives up
--                           their current claim on the event. Then it writes
--                           the line. All of it, or none
--   mark_made_from_message  writes the line for an event, a date poll or a
--                           cost the phone has just made with create_event,
--                           create_poll or add_expense (money-1's split). The
--                           thing is made by those, unchanged; this only
--                           checks the caller made it, lately, in the chat's
--                           group (or, for a cost, on the chat's event), and
--                           that it has no line yet
--   made_line_window_minutes  app_config (10): how long after a thing is
--                           made its line may still be written
--   chat_made_source        internal: the message a plan is made from, with
--                           every check on it
--   chat_made_line_data     internal: the line's data
--   event_messages_made_line_known, group_messages_made_line_known
--                           a made line's data holds exactly line, actor_id,
--                           actor_name, source_id and made_id
--   event_messages_one_made_line, group_messages_one_made_line
--                           one line per thing made, in each chat table
--
-- The line (both chats): a system row, no user_id, empty body, with data
--   line        bring_added, cost_split, event_made or poll_started
--   actor_id    who made it (the caller), as text
--   actor_name  their name then, as every other grey line keeps it
--   source_id   the message it came from, as text. No foreign key: the line
--               stays when the message goes, and the phone then places it
--               by its own time
--   made_id     the slot (bring_added), the expense (cost_split), or the
--               event (event_made, poll_started; a date poll is an event),
--               as text
-- Ids only. Nothing about the thing made (no title, label or amount) is in
-- the row: the phone reads those from the thing itself, under its own
-- access rules, so someone who reads the chat but can't see the thing (an
-- event for a circle they aren't in) learns only that "Sam made an event".
-- It sends no push: what was made sends its own (event_new, poll_new,
-- expense_new), and the bring list sends none, as today. It follows its
-- chat's life: an event chat's line goes with the cancel and the 7-day
-- clear, a crew chat's after crew_chat_keep_days, like any message.
--
-- Who may: anyone who can read the chat the message is in, on a text
-- message nobody in the pair (the caller and its writer) has blocked; and
-- only for what they could make anyway (add_slot's checks, or the thing
-- itself made through its own function). Split it only on the caller's own
-- message. A crew chat message leads only to an event or a date poll of
-- that group: no bring list or cost, as there is no event.
--
-- Access: no new table. A made line in an event chat by someone the reader
-- blocked is now hidden, as the crew chat already hides any grey line by
-- someone the reader blocked (chat-2 audit): the event_messages read policy
-- gains that one case. Every other line reads as before. Nothing is written
-- from the phone: the two functions run as their owner and check the
-- caller themselves.
--
-- Version 1.5 phones: a 1.5 phone reads an event chat's system row by
-- data.change and leaves out a row it doesn't know (ChatLine.fromData), so
-- it shows none of these lines. Its own calls are untouched: no existing
-- function changes here.
--
-- Errors the new functions raise. New here (RD072 to RD079 were set aside
-- for this part; RD078 and RD079 stay free):
--   RD072  message_not_found  no such message in either chat, the caller
--                             can't read its chat, or the caller and its
--                             writer blocked one another (either way)
--   RD073  not_a_message      the message is a grey line or a card, not a
--                             text message
--   RD074  no_event_here      a bring item or a cost from a crew chat
--                             message; or an event or a date poll made in
--                             another group than the chat's
--   RD075  not_your_message   a cost from someone else's message
--   RD076  made_not_found     nothing of that kind with that id, not made
--                             by the caller, made more than
--                             made_line_window_minutes ago, or a cost on
--                             another event than the chat's
--   RD077  already_marked     the thing made already has its line
-- Used again: RD001 not_signed_in, RD015 event_cancelled, RD039
-- bring_list_off, RD044 too_many_slots, 23514 a bad label, 22023 a made_kind
-- that is not event, poll or cost.
-- The next free code after this piece and chat-5's (RD080 to RD084) is
-- RD085.


-- Shared values -------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('made_line_window_minutes', '10');


-- The line's shape, and one line per thing made -----------------------------------------

alter table public.event_messages
  add constraint event_messages_made_line_known
    check (kind <> 'system'
           or coalesce(data ->> 'line', '') not in
                ('bring_added', 'cost_split', 'event_made', 'poll_started')
           or ((data - 'line' - 'actor_id' - 'actor_name' - 'source_id' - 'made_id') = '{}'::jsonb
               and jsonb_typeof(data -> 'actor_id') = 'string'
               and jsonb_typeof(data -> 'source_id') = 'string'
               and jsonb_typeof(data -> 'made_id') = 'string'));

alter table public.group_messages
  add constraint group_messages_made_line_known
    check (kind <> 'system'
           or coalesce(data ->> 'line', '') not in
                ('bring_added', 'cost_split', 'event_made', 'poll_started')
           or ((data - 'line' - 'actor_id' - 'actor_name' - 'source_id' - 'made_id') = '{}'::jsonb
               and jsonb_typeof(data -> 'actor_id') = 'string'
               and jsonb_typeof(data -> 'source_id') = 'string'
               and jsonb_typeof(data -> 'made_id') = 'string'));

-- Also how mark_made_from_message finds a line already written.
create unique index event_messages_one_made_line
  on public.event_messages ((data ->> 'made_id'))
  where kind = 'system' and data ? 'made_id';

create unique index group_messages_one_made_line
  on public.group_messages ((data ->> 'made_id'))
  where kind = 'system' and data ? 'made_id';

comment on column public.event_messages.data is
  'A system line''s snapshot. A plan change''s: change (edited, picked, cancelled), actor_id, actor_name, and the new time or place. A chat poll''s: line (poll), poll_id, actor_id. Something made from a message (chat-4): line (bring_added, cost_split, event_made, poll_started), actor_id, actor_name, source_id (the message), made_id (the slot, the expense or the event), ids only. A text message''s: reply_to, the id (as text) of the message it answers, kept when that one goes; mentions, the ids (as text) of the 1 to 20 people it mentions. Empty when it has neither.';
comment on column public.group_messages.data is
  'A text message''s: reply_to (the id, as text, of the message it answers, kept when that one goes) and mentions (the ids, as text, of the 1 to 20 people it mentions). A headcount card''s: headcount_id. A poll card''s: poll_id. An event card''s: event_id and headcount_id. A system line''s snapshot: line (headcount_event), actor_id, actor_name, title, event_id, headcount_id; or, for something made from a message (chat-4), line (event_made, poll_started), actor_id, actor_name, source_id (the message), made_id (the event), ids only.';


-- event_messages: hide a blocked maker's made line ---------------------------------------

alter policy "Members read their group's chats, less the people they blocked" on public.event_messages
  using (event_id = any ((select public.my_event_ids())::uuid[])
         and not exists (
           select 1
             from public.blocks b
            where b.blocker_id = (select auth.uid())
              and (b.blocked_id = event_messages.user_id
                   or (event_messages.user_id is null
                       and event_messages.data ? 'made_id'
                       and b.blocked_id::text = event_messages.data ->> 'actor_id'))));


-- chat_made_source ------------------------------------------------------------------------

create function public.chat_made_source(
  message_id uuid,
  out event_id uuid,
  out group_id uuid,
  out user_id uuid)
 language plpgsql
 stable
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The text message a plan is made from, in an event chat (event_id set,
-- group_id the event's group, which a one-off doesn't have) or a crew chat
-- (event_id null, group_id set), and its writer. Internal: for
-- bring_from_message and mark_made_from_message, which have checked there
-- is a caller. Errors, checked in this order:
--   RD072 message_not_found  no such message in either chat, the caller
--                            can't read its chat (can_see_event, or an
--                            active member of the crew's group), or the
--                            caller and its writer blocked one another,
--                            either way. One error, so nothing is revealed
--   RD073 not_a_message      a grey line or a card
declare
  caller constant uuid := auth.uid();
  found_kind text;
begin
  select m.event_id, e.group_id, m.user_id, m.kind
    into event_id, group_id, user_id, found_kind
    from public.event_messages m
    join public.events e on e.id = m.event_id
   where m.id = chat_made_source.message_id;

  if found then
    if not public.can_see_event(event_id) then
      raise exception using errcode = 'RD072', message = 'message_not_found';
    end if;
  else
    select m.group_id, m.user_id, m.kind
      into group_id, user_id, found_kind
      from public.group_messages m
     where m.id = chat_made_source.message_id;

    if not found or not public.is_group_member(group_id) then
      raise exception using errcode = 'RD072', message = 'message_not_found';
    end if;
  end if;

  if user_id is not null and public.blocked_either_way(caller, user_id) then
    raise exception using errcode = 'RD072', message = 'message_not_found';
  end if;

  if found_kind <> 'text' then
    raise exception using errcode = 'RD073', message = 'not_a_message';
  end if;
end;
$function$;

comment on function public.chat_made_source(uuid) is
  'Internal (chat-4): the text message a plan is made from, in an event chat or a crew chat, with its event, group and writer; refuses one the caller can''t read or is blocked from either way (RD072), and a grey line or a card (RD073). Nobody may call it from the app.';

revoke all on function public.chat_made_source(uuid) from public, anon, authenticated;


-- chat_made_line_data -----------------------------------------------------------------------

create function public.chat_made_line_data(line text, source_id uuid, made_id uuid)
 returns jsonb
 language sql
 stable
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The made line's data, for the caller: ids only, and the caller's name as
-- every grey line keeps its actor's.
  select pg_catalog.jsonb_build_object(
    'line', chat_made_line_data.line,
    'actor_id', (select auth.uid())::text,
    'actor_name', (select p.display_name from public.profiles p where p.id = (select auth.uid())),
    'source_id', chat_made_line_data.source_id::text,
    'made_id', chat_made_line_data.made_id::text);
$function$;

comment on function public.chat_made_line_data(text, uuid, uuid) is
  'Internal (chat-4): a made line''s data for the caller: line, actor_id, actor_name, source_id and made_id, ids as text. Nobody may call it from the app.';

revoke all on function public.chat_made_line_data(text, uuid, uuid) from public, anon, authenticated;


-- bring_from_message ----------------------------------------------------------------------

create function public.bring_from_message(message_id uuid, label text, bring_it boolean default false)
 returns uuid
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Adds label to the bring list of the event whose chat the message is in,
-- as add_slot does (the label trimmed; the same people, the same limits),
-- and writes the grey line under the message (bring_added). Returns the new
-- item's id. With bring_it set, the item is claimed for the caller, and the
-- thing they were bringing on this event, if any, goes back to open: one
-- each still holds, so the swap is made here, all in one go, never half
-- done. Without it the item goes on open. Sends no push, as add_slot.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD072 message_not_found no such message, the caller can't read its
--                           chat, or a block either way with its writer
--   RD073 not_a_message     a grey line or a card
--   RD074 no_event_here     a crew chat message: there is no bring list
--   RD015 event_cancelled   the event is cancelled
--   RD039 bring_list_off    the event's bring list is off
--   23514 check_violation   the label is empty once trimmed, breaks a name
--                           rule, or is longer than slot_label_max_length
--   RD044 too_many_slots    the event has slots_max_per_event things
-- Holds the event's row to the end, as add_slot does, so two adds take
-- turns on the count and an add and a cancel take turns (a cancel that
-- wins deletes the line with the chat, and clears the list).
declare
  caller constant uuid := auth.uid();
  source record;
  event_status text;
  list_on boolean;
  made_slot uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select * into source from public.chat_made_source(bring_from_message.message_id);

  if source.event_id is null then
    raise exception using errcode = 'RD074', message = 'no_event_here';
  end if;

  select e.status, e.bring_list_on
    into event_status, list_on
    from public.events e
   where e.id = source.event_id
     for no key update;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if not list_on then
    raise exception using errcode = 'RD039', message = 'bring_list_off';
  end if;

  insert into public.slots (event_id, label, added_by)
  values (
    source.event_id,
    pg_catalog.regexp_replace(coalesce(bring_from_message.label, ''), '^\s+|\s+$', '', 'g'),
    caller)
  returning id into made_slot;

  if coalesce(bring_from_message.bring_it, false) then
    update public.slots s
       set claimed_by = null,
           claimed_at = null
     where s.event_id = source.event_id
       and s.claimed_by = caller;

    update public.slots s
       set claimed_by = caller,
           claimed_at = pg_catalog.now()
     where s.id = made_slot;
  end if;

  insert into public.event_messages (event_id, user_id, kind, data, created_at)
  values (
    source.event_id,
    null,
    'system',
    public.chat_made_line_data('bring_added', bring_from_message.message_id, made_slot),
    pg_catalog.clock_timestamp());

  return made_slot;
end;
$function$;

comment on function public.bring_from_message(uuid, text, boolean) is
  'Chat piece 4: adds an item to the bring list of the event whose chat the message is in, as add_slot does, and writes the grey line under the message (data.line bring_added). With bring_it, claims it for the caller and gives up their current claim on the event, all in one go. Returns the item''s id. Errors: RD001 not_signed_in, RD072 message_not_found, RD073 not_a_message, RD074 no_event_here, RD015 event_cancelled, RD039 bring_list_off, 23514 a bad label, RD044 too_many_slots.';

revoke all on function public.bring_from_message(uuid, text, boolean) from public, anon, authenticated;
grant execute on function public.bring_from_message(uuid, text, boolean) to authenticated;


-- mark_made_from_message ------------------------------------------------------------------

create function public.mark_made_from_message(message_id uuid, made_kind text, made_id uuid)
 returns uuid
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Writes the grey line under the message for something the caller has just
-- made from it, and returns the line's id. made_kind and made_id:
--   event  an event made with create_event (no date poll days), in the
--          chat's group (a one-off for a one-off's chat): event_made
--   poll   a date poll made with create_poll (an event with date poll
--          days, picked since or not), in the chat's group: poll_started
--   cost   a cost added with add_expense, the caller paying, on the chat's
--          event, from the caller's own message: cost_split
-- In each case the caller made it (creator_id, or payer_id for a cost) no
-- more than made_line_window_minutes ago, and it has no line yet. The line
-- goes in the message's chat. The thing was checked by its own function as
-- it was made; nothing about it is changed here. Sends no push.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   22023 invalid_parameter_value  made_kind isn't event, poll or cost
--   RD072 message_not_found no such message, the caller can't read its
--                           chat, or a block either way with its writer
--   RD073 not_a_message     a grey line or a card
--   RD015 event_cancelled   the message's event is cancelled
--   RD074 no_event_here     a cost from a crew chat message
--   RD075 not_your_message  a cost from someone else's message
--   RD076 made_not_found    nothing of that kind with that id made by the
--                           caller in the window, or a cost on another event
--   RD074 no_event_here     an event or a poll in another group than the
--                           chat's
--   RD077 already_marked    it has its line already. A retry from the
--                           phone's outbox after a lost answer gets this,
--                           and takes it as done
-- Holds a lock on the thing made, so two calls for it take turns and the
-- second finds the first's line. For an event chat it also holds the
-- event's row, as bring_from_message, so a line and a cancel take turns.
declare
  caller constant uuid := auth.uid();
  source record;
  window_minutes integer;
  made_group uuid;
  made_event uuid;
  line_kind text;
  line_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if mark_made_from_message.made_kind is null
     or mark_made_from_message.made_kind not in ('event', 'poll', 'cost') then
    raise exception using
      errcode = 'invalid_parameter_value',
      message = 'made_kind is not event, poll or cost';
  end if;

  select * into source from public.chat_made_source(mark_made_from_message.message_id);

  if source.event_id is not null then
    perform 1
      from public.events e
     where e.id = source.event_id
       and e.status = 'cancelled';

    if found then
      raise exception using errcode = 'RD015', message = 'event_cancelled';
    end if;
  end if;

  if mark_made_from_message.made_kind = 'cost' then
    if source.event_id is null then
      raise exception using errcode = 'RD074', message = 'no_event_here';
    end if;

    if source.user_id is distinct from caller then
      raise exception using errcode = 'RD075', message = 'not_your_message';
    end if;
  end if;

  if mark_made_from_message.made_id is null then
    raise exception using errcode = 'RD076', message = 'made_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('made_line:' || mark_made_from_message.made_id::text, 0));

  select (c.value #>> '{}')::integer into window_minutes
    from public.app_config c where c.key = 'made_line_window_minutes';
  if window_minutes is null then
    raise exception 'app_config has no value for made_line_window_minutes';
  end if;

  if mark_made_from_message.made_kind = 'cost' then
    select x.event_id
      into made_event
      from public.expenses x
     where x.id = mark_made_from_message.made_id
       and x.payer_id = caller
       and x.created_at >= pg_catalog.now() - pg_catalog.make_interval(mins => window_minutes);

    if not found or made_event <> source.event_id then
      raise exception using errcode = 'RD076', message = 'made_not_found';
    end if;

    line_kind := 'cost_split';
  else
    select e.group_id
      into made_group
      from public.events e
     where e.id = mark_made_from_message.made_id
       and e.creator_id = caller
       and e.created_at >= pg_catalog.now() - pg_catalog.make_interval(mins => window_minutes)
       and exists (
             select 1
               from public.date_poll_options o
              where o.event_id = e.id) = (mark_made_from_message.made_kind = 'poll');

    if not found then
      raise exception using errcode = 'RD076', message = 'made_not_found';
    end if;

    if made_group is distinct from source.group_id then
      raise exception using errcode = 'RD074', message = 'no_event_here';
    end if;

    line_kind := case mark_made_from_message.made_kind
                   when 'event' then 'event_made'
                   else 'poll_started'
                 end;
  end if;

  if exists (
       select 1
         from public.event_messages m
        where m.kind = 'system'
          and m.data ? 'made_id'
          and m.data ->> 'made_id' = mark_made_from_message.made_id::text)
     or exists (
       select 1
         from public.group_messages m
        where m.kind = 'system'
          and m.data ? 'made_id'
          and m.data ->> 'made_id' = mark_made_from_message.made_id::text)
  then
    raise exception using errcode = 'RD077', message = 'already_marked';
  end if;

  if source.event_id is not null then
    -- Take turns with a cancel, which deletes the chat.
    perform 1
      from public.events e
     where e.id = source.event_id
       for no key update;

    perform 1
      from public.events e
     where e.id = source.event_id
       and e.status = 'cancelled';

    if found then
      raise exception using errcode = 'RD015', message = 'event_cancelled';
    end if;

    insert into public.event_messages (event_id, user_id, kind, data, created_at)
    values (
      source.event_id,
      null,
      'system',
      public.chat_made_line_data(line_kind, mark_made_from_message.message_id, mark_made_from_message.made_id),
      pg_catalog.clock_timestamp())
    returning id into line_id;
  else
    insert into public.group_messages (group_id, user_id, kind, data, created_at)
    values (
      source.group_id,
      null,
      'system',
      public.chat_made_line_data(line_kind, mark_made_from_message.message_id, mark_made_from_message.made_id),
      pg_catalog.clock_timestamp())
    returning id into line_id;
  end if;

  return line_id;
end;
$function$;

comment on function public.mark_made_from_message(uuid, text, uuid) is
  'Chat piece 4: writes the grey line under a message for an event (event_made), a date poll (poll_started) or a cost (cost_split, only from the caller''s own message, on the chat''s event) that the caller made from it in the last made_line_window_minutes, in the chat''s group. Once per thing made. Returns the line''s id. Errors: RD001 not_signed_in, 22023 a bad made_kind, RD072 message_not_found, RD073 not_a_message, RD015 event_cancelled, RD074 no_event_here, RD075 not_your_message, RD076 made_not_found, RD077 already_marked.';

revoke all on function public.mark_made_from_message(uuid, text, uuid) from public, anon, authenticated;
grant execute on function public.mark_made_from_message(uuid, text, uuid) to authenticated;
