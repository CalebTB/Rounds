-- Search piece 1 · Part A2: search asks for Rounds+
-- (docs/sprints/limits-search-plan.md, amendment 1: search-1, Builds 5 and
-- Decided 2 and 17; Caleb, Dec 27, 2026).
--
-- Search is for a group with Rounds+, and hidden on the phone until a group
-- has it. Hiding it isn't enough: search_group answered every group, so
-- anyone in a free group could still call it. Now it asks group_has_plus,
-- the one question every paid rule asks, and refuses a group without it:
--
--   RD105  plus_only  the group doesn't have Rounds+ now. The code the
--                     reactions already use (limits-1), so no new one
--
-- It asks after the two checks it already made, so they still come first
-- and someone outside the group learns nothing about its pass:
--   signed out, or no signed-in person   42501, RD001   as before
--   not in the group, or no such group    RD006          as before
--   in the group, no Rounds+              RD105          new
--   in the group, with Rounds+            the answer     as before
-- Rounds+ is what group_has_plus says it is: on, or in Apple's days of
-- grace with its buyer still in the group. Not after it ended, not after a
-- refund, and never by another group's pass.
--
-- It refuses before it reads the query, so an empty query in a free group
-- is refused too, and nothing about the group's events or chats is read.
--
-- Changed: search_group, and nothing else in it. Its grants stay. No table,
-- policy or setting changes. No released app calls search_group, so nobody
-- on 1.6 meets the new answer.

create or replace function public.search_group(group_id uuid, query text)
returns jsonb
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- One group's events, messages and places that have every word of query,
-- each word matched from its start, as one object. Only for a group with
-- Rounds+:
--   events    [{id, title, status, starts_at, starts_on, place_name,
--              address, circle_id}]
--             newest first by when it is: starts_at, or starts_on, or, for
--             an open date poll, when it was made
--   messages  [{id, chat, event_id, event_title, user_id, body, created_at}]
--             newest first. chat is crew (event_id and event_title null) or
--             event. Text messages only, and none that is locked: a crew
--             message older than crew_chat_keep_days, once the group's
--             Rounds+ has ended (limits-1)
--   places    [{place_name, address, event_count, last_event_id,
--              last_starts_at, last_starts_on}]
--             one per place name and address, whatever their capitals, as
--             last written, with how many of the caller's events used it;
--             newest first by its last event. A cancelled event's place
--             isn't one
--   more      {events, messages, places}: true where a list had more than
--             search_results_max_count
-- A query with no word in it (empty, or only signs) finds nothing, and
-- answers the same object with three empty lists.
-- Only what the caller could already open: see the top of this file.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   there is no such group, or the caller isn't an
--                        active member of it
--   RD105 plus_only      the group doesn't have Rounds+ (group_has_plus):
--                        search is for a group that does
-- Runs as its owner: the caller is checked first, and every read below is
-- cut to what their own read policies show them.
declare
  caller constant uuid := auth.uid();
  max_count integer;
  max_length integer;
  words tsquery;
  reached uuid[];
  crew_after timestamptz := '-infinity';
  result jsonb;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(search_group.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  -- Search is for a group with Rounds+ (search-1, Builds 5). Asked only of
  -- a member, so an outsider gets RD006 whatever the group has.
  if not public.group_has_plus(search_group.group_id) then
    raise exception using errcode = 'RD105', message = 'plus_only';
  end if;

  select (c.value #>> '{}')::integer into max_count
    from public.app_config c
   where c.key = 'search_results_max_count';
  select (c.value #>> '{}')::integer into max_length
    from public.app_config c
   where c.key = 'search_query_max_length';
  if max_count is null or max_length is null then
    raise exception 'app_config has no value for search_results_max_count or search_query_max_length';
  end if;

  -- The query's words, cut by the parser that cuts the text. Each becomes a
  -- quoted word matched from its start, so nothing typed is read as search
  -- syntax.
  select string_agg(
           '''' || replace(replace(w.word, '\', '\\'), '''', '''''') || ''':*',
           ' & ')::tsquery
    into words
    from unnest(tsvector_to_array(
           to_tsvector('simple'::regconfig,
                       left(coalesce(search_group.query, ''), max_length)))) as w(word);

  if words is null then
    return jsonb_build_object(
      'events', '[]'::jsonb,
      'messages', '[]'::jsonb,
      'places', '[]'::jsonb,
      'more', jsonb_build_object('events', false, 'messages', false, 'places', false));
  end if;

  -- Every event the caller reaches, by the read policies' own helper.
  reached := public.my_event_ids();

  -- The crew chat's messages the read policy shows: all of them, or, while
  -- the older ones are locked, those sent after this. A group is only
  -- locked without Rounds+, which is refused above, so today this never
  -- cuts anything. It stays so that search can't find a locked message if
  -- that check is ever moved or lifted.
  if public.crew_chat_locked(search_group.group_id) then
    crew_after := public.crew_chat_locks_before();
  end if;

  -- Run with execute, so it is planned afresh for these words. A plan kept
  -- from one call to the next can't count on the indexes, and reads the
  -- whole chat: a second, not a moment, on a year of chat. Nothing is
  -- written into the text: $1 the group, $2 the caller, $3 the words, $4
  -- the events they reach, $5 the most results in a list, $6 the moment
  -- crew messages are read from.
  execute $search$
  with visible as (
    -- This group's events the caller reaches: a circle's only for its
    -- people.
    select e.id, e.title, e.status, e.starts_at, e.starts_on, e.place_name, e.address,
           e.circle_id,
           coalesce(e.starts_at, e.starts_on::timestamp at time zone 'UTC', e.created_at)
             as happens_at
      from public.events e
     where e.group_id = $1
       and e.id = any ($4)
  ),
  found_events as (
    select v.*
      from visible v
     where to_tsvector('simple'::regconfig,
                       v.title || ' ' || coalesce(v.place_name, '') || ' '
                         || coalesce(v.address, '')) @@ $3
     order by v.happens_at desc, v.id desc
     limit $5 + 1
  ),
  found_messages as (
    select f.*
      from (
        select m.id, 'crew'::text as chat, null::uuid as event_id, null::text as event_title,
               m.user_id, m.body, m.created_at
          from public.group_messages m
         where m.group_id = $1
           and m.created_at > $6
           and m.kind = 'text'
           and to_tsvector('simple'::regconfig, m.body) @@ $3
           and not exists (
             select 1 from public.blocks b
              where b.blocker_id = $2
                and b.blocked_id = m.user_id)
           and not exists (
             select 1 from public.reports r
              where r.reporter_id = $2
                and r.message_id = m.id)
        union all
        select m.id, 'event'::text, v.id, v.title, m.user_id, m.body, m.created_at
          from public.event_messages m
          join visible v on v.id = m.event_id
         where m.kind = 'text'
           and to_tsvector('simple'::regconfig, m.body) @@ $3
           and not exists (
             select 1 from public.blocks b
              where b.blocker_id = $2
                and b.blocked_id = m.user_id)
           and not exists (
             select 1 from public.reports r
              where r.reporter_id = $2
                and r.message_id = m.id)
      ) f
     order by f.created_at desc, f.id desc
     limit $5 + 1
  ),
  used as (
    -- Each visible event's place, numbered within its place from the newest.
    select v.id, v.place_name, v.address, v.starts_at, v.starts_on, v.happens_at,
           count(*) over same_place as event_count,
           row_number() over (same_place order by v.happens_at desc, v.id desc) as nth
      from visible v
     where v.status <> 'cancelled'
       and (v.place_name is not null or v.address is not null)
       and to_tsvector('simple'::regconfig,
                       coalesce(v.place_name, '') || ' ' || coalesce(v.address, '')) @@ $3
    window same_place as (
      partition by lower(coalesce(v.place_name, '')), lower(coalesce(v.address, '')))
  ),
  found_places as (
    select u.*
      from used u
     where u.nth = 1
     order by u.happens_at desc, u.id desc
     limit $5 + 1
  )
  select jsonb_build_object(
           'events', coalesce((
             select jsonb_agg(jsonb_build_object(
                      'id', e.id,
                      'title', e.title,
                      'status', e.status,
                      'starts_at', e.starts_at,
                      'starts_on', e.starts_on,
                      'place_name', e.place_name,
                      'address', e.address,
                      'circle_id', e.circle_id)
                      order by e.happens_at desc, e.id desc)
               from (select * from found_events
                      order by happens_at desc, id desc
                      limit $5) e), '[]'::jsonb),
           'messages', coalesce((
             select jsonb_agg(jsonb_build_object(
                      'id', m.id,
                      'chat', m.chat,
                      'event_id', m.event_id,
                      'event_title', m.event_title,
                      'user_id', m.user_id,
                      'body', m.body,
                      'created_at', m.created_at)
                      order by m.created_at desc, m.id desc)
               from (select * from found_messages
                      order by created_at desc, id desc
                      limit $5) m), '[]'::jsonb),
           'places', coalesce((
             select jsonb_agg(jsonb_build_object(
                      'place_name', p.place_name,
                      'address', p.address,
                      'event_count', p.event_count,
                      'last_event_id', p.id,
                      'last_starts_at', p.starts_at,
                      'last_starts_on', p.starts_on)
                      order by p.happens_at desc, p.id desc)
               from (select * from found_places
                      order by happens_at desc, id desc
                      limit $5) p), '[]'::jsonb),
           'more', jsonb_build_object(
             'events', (select count(*) from found_events) > $5,
             'messages', (select count(*) from found_messages) > $5,
             'places', (select count(*) from found_places) > $5))
  $search$
    into result
    using search_group.group_id, caller, words, reached, max_count, crew_after;

  return result;
end;
$$;

comment on function public.search_group(uuid, text) is
  'Search one group the caller is in, if it has Rounds+: its events by name, place name or address; text messages in its crew chat and its event chats that still exist; and the places its events have used. Every word of the query must be there, each matched from its start. Returns {events, messages, places, more}, each list newest first and at most search_results_max_count long. Only what the caller could already open: a circle''s events, chats and places only for its people, no message from someone they blocked or that they reported, no one-off, and no crew message that is locked because the group''s Rounds+ has ended. Only for a group with Rounds+ (group_has_plus), its days of grace included: any other is refused, after the caller is known to be in it. Errors: RD001 not_signed_in, RD006 not_a_member, RD105 plus_only.';
