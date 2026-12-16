-- Chat piece 6 follow-up (chat-6/plus-menu): Make an event and Start a date
-- poll in the crew chat's + menu, landing as a card in the chat.
--
-- Caleb, Dec 16, 2026: the crew chat's + offers Make an event, Start a date
-- poll, Ask who's free and Poll, in that order, and what is made from it
-- lands in the chat as its live card (piece 5), as a plan made from a
-- message does. With no message to hang it under, it sits at its own time,
-- at the bottom.
--
-- New here:
--   mark_made_in_crew_chat  writes the line for an event or a date poll the
--                           phone has just made with create_event or
--                           create_poll, from the + of the crew chat of the
--                           group it is in. The same line as
--                           mark_made_from_message (event_made,
--                           poll_started), less source_id: there is no
--                           message. The thing is made by those functions,
--                           unchanged; this only checks the caller made it,
--                           lately, in that group, and that it has no line
--                           yet
--
-- Changed: group_messages_made_line_known now lets an event_made or
-- poll_started line leave source_id out. Every other part of its rule
-- stands: when source_id is there it is still text, and nothing else is
-- allowed in the data. event_messages_made_line_known still asks for
-- source_id: an event's chat makes no new plan (Caleb, Dec 15), so its
-- lines always come from a message. Both rules now also refuse a line with
-- a key missing, which chat-4's let through (see below).
--
-- The line (crew chat only): a system row, no user_id, empty body, with data
--   line        event_made or poll_started
--   actor_id    the caller, as text
--   actor_name  their name then
--   made_id     the event (a date poll is an event), as text
-- Ids only, as chat-4's lines: someone in the crew chat who can't see the
-- event (a circle's they aren't in) reads only "Sam made an event". It
-- sends no push: the event sends its own (event_new, poll_new). It clears
-- with the crew chat, after crew_chat_keep_days, like any message.
--
-- Who may: an active member of the group, for an event or a date poll they
-- made in that group in the last made_line_window_minutes (app_config,
-- chat-4), once. The line hides from a reader who blocked its maker, as the
-- crew chat already hides any grey line by someone the reader blocked
-- (chat-2 audit). No table, policy or grant on a table changes: nothing is
-- written from the phone; the function runs as its owner and checks the
-- caller itself.
--
-- Phones before this change: the line's data has no source_id, and a phone
-- built before it reads source_id as text. None has shipped with the crew
-- chat's made lines (pieces 4 to 6 ship together), so none meets it.
--
-- Errors (all used before; none new):
--   RD001  not_signed_in   no signed-in caller
--   22023  invalid_parameter_value  made_kind isn't event or poll
--   RD006  not_a_member    the caller isn't an active member of the group,
--                          or there is no such group
--   RD076  made_not_found  no event or date poll (as made_kind says) with
--                          that id made by the caller in the window
--   RD074  no_event_here   it was made in another group, or is a one-off
--   RD077  already_marked  it has its line already, in either chat. A
--                          retry after a lost answer gets this, and the
--                          phone takes it as done


-- A made line in the crew chat may leave source_id out --------------------------------
--
-- chat-4's two rules read jsonb_typeof(...) = 'string', which is null, not
-- false, for a key that isn't there, and a check that comes out null
-- passes: a line with no actor_id, source_id or made_id got through. Both
-- are written again here with each key's type read as '' when it is
-- missing, so a missing key fails. Only the server writes these lines, and
-- every line it has written has all three, so no row breaks the new rules.

alter table public.event_messages
  drop constraint event_messages_made_line_known;

alter table public.event_messages
  add constraint event_messages_made_line_known
    check (kind <> 'system'
           or coalesce(data ->> 'line', '') not in
                ('bring_added', 'cost_split', 'event_made', 'poll_started')
           or ((data - 'line' - 'actor_id' - 'actor_name' - 'source_id' - 'made_id') = '{}'::jsonb
               and coalesce(jsonb_typeof(data -> 'actor_id'), '') = 'string'
               and coalesce(jsonb_typeof(data -> 'source_id'), '') = 'string'
               and coalesce(jsonb_typeof(data -> 'made_id'), '') = 'string'));

alter table public.group_messages
  drop constraint group_messages_made_line_known;

alter table public.group_messages
  add constraint group_messages_made_line_known
    check (kind <> 'system'
           or coalesce(data ->> 'line', '') not in
                ('bring_added', 'cost_split', 'event_made', 'poll_started')
           or ((data - 'line' - 'actor_id' - 'actor_name' - 'source_id' - 'made_id') = '{}'::jsonb
               and coalesce(jsonb_typeof(data -> 'actor_id'), '') = 'string'
               and (coalesce(jsonb_typeof(data -> 'source_id'), '') = 'string'
                    or (not data ? 'source_id'
                        and data ->> 'line' in ('event_made', 'poll_started')))
               and coalesce(jsonb_typeof(data -> 'made_id'), '') = 'string'));

comment on column public.group_messages.data is
  'A text message''s: reply_to (the id, as text, of the message it answers, kept when that one goes) and mentions (the ids, as text, of the 1 to 20 people it mentions). A headcount card''s: headcount_id. A poll card''s: poll_id. An event card''s: event_id and headcount_id. A system line''s snapshot: line (headcount_event), actor_id, actor_name, title, event_id, headcount_id; or, for something made from a message (chat-4), line (event_made, poll_started), actor_id, actor_name, source_id (the message), made_id (the event), ids only; or, for one made from the chat''s + (chat-6/plus-menu), the same less source_id.';


-- mark_made_in_crew_chat -------------------------------------------------------------------

create function public.mark_made_in_crew_chat(group_id uuid, made_kind text, made_id uuid)
 returns uuid
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Writes the line in group_id's crew chat for an event or a date poll the
-- caller has just made there from the chat's +, and returns the line's id.
-- made_kind and made_id:
--   event  an event made with create_event (no date poll days): event_made
--   poll   a date poll made with create_poll (an event with date poll days,
--          picked since or not): poll_started
-- The caller made it (creator_id) no more than made_line_window_minutes
-- ago, in group_id, and it has no line yet in either chat. The thing was
-- checked by its own function as it was made; nothing about it is changed
-- here. Sends no push.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   22023 invalid_parameter_value  made_kind isn't event or poll
--   RD006 not_a_member      not an active member of group_id
--   RD076 made_not_found    nothing of that kind with that id made by the
--                           caller in the window
--   RD074 no_event_here     made in another group, or a one-off
--   RD077 already_marked    it has its line already
-- Holds a lock on the thing made, as mark_made_from_message does, so two
-- calls for it take turns and the second finds the first's line.
declare
  caller constant uuid := auth.uid();
  window_minutes integer;
  made_group uuid;
  line_kind text;
  line_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if mark_made_in_crew_chat.made_kind is null
     or mark_made_in_crew_chat.made_kind not in ('event', 'poll') then
    raise exception using
      errcode = 'invalid_parameter_value',
      message = 'made_kind is not event or poll';
  end if;

  if mark_made_in_crew_chat.group_id is null
     or not public.is_group_member(mark_made_in_crew_chat.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if mark_made_in_crew_chat.made_id is null then
    raise exception using errcode = 'RD076', message = 'made_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('made_line:' || mark_made_in_crew_chat.made_id::text, 0));

  select (c.value #>> '{}')::integer into window_minutes
    from public.app_config c where c.key = 'made_line_window_minutes';
  if window_minutes is null then
    raise exception 'app_config has no value for made_line_window_minutes';
  end if;

  select e.group_id
    into made_group
    from public.events e
   where e.id = mark_made_in_crew_chat.made_id
     and e.creator_id = caller
     and e.created_at >= pg_catalog.now() - pg_catalog.make_interval(mins => window_minutes)
     and exists (
           select 1
             from public.date_poll_options o
            where o.event_id = e.id) = (mark_made_in_crew_chat.made_kind = 'poll');

  if not found then
    raise exception using errcode = 'RD076', message = 'made_not_found';
  end if;

  if made_group is distinct from mark_made_in_crew_chat.group_id then
    raise exception using errcode = 'RD074', message = 'no_event_here';
  end if;

  if exists (
       select 1
         from public.event_messages m
        where m.kind = 'system'
          and m.data ? 'made_id'
          and m.data ->> 'made_id' = mark_made_in_crew_chat.made_id::text)
     or exists (
       select 1
         from public.group_messages m
        where m.kind = 'system'
          and m.data ? 'made_id'
          and m.data ->> 'made_id' = mark_made_in_crew_chat.made_id::text)
  then
    raise exception using errcode = 'RD077', message = 'already_marked';
  end if;

  line_kind := case mark_made_in_crew_chat.made_kind
                 when 'event' then 'event_made'
                 else 'poll_started'
               end;

  insert into public.group_messages (group_id, user_id, kind, data, created_at)
  values (
    mark_made_in_crew_chat.group_id,
    null,
    'system',
    public.chat_made_line_data(line_kind, null, mark_made_in_crew_chat.made_id) - 'source_id',
    pg_catalog.clock_timestamp())
  returning id into line_id;

  return line_id;
end;
$function$;

comment on function public.mark_made_in_crew_chat(uuid, text, uuid) is
  'Chat piece 6 follow-up (+ menu): writes the line in a group''s crew chat for an event (event_made) or a date poll (poll_started) the caller made in that group in the last made_line_window_minutes, with no source message. Once per thing made. Returns the line''s id. Errors: RD001 not_signed_in, 22023 a bad made_kind, RD006 not_a_member, RD076 made_not_found, RD074 no_event_here, RD077 already_marked.';

revoke all on function public.mark_made_in_crew_chat(uuid, text, uuid) from public, anon, authenticated;
grant execute on function public.mark_made_in_crew_chat(uuid, text, uuid) to authenticated;
