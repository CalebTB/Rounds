-- Nudges piece 1 (nudges-1), Part A: the schema and the server.
--
-- The app does the awkward asking. The host sees who hasn't answered, paid
-- or claimed something, and nudges them all with one tap; or lets Rounds
-- ask by itself. Anyone can turn nudges down for a group.
--
-- New here:
--   nudges.kind bring          a nudge about the bring list
--   nudges.via                 how it was sent: one (a single Nudge, as
--                              before), all (Nudge all) or auto (Rounds, by
--                              itself). The plan's "automatic mark", with
--                              Nudge all told apart too, so its 24 hours
--                              can be counted per host per event
--   events.auto_nudge_answers, auto_nudge_payments, auto_nudge_bring,
--   auto_nudge_every_days      the host's automatic nudges for this event
--                              only: off until turned on; at most once a
--                              day, every 2 days or once a week
--   memberships.nudges_off     the person turned nudges down for the group.
--                              Private, as muted is
--   event_nudge                a notification kind: one row and one push per
--                              person, covering every list they are on.
--                              data.asks (answer, pay, bring) and
--                              data.automatic; never an amount
--   event_waiting              the host's Who hasn't: the three lists, when
--                              Nudge all comes back, and the automatic
--                              nudge choices
--   nudge_all                  Nudge all: one push each, once in 24 hours
--                              per host per event
--   set_auto_nudges            the host sets automatic nudges
--   set_group_nudges_off       a person turns nudges down for a group
--   send_auto_nudges           pg_cron, hourly: the automatic nudges due,
--                              at auto_nudge_hour (9 AM) in each event's zone
--   event_waiting_people,
--   nudges_off_for             internal helpers, owner only
--   my_groups                  gains nudges_off, last
--   send_nudge                 tells nobody who turned nudges down for the
--                              event's group (the nudges row is still
--                              written, so the host's button reads Nudged)
--   app_config                 auto_nudge_max_count (3), auto_nudge_hour (9)
--
-- Who is waiting (event_waiting_people), for an event the host reaches:
--   answer   people the event reaches (event_audience: members, the circle's
--            people, claimed guests; never a web guest, who has nowhere to
--            get a push) with no answer, while the event is scheduled and
--            hasn't ended
--   pay      people the event reaches with an unpaid share on any of its
--            costs, owed to anyone
--   bring    people the event reaches who are Going or Maybe and have
--            claimed nothing, while the event is scheduled, hasn't ended, has
--            its bring list on and the list has an unclaimed thing
-- Never the host.
--
-- The 24-hour rule stays underneath: one nudge of a kind (rsvp for an
-- answer, balance for a payment, bring), to the same person about the same
-- event, every 24 hours at most, whoever sent it. Nudge all skips a kind
-- someone was nudged about inside it, and counts the person as nudged.
--
-- Turning nudges down: a person with nudges_off on the event's group gets no
-- bell row and no push for any nudge about it (rsvp_nudge, santa_nudge,
-- poll_nudge, event_nudge). The nudges row is written as for anyone, so the
-- host is never told. send-push also holds back these pushes, and a balance
-- nudge when every group shared with the sender has nudges off.
--
-- Access: no new table. The new events columns are read as the event is,
-- and written only by set_auto_nudges. nudges_off has no select grant: the
-- person reads their own through my_groups(), and send-push as the service
-- role. nudges.via is read with the nudges its sender reads. Who hasn't is
-- read only through event_waiting, by the host.
--
-- Errors the server functions raise, all used before: RD001 not_signed_in,
-- RD006 not_a_member, RD007 event_not_found, RD015 event_cancelled, RD016
-- nudge_too_soon, RD017 nothing_to_nudge, RD018 event_polling. No new code:
-- the next free one is still RD071.


-- Shared values -----------------------------------------------------------------

insert into public.app_config (key, value) values
  ('auto_nudge_max_count', '3'),
  ('auto_nudge_hour', '9');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; crew_chat_keep_days and crew_pushes_min_app_version; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_reactions_max_count, rate_events_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days; circle_name_max_length; slot_label_max_length and slots_max_per_event; guest_name_max_length, guest_misses_max_count, guest_misses_window_minutes, guest_answers_max_count and guest_answers_window_minutes; auto_nudge_max_count and auto_nudge_hour. Readable without signing in.';


-- nudges: bring, and how it was sent ------------------------------------------------

alter table public.nudges
  drop constraint nudges_kind_known,
  add constraint nudges_kind_known check (kind in ('balance', 'rsvp', 'poll', 'santa', 'bring')),
  add column via text not null default 'one',
  add constraint nudges_via_known check (via in ('one', 'all', 'auto'));

comment on table public.nudges is
  'One row per nudge sent. rsvp, santa, poll and bring: at most one per person, kind and event in 24 hours, from anyone (send_nudge, nudge_all, send_auto_nudges). balance with no event (Owed to you): at most one per sender and person in 24 hours (send_balance_nudge). balance with an event (Nudge all, automatic): at most one per person and event in 24 hours. Read by its sender, for an event while they reach it, so the guest list, a poll''s host page, Owed to you and Who hasn''t can show Nudged. Written only by those functions.';
comment on column public.nudges.kind is
  'balance, rsvp, poll, santa or bring. rsvp (no answer) and santa (Secret Santa host setup) from Sprint 6, poll (a poll''s host page) from Sprint 7, balance (an unpaid share: Owed to you with no event from Sprint 10, an event''s from nudges-1), bring (claimed nothing on the bring list) from nudges-1.';
comment on column public.nudges.via is
  'How it was sent: one (a single Nudge: the guest list, Secret Santa, a poll, Owed to you), all (the host''s Nudge all, nudges-1) or auto (Rounds by itself, for the host who turned automatic nudges on, nudges-1; from_user is that host).';

create index nudges_from_user_via_idx
  on public.nudges (event_id, from_user, sent_at desc)
  where via = 'all';


-- events: the host's automatic nudges ------------------------------------------------

alter table public.events
  add column auto_nudge_answers boolean not null default false,
  add column auto_nudge_payments boolean not null default false,
  add column auto_nudge_bring boolean not null default false,
  add column auto_nudge_every_days integer not null default 2,
  add constraint events_auto_nudge_every_days_known check (auto_nudge_every_days in (1, 2, 7));

comment on column public.events.auto_nudge_answers is
  'Rounds asks by itself who hasn''t answered, until the event starts (nudges-1). Off until the host turns it on, for this event only; never copied to a repeat. Set only by set_auto_nudges.';
comment on column public.events.auto_nudge_payments is
  'Rounds asks by itself who hasn''t paid a share of this event''s costs, until they pay (nudges-1). Off until the host turns it on. Set only by set_auto_nudges.';
comment on column public.events.auto_nudge_bring is
  'Rounds asks by itself who is coming and bringing nothing while the bring list has something unclaimed, until the event starts (nudges-1). Off until the host turns it on. Set only by set_auto_nudges.';
comment on column public.events.auto_nudge_every_days is
  'How often at most Rounds asks one person about this event: 1 (once a day), 2 (every 2 days, the default) or 7 (once a week). Set only by set_auto_nudges.';

create index events_auto_nudge_idx
  on public.events (id)
  where auto_nudge_answers or auto_nudge_payments or auto_nudge_bring;


-- memberships: nudges turned down ----------------------------------------------------

alter table public.memberships
  add column nudges_off boolean not null default false;

comment on column public.memberships.nudges_off is
  'The person turned nudges down for this group (nudges-1): no nudge about its events reaches them, by hand or automatic, and send-push holds back a balance nudge when every group they share with the sender has it. Reminders, chat and everything else still come. Private: no select grant; the person reads their own through my_groups(). Set only by set_group_nudges_off.';


-- notifications: event_nudge ---------------------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known check (kind in (
    'event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge', 'santa_nudge',
    'santa_drawn', 'reminder', 'poll_new', 'poll_nudge', 'poll_picked', 'birthday',
    'chat_message', 'expense_new', 'balance_paid', 'balance_nudge', 'slot_removed',
    'guest_answered', 'chat_reaction', 'chat_mention', 'crew_message', 'event_nudge'));

comment on column public.notifications.kind is
  'event_new, event_changed, event_cancelled, rsvp_nudge, santa_nudge, santa_drawn, reminder, poll_new, poll_nudge, poll_picked, birthday, chat_message, expense_new, balance_paid, balance_nudge, slot_removed, guest_answered, chat_reaction, chat_mention, crew_message or event_nudge.';
comment on column public.notifications.data is
  'Snapshots, so the row reads the same later: title, starts_at (UTC ISO 8601) or starts_on, time_zone, actor_name; changed (time, place) for event_changed; lead (week, day, hours) for reminder. A poll has no day, so poll_new and poll_nudge carry neither starts_at nor starts_on; poll_picked carries the picked one. birthday has no event: actor_name (the birthday person''s first name), year (the calendar year of the birthday) and days_before (7: it is told a week ahead), never a year of birth or age. chat_message is one row per chat until it is read: actor_name (the latest sender), sender_ids (latest first), message_count, and pending and sending ([{message_id, actor_name}], for send-push), never a message''s text. expense_new (with the event): expense_id, amount_cents, share_cents, note. balance_paid (no event): side (debtor or creditor: who marked), debtor_id, creditor_id, amount_cents, share_count, paid_at (UTC ISO 8601, microseconds), and expense_id, note and title when every share marked is on one cost. balance_nudge (no event): amount_cents. slot_removed (with the event): label, the thing the host took off. event_nudge (with the event, nudges-1): asks (answer, pay and bring, in that order: what it asks for), automatic (true when Rounds sent it, with no actor), note (with pay, when the person''s unpaid shares are on one cost: its note), labels (with bring: the first two unclaimed things, oldest first) and open_count (how many are unclaimed), and days_to_go (automatic, before the event starts: whole days to its day in its zone); never an amount. Amounts in cents, never written out. Exact moments, never written-out times.';
comment on column public.notifications.actor_id is
  'Who did it: the host for an event, a nudge, a draw or a thing taken off the bring list; the birthday person for birthday; the latest sender for chat_message; the payer for expense_new; who marked for balance_paid; the creditor for balance_nudge. Null for a reminder and an automatic event_nudge.';


-- Helpers ------------------------------------------------------------------------------

create function public.nudges_off_for(person uuid, event_id uuid)
returns boolean
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  -- True when person turned nudges down for the event's group
  -- (memberships.nudges_off on their active membership). False for a
  -- one-off, which has no group, and for a guest on a group event, who has
  -- no membership of it.
  select exists (
    select 1
      from public.events e
      join public.memberships m
        on m.group_id = e.group_id
       and m.user_id = nudges_off_for.person
       and m.left_at is null
     where e.id = nudges_off_for.event_id
       and m.nudges_off);
$$;

comment on function public.nudges_off_for(uuid, uuid) is
  'Whether person turned nudges down for the event''s group (nudges-1). Internal: only the database''s owner runs it, for the nudge functions.';

revoke all on function public.nudges_off_for(uuid, uuid)
  from public, anon, authenticated, service_role;

create function public.event_waiting_people(event_id uuid, at timestamptz)
returns table (person_id uuid, ask text, amount_cents bigint)
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  -- Who the event is waiting on at the moment at, one row per person and
  -- list: answer, pay (with what they owe on the event's costs, to anyone)
  -- or bring. See the migration's header. Never the host, never a web
  -- guest. Nothing for no such event.
  with ev as (
    select e.id, e.creator_id,
           e.status = 'scheduled' and e.ends_at > event_waiting_people.at as open,
           e.bring_list_on
      from public.events e
     where e.id = event_waiting_people.event_id
  ),
  reach as (
    select a.person
      from public.event_audience(event_waiting_people.event_id) as a(person)
  )
  select r.person, 'answer'::text, null::bigint
    from reach r, ev
   where ev.open
     and r.person <> ev.creator_id
     and not exists (
       select 1 from public.rsvps x
        where x.event_id = ev.id
          and x.user_id = r.person)
  union all
  select s.user_id, 'pay'::text, pg_catalog.sum(s.amount_cents)::bigint
    from public.expense_shares s
    join public.expenses x on x.id = s.expense_id
    join ev on ev.id = x.event_id
   where s.paid_at is null
     and s.user_id <> ev.creator_id
     and s.user_id in (select r.person from reach r)
   group by s.user_id
  union all
  select r.person, 'bring'::text, null::bigint
    from reach r
    join ev on true
    join public.rsvps x
      on x.event_id = ev.id
     and x.user_id = r.person
     and x.response in ('going', 'maybe')
   where ev.open
     and ev.bring_list_on
     and r.person <> ev.creator_id
     and exists (
       select 1 from public.slots sl
        where sl.event_id = ev.id
          and sl.claimed_by is null
          and sl.claimed_by_guest is null)
     and not exists (
       select 1 from public.slots sl
        where sl.event_id = ev.id
          and sl.claimed_by = r.person);
$$;

comment on function public.event_waiting_people(uuid, timestamptz) is
  'Who an event is waiting on at a moment (nudges-1): one row per person and list, answer, pay (with the unpaid sum) or bring. Never the host or a web guest. Internal: only the database''s owner runs it, for event_waiting, nudge_all and send_auto_nudges.';

revoke all on function public.event_waiting_people(uuid, timestamptz)
  from public, anon, authenticated, service_role;

create function public.event_nudge_data(event_id uuid, person uuid, asks text[], automatic boolean, at timestamptz)
returns jsonb
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  -- The data of one event_nudge row: asks and automatic; with pay, the
  -- cost's note when the person's unpaid shares are on one cost; with
  -- bring, the first two unclaimed things and how many there are; when
  -- automatic and before the event's day, days_to_go. Never an amount.
  select pg_catalog.jsonb_strip_nulls(pg_catalog.jsonb_build_object(
           'asks', pg_catalog.to_jsonb(event_nudge_data.asks),
           'automatic', event_nudge_data.automatic,
           'note', case when 'pay' = any (event_nudge_data.asks) then (
             select case when pg_catalog.count(*) = 1 then pg_catalog.min(x.note) end
               from public.expense_shares s
               join public.expenses x on x.id = s.expense_id
              where x.event_id = event_nudge_data.event_id
                and s.user_id = event_nudge_data.person
                and s.paid_at is null) end,
           'labels', case when 'bring' = any (event_nudge_data.asks) then (
             select pg_catalog.jsonb_agg(o.label order by o.created_at, o.id)
               from (select sl.label, sl.created_at, sl.id
                       from public.slots sl
                      where sl.event_id = event_nudge_data.event_id
                        and sl.claimed_by is null
                        and sl.claimed_by_guest is null
                      order by sl.created_at, sl.id
                      limit 2) o) end,
           'open_count', case when 'bring' = any (event_nudge_data.asks) then (
             select pg_catalog.count(*)::integer
               from public.slots sl
              where sl.event_id = event_nudge_data.event_id
                and sl.claimed_by is null
                and sl.claimed_by_guest is null) end,
           'days_to_go', case when event_nudge_data.automatic then (
             select case when d.day >= d.today then d.day - d.today end
               from (select coalesce((e.starts_at at time zone e.time_zone)::date, e.starts_on) as day,
                            (event_nudge_data.at at time zone e.time_zone)::date as today
                       from public.events e
                      where e.id = event_nudge_data.event_id) d) end));
$$;

comment on function public.event_nudge_data(uuid, uuid, text[], boolean, timestamptz) is
  'The data of one event_nudge notification (nudges-1): asks, automatic, and the note, labels, open_count and days_to_go its words need; never an amount. Internal: only the database''s owner runs it.';

revoke all on function public.event_nudge_data(uuid, uuid, text[], boolean, timestamptz)
  from public, anon, authenticated, service_role;


-- event_waiting ---------------------------------------------------------------------------

create function public.event_waiting(event_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The host's Who hasn't, for an event they host and reach:
--   answer   [{user_id, display_name, avatar_path, asked_at, nudged_at}]
--            asked_at: the latest of when they were asked (the event made,
--            or they joined the group or claimed their guest row since) and
--            their last answer nudge about it
--   pay      [{user_id, display_name, avatar_path, amount_cents, nudged_at}]
--            amount_cents: their unpaid shares of the event's costs, owed to
--            anyone. Only the host reads it, here
--   bring    [{user_id, display_name, avatar_path, nudged_at}]
--   nudged_at                   their last nudge of that list's kind about
--                               the event, from anyone, any way; null if none
--   people_count                how many people are on any list
--   nudge_all_back_at           when the host's Nudge all comes back: 24
--                               hours after their last, or null when it is
--                               ready now
--   auto                        {answers, payments, bring, every_days}: the
--                               event's automatic nudges
-- Each list by name. An empty list is []. See the migration's header for
-- who is on each.
-- Errors: RD001 not_signed_in, RD007 event_not_found (no such event, or
-- the caller isn't its host or doesn't reach it: the same error, so nothing
-- is revealed).
-- Runs as its owner, so it reads the lists, which the caller has no grant
-- on as a whole; it checks the caller itself.
declare
  caller constant uuid := auth.uid();
  target record;
  result jsonb;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.id, e.created_at, e.group_id, e.auto_nudge_answers, e.auto_nudge_payments,
         e.auto_nudge_bring, e.auto_nudge_every_days
    into target
    from public.events e
   where e.id = event_waiting.event_id
     and e.creator_id = caller;

  if not found or not public.can_see_event(event_waiting.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  with w as (
    select p.person_id, p.ask, p.amount_cents, pr.display_name, pr.avatar_url,
           (select pg_catalog.max(n.sent_at)
              from public.nudges n
             where n.event_id = target.id
               and n.to_user = p.person_id
               and n.kind = case p.ask when 'answer' then 'rsvp'
                                       when 'pay' then 'balance'
                                       else 'bring' end) as nudged_at
      from public.event_waiting_people(target.id, pg_catalog.now()) p
      join public.profiles pr on pr.id = p.person_id
  )
  select pg_catalog.jsonb_build_object(
           'answer', coalesce((
             select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
                      'user_id', w.person_id,
                      'display_name', w.display_name,
                      'avatar_path', w.avatar_url,
                      'asked_at', greatest(
                        target.created_at,
                        (select m.joined_at from public.memberships m
                          where m.group_id = target.group_id
                            and m.user_id = w.person_id
                            and m.left_at is null),
                        (select g.created_at from public.event_guests g
                          where g.event_id = target.id
                            and g.user_id = w.person_id
                            and g.left_at is null),
                        w.nudged_at),
                      'nudged_at', w.nudged_at)
                    order by w.display_name, w.person_id)
               from w where w.ask = 'answer'), '[]'::jsonb),
           'pay', coalesce((
             select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
                      'user_id', w.person_id,
                      'display_name', w.display_name,
                      'avatar_path', w.avatar_url,
                      'amount_cents', w.amount_cents,
                      'nudged_at', w.nudged_at)
                    order by w.display_name, w.person_id)
               from w where w.ask = 'pay'), '[]'::jsonb),
           'bring', coalesce((
             select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
                      'user_id', w.person_id,
                      'display_name', w.display_name,
                      'avatar_path', w.avatar_url,
                      'nudged_at', w.nudged_at)
                    order by w.display_name, w.person_id)
               from w where w.ask = 'bring'), '[]'::jsonb),
           'people_count', (select pg_catalog.count(distinct w.person_id)::integer from w),
           'nudge_all_back_at', (
             select case when pg_catalog.max(n.sent_at) + interval '24 hours' > pg_catalog.now()
                         then pg_catalog.max(n.sent_at) + interval '24 hours' end
               from public.nudges n
              where n.event_id = target.id
                and n.from_user = caller
                and n.via = 'all'),
           'auto', pg_catalog.jsonb_build_object(
             'answers', target.auto_nudge_answers,
             'payments', target.auto_nudge_payments,
             'bring', target.auto_nudge_bring,
             'every_days', target.auto_nudge_every_days))
    into result;

  return result;
end;
$$;

comment on function public.event_waiting(uuid) is
  'The host''s Who hasn''t (nudges-1): who hasn''t answered, paid (with the amount, for the host only) or claimed something, each with when they were last nudged; how many people that is; when Nudge all comes back; and the event''s automatic nudges. Errors: RD001 not_signed_in, RD007 event_not_found.';

revoke all on function public.event_waiting(uuid) from public, anon, authenticated;
grant execute on function public.event_waiting(uuid) to authenticated;


-- nudge_all ---------------------------------------------------------------------------------

create function public.nudge_all(event_id uuid)
returns table (nudged integer, back_at timestamptz)
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The host's Nudge all: every person the event is waiting on (event_waiting)
-- gets one event_nudge, covering every list they are on, unless they turned
-- nudges down for the group (then no bell row and no push, and the host is
-- not told). For each list a person is on, a nudges row (via all) of its
-- kind: rsvp, balance (with the event) or bring. A kind they were nudged
-- about in the last 24 hours, by anyone, is skipped; someone skipped on
-- every list is counted as nudged and gets nothing.
-- Returns nudged, how many people that is, and back_at, when Nudge all
-- comes back: 24 hours from now, or null when nothing was new to send.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   no such event, or the caller isn't its host or
--                           doesn't reach it
--   RD016 nudge_too_soon    the host pressed Nudge all on this event in the
--                           last 24 hours; detail is when it comes back
--                           (UTC ISO 8601)
--   RD017 nothing_to_nudge  nobody is waiting
-- Two at once on the same event take turns on a lock, so the second is
-- refused; each person and kind takes send_nudge's lock too. Runs as its
-- owner, because the phone has no grant on nudges or notifications; it
-- checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  last_all timestamptz;
  person record;
  due text[];
  ask text;
  this_kind text;
  sent integer := 0;
  wrote boolean := false;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not exists (
       select 1 from public.events e
        where e.id = nudge_all.event_id
          and e.creator_id = caller)
     or not public.can_see_event(nudge_all.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'nudge_all:' || nudge_all.event_id::text, 0));

  select pg_catalog.max(n.sent_at)
    into last_all
    from public.nudges n
   where n.event_id = nudge_all.event_id
     and n.from_user = caller
     and n.via = 'all';

  if last_all > pg_catalog.now() - interval '24 hours' then
    raise exception using
      errcode = 'RD016',
      message = 'nudge_too_soon',
      detail = pg_catalog.to_char((last_all + interval '24 hours') at time zone 'UTC',
                                  'YYYY-MM-DD"T"HH24:MI:SS"Z"');
  end if;

  for person in
    select p.person_id,
           pg_catalog.array_agg(p.ask order by case p.ask when 'answer' then 1
                                                          when 'pay' then 2
                                                          else 3 end) as asks
      from public.event_waiting_people(nudge_all.event_id, pg_catalog.now()) p
     group by p.person_id
     order by p.person_id
  loop
    due := '{}';
    foreach ask in array person.asks loop
      this_kind := case ask when 'answer' then 'rsvp' when 'pay' then 'balance' else 'bring' end;

      perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
        'nudge:' || nudge_all.event_id::text || ':' || person.person_id::text || ':' || this_kind, 0));

      if not exists (
        select 1 from public.nudges n
         where n.event_id = nudge_all.event_id
           and n.to_user = person.person_id
           and n.kind = this_kind
           and n.sent_at > pg_catalog.now() - interval '24 hours'
      ) then
        insert into public.nudges (from_user, to_user, kind, event_id, via)
        values (caller, person.person_id, this_kind, nudge_all.event_id, 'all');
        due := due || ask;
      end if;
    end loop;

    sent := sent + 1;

    if pg_catalog.cardinality(due) > 0 then
      wrote := true;
      if not public.nudges_off_for(person.person_id, nudge_all.event_id) then
        perform public.notify_people(
          array[person.person_id], 'event_nudge', nudge_all.event_id, caller,
          public.event_nudge_data(nudge_all.event_id, person.person_id, due, false, pg_catalog.now()));
      end if;
    end if;
  end loop;

  if sent = 0 then
    raise exception using errcode = 'RD017', message = 'nothing_to_nudge';
  end if;

  nudged := sent;
  back_at := case when wrote then pg_catalog.now() + interval '24 hours' end;
  return next;
end;
$$;

comment on function public.nudge_all(uuid) is
  'The host''s Nudge all (nudges-1): one event_nudge to each person the event is waiting on, covering every list they are on, once in 24 hours per host and event; a kind someone was nudged about in the last 24 hours is skipped and they count as nudged. Returns how many people, and when it comes back. Errors: RD001 not_signed_in, RD007 event_not_found, RD016 nudge_too_soon (detail: when it comes back), RD017 nothing_to_nudge.';

revoke all on function public.nudge_all(uuid) from public, anon, authenticated;
grant execute on function public.nudge_all(uuid) to authenticated;


-- set_auto_nudges -----------------------------------------------------------------------------

create function public.set_auto_nudges(
  event_id uuid, answers boolean, payments boolean, bring boolean, every_days integer)
returns void
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The host sets what Rounds asks about by itself for this event, and how
-- often at most: every_days 1 (once a day), 2 (every 2 days) or 7 (once a
-- week). All three off turns it off.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   23502 not_null_violation  an argument is null
--   23514 check_violation     every_days isn't 1, 2 or 7
--   RD007 event_not_found     no such event, or the caller isn't its host
--                             or doesn't reach it
--   RD015 event_cancelled     the event is cancelled
--   RD018 event_polling       the event is a date poll
-- Runs as its owner, because the phone has no update grant on these
-- columns; it checks the caller itself.
declare
  caller constant uuid := auth.uid();
  current_status text;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if set_auto_nudges.answers is null or set_auto_nudges.payments is null
     or set_auto_nudges.bring is null or set_auto_nudges.every_days is null then
    raise exception using
      errcode = 'not_null_violation',
      message = 'answers, payments, bring and every_days are all needed',
      table = 'events';
  end if;

  if set_auto_nudges.every_days not in (1, 2, 7) then
    raise exception using
      errcode = 'check_violation',
      message = 'every_days must be 1, 2 or 7',
      constraint = 'events_auto_nudge_every_days_known';
  end if;

  select e.status
    into current_status
    from public.events e
   where e.id = set_auto_nudges.event_id
     and e.creator_id = caller;

  if not found or not public.can_see_event(set_auto_nudges.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  if current_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if current_status = 'polling' then
    raise exception using errcode = 'RD018', message = 'event_polling';
  end if;

  update public.events e
     set auto_nudge_answers = set_auto_nudges.answers,
         auto_nudge_payments = set_auto_nudges.payments,
         auto_nudge_bring = set_auto_nudges.bring,
         auto_nudge_every_days = set_auto_nudges.every_days
   where e.id = set_auto_nudges.event_id;
end;
$$;

comment on function public.set_auto_nudges(uuid, boolean, boolean, boolean, integer) is
  'The host sets the event''s automatic nudges (nudges-1): answers, payments, the bring list, and every_days (1, 2 or 7). Errors: RD001 not_signed_in, 23502 a null, 23514 a bad every_days, RD007 event_not_found, RD015 event_cancelled, RD018 event_polling.';

revoke all on function public.set_auto_nudges(uuid, boolean, boolean, boolean, integer)
  from public, anon, authenticated;
grant execute on function public.set_auto_nudges(uuid, boolean, boolean, boolean, integer)
  to authenticated;


-- set_group_nudges_off ------------------------------------------------------------------------

create function public.set_group_nudges_off(target_group_id uuid, off boolean)
returns void
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Turns nudges down (true) or back on (false) on the caller's own active
-- membership of target_group_id. Nobody else's row is ever touched.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   23502 not_null_violation  off is null
--   RD006 not_a_member        the caller isn't an active member of the group
-- Runs as its owner, because nobody has a grant on nudges_off.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if set_group_nudges_off.off is null then
    raise exception using
      errcode = 'not_null_violation',
      message = 'off is null',
      table = 'memberships',
      column = 'nudges_off';
  end if;

  update public.memberships m
     set nudges_off = set_group_nudges_off.off
   where m.group_id = set_group_nudges_off.target_group_id
     and m.user_id = caller
     and m.left_at is null;

  if not found then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;
end;
$$;

comment on function public.set_group_nudges_off(uuid, boolean) is
  'Turns nudges down (true) or back on (false) for the caller in one of their groups (nudges-1). Errors: RD001 not_signed_in, 23502 off is null, RD006 not_a_member.';

revoke all on function public.set_group_nudges_off(uuid, boolean) from public, anon, authenticated;
grant execute on function public.set_group_nudges_off(uuid, boolean) to authenticated;


-- send_auto_nudges ----------------------------------------------------------------------------

create function public.send_auto_nudges(at timestamptz default now())
returns integer
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- For each event with automatic nudges on, scheduled, whose host still
-- reaches it, and whose zone's clock reads auto_nudge_hour (9 AM) at at:
-- each person it is waiting on (event_waiting_people) gets one event_nudge,
-- with no actor, covering every list that is due for them:
--   answer   the host turned answers on and the event hasn't started
--   pay      the host turned payments on
--   bring    the host turned the bring list on and the event hasn't started
-- and for each of those, fewer than auto_nudge_max_count (3) automatic
-- nudges of its kind to them about the event so far, and none of its kind
-- from anyone in the 23 hours before at (the 24-hour rule, less an hour of
-- slack for the job's own clock). The host's pace is per person: no
-- automatic nudge to them about the event on any of the every_days days
-- before today, in the event's zone. One nudges row per list, via auto,
-- from the host, sent at at. Someone who turned nudges down for the group
-- gets the rows and no bell row or push. Returns how many people it
-- nudged.
-- pg_cron runs it hourly, on the hour, so each zone's 9 AM comes once a
-- day; a zone half an hour off gets it at 9:30. Two runs at once take turns
-- on one lock, and the second finds nothing due.
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  max_count integer;
  send_hour integer;
  ev record;
  person record;
  started boolean;
  today date;
  due text[];
  ask text;
  this_kind text;
  total integer := 0;
begin
  select (c.value #>> '{}')::integer into max_count
    from public.app_config c where c.key = 'auto_nudge_max_count';
  select (c.value #>> '{}')::integer into send_hour
    from public.app_config c where c.key = 'auto_nudge_hour';

  if max_count is null or send_hour is null then
    raise exception 'app_config has no value for auto_nudge_max_count or auto_nudge_hour';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('send_auto_nudges', 0));

  for ev in
    select e.id, e.creator_id, e.time_zone, e.starts_at, e.starts_on,
           e.auto_nudge_answers, e.auto_nudge_payments, e.auto_nudge_bring,
           e.auto_nudge_every_days
      from public.events e
     where (e.auto_nudge_answers or e.auto_nudge_payments or e.auto_nudge_bring)
       and e.status = 'scheduled'
       and pg_catalog.date_part('hour', send_auto_nudges.at at time zone e.time_zone) = send_hour
       and ((e.group_id is not null
             and exists (
               select 1 from public.memberships m
                where m.group_id = e.group_id
                  and m.user_id = e.creator_id
                  and m.left_at is null)
             and (e.circle_id is null
                  or exists (
                    select 1 from public.circle_members cm
                     where cm.circle_id = e.circle_id
                       and cm.user_id = e.creator_id)))
            or (e.group_id is null and e.host_left_at is null))
     order by e.id
  loop
    today := (send_auto_nudges.at at time zone ev.time_zone)::date;
    started := coalesce(ev.starts_at <= send_auto_nudges.at, ev.starts_on <= today);

    for person in
      select p.person_id,
             pg_catalog.array_agg(p.ask order by case p.ask when 'answer' then 1
                                                            when 'pay' then 2
                                                            else 3 end) as asks
        from public.event_waiting_people(ev.id, send_auto_nudges.at) p
       group by p.person_id
       order by p.person_id
    loop
      continue when exists (
        select 1 from public.nudges n
         where n.event_id = ev.id
           and n.to_user = person.person_id
           and n.via = 'auto'
           and (n.sent_at at time zone ev.time_zone)::date > today - ev.auto_nudge_every_days);

      due := '{}';
      foreach ask in array person.asks loop
        continue when (ask = 'answer' and not (ev.auto_nudge_answers and not started))
                   or (ask = 'pay' and not ev.auto_nudge_payments)
                   or (ask = 'bring' and not (ev.auto_nudge_bring and not started));

        this_kind := case ask when 'answer' then 'rsvp' when 'pay' then 'balance' else 'bring' end;

        perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
          'nudge:' || ev.id::text || ':' || person.person_id::text || ':' || this_kind, 0));

        continue when (
          select pg_catalog.count(*)
            from public.nudges n
           where n.event_id = ev.id
             and n.to_user = person.person_id
             and n.kind = this_kind
             and n.via = 'auto') >= max_count;

        continue when exists (
          select 1 from public.nudges n
           where n.event_id = ev.id
             and n.to_user = person.person_id
             and n.kind = this_kind
             and n.sent_at > send_auto_nudges.at - interval '23 hours');

        insert into public.nudges (from_user, to_user, kind, event_id, via, sent_at)
        values (ev.creator_id, person.person_id, this_kind, ev.id, 'auto',
                send_auto_nudges.at);
        due := due || ask;
      end loop;

      continue when pg_catalog.cardinality(due) = 0;

      if not public.nudges_off_for(person.person_id, ev.id) then
        perform public.notify_people(
          array[person.person_id], 'event_nudge', ev.id, null,
          public.event_nudge_data(ev.id, person.person_id, due, true, send_auto_nudges.at));
      end if;
      total := total + 1;
    end loop;
  end loop;

  return total;
end;
$$;

comment on function public.send_auto_nudges(timestamptz) is
  'Sends the automatic nudges due at a moment (now() by default) (nudges-1): at auto_nudge_hour in each event''s zone, at most at the host''s pace per person, auto_nudge_max_count times at most for each list per person, answers and the bring list only until the event starts. One event_nudge per person, naming nobody. Run hourly by pg_cron; nobody else may run it. Returns how many people it nudged.';

revoke all on function public.send_auto_nudges(timestamptz)
  from public, anon, authenticated, service_role;

-- pg_cron runs a job as the role that scheduled it, the database's owner
-- here. Hourly, on the hour. cron.schedule with a job name replaces a job of
-- that name, so this can run again safely.
select cron.schedule(
  'send_auto_nudges',
  '0 * * * *',
  'select public.send_auto_nudges()'
);


-- send_nudge: nobody who turned nudges down is told -----------------------------------------

create or replace function public.send_nudge(nudge_event_id uuid, nudge_to uuid, nudge_kind text)
returns void
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- nudge_kind:
--   rsvp   the guest list's Nudge: nudge_to has no reply to the event
--   santa  Secret Santa host setup's Nudge: nudge_to has no "I'm in" or
--          "Not this year" yet, before the draw
--   poll   a poll's host page Nudge: nudge_to has no vote on any of its days,
--          while it is polling
-- Writes the nudges row and tells them (rsvp_nudge, santa_nudge or
-- poll_nudge), unless they turned nudges down for the event's group
-- (nudges-1): then the row is written and nobody is told, so the host's
-- button reads Nudged as for anyone.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   23514 check_violation   nudge_kind isn't rsvp, santa or poll
--   RD007 event_not_found   no such event, or the caller isn't its host and
--                           an active member of its group (the same error,
--                           so nothing is revealed)
--   RD015 event_cancelled   the event is cancelled
--   RD018 event_polling     rsvp or santa, and the event is a date poll
--   RD012 secret_santa_off  santa, and the event has no Secret Santa
--   RD009 already_drawn     santa, and names are drawn
--   RD017 nothing_to_nudge  rsvp or santa, and the event has ended; poll,
--                           and its day is already picked; or nudge_to is
--                           the caller, isn't an active member of the group,
--                           or has answered (any vote, for poll)
--   RD016 nudge_too_soon    nudge_to had a nudge of this kind about this
--                           event in the last 24 hours, from anyone, any
--                           way (by hand, Nudge all or automatic)
-- Two nudges at once to the same person, kind and event take turns on a
-- lock, so the second sees the first and is refused. Runs as its owner,
-- because the phone has no grant on nudges or notifications; it checks the
-- caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target record;
  drawn timestamptz;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if nudge_kind is null or nudge_kind not in ('rsvp', 'santa', 'poll') then
    raise exception using
      errcode = 'check_violation',
      message = 'nudge_kind must be rsvp, santa or poll',
      constraint = 'send_nudge_kind_known';
  end if;

  select e.group_id, e.status, e.ends_at
    into target
    from public.events e
   where e.id = nudge_event_id
     and e.creator_id = caller;

  if not found or not public.can_see_event(nudge_event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  if target.status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if target.status = 'polling' and nudge_kind <> 'poll' then
    raise exception using errcode = 'RD018', message = 'event_polling';
  end if;

  if nudge_kind = 'santa' then
    select s.drawn_at into drawn
      from public.secret_santa s
     where s.event_id = nudge_event_id;
    if not found then
      raise exception using errcode = 'RD012', message = 'secret_santa_off';
    end if;
    if drawn is not null then
      raise exception using errcode = 'RD009', message = 'already_drawn';
    end if;
  end if;

  if (nudge_kind = 'poll' and target.status <> 'polling')
     or (nudge_kind <> 'poll' and target.ends_at <= now())
     or nudge_to is null
     or nudge_to = caller
     or not exists (
       select 1 from public.event_audience(nudge_event_id) as a(person)
        where a.person = nudge_to)
     or (nudge_kind = 'rsvp' and exists (
       select 1 from public.rsvps r
        where r.event_id = nudge_event_id
          and r.user_id = nudge_to))
     or (nudge_kind = 'santa' and exists (
       select 1 from public.ss_participants p
        where p.event_id = nudge_event_id
          and p.user_id = nudge_to))
     or (nudge_kind = 'poll' and exists (
       select 1 from public.date_poll_votes v
         join public.date_poll_options o on o.id = v.option_id
        where o.event_id = nudge_event_id
          and v.user_id = nudge_to))
  then
    raise exception using errcode = 'RD017', message = 'nothing_to_nudge';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'nudge:' || nudge_event_id::text || ':' || nudge_to::text || ':' || nudge_kind, 0));

  if exists (
    select 1 from public.nudges n
     where n.event_id = nudge_event_id
       and n.to_user = nudge_to
       and n.kind = nudge_kind
       and n.sent_at > now() - interval '24 hours'
  ) then
    raise exception using errcode = 'RD016', message = 'nudge_too_soon';
  end if;

  insert into public.nudges (from_user, to_user, kind, event_id)
  values (caller, nudge_to, nudge_kind, nudge_event_id);

  if not public.nudges_off_for(nudge_to, nudge_event_id) then
    perform public.notify_people(
      array[nudge_to],
      case nudge_kind
        when 'rsvp' then 'rsvp_nudge'
        when 'santa' then 'santa_nudge'
        else 'poll_nudge'
      end,
      nudge_event_id,
      caller,
      '{}'::jsonb);
  end if;
end;
$$;

comment on function public.send_nudge(uuid, uuid, text) is
  'The host nudges an active member who hasn''t answered: rsvp (no reply), santa (no Secret Santa answer, before the draw) or poll (no vote, while polling). Once in 24 hours per person, kind and event, however sent. Writes the nudge and their notification; someone who turned nudges down for the group (nudges-1) gets the row and no notification. Errors: RD001 not_signed_in, 23514 a bad kind, RD007 event_not_found, RD015 event_cancelled, RD018 event_polling, RD012 secret_santa_off, RD009 already_drawn, RD017 nothing_to_nudge, RD016 nudge_too_soon.';


-- my_groups: nudges_off, last ------------------------------------------------------------------

-- The result gains a column, so the function is made again. A phone on an
-- older build reads the columns it knows and ignores the new one.
drop function public.my_groups();

create function public.my_groups()
returns table (
  group_id uuid, name text, photo_path text, role text, muted boolean,
  joined_at timestamptz, member_count integer, owner_name text,
  next_event_id uuid, next_event_title text, next_event_starts_at timestamptz,
  next_event_starts_on date, waiting_count integer, nudges_off boolean)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- One row per group the caller is an active member of, oldest joined first:
--   group_id, name, photo_path (groups.photo_url, a path in group-photos)
--   role, muted, joined_at    the caller's own membership
--   member_count              the group's active members, the caller included
--   owner_name                the owner's first name
--   next_event_*              the soonest scheduled event to come, as
--                             invite_preview finds it; null when none
--   waiting_count             scheduled events not yet ended that the caller
--                             hasn't answered, plus open date polls (status
--                             polling) they haven't voted in; never an event
--                             the caller hosts
--   nudges_off                the caller turned nudges down for the group
--                             (nudges-1)
-- Errors: RD001 not_signed_in.
-- Runs as its owner, so it reads the caller's own muted and nudges_off,
-- which nobody has a select grant on; it reads only groups the caller is in.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  return query
  select g.id,
         g.name,
         g.photo_url,
         m.role,
         m.muted,
         m.joined_at,
         (select pg_catalog.count(*)::integer
            from public.memberships c
           where c.group_id = g.id
             and c.left_at is null),
         o.display_name,
         nx.id,
         nx.title,
         nx.starts_at,
         nx.starts_on,
         ((select pg_catalog.count(*)::integer
             from public.events e
            where e.group_id = g.id
              and public.can_see_event(e.id)
              and e.status = 'scheduled'
              and e.ends_at > pg_catalog.now()
              and e.creator_id <> caller
              and not exists (
                select 1 from public.rsvps r
                 where r.event_id = e.id
                   and r.user_id = caller))
          + (select pg_catalog.count(*)::integer
               from public.events e
              where e.group_id = g.id
                and public.can_see_event(e.id)
                and e.status = 'polling'
                and e.creator_id <> caller
                and not exists (
                  select 1
                    from public.date_poll_options po
                    join public.date_poll_votes v on v.option_id = po.id
                   where po.event_id = e.id
                     and v.user_id = caller))),
         m.nudges_off
    from public.memberships m
    join public.groups g on g.id = m.group_id
    left join public.profiles o on o.id = g.owner_id
    left join lateral (
      select e.id, e.title, e.starts_at, e.starts_on
        from public.events e
       where e.group_id = g.id
         and public.can_see_event(e.id)
         and e.status = 'scheduled'
         and (e.starts_at >= pg_catalog.now()
              or e.starts_on >= (pg_catalog.now() at time zone e.time_zone)::date)
       order by coalesce(e.starts_at, e.starts_on::timestamp at time zone e.time_zone),
                e.id
       limit 1
    ) nx on true
   where m.user_id = caller
     and m.left_at is null
   order by m.joined_at, g.id;
end;
$$;

comment on function public.my_groups() is
  'The caller''s active groups, oldest joined first: group_id, name, photo_path, role, muted, joined_at, member_count, owner_name, next_event_id, next_event_title, next_event_starts_at, next_event_starts_on, waiting_count (upcoming events with no answer from the caller plus open date polls they haven''t voted in, never their own events) and nudges_off (nudges-1). Errors: RD001 not_signed_in.';

revoke all on function public.my_groups() from public, anon, authenticated;
grant execute on function public.my_groups() to authenticated;
