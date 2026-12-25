-- Search piece 1, Part A: one search over a group's events, chats and places,
-- on the server, with Postgres text search (docs/sprints/limits-search-plan.md,
-- search-1 builds 2 to 5, Decided 2 and 3).
--
-- search_group(group_id, query) answers one group at a time, the one the
-- caller is in, with three lists, each newest first:
--   events    the group's events whose name, place name or address has the
--             words
--   messages  text messages in the crew chat and in the group's event chats
--             that still exist, whose words match
--   places    the place names and addresses of the group's events that
--             weren't cancelled, each place once
--
-- It only ever finds what the caller could already open. It runs as its
-- owner, so that the text indexes can be used (under row-level security a
-- text match can't use one), and asks the same questions the read policies
-- ask:
--   the group      is_group_member(group_id), or RD006
--   events         my_event_ids(), cut to this group: a circle's events only
--                  for its people. A one-off has no group, so no search
--                  finds it
--   event chats    messages of those events only
--   blocks         never a message from someone the caller blocked, as in
--                  the chats' read policies
--   reports        never a message the caller reported: the chat shows it
--                  as "You reported this message", without its words
--   places         only from events the caller reaches, so never a place a
--                  circle they aren't in has used
-- No table is new and no policy changes. search_test.sql checks, as each of
-- the seven test people, that every result is a row they can read directly.
--
-- Words: the 'simple' text search configuration (lowercased, nothing
-- stemmed, no word dropped), so names and places are found as written.
-- Every word of the query must be there, each matched from its start, so
-- "tac" finds "tacos" while it is typed. The query is cut into words by the
-- same parser that cuts the text, and never read as search syntax.
--
-- The index: one GIN index on each chat's text messages, of the chat they
-- are in (the group, or the event) together with their words, so a search
-- reads one chat's entries and never every group's. The btree_gin extension
-- lets a GIN index hold the plain id beside the words. Events need none: a
-- group's events are found through events_group_id_idx and matched there,
-- a few hundred rows at most.
--
-- Limits the app also shows live in app_config:
--   search_results_max_count   20   the most results in each list; "more"
--                                   says when a list had more
--   search_query_max_length   100   the query is cut to this many characters
--
-- Free and Rounds+ groups get the same search (Decided 2); a Rounds+ group
-- reaches further back only because more of its chat is kept (limits-1).
--
-- Errors, both used before: RD001 not_signed_in, RD006 not_a_member. No new
-- code.
--
-- search_group sets search_path to pg_catalog, then pg_temp last, so every
-- built-in name is Postgres's own, and names every table and every function
-- of Rounds with its schema.


-- app_config -------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('search_results_max_count', '20'),
  ('search_query_max_length', '100');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; crew_chat_keep_days and crew_pushes_min_app_version; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_reactions_max_count, rate_events_max_count, rate_event_edits_max_count, rate_groups_max_count, rate_links_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days; circle_name_max_length; slot_label_max_length and slots_max_per_event; guest_name_max_length, guest_misses_max_count, guest_misses_window_minutes, guest_answers_max_count and guest_answers_window_minutes; web_guests_per_event_max, and guest_answer_pushes_max_count, how many guest answers to one event push to its host in rate_window_minutes; auto_nudge_max_count and auto_nudge_hour; mention_breakthrough_minutes, how long after a mention has broken through someone''s mute or switch, the same sender''s next mentions of them in the same chat don''t push; web_events_account_max_count, web_events_address_max_count and web_events_window_minutes; email_codes_email_max_count, email_codes_address_max_count, email_codes_target_max_count, email_codes_all_max_count, email_codes_window_minutes, email_code_minutes and email_code_tries_max; guest_preview_misses_max_count and guest_preview_misses_window_minutes; birthday_plan_days (how many days ahead a birthday plan opens), birthday_plan_after_days (how many days after the day it stays open), birthday_note_max_length, and birthday_plan_min_app_version (the first app version that opens a birthday plan: its pushes go only to phones at or above it, and the week-ahead birthday push only to people whose latest phone is below it); search_results_max_count (the most results in each of search''s lists) and search_query_max_length (search cuts a longer query to this). Readable without signing in.';


-- The search index ---------------------------------------------------------------------

-- btree_gin gives GIN an operator class for a plain uuid, so one index can
-- answer "this chat, these words" together. It comes with Postgres.
create extension if not exists btree_gin with schema extensions;

-- The words of every text message, with its chat. search_group matches the
-- same expression, with kind = 'text' and the chat's id, so these are the
-- indexes it uses. A system line and a card have no words of their own.
create index group_messages_search_idx
  on public.group_messages
  using gin (group_id, to_tsvector('simple'::regconfig, body))
  where kind = 'text';

create index event_messages_search_idx
  on public.event_messages
  using gin (event_id, to_tsvector('simple'::regconfig, body))
  where kind = 'text';

comment on index public.group_messages_search_idx is
  'Each crew chat text message''s group and words, for search_group.';
comment on index public.event_messages_search_idx is
  'Each event chat text message''s event and words, for search_group.';


-- search_group ---------------------------------------------------------------------------

create function public.search_group(group_id uuid, query text)
returns jsonb
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- One group's events, messages and places that have every word of query,
-- each word matched from its start, as one object:
--   events    [{id, title, status, starts_at, starts_on, place_name,
--              address, circle_id}]
--             newest first by when it is: starts_at, or starts_on, or, for
--             an open date poll, when it was made
--   messages  [{id, chat, event_id, event_title, user_id, body, created_at}]
--             newest first. chat is crew (event_id and event_title null) or
--             event. Text messages only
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
-- Errors:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   there is no such group, or the caller isn't an
--                        active member of it
-- Runs as its owner: the caller is checked first, and every read below is
-- cut to what their own read policies show them.
declare
  caller constant uuid := auth.uid();
  max_count integer;
  max_length integer;
  words tsquery;
  reached uuid[];
  result jsonb;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(search_group.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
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

  -- Run with execute, so it is planned afresh for these words. A plan kept
  -- from one call to the next can't count on the indexes, and reads the
  -- whole chat: a second, not a moment, on a year of chat. Nothing is
  -- written into the text: $1 the group, $2 the caller, $3 the words, $4
  -- the events they reach, $5 the most results in a list.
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
    using search_group.group_id, caller, words, reached, max_count;

  return result;
end;
$$;

comment on function public.search_group(uuid, text) is
  'Search one group the caller is in: its events by name, place name or address; text messages in its crew chat and its event chats that still exist; and the places its events have used. Every word of the query must be there, each matched from its start. Returns {events, messages, places, more}, each list newest first and at most search_results_max_count long. Only what the caller could already open: a circle''s events, chats and places only for its people, no message from someone they blocked or that they reported, no one-off. Errors: RD001 not_signed_in, RD006 not_a_member.';

revoke all on function public.search_group(uuid, text) from public, anon, authenticated;
grant execute on function public.search_group(uuid, text) to authenticated;
