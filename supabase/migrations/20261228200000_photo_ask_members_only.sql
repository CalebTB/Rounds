-- Photos piece 2 · Close: the ask is for the group, not its guests
-- (docs/sprints/photos-plan.md, Decided 6; docs/sprints/photos-2.md, Z5).
--
-- 20261228011000_photo_ask.sql told everyone who was going, and that takes
-- in a guest with an account (event_audience). Only the group's members add
-- or see an event's photos, so a guest got a push, "Add them for everyone",
-- that led to a refusal. Now the ask tells only the people going who are in
-- the event's group. A guest going still counts towards photos_ask_min_going,
-- as the plan has it: at least two people going.
--
-- Made again: post_photo_asks. Nothing else changes: its grants and its
-- pg_cron job stay as they are.

create or replace function public.post_photo_asks(at timestamptz default now())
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
-- and are in the group (photo_ask: a row in the bell and one push; no push
-- to someone who muted the chat). A guest counts as going and isn't told:
-- only the group adds and sees photos. The last call tells nobody.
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
  going integer;
  told uuid[];
  card jsonb;
  posted integer := 0;
begin
  -- Two runs at once take turns, and the second finds the cards there.
  perform pg_advisory_xact_lock(hashtextextended('post_photo_asks', 0));

  for ev in
    select due.id, due.group_id, due.line, due.clears_at, due.night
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

    select count(*),
           array_agg(r.user_id) filter (where exists (
             select 1
               from public.memberships m
              where m.group_id = ev.group_id
                and m.user_id = r.user_id
                and m.left_at is null))
      into going, told
      from public.rsvps r
     where r.event_id = ev.id
       and r.response = 'going'
       and r.user_id in (
         select a.person from public.event_audience(ev.id) as a(person));
    continue when going < min_going;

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

    continue when ev.line <> 'photos_ask' or told is null;
    perform public.notify_people(
      told, 'photo_ask', ev.id, null, jsonb_build_object('night', ev.night));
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
  'Posts the cards due at a moment (now() by default) in the chats of events of groups with Rounds+ (photos-2): at photos_ask_hour in the event''s zone, photos_ask the day after an event at least photos_ask_min_going people were going to, telling those of them in the group (photo_ask), and photos_last_call photos_last_call_days before the chat''s last day, telling nobody. Each once per event. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many cards it posted.';
