-- Photos piece 2 · Part A: the ask in the event chat, a month for the chat,
-- and the last call (docs/sprints/photos-plan.md, photos-2, Builds 1 and 2).
-- Caleb approved the plan on Dec 25, 2026 and its amendment 1 on Dec 27.
--
-- In a group with Rounds+:
--   - the morning after an event its chat posts one card asking for photos
--     (photos_ask_hour, 10 AM in the event's zone), when at least
--     photos_ask_min_going (2) people were going, and tells those people
--     once (photo_ask)
--   - the chat is kept plus_chat_keep_days (30), not chat_keep_days (7)
--   - photos_last_call_days (3) before its last day the chat posts one more
--     card saying when it clears. Nobody is pushed for it
-- A group without Rounds+ gets none of it, and its chats clear as before.
--
-- When a pass ends, the chat of an event that was over by then keeps its
-- month, so no chat is cleared sooner than it said. Later events' chats get
-- chat_keep_days again.
--
-- Both cards are system lines in event_messages, ids and names of nobody:
--   {line: photos_ask, night}            night: it started in the evening,
--                                        so the words say "last night" and
--                                        not "yesterday"
--   {line: photos_last_call, clears_at}  the moment the chat clears
-- An app that doesn't know a line leaves it out. The photos, their count and
-- who added them aren't in the line: the phone reads the event's photos.
--
-- New server functions:
--   event_chat_keep_days  how many days one event's chat is kept
--   post_photo_asks       every 15 minutes: posts what is due
-- Made again: clear_old_chats, group_limits (event_chat added).
--
-- New app_config keys: plus_chat_keep_days, photos_ask_hour,
-- photos_ask_min_going, photos_last_call_days, photo_ask_min_app_version.
-- New notification kind: photo_ask. No new error codes.


-- app_config -----------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('plus_chat_keep_days', '30'),
  ('photos_ask_hour', '10'),
  ('photos_ask_min_going', '2'),
  ('photos_last_call_days', '3'),
  ('photo_ask_min_app_version', '"2.0.0"');

-- The table's comment lists every key; add these before its last sentence.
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
      || '; plus_chat_keep_days (chat_keep_days for a group with Rounds+), photos_ask_hour (the hour, in the event''s zone, its chat asks for photos the morning after, and says it clears soon), photos_ask_min_going (how many must have been going), photos_last_call_days (how many days before its last day the chat says it clears) and photo_ask_min_app_version (the first app version that opens a photo_ask push: phones below it get none).'
      || ending);
end;
$$;


-- The two cards ----------------------------------------------------------------------------

alter table public.event_messages
  add constraint event_messages_photo_line_known check (
    kind <> 'system'
    or case coalesce(data ->> 'line', '')
         when 'photos_ask' then
           data - 'line' - 'night' = '{}'::jsonb
           and coalesce(jsonb_typeof(data -> 'night'), '') = 'boolean'
         when 'photos_last_call' then
           data - 'line' - 'clears_at' = '{}'::jsonb
           and coalesce(jsonb_typeof(data -> 'clears_at'), '') = 'string'
         else true
       end);

-- Each at most once in an event's chat, whatever runs twice.
create unique index event_messages_one_photo_line
  on public.event_messages (event_id, (data ->> 'line'))
  where kind = 'system' and data ->> 'line' in ('photos_ask', 'photos_last_call');

-- Its column's comment lists every line; add these.
do $$
declare
  words constant text := pg_catalog.col_description(
    'public.event_messages'::pg_catalog.regclass,
    (select a.attnum
       from pg_catalog.pg_attribute a
      where a.attrelid = 'public.event_messages'::pg_catalog.regclass
        and a.attname = 'data'));
begin
  if words is null then
    raise exception 'event_messages.data has no comment to add to';
  end if;
  execute pg_catalog.format(
    'comment on column public.event_messages.data is %L',
    pg_catalog.rtrim(words, '.')
      || '. The card asking for photos the morning after (photos-2): line photos_ask and night, whether the event started in the evening. The one before the chat clears: line photos_last_call and clears_at, the moment it does.');
end;
$$;


-- notifications: the ask ---------------------------------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known check (kind in (
    'event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge', 'santa_nudge',
    'santa_drawn', 'reminder', 'poll_new', 'poll_nudge', 'poll_picked', 'birthday',
    'chat_message', 'expense_new', 'balance_paid', 'balance_nudge', 'slot_removed',
    'guest_answered', 'chat_reaction', 'chat_mention', 'crew_message', 'event_nudge',
    'birthday_heads_up', 'birthday_last_call', 'birthday_card', 'birthday_today',
    'photo_ask'));


-- How long an event's chat is kept --------------------------------------------------------------

create function public.event_chat_keep_days(group_id uuid, ended timestamptz)
returns integer
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
-- For an event of the group that ended (or a poll cancelled) at ended:
--   plus_chat_keep_days  the group has Rounds+, or still had it when the
--                        event ended (group_plus_until)
--   chat_keep_days       any other group, and no group (a one-off event)
-- Never read before the event ends: the group may gain or lose Rounds+.
  select case
           when public.group_plus_until(event_chat_keep_days.group_id)
                  >= event_chat_keep_days.ended
             then public.group_limit(null, 'plus_chat_keep_days')
           else public.group_limit(event_chat_keep_days.group_id, 'chat_keep_days')
         end;
$$;

comment on function public.event_chat_keep_days(uuid, timestamptz) is
  'How many days after it ended one event''s chat is kept: plus_chat_keep_days when its group has Rounds+ or still had it when the event ended, else chat_keep_days (photos-2). Internal: the phone reads group_limits'' event_chat.';

revoke all on function public.event_chat_keep_days(uuid, timestamptz) from public, anon, authenticated;

-- pg_cron's job, every 15 minutes, is unchanged and calls it.
create or replace function public.clear_old_chats(at timestamptz default now())
returns integer
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- Whether a group has Rounds+ is always asked as of now.
-- Deletes every message, system lines included, of each event whose
-- ends_at, or for a cancelled poll (no ends_at) its cancelled_at, is
-- event_chat_keep_days days of 24 hours or more before at: 7, or 30 with
-- Rounds+. A poll still picking its day has neither and keeps its chat.
-- reports keep their copy; their message_id goes null. The event's photos
-- aren't the chat's, and stay.
-- Only events whose clear time is within chat_clear_lookback_days before at
-- are cleared; older ones were by an earlier run (pg_cron runs it every 15
-- minutes). Events are found by the widest window either length gives,
-- through the indexes, then each by its own.
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  free_days constant integer := public.group_limit(null, 'chat_keep_days');
  plus_days constant integer := public.group_limit(null, 'plus_chat_keep_days');
  lookback constant interval :=
    make_interval(hours => 24 * public.group_limit(null, 'chat_clear_lookback_days'));
  newest constant timestamptz :=
    clear_old_chats.at - make_interval(hours => 24 * least(free_days, plus_days));
  oldest constant timestamptz :=
    clear_old_chats.at - make_interval(hours => 24 * greatest(free_days, plus_days)) - lookback;
  cleared integer;
begin
  with ended as materialized (
    select e.id, e.group_id, coalesce(e.ends_at, e.cancelled_at) as ended_at
      from public.events e
     where (e.ends_at <= newest and e.ends_at > oldest)
        or (e.ends_at is null
            and e.cancelled_at <= newest and e.cancelled_at > oldest)
  ),
  due as materialized (
    select d.id
      from (
        select n.id, n.ended_at,
               clear_old_chats.at - make_interval(
                 hours => 24 * public.event_chat_keep_days(n.group_id, n.ended_at)) as cut
          from ended n
         where exists (select 1 from public.event_messages m where m.event_id = n.id)
      ) d
     where d.ended_at <= d.cut
       and d.ended_at > d.cut - lookback
  )
  delete from public.event_messages m
   using due
   where due.id = m.event_id;

  get diagnostics cleared = row_count;
  return cleared;
end;
$$;

comment on function public.clear_old_chats(timestamptz) is
  'Deletes every message of each event whose ends_at (a cancelled poll''s cancelled_at) is event_chat_keep_days (chat_keep_days, or plus_chat_keep_days with Rounds+) or more days before at (now() by default), looking back no further than chat_clear_lookback_days beyond that. The event''s photos stay. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many messages it deleted.';


-- The ask and the last call ------------------------------------------------------------------------

create function public.post_photo_asks(at timestamptz default now())
returns integer
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- Whether a group has Rounds+ is always asked as of now.
-- For each scheduled event of a group with Rounds+ that at least
-- photos_ask_min_going of the people it reaches were going to, posts in its
-- chat, each once ever:
--   photos_ask        at photos_ask_hour on the day after the event
--   photos_last_call  at the same hour, photos_last_call_days before the
--                     last day the chat can be read
-- both by the event's own zone. The ask also tells the people who were going
-- (photo_ask: a row in the bell and one push; no push to someone who muted
-- the chat). The last call tells nobody.
-- pg_cron runs it every 15 minutes, for the zones a half or a quarter hour
-- off. A card is posted up to 2 hours late, if a run was missed, and after
-- that not at all: a group that gets Rounds+ in the evening isn't asked
-- about last night.
-- Returns how many cards it posted.
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  ask_hour constant integer := public.group_limit(null, 'photos_ask_hour');
  min_going constant integer := public.group_limit(null, 'photos_ask_min_going');
  warn_days constant integer := public.group_limit(null, 'photos_last_call_days');
  keep constant interval :=
    make_interval(hours => 24 * public.group_limit(null, 'plus_chat_keep_days'));
  late constant interval := interval '2 hours';
  -- An event is in the evening from 5 PM on.
  evening constant time := time '17:00';
  ev record;
  going uuid[];
  card jsonb;
  posted integer := 0;
begin
  -- Two runs at once take turns, and the second finds the cards there.
  perform pg_advisory_xact_lock(hashtextextended('post_photo_asks', 0));

  for ev in
    select due.id, due.line, due.clears_at, due.night
      from (
        select e.id, e.group_id, 'photos_ask' as line,
               null::timestamptz as clears_at,
               coalesce((e.starts_at at time zone e.time_zone)::time >= evening, false) as night,
               ((e.ends_at at time zone e.time_zone)::date
                  + make_time(ask_hour, 0, 0)) at time zone e.time_zone as due_at
          from public.events e
         where e.status = 'scheduled'
           and e.group_id is not null
           and e.ends_at <= post_photo_asks.at
           and e.ends_at > post_photo_asks.at - interval '2 days'
        union all
        -- Its last day is the one that holds the moment before it clears.
        select e.id, e.group_id, 'photos_last_call',
               e.ends_at + keep,
               false,
               (((e.ends_at + keep - interval '1 microsecond') at time zone e.time_zone)::date
                  - warn_days + make_time(ask_hour, 0, 0)) at time zone e.time_zone
          from public.events e
         where e.status = 'scheduled'
           and e.group_id is not null
           and e.ends_at + keep > post_photo_asks.at
           and e.ends_at <= post_photo_asks.at - keep + make_interval(days => warn_days + 2)
           and e.ends_at > post_photo_asks.at - keep
      ) due
     where due.due_at <= post_photo_asks.at
       and due.due_at > post_photo_asks.at - late
       and public.group_has_plus(due.group_id)
     order by due.id, due.line
  loop
    -- As a message does: a cancel waits, or has already happened.
    perform 1
       from public.events e
      where e.id = ev.id
        and e.status = 'scheduled'
        for share;
    continue when not found;

    select array_agg(r.user_id)
      into going
      from public.rsvps r
     where r.event_id = ev.id
       and r.response = 'going'
       and r.user_id in (
         select a.person from public.event_audience(ev.id) as a(person));
    continue when coalesce(cardinality(going), 0) < min_going;

    card := case ev.line
              when 'photos_ask' then jsonb_build_object('line', ev.line, 'night', ev.night)
              else jsonb_build_object('line', ev.line, 'clears_at', ev.clears_at)
            end;
    insert into public.event_messages (event_id, user_id, kind, data, created_at)
    values (ev.id, null, 'system', card, post_photo_asks.at)
    on conflict (event_id, (data ->> 'line'))
      where kind = 'system' and data ->> 'line' in ('photos_ask', 'photos_last_call')
      do nothing;
    continue when not found;
    posted := posted + 1;

    continue when ev.line <> 'photos_ask';
    perform public.notify_people(
      going, 'photo_ask', ev.id, null, jsonb_build_object('night', ev.night));
    -- A muted chat keeps its bell row and sends no push, as its messages do.
    update public.notifications n
       set pushed_at = now()
      from public.event_chat_state s
     where n.event_id = ev.id
       and n.kind = 'photo_ask'
       and n.pushed_at is null
       and s.event_id = n.event_id
       and s.user_id = n.user_id
       and s.muted;
  end loop;

  return posted;
end;
$$;

comment on function public.post_photo_asks(timestamptz) is
  'Posts the cards due at a moment (now() by default) in the chats of events of groups with Rounds+ (photos-2): at photos_ask_hour in the event''s zone, photos_ask the day after an event at least photos_ask_min_going people were going to, telling them (photo_ask), and photos_last_call photos_last_call_days before the chat''s last day, telling nobody. Each once per event. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many cards it posted.';

revoke all on function public.post_photo_asks(timestamptz)
  from public, anon, authenticated, service_role;

-- pg_cron runs a job as the role that scheduled it, the database's owner
-- here. cron.schedule with a job name replaces a job of that name, so this
-- can run again safely.
select cron.schedule(
  'post_photo_asks',
  '*/15 * * * *',
  'select public.post_photo_asks()'
);


-- What the phone asks ------------------------------------------------------------------------

create or replace function public.group_limits(group_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The group's limits as they stand now, for a member's phone:
--   has_plus                the group has Rounds+
--   any_emoji               any emoji can be a reaction, not only the six
--   wish_links_max_count    the caller's own wishlist's most links: the best
--                           of all their groups, not this one's alone
--   poll_choices_max_count  a chat poll's most choices
--   poll_max_days           Find a date's most days
--   with_plus               the same three numbers with Rounds+, for the
--                           line that says Rounds+ raises them
--   crew_chat               keep_days: how long a message is kept, or null
--                             while the group has Rounds+ (kept)
--                           locked_before: messages sent at or before this
--                             moment are locked; null when none are
--                           clears_at: when those are deleted unless the
--                             group has Rounds+ again; null when none are
--   event_chat              keep_days: how many days after the event its
--                             chat is kept
--                           month: null for a group that never had Rounds+;
--                             else the longer time an event's chat gets, as
--                             event_chat_keep_days gives it:
--                             keep_days
--                             warn_days: the days before the last one when
--                               the chat says it clears soon
--                             ended_by: only events over by this moment get
--                               it, since the pass ended then; null while
--                               the group has Rounds+, when all do
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   no such group, or the caller isn't an active
--                        member of it
declare
  caller constant uuid := auth.uid();
  locks_before constant timestamptz := public.crew_chat_locks_before();
  has_plus boolean;
  plus_ended timestamptz;
  locked_before timestamptz;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if not public.is_group_member(group_limits.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  has_plus := public.group_has_plus(group_limits.group_id);
  if not has_plus then
    plus_ended := public.group_plus_until(group_limits.group_id);
  end if;

  if public.crew_chat_locked(group_limits.group_id)
     and exists (
       select 1
         from public.group_messages m
        where m.group_id = group_limits.group_id
          and m.created_at <= locks_before)
  then
    locked_before := locks_before;
  end if;

  return jsonb_build_object(
    'has_plus', has_plus,
    'any_emoji', has_plus,
    'wish_links_max_count', public.wishlist_limit(caller),
    'poll_choices_max_count', public.group_limit(group_limits.group_id, 'poll_choices_max_count'),
    'poll_max_days', public.group_limit(group_limits.group_id, 'poll_max_days'),
    'with_plus', jsonb_build_object(
      'wish_links_max_count', public.group_limit(null, 'plus_wish_links_max_count'),
      'poll_choices_max_count', public.group_limit(null, 'plus_poll_choices_max_count'),
      'poll_max_days', public.group_limit(null, 'plus_poll_max_days')),
    'crew_chat', jsonb_build_object(
      'keep_days', case when not has_plus
                        then public.group_limit(null, 'crew_chat_keep_days') end,
      'locked_before', locked_before,
      'clears_at', case when locked_before is not null
                        then public.crew_chat_clears_at(group_limits.group_id) end),
    'event_chat', jsonb_build_object(
      'keep_days', public.group_limit(null, 'chat_keep_days'),
      'month', case when has_plus or plus_ended is not null
                    then jsonb_build_object(
                      'keep_days', public.group_limit(null, 'plus_chat_keep_days'),
                      'warn_days', public.group_limit(null, 'photos_last_call_days'),
                      'ended_by', plus_ended) end));
end;
$$;

comment on function public.group_limits(uuid) is
  'A group''s limits right now, as a member''s phone reads them (limits-1): {has_plus, any_emoji, wish_links_max_count (the caller''s own wishlist, from all their groups), poll_choices_max_count, poll_max_days, with_plus {the same three with Rounds+}, crew_chat {keep_days (null: kept), locked_before, clears_at}, event_chat {keep_days, month (null: never had Rounds+) {keep_days, warn_days, ended_by (null: every event)}} (photos-2)}. The server checks each limit itself; this is for what the phone shows. Errors: RD001 not_signed_in, RD006 not_a_member.';
