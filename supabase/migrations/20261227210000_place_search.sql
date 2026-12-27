-- Places piece 1 · Part C: address search asks the server first
-- (docs/sprints/places-plan.md, amendment 1: places-1, Builds 5, Decided 7
-- and 14, and the server side of Done when 4; Caleb, Dec 27, 2026).
--
-- Address search in the Where sheet is for a group with Rounds+. The phone
-- never asks Geoapify itself: it asks the Edge Function place-search
-- (supabase/functions/place-search), which holds the key. Before that
-- function asks Geoapify anything, it calls allow_place_search here, as the
-- signed-in person, and stops at the first refusal:
--
--   signed out, or no signed-in person   42501, RD001
--   not in the group, or no such group    RD006   so someone outside learns
--                                                 nothing about its pass
--   in the group, no Rounds+              RD105   plus_only, the code search
--                                                 and the reactions use
--   too many lookups this hour            RD047   too_many_writes, detail
--                                                 place_searches
--   otherwise                             counted, and the two lengths the
--                                         function cuts its results to
--
-- Rounds+ is what group_has_plus says it is: on, or in Apple's days of grace
-- with its buyer still in the group. Not after it ended.
--
-- New: allow_place_search, the check_rate kind place_searches, and the
-- app_config key rate_place_searches_max_count (100 lookups for each person
-- in rate_window_minutes, an hour; one pick takes about three to five).
-- Made again: check_rate, to count the new kind, from its newest version
-- (20261226020000_event_photos.sql), and rate_counts' list of kinds.
--
-- No table, no policy and no new error code. Nothing about a search is
-- written anywhere: not the words, not an address, not the group. The count
-- is a row in rate_counts with the person and the time, as every other
-- counted kind, gone after the hour.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last,
-- and names every table and function with its schema.


-- app_config -----------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('rate_place_searches_max_count', '100');

-- The table's comment lists every key; add this one before its last sentence.
do $$
declare
  ending constant text := ' Readable without signing in.';
  words constant text := pg_catalog.obj_description('public.app_config'::pg_catalog.regclass);
begin
  if words is null or pg_catalog.right(words, pg_catalog.length(ending)) <> ending then
    raise exception 'app_config''s comment no longer ends with "%"', ending;
  end if;
  execute pg_catalog.format(
    'comment on table public.app_config is %L',
    pg_catalog.rtrim(pg_catalog.left(words, pg_catalog.length(words) - pg_catalog.length(ending)), '.')
      || '; rate_place_searches_max_count (the most address lookups one person makes in rate_window_minutes, places-1).'
      || ending);
end;
$$;


-- check_rate: place_searches ---------------------------------------------------------------

-- As 20261226020000_event_photos.sql made both, with one more kind.
alter table public.rate_counts
  drop constraint rate_counts_kind_known,
  add constraint rate_counts_kind_known
    check (kind in ('messages', 'reactions', 'answers', 'events', 'event_edits', 'groups',
                    'links', 'expenses', 'devices', 'reports', 'photos', 'place_searches',
                    'join_misses', 'guest_misses', 'guest_answers',
                    'web_events_account', 'web_events_address',
                    'email_codes_email', 'email_codes_address', 'email_codes_target',
                    'email_codes_all', 'guest_preview_misses'));

comment on table public.rate_counts is
  'One row per counted write. By user_id: messages, reactions, answers, events, event_edits, groups, links, expenses, devices, reports, photos and place_searches (check_rate; a place search is a lookup, counted the same way, and nothing of what was searched is kept). By a sha256 in address_hash: join_group''s wrong codes (join_misses) and the guest pages'' unknown or ended codes (guest_misses) and answers (guest_answers), of the network address; the web''s one-offs by account (web_events_account, of ''account:'' and the account''s id) and by address (web_events_address); codes sent to an email (email_codes_email, of the email) asked for from an address (email_codes_address), asked for by one web guest or account (email_codes_target, of ''guest:'' or ''account:'' and its id) and all of them together (email_codes_all) (count_by_hash); and link previews of unknown or ended codes from every address together (guest_preview_misses, of ''guest_preview''). Read and written only by check_rate, join_group, count_by_hash and the guest_ functions; nobody reads it through the API. Each counter prunes only its own kinds'' rows older than their window.';

create or replace function public.check_rate(kind text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- kind is messages, reactions, answers, events, event_edits, groups, links,
-- expenses, devices, reports, photos or place_searches. Reads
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
     or check_rate.kind not in ('messages', 'reactions', 'answers', 'events', 'event_edits',
                                'groups', 'links', 'expenses', 'devices', 'reports', 'photos',
                                'place_searches')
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
$function$;

comment on function public.check_rate(text) is
  'Counts one write of kind (messages, reactions, answers, events, event_edits, groups, links, expenses, devices, reports, photos, place_searches) by the caller, or refuses it with RD047 too_many_writes (detail: the kind) when they already have rate_<kind>_max_count in the last rate_window_minutes. No caller: counts nothing. Called by send_message, send_group_message, ask_headcount, start_chat_poll, react_to_message, react_to_group_message, answer_headcount, vote_in_chat_poll, headcount_to_event, create_poll, start_group, replace_group_invite, replace_event_link, add_expense, register_device, report_message, report_group_message, report_event_photo, start_event_photo, allow_place_search and check_rate_on_insert; nobody may call it from the app.';


-- allow_place_search ----------------------------------------------------------------------

create function public.allow_place_search(group_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- May the caller look up an address for this group now? Called by the Edge
-- Function place-search with the caller's own sign-in, before it asks
-- Geoapify. Answers by returning, or refuses. Returns the two lengths the
-- function cuts a result to, so it needs no second call:
--   {place_name_max_length, address_max_length}
-- It is told nothing about the search, and keeps nothing but the count.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     there is no such group, or the caller isn't an
--                          active member of it
--   RD105 plus_only        the group doesn't have Rounds+ (group_has_plus):
--                          address search is for a group that does
--   RD047 too_many_writes  the caller has made rate_place_searches_max_count
--                          lookups in rate_window_minutes (check_rate,
--                          detail place_searches)
-- Runs as its owner, to count with check_rate, which nobody calls from the
-- app. The caller is checked first.
declare
  caller constant uuid := auth.uid();
  name_max integer;
  address_max integer;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(allow_place_search.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  -- Asked only of a member, so an outsider gets RD006 whatever the group has.
  if not public.group_has_plus(allow_place_search.group_id) then
    raise exception using errcode = 'RD105', message = 'plus_only';
  end if;

  select (c.value #>> '{}')::integer into name_max
    from public.app_config c
   where c.key = 'place_name_max_length';
  select (c.value #>> '{}')::integer into address_max
    from public.app_config c
   where c.key = 'address_max_length';
  if name_max is null or address_max is null then
    raise exception 'app_config has no value for place_name_max_length or address_max_length';
  end if;

  perform public.check_rate('place_searches');

  return pg_catalog.jsonb_build_object(
    'place_name_max_length', name_max,
    'address_max_length', address_max);
end;
$$;

comment on function public.allow_place_search(uuid) is
  'Whether the caller may look up an address for the group now (places-1): called by the Edge Function place-search with the caller''s own sign-in, before it asks Geoapify. Counts one lookup (check_rate, kind place_searches) and returns {place_name_max_length, address_max_length}, the lengths a result is cut to. It is told nothing about the search and keeps nothing but the count. Errors, in this order: RD001 not_signed_in, RD006 not_a_member (also for a group that doesn''t exist), RD105 plus_only (the group doesn''t have Rounds+), RD047 too_many_writes (detail place_searches).';

revoke all on function public.allow_place_search(uuid) from public, anon, authenticated;
grant execute on function public.allow_place_search(uuid) to authenticated;
