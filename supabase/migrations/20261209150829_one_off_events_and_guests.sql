-- One-off events and guests (Sprint 17): an event with no group, and people
-- outside the group on an event, answering from the web with a name.
--
-- Adds:
--   events.group_id nullable   null is a one-off: no group, its host and its
--                              guests only
--   events.guests_on           the event takes guests through a link: true
--                              for "the group plus guests", always for a
--                              one-off
--   events.host_muted,         the host's own Mute and Leave on a one-off.
--   events.host_left_at        Leave only once it is over
--   event_links                an event's invite link: one live code at a
--                              time. Read by the host only, written only by
--                              the server functions
--   event_guests               a guest on one event: a name and an answer
--                              from the web, then their account once they
--                              claim the row from the app. Read by everyone
--                              who reaches the event, every column but
--                              token_hash; written only by server functions
--   slots.claimed_by_guest     a web guest holding a bring-list thing
--   my_event_ids()             every event the caller reaches, as one array,
--                              for the once-per-query policy form (review
--                              P-04): event_id = any ((select
--                              public.my_event_ids())::uuid[]). The cast
--                              keeps the scalar subquery an array (one
--                              InitPlan); without it Postgres reads
--                              any (subquery) as row-by-row and refuses
--   can_see_event(event_id)    widened: (a) a group event, an active member
--                              of its group, cut to its circle as before;
--                              (b) a one-off, its host until they leave;
--                              (c) any event, a guest who claimed their row
--                              and hasn't left
--   event_audience(event_id)   adds a one-off's host and the claimed guests
--   event_people(event_id)     who is on an event, members and guests, with
--                              no birthday
--   create_event               gains event_guests_on; a null group makes a
--                              one-off, and a guests-on event gets its first
--                              link
--   event_link, replace_event_link, remove_guest, claim_guest,
--   set_event_muted, leave_event, my_one_offs, make_round
--   guest_event, guest_answer, guest_claim_slot, guest_unclaim_slot
--                              the web's four, for the service role only:
--                              the guest Edge Function calls them
--   shares_event_with, event_guest_reach
--   follow_event_guests,       triggers: a claimed guest who goes loses the
--   release_guest_claims       event's reminders and, on what is still to
--                              come, their reply and bring-list claim; a
--                              guest row that goes gives back its thing
--
-- Every event policy now asks my_event_ids() once per query in place of
-- can_see_event per row. A guest reads the event and what hangs off it, and
-- nothing else of the group: no member list, birthdays, balances or other
-- events (profiles, memberships, groups and the money functions still ask
-- for a group).
--
-- A null group reaches the functions that assumed one:
--   notify_people   a row about an event has the event's group only for
--                   someone who is an active member of it; a one-off's rows
--                   and a guest's rows have a null group. Someone who muted
--                   the one-off (host_muted, event_guests.muted) still gets
--                   the bell row, born pushed, so send-push never sends it;
--                   a chat row for them gathers no pending messages
--   calendar_feed   adds the one-offs the person hosts and the events they
--                   are a claimed guest on
--   make_next_repeats  a one-off's series goes on while its host hasn't
--                   left it; the next one takes guests, with a new link
--   share_expense   someone in a split is a member of the event's group or
--                   in its audience (a one-off's host, a claimed guest)
--   delete_account  ends the account's guest rows, and leaves the one-offs
--                   it hosts (host_left_at, live link ended)
--   claim_slot, remove_slot  a thing a web guest holds is taken
--   add_expense, add_slot, cancel_event, lock_secret_santa, mark_chat_read,
--   pick_poll_day, remove_slot, send_message, set_chat_muted
--                   read "no such event" from not found, not a null group
-- Each re-created function's text is its definition before this migration
-- with only those lines changed; arguments, errors, grants and comments
-- stay (create or replace keeps them) unless said here.
--
-- Money per event: money_balances, balance_items, money_activity,
-- mark_paid, undo_mark_paid and send_balance_nudge (their group overloads)
-- gain target_event_id uuid default null. Null keeps a group's scope,
-- group-only as before. With an event and no group they work on that one
-- event for anyone who reaches it, so a one-off's host and claimed guests,
-- and a guest on a group event, settle up there. Members' group balances
-- still count those shares.
--
-- Also: shares_event_with lets people on the same guests event sign each
-- other's profile photos (the profile-photos read policy); resolve_report
-- takes a reported guest off the one-off or event whose chat the line was
-- in; event_guest_reach tells send-push who reaches an event outside its
-- group, with their mute.
--
-- Left as it is on purpose: create_poll makes group events only (no date
-- poll for a one-off yet).
--
-- Limits the app or the web also shows live in app_config and are checked by
-- a trigger or the functions: guest_name_max_length, guest_misses_max_count,
-- guest_misses_window_minutes, guest_answers_max_count and
-- guest_answers_window_minutes.
--
-- Errors the server functions raise. The app tells outcomes apart by the
-- SQLSTATE (PostgREST returns it as "code"); the message is a stable key.
-- New here:
--   RD052  too_many_guest_tries    the address is over guest_misses_max_count
--                                  unknown or ended codes in the window
--   RD053  too_many_guest_answers  the address is over
--                                  guest_answers_max_count answers
--   RD054  not used: kept free so a bad link code and a bad token read
--          the same (RD055), and a guessed code learns nothing
--   RD055  guest_not_found         no guest row matches: an unknown or ended
--                                  link code (claim_guest takes an ended
--                                  one), a wrong token, a removed guest,
--                                  another event's guest
--   RD056  not_host                only the event's host does this
--   RD057  guests_off              the event doesn't take guests
--   RD058  not_a_guest             the caller is neither a one-off's host nor
--                                  a claimed guest on the event
--   RD059  event_not_over          the one-off hasn't finished yet
--   RD060  not_a_one_off           the event has a group
-- The next free code is RD061.


-- app_config -------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('guest_name_max_length', '40'),
  ('guest_misses_max_count', '10'),
  ('guest_misses_window_minutes', '60'),
  ('guest_answers_max_count', '20'),
  ('guest_answers_window_minutes', '60');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_events_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days; circle_name_max_length; slot_label_max_length and slots_max_per_event; guest_name_max_length, guest_misses_max_count, guest_misses_window_minutes, guest_answers_max_count and guest_answers_window_minutes. Readable without signing in.';


-- events: one-offs and guests -----------------------------------------------------------

alter table public.events alter column group_id drop not null;

alter table public.events
  add column guests_on boolean not null default false,
  add column host_muted boolean not null default false,
  add column host_left_at timestamptz,
  add constraint events_one_off_takes_guests check (group_id is not null or guests_on),
  add constraint events_one_off_no_circle check (group_id is not null or circle_id is null),
  add constraint events_host_settings_one_off
    check (group_id is null or (not host_muted and host_left_at is null));

create index events_one_off_host_idx on public.events (creator_id) where group_id is null;

grant insert (guests_on) on public.events to authenticated;
grant select (guests_on, host_muted, host_left_at) on public.events to authenticated;

comment on column public.events.group_id is
  'The event''s group. Null for a one-off (Sprint 17): reached by its host and its claimed guests only. Set once, by make_round, which moves a finished one-off into a new group.';
comment on column public.events.guests_on is
  'The event takes guests through its link (event_links): true for "the group plus guests", and always for a one-off. Set when the event is made.';
comment on column public.events.host_muted is
  'A one-off''s host muted it: their bell rows for it are born pushed. Always false on a group event. Set by set_event_muted.';
comment on column public.events.host_left_at is
  'When a one-off''s host left it, once it was over: it leaves their selector and they no longer reach it. Always null on a group event. Set by leave_event.';


-- event_links --------------------------------------------------------------------------

create table public.event_links (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events (id) on delete cascade,
  code text not null,
  created_by uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  ended_at timestamptz,

  constraint event_links_code_unique unique (code),
  constraint event_links_code_shape check (code ~ '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$')
);

create unique index event_links_one_live on public.event_links (event_id) where ended_at is null;
create index event_links_event_id_idx on public.event_links (event_id);
create index event_links_created_by_idx on public.event_links (created_by);

alter table public.event_links enable row level security;
revoke all on table public.event_links from anon, authenticated;
grant select on table public.event_links to authenticated;

comment on table public.event_links is
  'An event''s invite link, <web>/e/<code>. At most one live (ended_at null) per event. Read by the event''s host only; written only by create_event, event_link, replace_event_link and delete_account.';
comment on column public.event_links.code is
  '8 characters from the group invite code''s alphabet (new_invite_code), shown as two groups of four. Unique across every link, live or ended.';
comment on column public.event_links.ended_at is
  'Null while the link works. Set by replace_event_link; an ended code answers nothing on the web.';


-- event_guests -------------------------------------------------------------------------

create table public.event_guests (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events (id) on delete cascade,
  name text not null,
  answer text,
  plus_ones integer not null default 0,
  token_hash bytea,
  user_id uuid references public.profiles (id) on delete cascade,
  link_id uuid references public.event_links (id) on delete set null,
  muted boolean not null default false,
  left_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint event_guests_token_hash_unique unique (token_hash),
  constraint event_guests_one_per_account unique (event_id, user_id),
  constraint event_guests_answer_known check (answer in ('going', 'maybe', 'no')),
  -- A web guest has an answer and a token; a claimed one has neither (their
  -- answer is in rsvps).
  constraint event_guests_web_or_claimed
    check ((user_id is null) = (answer is not null)
           and (user_id is null) = (token_hash is not null)),
  constraint event_guests_token_hash_sha256
    check (token_hash is null or octet_length(token_hash) = 32),
  constraint event_guests_plus_ones_not_negative check (plus_ones >= 0),
  constraint event_guests_plus_ones_only_going check (plus_ones = 0 or answer = 'going'),
  constraint event_guests_web_stays check (user_id is not null or (not muted and left_at is null)),
  -- The display name's four rules (profiles.display_name).
  constraint event_guests_name_no_direction_override
    CHECK ((name !~ '[‪-‮⁦-⁩]')),
  constraint event_guests_name_one_line
    CHECK ((name !~ '[[:cntrl:]  ]')),
  constraint event_guests_name_trimmed
    CHECK ((name ~ '^\S(.*\S)?$')),
  constraint event_guests_name_visible
    CHECK ((name ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]'))
);

create index event_guests_event_id_idx on public.event_guests (event_id, created_at);
create index event_guests_user_id_idx on public.event_guests (user_id) where user_id is not null;
create index event_guests_link_id_idx on public.event_guests (link_id) where link_id is not null;

create trigger event_guests_name_max_length
  before insert or update of name on public.event_guests
  for each row
  execute function public.enforce_max_length('name', 'guest_name_max_length');

create trigger event_guests_plus_ones_max
  before insert or update of plus_ones on public.event_guests
  for each row
  execute function public.enforce_max_value('plus_ones', 'plus_ones_max');

create trigger event_guests_set_updated_at
  before update on public.event_guests
  for each row
  execute function public.set_updated_at();

create trigger event_guests_keep_key
  before update of event_id on public.event_guests
  for each row
  execute function public.refuse_key_change('event_id');

-- token_hash is granted to nobody, the service role included: the guest_
-- functions read it as their owner.
alter table public.event_guests enable row level security;
revoke all on table public.event_guests from anon, authenticated, service_role;
grant select (id, event_id, name, answer, plus_ones, user_id, link_id, muted, left_at,
              created_at, updated_at)
  on public.event_guests to authenticated, service_role;

comment on table public.event_guests is
  'A guest on one event. From the web: a name, an answer and plus-ones, known by a token whose sha256 is token_hash. Once claimed from the app: user_id, with the answer moved to rsvps and the token cleared. Read by everyone who reaches the event, every column but token_hash, which nobody is granted; written only by server functions.';
comment on column public.event_guests.answer is
  'going, maybe or no, as rsvps.response. Null once claimed: a claimed guest answers in rsvps.';
comment on column public.event_guests.token_hash is
  'sha256 of the browser''s guest token. Never readable through the API. Null once claimed.';
comment on column public.event_guests.user_id is
  'The account that claimed the row (claim_guest). Null for a web guest. One row per account per event.';
comment on column public.event_guests.link_id is
  'The link the guest first answered through. Null once that link''s row is gone.';
comment on column public.event_guests.muted is
  'A claimed guest muted the event: their bell rows for it are born pushed. Set by set_event_muted.';
comment on column public.event_guests.left_at is
  'When a claimed guest left the event (leave_event): they no longer reach it.';


-- slots: a web guest holds a thing -----------------------------------------------------

alter table public.slots
  add column claimed_by_guest uuid references public.event_guests (id) on delete set null,
  drop constraint slots_claim_whole,
  add constraint slots_claim_whole
    check ((claimed_by is null and claimed_by_guest is null) = (claimed_at is null)),
  add constraint slots_one_holder check (claimed_by is null or claimed_by_guest is null);

create unique index slots_one_claim_per_guest
  on public.slots (event_id, claimed_by_guest) where claimed_by_guest is not null;

comment on column public.slots.claimed_by_guest is
  'The web guest (event_guests) holding the thing. A thing is held by one person (claimed_by) or one guest, never both; a guest holds at most one thing per event. Moves to claimed_by when the guest claims their row.';


-- rate_counts: guest limits by address -------------------------------------------------

alter table public.rate_counts
  drop constraint rate_counts_kind_known,
  drop constraint rate_counts_address_by_kind,
  add constraint rate_counts_kind_known
    check (kind in ('messages', 'events', 'expenses', 'devices', 'reports', 'join_misses',
                    'guest_misses', 'guest_answers')),
  add constraint rate_counts_address_by_kind
    check ((kind in ('join_misses', 'guest_misses', 'guest_answers')) = (address_hash is not null));

comment on table public.rate_counts is
  'One row per counted write: messages, events, expenses, devices and reports by user_id (check_rate); join_group''s wrong codes (join_misses), and the guest pages'' unknown or ended codes (guest_misses) and answers (guest_answers), by a sha256 of the network address. Read and written only by check_rate, join_group and the guest_ functions; nobody reads it through the API. Rows older than their window are pruned as new ones are written.';


-- notifications: a guest's answer ------------------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known
    check (kind in ('event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge',
                    'santa_nudge', 'santa_drawn', 'reminder', 'poll_new', 'poll_nudge',
                    'poll_picked', 'birthday', 'chat_message', 'expense_new',
                    'balance_paid', 'balance_nudge', 'slot_removed', 'guest_answered'));

comment on column public.notifications.group_id is
  'The group the row belongs to. For a row about an event: the event''s group, when the person is an active member of it; null for a one-off''s rows and for a guest''s rows about a group event (Sprint 17).';


-- Who reaches an event --------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.can_see_event(event_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- The one event access check for a single event. True when the caller
-- reaches it:
--   (a) a group event: an active member of its group and, when the event
--       has a circle, in circle_members for it (deleted circle or not)
--   (b) a one-off (no group): its host, until they leave it (host_left_at)
--   (c) any event: a guest whose event_guests row has their user_id and no
--       left_at
-- False for no such event and for a signed-out caller. my_event_ids() is
-- the same rule for every event at once. Runs as its owner, so a policy on
-- events can call it without recursing.
  select exists (
           select 1
             from public.events e
            where e.id = can_see_event.event_id
              and ((e.group_id is not null
                    and public.is_group_member(e.group_id)
                    and (e.circle_id is null
                         or exists (
                           select 1
                             from public.circle_members cm
                            where cm.circle_id = e.circle_id
                              and cm.user_id = (select auth.uid()))))
                   or (e.group_id is null
                       and e.creator_id = (select auth.uid())
                       and e.host_left_at is null)))
      or exists (
           select 1
             from public.event_guests g
            where g.event_id = can_see_event.event_id
              and g.user_id = (select auth.uid())
              and g.left_at is null);
$function$;

comment on function public.can_see_event(uuid) is
  'True when the caller reaches the event: an active member of its group, cut to its circle; the host of a one-off who hasn''t left it; or a guest who claimed their row and hasn''t left. False for a signed-out caller or no such event.';

create function public.my_event_ids()
 returns uuid[]
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Every event the caller reaches, by can_see_event's rule, as one array:
-- the events of their active groups (cut to the circles they are in), the
-- one-offs they host and haven't left, and the events they claimed a guest
-- row on and haven't left. Empty for a signed-out caller. The policies ask
-- it once per query, event_id = any ((select public.my_event_ids())::uuid[]), in
-- place of a call per row (review P-04).
  select coalesce(pg_catalog.array_agg(x.id), '{}'::uuid[])
    from (
      select e.id
        from public.memberships m
        join public.events e on e.group_id = m.group_id
       where m.user_id = (select auth.uid())
         and m.left_at is null
         and (e.circle_id is null
              or exists (
                select 1
                  from public.circle_members cm
                 where cm.circle_id = e.circle_id
                   and cm.user_id = m.user_id))
      union
      select e.id
        from public.events e
       where e.group_id is null
         and e.creator_id = (select auth.uid())
         and e.host_left_at is null
      union
      select g.event_id
        from public.event_guests g
       where g.user_id = (select auth.uid())
         and g.left_at is null
    ) x;
$function$;

revoke all on function public.my_event_ids() from public, anon, authenticated;
grant execute on function public.my_event_ids() to authenticated;
comment on function public.my_event_ids() is
  'Every event the caller reaches (can_see_event''s rule), as an array, for the policies'' once-per-query form. Empty when signed out.';

CREATE OR REPLACE FUNCTION public.event_audience(event_id uuid)
 RETURNS SETOF uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Who an event reaches, for pushes, the bell, reminders, chat, Secret Santa
-- and the calendar feed: the active members of its group, cut to the
-- circle's people when it has one; a one-off's host until they leave it;
-- and every guest who claimed their row and hasn't left. Never a web guest,
-- who has no account. Mute isn't read here: notify_people reads it. Nobody
-- for no such event. Only the database's owner runs it: the functions and
-- triggers that pick people.
  select a.person
    from (
      select m.user_id
        from public.events e
        join public.memberships m
          on m.group_id = e.group_id
         and m.left_at is null
       where e.id = event_audience.event_id
         and (e.circle_id is null
              or exists (
                select 1
                  from public.circle_members cm
                 where cm.circle_id = e.circle_id
                   and cm.user_id = m.user_id))
      union
      select e.creator_id
        from public.events e
       where e.id = event_audience.event_id
         and e.group_id is null
         and e.host_left_at is null
      union
      select g.user_id
        from public.event_guests g
       where g.event_id = event_audience.event_id
         and g.user_id is not null
         and g.left_at is null
    ) as a(person)
   order by a.person;
$function$;


-- Policies: once per query (review P-04) ----------------------------------------------------
-- Each keeps its name and its meaning; can_see_event(event_id) per row
-- becomes event_id = any ((select public.my_event_ids())::uuid[]), asked once.

-- The insert keeps its name; it now also lets anyone make a one-off they host.
alter policy "Members make events in their group, as the host" on public.events
  with check (
    creator_id = (select auth.uid())
    and ((group_id is not null
          and public.is_group_member(group_id)
          and (circle_id is null
               or exists (
                 select 1
                   from public.circles c
                  where c.id = events.circle_id
                    and c.group_id = events.group_id
                    and c.deleted_at is null
                    and public.is_circle_member(c.id))))
         or (group_id is null
             and circle_id is null
             and guests_on
             and not host_muted
             and host_left_at is null)));

-- The second half is for the host's own row as it is written: an insert
-- with returning (create_event) checks the new row against this policy too,
-- and my_event_ids() was read before the row existed.
alter policy "Members read their group's events" on public.events
  using (id = any ((select public.my_event_ids())::uuid[])
         or (creator_id = (select auth.uid())
             and ((group_id is not null
                   and public.is_group_member(group_id)
                   and (circle_id is null or public.is_circle_member(circle_id)))
                  or (group_id is null and host_left_at is null))));

alter policy "The host changes their event" on public.events
  using (creator_id = (select auth.uid()) and id = any ((select public.my_event_ids())::uuid[]))
  with check (creator_id = (select auth.uid()) and id = any ((select public.my_event_ids())::uuid[]));

alter policy "Members read their group's poll days" on public.date_poll_options
  using (event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "Members read their group's poll answers" on public.date_poll_votes
  using (exists (
    select 1
      from public.date_poll_options o
     where o.id = date_poll_votes.option_id
       and o.event_id = any ((select public.my_event_ids())::uuid[])));

alter policy "People read their own chat state" on public.event_chat_state
  using (user_id = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "Members read their group's chats, less the people they blocked" on public.event_messages
  using (event_id = any ((select public.my_event_ids())::uuid[])
         and (user_id is null
              or not exists (
                select 1
                  from public.blocks b
                 where b.blocker_id = (select auth.uid())
                   and b.blocked_id = event_messages.user_id)));

alter policy "Members read the shares of their group's costs" on public.expense_shares
  using (exists (
    select 1
      from public.expenses x
     where x.id = expense_shares.expense_id
       and x.event_id = any ((select public.my_event_ids())::uuid[])));

alter policy "Members read their group's costs" on public.expenses
  using (event_id = any ((select public.my_event_ids())::uuid[]));

-- A row about an event: the caller reaches the event (its group_id is the
-- event's group, or null for a one-off or a guest). Any other row: the
-- caller is an active member of its group.
alter policy "People read their own notifications" on public.notifications
  using (user_id = (select auth.uid())
         and case when event_id is null then public.is_group_member(group_id)
                  else event_id = any ((select public.my_event_ids())::uuid[]) end);

alter policy "Senders read the nudges they sent" on public.nudges
  using (from_user = (select auth.uid())
         and (event_id is null or event_id = any ((select public.my_event_ids())::uuid[])));

alter policy "People read their own reminders" on public.reminders
  using (user_id = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "Members answer for themselves" on public.rsvps
  with check (user_id = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "Members change their own answer" on public.rsvps
  using (user_id = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]))
  with check (user_id = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "Members read the replies to their group's events" on public.rsvps
  using (event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "Members read their group's Secret Santa switches" on public.secret_santa
  using (event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "The host turns Secret Santa off" on public.secret_santa
  using (event_id = any ((select public.my_event_ids())::uuid[])
         and exists (
           select 1
             from public.events e
            where e.id = secret_santa.event_id
              and e.creator_id = (select auth.uid())));

alter policy "The host turns Secret Santa on" on public.secret_santa
  with check (event_id = any ((select public.my_event_ids())::uuid[])
              and exists (
                select 1
                  from public.events e
                 where e.id = secret_santa.event_id
                   and e.creator_id = (select auth.uid())));

alter policy "Members read their group's bring lists" on public.slots
  using (event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "A giver reads their own match" on public.ss_assignments
  using (giver = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "The host reads the pairs" on public.ss_exclusions
  using (event_id = any ((select public.my_event_ids())::uuid[])
         and exists (
           select 1
             from public.events e
            where e.id = ss_exclusions.event_id
              and e.creator_id = (select auth.uid())));

alter policy "Members answer for themselves" on public.ss_participants
  with check (user_id = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "Members change their own answer" on public.ss_participants
  using (user_id = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]))
  with check (user_id = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "Members read who's in" on public.ss_participants
  using (event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "Members change their own wish list" on public.ss_wishes
  using (user_id = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]))
  with check (user_id = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "Members write their own wish list" on public.ss_wishes
  with check (user_id = (select auth.uid()) and event_id = any ((select public.my_event_ids())::uuid[]));

alter policy "Owners and their Santa read a wish list" on public.ss_wishes
  using (event_id = any ((select public.my_event_ids())::uuid[])
         and (user_id = (select auth.uid())
              or exists (
                select 1
                  from public.ss_assignments a
                 where a.event_id = ss_wishes.event_id
                   and a.giver = (select auth.uid())
                   and a.receiver = ss_wishes.user_id)));

create policy "The host reads their event's link"
  on public.event_links for select to authenticated
  using (event_id = any ((select public.my_event_ids())::uuid[])
         and exists (
           select 1
             from public.events e
            where e.id = event_links.event_id
              and e.creator_id = (select auth.uid())));

create policy "People read the guests on the events they reach"
  on public.event_guests for select to authenticated
  using (event_id = any ((select public.my_event_ids())::uuid[]));

-- add_expense: a one-off is an event ----------------------------------------------------

CREATE OR REPLACE FUNCTION public.add_expense(expense_id uuid, event_id uuid, amount_cents integer, note text, people uuid[])
 RETURNS expenses
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Adds a cost with the caller as payer, split evenly between people (see
-- share_expense), and returns its row. Tells everyone in but the caller
-- (expense_new). people may include the caller or not, and needs someone
-- else; guests (plus ones) are never people.
-- expense_id is the id the phone picked, as create_event's, so a retried
-- send can't add a second cost. Null: the database makes the id.
--   No cost has the id:        the cost is added with it.
--   The caller's own cost on this event has it: a retry. Returns its row
--                              and changes nothing, whatever the other
--                              fields say, even after a cancel.
--   Any other cost has it:     RD032.
-- The event can be any of the caller's group's events that has a day, past
-- ones included.
-- Errors, checked in this order:
--   RD001 not_signed_in         no signed-in caller
--   RD007 event_not_found       no such event, or the caller can't see it
--                               (can_see_event)
--   RD032 expense_id_taken      the id is another cost's
--   RD015 event_cancelled       the event is cancelled
--   RD018 event_polling         the event is a date poll with no day yet
--   23502 not_null_violation    no amount
--   RD047 too_many_writes       the caller has added rate_expenses_max_count
--                               costs in the last rate_window_minutes
--                               (check_rate, Sprint 14.5)
--   23514 check_violation       what it was for is empty once trimmed or
--                               breaks a name rule, or is longer than
--                               expense_note_max_length; the amount is under
--                               1 cent or over expense_amount_max_cents
--   RD035 nobody_to_split_with  nobody but the caller is in
--   RD023 member_not_found      someone in people is neither an active
--                               member of the event's group nor in its
--                               audience (a one-off's host, a claimed
--                               guest: share_expense, Sprint 17)
--   RD048 not_in_circle         on a circle's event, someone in people isn't
--                               in the circle
--   23514 check_violation       a share would be under 1 cent
-- It takes the event's status lock in shared mode, as a reply does, so an
-- add during a cancel either lands first or waits and is refused. Runs as
-- its owner, because the phone has no grant on the two tables or on
-- notifications; it checks the caller itself. All the writes happen, or
-- none do.
declare
  caller constant uuid := auth.uid();
  event_status text;
  made public.expenses;
  told uuid[];
  each_share integer;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1
    from public.events e
   where e.id = add_expense.event_id;

  if not found or not public.can_see_event(add_expense.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  select x.*
    into made
    from public.expenses x
   where x.id = add_expense.expense_id;

  if found then
    if made.payer_id = caller and made.event_id = add_expense.event_id then
      return made;
    end if;
    raise exception using errcode = 'RD032', message = 'expense_id_taken';
  end if;

  perform pg_catalog.pg_advisory_xact_lock_shared(
    pg_catalog.hashtextextended('event_status:' || add_expense.event_id::text, 0));

  select e.status
    into event_status
    from public.events e
   where e.id = add_expense.event_id;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if event_status = 'polling' then
    raise exception using errcode = 'RD018', message = 'event_polling';
  end if;

  if add_expense.amount_cents is null then
    raise exception using
      errcode = 'not_null_violation',
      message = 'amount_cents is required',
      column = 'amount_cents';
  end if;

  perform public.check_rate('expenses');

  -- An id already in use, even by a cost the caller can't see, makes the
  -- insert do nothing rather than fail with a duplicate key.
  insert into public.expenses as x (id, event_id, payer_id, amount_cents, note)
  values (
    coalesce(add_expense.expense_id, gen_random_uuid()),
    add_expense.event_id,
    caller,
    add_expense.amount_cents,
    pg_catalog.regexp_replace(coalesce(add_expense.note, ''), '^\s+|\s+$', '', 'g'))
  on conflict (id) do nothing
  returning x.* into made;

  if not found then
    -- Two sends of the same cost at once: the second waits for the first,
    -- then finds it here and is a retry.
    select x.*
      into made
      from public.expenses x
     where x.id = add_expense.expense_id;
    if made.payer_id = caller and made.event_id = add_expense.event_id then
      return made;
    end if;
    raise exception using errcode = 'RD032', message = 'expense_id_taken';
  end if;

  perform public.share_expense(made.id, add_expense.people);

  select pg_catalog.array_agg(s.user_id), pg_catalog.min(s.amount_cents)
    into told, each_share
    from public.expense_shares s
   where s.expense_id = made.id
     and s.user_id <> caller;

  perform public.notify_people(
    told, 'expense_new', made.event_id, caller,
    pg_catalog.jsonb_build_object(
      'expense_id', made.id,
      'amount_cents', made.amount_cents,
      'share_cents', each_share,
      'note', made.note));

  return made;
end;
$function$;

-- add_slot: a one-off is an event -------------------------------------------------------

CREATE OR REPLACE FUNCTION public.add_slot(slot_event_id uuid, slot_label text)
 RETURNS slots
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- The label is trimmed here. Holds the event's row to the end, so two adds
-- take turns on the count and an add and a cancel take turns.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, or the caller isn't an
--                          active member of its group
--   RD015 event_cancelled  the event is cancelled
--   RD039 bring_list_off   the event's bring list is off
--   23514 check_violation  the label is empty once trimmed, breaks a name
--                          rule, or is longer than slot_label_max_length
--   RD044 too_many_slots   the event has slots_max_per_event things
declare
  caller constant uuid := auth.uid();
  event_status text;
  list_on boolean;
  made public.slots;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1
    from public.events e
   where e.id = slot_event_id;

  if not found or not public.can_see_event(slot_event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  select e.status, e.bring_list_on
    into event_status, list_on
    from public.events e
   where e.id = slot_event_id
     for no key update;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if not list_on then
    raise exception using errcode = 'RD039', message = 'bring_list_off';
  end if;

  insert into public.slots (event_id, label, added_by)
  values (
    slot_event_id,
    pg_catalog.regexp_replace(coalesce(slot_label, ''), '^\s+|\s+$', '', 'g'),
    caller)
  returning * into made;

  return made;
end;
$function$;

-- cancel_event: a one-off is an event ---------------------------------------------------

CREATE OR REPLACE FUNCTION public.cancel_event(target_event_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Cancelling an event that is already cancelled changes nothing and
-- succeeds, so a retried send is safe. Cancelling one event of a repeat
-- skips that one; the next is still made (decision 2).
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, or the caller isn't its
--                          host and an active member of its group (the same
--                          error, so nothing is revealed)
--   RD009 already_drawn    its Secret Santa names are drawn (decision 3)
-- Runs as its owner, because the phone has no grant on status or
-- cancelled_at; it checks the caller itself. It first waits out a draw of
-- this event that is running (the draw's lock, in shared mode, as
-- refuse_after_draw takes it), then takes the event's status lock, so a
-- reply sent meanwhile waits and is then refused (refuse_answer_after_cancel).
-- One write, or none.
declare
  caller constant uuid := auth.uid();
  event_status text;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1
    from public.events e
   where e.id = target_event_id
     and e.creator_id = caller;

  if not found or not public.can_see_event(target_event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock_shared(
    pg_catalog.hashtextextended('secret_santa:' || target_event_id::text, 0));
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('event_status:' || target_event_id::text, 0));

  select e.status
    into event_status
    from public.events e
   where e.id = target_event_id
     for no key update;

  if event_status = 'cancelled' then
    return;
  end if;

  if exists (
    select 1 from public.secret_santa s
     where s.event_id = target_event_id
       and s.drawn_at is not null
  ) then
    raise exception using errcode = 'RD009', message = 'already_drawn';
  end if;

  update public.events e
     set status = 'cancelled',
         cancelled_at = now()
   where e.id = target_event_id;
end;
$function$;

-- lock_secret_santa: a one-off is an event ----------------------------------------------

CREATE OR REPLACE FUNCTION public.lock_secret_santa(target_event_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Returns the event's group id once the caller is known to be its host, an
-- active member, with the event not cancelled or polling, Secret Santa on
-- and names not yet drawn. Holds the event's draw lock (see
-- refuse_after_draw) and the secret_santa row's lock to the end of the
-- transaction, so setup changes and the draw take turns, and an answer can't
-- slip in while names are drawn. The draw lock is taken before the row lock,
-- as an answer takes them, so the two never deadlock. The status is read
-- after the draw lock, which cancel_event also takes, so a cancel and a draw
-- take turns.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   there is no such event, or the caller isn't its
--                           host and an active member of its group
--   RD015 event_cancelled   the event is cancelled
--   RD018 event_polling     the event is a date poll still picking its day
--   RD012 secret_santa_off  the event has no Secret Santa row
--   RD009 already_drawn     names are drawn
declare
  caller constant uuid := auth.uid();
  event_group_id uuid;
  event_status text;
  drawn timestamptz;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id
    into event_group_id
    from public.events e
   where e.id = target_event_id
     and e.creator_id = caller;

  if not found or not public.can_see_event(target_event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('secret_santa:' || target_event_id::text, 0));

  select e.status
    into event_status
    from public.events e
   where e.id = target_event_id;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if event_status = 'polling' then
    raise exception using errcode = 'RD018', message = 'event_polling';
  end if;

  select s.drawn_at
    into drawn
    from public.secret_santa s
   where s.event_id = target_event_id
     for update;

  if not found then
    raise exception using errcode = 'RD012', message = 'secret_santa_off';
  end if;

  if drawn is not null then
    raise exception using errcode = 'RD009', message = 'already_drawn';
  end if;

  return event_group_id;
end;
$function$;

-- mark_chat_read: a one-off is an event -------------------------------------------------

CREATE OR REPLACE FUNCTION public.mark_chat_read(event_id uuid)
 RETURNS timestamp with time zone
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Sets the caller's last_read_at for this chat to now and returns the value
-- it had before (null the first time), so the screen that is opening still
-- draws the New line there. The next message after now starts a new bell
-- row. Two at once take turns on the row.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, or the caller isn't an
--                          active member of its group
-- Runs as its owner, because the phone has no grant to write
-- event_chat_state; it writes only the caller's row. One write.
declare
  caller constant uuid := auth.uid();
  previous timestamptz;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1
    from public.events e
   where e.id = mark_chat_read.event_id;

  if not found or not public.can_see_event(mark_chat_read.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  insert into public.event_chat_state as s (event_id, user_id)
  values (mark_chat_read.event_id, caller)
  on conflict on constraint event_chat_state_pkey do nothing;

  select s.last_read_at
    into previous
    from public.event_chat_state s
   where s.event_id = mark_chat_read.event_id
     and s.user_id = caller
     for no key update;

  update public.event_chat_state s
     set last_read_at = pg_catalog.now()
   where s.event_id = mark_chat_read.event_id
     and s.user_id = caller;

  return previous;
end;
$function$;

-- pick_poll_day: a one-off is an event --------------------------------------------------

CREATE OR REPLACE FUNCTION public.pick_poll_day(pick_event_id uuid, pick_option_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- The event takes the option's starts_at or starts_on and status scheduled;
-- set_ends_at gives it its ends_at, and reminders are built as for any
-- scheduled event. Every active member whose answer for that day is Can, and
-- the host, gets a Going reply. Everyone else is left with no reply, so is
-- asked to reply. Every active member but the host is told the day
-- (poll_picked, by tell_about_event).
-- Picking the day the event already has (a retried send) changes nothing and
-- succeeds.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  there is no such event, the caller isn't its host
--                          and an active member of its group, or the option
--                          isn't one of its days (the same error, so nothing
--                          is revealed)
--   RD015 event_cancelled  the poll was cancelled
--   RD019 poll_closed      another day is already picked
--   RD020 day_passed       the option's day has ended in the event's time
--                          zone (decision 4)
-- It takes the event's status lock in exclusive mode, as cancel_event does,
-- so votes sent meanwhile land before it reads them or are refused after,
-- and a pick and a cancel take turns. Runs as its owner, because the phone
-- has no grant on status; it checks the caller itself. All the writes
-- happen, or none do.
declare
  caller constant uuid := auth.uid();
  target record;
  picked record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1
    from public.events e
   where e.id = pick_event_id
     and e.creator_id = caller;

  if not found or not public.can_see_event(pick_event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('event_status:' || pick_event_id::text, 0));

  select e.status, e.starts_at, e.starts_on, e.time_zone
    into target
    from public.events e
   where e.id = pick_event_id
     for no key update;

  select o.starts_at, o.starts_on
    into picked
    from public.date_poll_options o
   where o.id = pick_option_id
     and o.event_id = pick_event_id;

  if not found then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  if target.status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if target.status <> 'polling' then
    if target.starts_at is not distinct from picked.starts_at
       and target.starts_on is not distinct from picked.starts_on
    then
      return;
    end if;
    raise exception using errcode = 'RD019', message = 'poll_closed';
  end if;

  if coalesce((picked.starts_at at time zone target.time_zone)::date, picked.starts_on)
     < (pg_catalog.now() at time zone target.time_zone)::date
  then
    raise exception using errcode = 'RD020', message = 'day_passed';
  end if;

  update public.events e
     set status = 'scheduled',
         starts_at = picked.starts_at,
         starts_on = picked.starts_on
   where e.id = pick_event_id;

  insert into public.rsvps (event_id, user_id, response)
  select pick_event_id, m.user_id, 'going'
    from public.event_audience(pick_event_id) as m(user_id)
   where (m.user_id = caller
          or exists (
            select 1 from public.date_poll_votes v
             where v.option_id = pick_option_id
               and v.user_id = m.user_id
               and v.available))
  on conflict (event_id, user_id) do nothing;
end;
$function$;

-- send_message: a one-off is an event ---------------------------------------------------

CREATE OR REPLACE FUNCTION public.send_message(event_id uuid, client_id uuid, body text)
 RETURNS event_messages
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Posts a text message, trimmed, and returns its row. Tells every active
-- member of the group but the caller and anyone who has blocked them
-- (chat_message, through notify_people). Works on a scheduled event, an
-- event that is over, and a date poll still picking its day.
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
  event_status text;
  posted public.event_messages;
  people uuid[];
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

  perform public.check_rate('messages');

  insert into public.event_messages as m (event_id, user_id, kind, body, client_id)
  values (
    send_message.event_id,
    caller,
    'text',
    pg_catalog.regexp_replace(coalesce(send_message.body, ''), '^\s+|\s+$', '', 'g'),
    send_message.client_id)
  returning m.* into posted;

  select pg_catalog.array_agg(a.person)
    into people
    from public.event_audience(send_message.event_id) as a(person);

  perform public.notify_people(
    people, 'chat_message', send_message.event_id, caller,
    pg_catalog.jsonb_build_object('message_id', posted.id));

  return posted;
end;
$function$;

-- set_chat_muted: a one-off is an event -------------------------------------------------

CREATE OR REPLACE FUNCTION public.set_chat_muted(event_id uuid, muted boolean)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Turns the caller's pushes for this chat off (true) or on (false), and
-- returns the value saved. Setting the value it already has succeeds. The
-- bell's list still gets the chat's row either way.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   23502 not_null_violation  muted is null
--   RD007 event_not_found     there is no such event, or the caller isn't an
--                             active member of its group
-- Runs as its owner, because the phone has no grant to write
-- event_chat_state; it writes only the caller's row. One write.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if set_chat_muted.muted is null then
    raise exception using
      errcode = 'not_null_violation',
      message = 'muted must be true or false',
      column = 'muted';
  end if;

  perform 1
    from public.events e
   where e.id = set_chat_muted.event_id;

  if not found or not public.can_see_event(set_chat_muted.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  insert into public.event_chat_state as s (event_id, user_id, muted)
  values (set_chat_muted.event_id, caller, set_chat_muted.muted)
  on conflict on constraint event_chat_state_pkey do update
    set muted = excluded.muted;

  return set_chat_muted.muted;
end;
$function$;

-- remove_slot: a one-off is an event; a guest's thing is the host's to remove -----------

CREATE OR REPLACE FUNCTION public.remove_slot(target_slot_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- The host (events.creator_id) removes any thing. The person who added it
-- removes it while it is open or they hold it themselves. When the host
-- removes a thing a friend holds, that friend is told (slot_removed, with
-- the label). Holds the slot's row while it decides, so a claim that lands
-- meanwhile waits and then finds it gone.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD040 slot_not_found   there is no such slot, or the caller isn't an
--                          active member of its event's group
--   RD015 event_cancelled  the event is cancelled
--   RD043 not_your_slot    the caller isn't the host, and didn't add it or
--                          a friend or a web guest holds it
declare
  caller constant uuid := auth.uid();
  slot public.slots;
  event_status text;
  host uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1
    from public.slots s
    join public.events e on e.id = s.event_id
   where s.id = target_slot_id;

  if not found or not public.can_see_event(
       (select s.event_id from public.slots s where s.id = target_slot_id)) then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  select * into slot from public.slots s where s.id = target_slot_id for update;

  if slot.id is null then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  select e.status, e.creator_id
    into event_status, host
    from public.events e
   where e.id = slot.event_id;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if caller is distinct from host
     and not (caller = slot.added_by
              and slot.claimed_by_guest is null
              and (slot.claimed_by is null or slot.claimed_by = caller))
  then
    raise exception using errcode = 'RD043', message = 'not_your_slot';
  end if;

  delete from public.slots s where s.id = target_slot_id;

  if caller = host and slot.claimed_by is not null and slot.claimed_by <> caller then
    perform public.notify_people(
      array[slot.claimed_by], 'slot_removed', slot.event_id, caller,
      pg_catalog.jsonb_build_object('label', slot.label));
  end if;
end;
$function$;

-- claim_slot: a thing a web guest holds is taken ----------------------------------------

CREATE OR REPLACE FUNCTION public.claim_slot(target_slot_id uuid)
 RETURNS slots
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- The claim is one update that only takes an open thing, so of two claims
-- at once exactly one wins: the other waits, finds it taken and gets
-- RD041. Claiming a thing the caller already holds succeeds and changes
-- nothing, so a retried send is safe.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD040 slot_not_found   there is no such slot, or the caller isn't an
--                          active member of its event's group
--   RD015 event_cancelled  the event is cancelled
--   RD039 bring_list_off   the event's bring list is off
--   RD042 already_claimed  the caller holds another thing on this event.
--                          Two claims at once by the same person on two
--                          things meet slots_one_claim_per_person, which is
--                          read as the same error
--   RD041 slot_taken       someone else, or a web guest, holds it
declare
  caller constant uuid := auth.uid();
  slot_event uuid;
  event_status text;
  list_on boolean;
  claimed public.slots;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select s.event_id, e.status, e.bring_list_on
    into slot_event, event_status, list_on
    from public.slots s
    join public.events e on e.id = s.event_id
   where s.id = target_slot_id;

  if slot_event is null or not public.can_see_event(slot_event) then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if not list_on then
    raise exception using errcode = 'RD039', message = 'bring_list_off';
  end if;

  if exists (
    select 1 from public.slots s
     where s.event_id = slot_event
       and s.claimed_by = caller
       and s.id <> target_slot_id
  ) then
    raise exception using errcode = 'RD042', message = 'already_claimed';
  end if;

  begin
    update public.slots s
       set claimed_by = caller,
           claimed_at = pg_catalog.now()
     where s.id = target_slot_id
       and s.claimed_by is null
       and s.claimed_by_guest is null
    returning * into claimed;
  exception when unique_violation then
    raise exception using errcode = 'RD042', message = 'already_claimed';
  end;

  if claimed.id is not null then
    return claimed;
  end if;

  -- Taken meanwhile, already the caller's, or removed meanwhile.
  select * into claimed from public.slots s where s.id = target_slot_id;

  if claimed.id is null then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  if claimed.claimed_by = caller then
    return claimed;
  end if;

  raise exception using errcode = 'RD041', message = 'slot_taken';
end;
$function$;

-- calendar_feed: one-offs and guest events too ------------------------------------------

CREATE OR REPLACE FUNCTION public.calendar_feed(token text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Null for an unknown or replaced token, and for a deleted account's.
-- Otherwise:
--   display_name  the person's first name
--   events        their groups' scheduled events, the one-offs they host
--                 and the events they are a claimed guest on, each only
--                 while they reach it (event_audience) (no open poll,
--                 nothing cancelled) that ended less than 90 days ago or are still to
--                 come, unless they answered no (no answer counts as in),
--                 by end then id: id, title, note, place_name, address,
--                 starts_at (or null), starts_on (or null), ends_at,
--                 time_zone, and updated_at (events have no updated_at, so
--                 their created_at)
--   birthdays     only with ics_birthdays on, else []: their active
--                 crewmates, not themself, not deleted, by month, day and
--                 name: person_id, display_name, birth_month, birth_day.
--                 Never the year someone was born
-- Only the service role may run it (the grants below): the ics edge function
-- calls it with the service key. The grant is the caller check; there is no
-- signed-in caller, the token is the key.
  select pg_catalog.jsonb_build_object(
    'display_name', p.display_name,
    'events', coalesce((
      select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
               'id', e.id,
               'title', e.title,
               'note', e.note,
               'place_name', e.place_name,
               'address', e.address,
               'starts_at', e.starts_at,
               'starts_on', e.starts_on,
               'ends_at', e.ends_at,
               'time_zone', e.time_zone,
               'updated_at', e.created_at)
             order by e.ends_at, e.id)
        from public.events e
       where (e.group_id in (
                select m.group_id from public.memberships m
                 where m.user_id = p.id and m.left_at is null)
              or (e.group_id is null and e.creator_id = p.id)
              or e.id in (
                select g.event_id from public.event_guests g
                 where g.user_id = p.id))
         and p.id in (select a.person from public.event_audience(e.id) as a(person))
         and e.status = 'scheduled'
         and e.ends_at > pg_catalog.now() - interval '90 days'
         and not exists (
               select 1 from public.rsvps r
                where r.event_id = e.id
                  and r.user_id = p.id
                  and r.response = 'no')
    ), '[]'::jsonb),
    'birthdays', case when p.ics_birthdays then coalesce((
      select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
               'person_id', c.id,
               'display_name', c.display_name,
               'birth_month', c.birth_month,
               'birth_day', c.birth_day)
             order by c.birth_month, c.birth_day, c.display_name, c.id)
        from public.profiles c
       where c.id <> p.id
         and c.deleted_at is null
         and exists (
               select 1
                 from public.memberships cm
                 join public.memberships pm on pm.group_id = cm.group_id
                where cm.user_id = c.id and cm.left_at is null
                  and pm.user_id = p.id and pm.left_at is null)
    ), '[]'::jsonb) else '[]'::jsonb end)
    from public.profiles p
   where p.ics_token = calendar_feed.token
     and p.deleted_at is null;
$function$;

-- make_next_repeats: a one-off's series -------------------------------------------------

CREATE OR REPLACE FUNCTION public.make_next_repeats(at timestamp with time zone DEFAULT now())
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- The latest event of a series (the one with the latest ends_at, ties
-- broken by id) makes the next one when:
--   its repeat is set (an event set back to Never ends the series);
--   its day has ended (ends_at <= at);
--   its host is still an active member of its group, or for a one-off
--   (Sprint 17) hasn't left it. A host who left can't change or cancel
--   what would be made, so their series stops; it picks up again if they
--   rejoin.
-- Cancelled or not (decision 2).
-- The next event copies the title, note, place name, address, zone, repeat,
-- host, group, series, whether its bring list is on (Sprint 12) and whether
-- it takes guests (Sprint 17); never the slots, the guests or the link (a
-- guests-on event makes its own link when the host first asks for it). Its day is the first step of the repeat whose day
-- hasn't ended at at, so missed steps are skipped, not made. A time keeps
-- the same clock time in the zone: the day and the clock time are put
-- together in local time and only then turned into a moment, so it moves
-- with daylight saving. A day with no time stays a day.
--
-- A monthly step from a fourth weekday that is also its month's last can't
-- tell from that day alone whether it means "fourth" or "last". The events
-- before it in the series decide: walking back over days that are both, the
-- first one that is a fifth weekday means last; anything else means fourth.
-- A yearly Feb 28 in a year that isn't a leap year is read the same way: a
-- Feb 29 before it, over earlier Feb 28s, means Feb 29.
--
-- Runs twice, makes nothing the second time: once made, the next event is
-- the series' latest, and its day hasn't ended. Two runs at once take turns
-- on one lock. A copy a check now refuses (a limit lowered since) is skipped
-- with a warning, and the rest are still made.
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  tip record;
  earlier record;
  made integer := 0;
  tip_day date;
  tip_clock time;
  earlier_day date;
  last_weekday boolean;
  leap_day boolean;
  steps integer;
  next_day date;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('make_next_repeats', 0));

  for tip in
    select e.*
      from public.events e
     where e.repeat_unit is not null
       and e.ends_at <= make_next_repeats.at
       and not exists (
         select 1 from public.events later
          where later.series_id = e.series_id
            and (later.ends_at, later.id) > (e.ends_at, e.id))
       and (case when e.group_id is null then e.host_left_at is null
                 else exists (
                   select 1 from public.memberships m
                    where m.group_id = e.group_id
                      and m.user_id = e.creator_id
                      and m.left_at is null) end)
       and (e.circle_id is null or exists (
         select 1
           from public.circle_members cm
           join public.circles c on c.id = cm.circle_id
          where cm.circle_id = e.circle_id
            and cm.user_id = e.creator_id
            and c.deleted_at is null))
     order by e.ends_at, e.id
  loop
    tip_day := coalesce((tip.starts_at at time zone tip.time_zone)::date, tip.starts_on);
    tip_clock := (tip.starts_at at time zone tip.time_zone)::time;
    last_weekday := false;
    leap_day := false;

    if tip.repeat_unit = 'month'
       and extract(day from tip_day) between 22 and 28
       and extract(month from tip_day + 7) <> extract(month from tip_day)
    then
      for earlier in
        select e.starts_at, e.starts_on, e.time_zone, e.repeat_unit
          from public.events e
         where e.series_id = tip.series_id
           and (e.ends_at, e.id) < (tip.ends_at, tip.id)
         order by e.ends_at desc, e.id desc
      loop
        earlier_day := coalesce((earlier.starts_at at time zone earlier.time_zone)::date,
                                earlier.starts_on);
        exit when earlier.repeat_unit is distinct from 'month'
               or extract(isodow from earlier_day) <> extract(isodow from tip_day);
        if extract(day from earlier_day) >= 29 then
          last_weekday := true;
          exit;
        end if;
        exit when not (extract(day from earlier_day) between 22 and 28
                       and extract(month from earlier_day + 7) <> extract(month from earlier_day));
      end loop;
    elsif tip.repeat_unit = 'year'
       and extract(month from tip_day) = 2 and extract(day from tip_day) = 28
       and extract(day from pg_catalog.make_date(extract(year from tip_day)::integer, 3, 1) - 1) = 28
    then
      for earlier in
        select e.starts_at, e.starts_on, e.time_zone, e.repeat_unit
          from public.events e
         where e.series_id = tip.series_id
           and (e.ends_at, e.id) < (tip.ends_at, tip.id)
         order by e.ends_at desc, e.id desc
      loop
        earlier_day := coalesce((earlier.starts_at at time zone earlier.time_zone)::date,
                                earlier.starts_on);
        exit when earlier.repeat_unit is distinct from 'year'
               or extract(month from earlier_day) <> 2;
        if extract(day from earlier_day) = 29 then
          leap_day := true;
          exit;
        end if;
        exit when not (extract(day from earlier_day) = 28
                       and extract(day from pg_catalog.make_date(
                             extract(year from earlier_day)::integer, 3, 1) - 1) = 28);
      end loop;
    end if;

    steps := 0;
    loop
      steps := steps + 1;
      next_day := public.repeat_day(tip_day, tip.repeat_unit, tip.repeat_every, steps,
                                    last_weekday, leap_day);
      exit when ((next_day + 1)::timestamp at time zone tip.time_zone) > make_next_repeats.at;
    end loop;

    begin
      insert into public.events
        (group_id, creator_id, title, note, starts_at, starts_on, place_name, address,
         time_zone, repeat_unit, repeat_every, series_id, bring_list_on, circle_id,
         guests_on)
      values (
        tip.group_id,
        tip.creator_id,
        tip.title,
        tip.note,
        case when tip.starts_at is not null
             then (next_day + tip_clock) at time zone tip.time_zone end,
        case when tip.starts_on is not null then next_day end,
        tip.place_name,
        tip.address,
        tip.time_zone,
        tip.repeat_unit,
        tip.repeat_every,
        tip.series_id,
        tip.bring_list_on,
        tip.circle_id,
        tip.guests_on
      );
      made := made + 1;
    exception when check_violation then
      raise warning 'make_next_repeats skipped the series %: %', tip.series_id, sqlerrm;
    end;
  end loop;

  return made;
end;
$function$;

-- share_expense: a one-off's host and claimed guests split too --------------------------

CREATE OR REPLACE FUNCTION public.share_expense(target_expense_id uuid, people uuid[])
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Replaces the cost's shares with one per person in people, each person
-- once, and returns how many. The cost's amount, payer and event are read
-- from its row as it is now.
-- The split, in whole cents: each of the n people owes floor(amount / n);
-- the leftover (amount - n * floor(amount / n), fewer than n cents) goes on
-- the payer's row when the payer is in, so the shares add up to the amount
-- exactly. When the payer is out, the leftover is simply not charged: the
-- shares add up to up to n - 1 cents less than the amount, and nobody owes
-- a cent more than anyone else. The payer's row is born paid, marked by the
-- payer.
-- Errors, checked in this order:
--   RD035 nobody_to_split_with  nobody but the payer is in (people is null,
--                               empty, or only the payer)
--   RD023 member_not_found      someone in people is null, or is neither an
--                               active member of the event's group nor in
--                               its audience (a one-off's host, a claimed
--                               guest)
--   RD048 not_in_circle         the event is a circle's, and someone in
--                               people isn't in circle_members for it nor
--                               a claimed guest on it
--   23514 check_violation       a share would be under 1 cent: the amount is
--                               fewer cents than the people in
--                               (expense_shares_amount_positive)
-- Runs as its caller, which can only be the database's owner: the server
-- functions here call it.
declare
  target record;
  wanted uuid[];
  head_count integer;
  base_cents integer;
  leftover_cents integer;
begin
  select x.payer_id, x.amount_cents, x.event_id, e.group_id, e.circle_id
    into target
    from public.expenses x
    join public.events e on e.id = x.event_id
   where x.id = share_expense.target_expense_id;

  if not found then
    raise exception 'share_expense: no expense %', share_expense.target_expense_id;
  end if;

  select coalesce(pg_catalog.array_agg(distinct u.person), '{}')
    into wanted
    from pg_catalog.unnest(share_expense.people) as u(person);

  if not exists (
    select 1 from pg_catalog.unnest(wanted) as w(person)
     where w.person is distinct from target.payer_id
  ) then
    raise exception using errcode = 'RD035', message = 'nobody_to_split_with';
  end if;

  if exists (
    select 1 from pg_catalog.unnest(wanted) as w(person)
     where w.person is null
        or not (exists (
                  select 1 from public.memberships m
                   where m.group_id = target.group_id
                     and m.user_id = w.person
                     and m.left_at is null)
                or w.person in (
                  select a.person
                    from public.event_audience(target.event_id) as a(person)))
  ) then
    raise exception using errcode = 'RD023', message = 'member_not_found';
  end if;

  if target.circle_id is not null and exists (
    select 1 from pg_catalog.unnest(wanted) as w(person)
     where not exists (
       select 1 from public.circle_members cm
        where cm.circle_id = target.circle_id
          and cm.user_id = w.person)
       and not exists (
        select 1 from public.event_guests g
         where g.event_id = target.event_id
           and g.user_id = w.person
           and g.left_at is null)
  ) then
    raise exception using errcode = 'RD048', message = 'not_in_circle';
  end if;

  head_count := pg_catalog.cardinality(wanted);
  -- Integer division of two positive integers rounds down.
  base_cents := target.amount_cents / head_count;
  leftover_cents := target.amount_cents - base_cents * head_count;

  if base_cents < 1 then
    raise exception using
      errcode = 'check_violation',
      message = 'each share must be at least 1 cent',
      table = 'expense_shares',
      column = 'amount_cents',
      constraint = 'expense_shares_amount_positive';
  end if;

  delete from public.expense_shares s
   where s.expense_id = share_expense.target_expense_id;

  insert into public.expense_shares (expense_id, user_id, amount_cents, paid_at, marked_by)
  select share_expense.target_expense_id,
         w.person,
         base_cents + case when w.person = target.payer_id then leftover_cents else 0 end,
         case when w.person = target.payer_id then pg_catalog.now() end,
         case when w.person = target.payer_id then target.payer_id end
    from pg_catalog.unnest(wanted) as w(person);

  return head_count;
end;
$function$;

-- delete_account: guest rows and hosted one-offs ----------------------------------------

CREATE OR REPLACE FUNCTION public.delete_account()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Deletes the caller's account. In order, all or nothing:
--   1. if they own a group and are its only active member, deletes that
--      group and everything in it: first its costs (and their shares), so
--      the unpaid-share guard on events lets the events go, then the group,
--      which takes its events, invites and memberships with it by cascade,
--      and with the events their RSVPs, date polls and votes, chat, chat
--      state, bring list, Secret Santa, reminders, notifications and nudges,
--      whoever's they are, people who already left included
--   2. leaves every other group they are in, as leave_group does: left_at,
--      which deletes their reminders still to come; the live invite stays;
--      deletes their guest rows (event_guests), and leaves the one-offs
--      they host: host_left_at now and the live link ended
--   3. deletes their RSVPs, date poll votes, chat messages and chat state,
--      wish lists, phones, reminders, notifications, notification settings,
--      the blocks they made and the nudges they sent or got
--   4. scrubs the profile to id and display_name: deleted_at now; birthday,
--      birth year, pay links and photo null; birthday reminders and calendar
--      birthdays off; inbox_seen_at null; a fresh ics_token nobody is told
--   5. deletes their auth.users row (and with it Auth's own rows for them)
-- In a group they leave, their costs and shares stay, so friends still see
-- what is owed; so do the events they host, their Secret Santa places and
-- the reports they made.
-- The app deletes the profile photo and a deleted group's photo objects
-- first; storage isn't touched here.
-- Someone with no profile only loses their auth.users row.
-- Errors, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD022 owner_must_transfer  the caller owns a group that has another
--                              active member: they transfer it first, as
--                              for leave_group
-- Holds the rows of the groups they are in, as leave_group does, so it
-- takes turns with a transfer and a removal; then the groups they own, for
-- update, so a join to one either commits first and is counted here, or
-- waits and then finds no group; then their profile.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1
     from public.groups g
    where g.id in (
            select m.group_id from public.memberships m
             where m.user_id = caller and m.left_at is null)
    order by g.id
      for no key update;

  perform 1
     from public.groups g
    where g.owner_id = caller
    order by g.id
      for update;

  if exists (
    select 1
      from public.groups g
      join public.memberships m
        on m.group_id = g.id
       and m.left_at is null
       and m.user_id <> caller
     where g.owner_id = caller
  ) then
    raise exception using errcode = 'RD022', message = 'owner_must_transfer';
  end if;

  -- Every group the caller still owns has no other active member: it goes.
  delete from public.expenses x
   using public.events e, public.groups g
   where x.event_id = e.id
     and e.group_id = g.id
     and g.owner_id = caller;

  delete from public.groups g where g.owner_id = caller;

  perform 1 from public.profiles p
   where p.id = caller and p.deleted_at is null
     for update;

  if found then
    update public.memberships m
       set left_at = now()
     where m.user_id = caller
       and m.left_at is null;

    delete from public.event_guests g where g.user_id = caller;
    update public.event_links l
       set ended_at = now()
     where l.ended_at is null
       and l.event_id in (
             select e.id from public.events e
              where e.group_id is null and e.creator_id = caller);
    update public.events e
       set host_left_at = now()
     where e.group_id is null
       and e.creator_id = caller
       and e.host_left_at is null;

    delete from public.rsvps r where r.user_id = caller;
    delete from public.date_poll_votes v where v.user_id = caller;
    delete from public.event_messages em where em.user_id = caller;
    delete from public.event_chat_state cs where cs.user_id = caller;
    delete from public.ss_wishes w where w.user_id = caller;
    delete from public.device_tokens d where d.user_id = caller;
    delete from public.reminders r where r.user_id = caller;
    delete from public.notifications n where n.user_id = caller;
    delete from public.notification_prefs np where np.user_id = caller;
    delete from public.blocks b where b.blocker_id = caller;
    delete from public.nudges n where n.from_user = caller or n.to_user = caller;

    update public.profiles p
       set deleted_at = now(),
           birth_month = null,
           birth_day = null,
           birth_year = null,
           birthday_reminders = false,
           venmo = null,
           cashapp = null,
           zelle = null,
           avatar_url = null,
           ics_birthdays = false,
           ics_token = pg_catalog.encode(extensions.gen_random_bytes(24), 'hex'),
           inbox_seen_at = null
     where p.id = caller;
  end if;

  delete from auth.users u where u.id = caller;
end;
$function$;

-- notify_people: one-offs, guests and their mute ----------------------------------------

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
--   with no event and a group   target_group_id (balance_paid, balance_nudge)
--   with neither                the oldest active group, by the recipient's
--                               joined_at, that they share with the actor
--                               (birthday); with no actor, their oldest group
-- data is the kind's own fields; the event's title, starts_at or starts_on
-- and time_zone and the actor's name are added from the rows as they are
-- now, so the bell reads the same later. An event that doesn't exist writes
-- nothing. Returns how many rows it wrote or merged into; the insert wakes
-- send-push (wake_send_push).
--
-- chat_message (data is {message_id}, with an event and an actor, the
-- sender) also skips anyone who has blocked the sender, and merges into
-- each recipient's open row for the event instead of inserting: the newest
-- chat_message row created after their event_chat_state.last_read_at. The
-- merge takes the snapshot again, makes the sender the actor and the
-- latest of sender_ids, counts the message and moves created_at to now.
-- A recipient whose chat isn't muted also gets the message added to
-- pending, and the row's pushed_at set back to null so send-push sends it;
-- a muted one gets no pending and keeps pushed_at. Muting the one-off or
-- the guest row counts as muting the chat. A merge that needs a
-- push wakes send-push itself, as an update doesn't fire wake_send_push.
-- The caller holds send_message's lock on the event's chat, so two
-- messages never both start a row for the same person.
-- Only the database's owner runs it: the triggers and functions that tell.
declare
  event_group_id uuid;
  snapshot jsonb := '{}'::jsonb;
  written integer;
  chat_item jsonb;
  person record;
  open_row_id uuid;
  needs_wake boolean := false;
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

  if notify_people.actor_id is not null then
    snapshot := snapshot || coalesce(
      (select pg_catalog.jsonb_build_object('actor_name', p.display_name)
         from public.profiles p
        where p.id = notify_people.actor_id),
      '{}'::jsonb);
  end if;

  if notify_people.kind = 'chat_message' then
    if notify_people.event_id is null
       or notify_people.actor_id is null
       or (notify_people.data ->> 'message_id') is null
    then
      raise exception 'chat_message needs an event, an actor and data.message_id';
    end if;

    chat_item := pg_catalog.jsonb_build_object(
      'message_id', notify_people.data -> 'message_id',
      'actor_name', snapshot -> 'actor_name');
    written := 0;

    for person in
      select r.person_id,
             (coalesce(s.muted, false)
               or (exists (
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
                    and mg.muted))) as is_muted,
             (select m.group_id
                from public.memberships m
               where m.group_id = event_group_id
                 and m.user_id = r.person_id
                 and m.left_at is null) as person_group,
             s.last_read_at as read_at
        from (select distinct u.person_id
                from pg_catalog.unnest(notify_people.recipients) as u(person_id)) r
        left join public.event_chat_state s
          on s.event_id = notify_people.event_id
         and s.user_id = r.person_id
       where r.person_id is not null
         and r.person_id is distinct from notify_people.actor_id
         and r.person_id in (
           select a.person
             from public.event_audience(notify_people.event_id) as a(person))
         and not exists (
           select 1
             from public.blocks b
            where b.blocker_id = r.person_id
              and b.blocked_id = notify_people.actor_id)
       order by r.person_id
    loop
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

      if open_row_id is null then
        insert into public.notifications (user_id, kind, event_id, actor_id, data, group_id)
        values (
          person.person_id,
          'chat_message',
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

-- money_balances: a group's, or one event's (a one-off, a guest's event) ----------------

drop function public.money_balances(uuid);

CREATE FUNCTION public.money_balances(target_group_id uuid, target_event_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(person_id uuid, display_name text, i_owe_cents bigint, they_owe_cents bigint, nudged_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- One row per other person with an unpaid share between them and the
-- caller, on this group's events: person_id, display_name (read even after
-- they left), i_owe_cents, they_owe_cents (never netted) and nudged_at (the
-- caller's last balance nudge to them, from any group). Ordered by name.
-- Errors: RD001 not_signed_in, RD006 not_a_member.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if money_balances.target_event_id is not null then
    if money_balances.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(money_balances.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif money_balances.target_group_id is null
     or not public.is_group_member(money_balances.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  with owing as (
    select case when s.user_id = caller then x.payer_id else s.user_id end as other,
           case when s.user_id = caller then s.amount_cents else 0 end as mine,
           case when x.payer_id = caller then s.amount_cents else 0 end as theirs
      from public.expense_shares s
      join public.expenses x on x.id = s.expense_id
      join public.events e on e.id = x.event_id
     where s.paid_at is null
       and s.user_id <> x.payer_id
       and (s.user_id = caller or x.payer_id = caller)
       and (e.id = money_balances.target_event_id
          or (money_balances.target_event_id is null and e.group_id = money_balances.target_group_id))
  )
  select o.other,
         p.display_name,
         pg_catalog.sum(o.mine)::bigint,
         pg_catalog.sum(o.theirs)::bigint,
         (select pg_catalog.max(n.sent_at)
            from public.nudges n
           where n.from_user = caller
             and n.to_user = o.other
             and n.kind = 'balance')
    from owing o
    join public.profiles p on p.id = o.other
   group by o.other, p.display_name
   order by 2, 1;
end;
$function$;

revoke all on function public.money_balances(uuid, uuid) from public, anon, authenticated;
grant execute on function public.money_balances(uuid, uuid) to authenticated;
comment on function public.money_balances(uuid, uuid) is
  'Per other person, the caller''s unpaid balances with them on one group''s events: person_id, display_name, i_owe_cents, they_owe_cents (never netted) and nudged_at. Errors: RD001 not_signed_in, RD006 not_a_member. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006).';

-- balance_items: a group's, or one event's (a one-off, a guest's event) -----------------

drop function public.balance_items(uuid, uuid);

CREATE FUNCTION public.balance_items(person_id uuid, target_group_id uuid, target_event_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(expense_id uuid, event_id uuid, event_title text, note text, expense_cents integer, people_count integer, share_cents integer, direction text, created_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- Every unpaid share between the caller and person_id on this group's
-- events, oldest cost first, with the same columns as balance_items(uuid).
-- Errors: RD001 not_signed_in, RD006 not_a_member.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if balance_items.target_event_id is not null then
    if balance_items.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(balance_items.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif balance_items.target_group_id is null
     or not public.is_group_member(balance_items.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  select x.id,
         x.event_id,
         e.title,
         x.note,
         x.amount_cents,
         (select pg_catalog.count(*)::integer
            from public.expense_shares c
           where c.expense_id = x.id),
         s.amount_cents,
         case when s.user_id = caller then 'i_owe' else 'they_owe' end,
         x.created_at
    from public.expense_shares s
    join public.expenses x on x.id = s.expense_id
    join public.events e on e.id = x.event_id
   where s.paid_at is null
     and balance_items.person_id is distinct from caller
     and ((s.user_id = caller and x.payer_id = balance_items.person_id)
          or (s.user_id = balance_items.person_id and x.payer_id = caller))
     and (e.id = balance_items.target_event_id
          or (balance_items.target_event_id is null and e.group_id = balance_items.target_group_id))
   order by x.created_at, x.id;
end;
$function$;

revoke all on function public.balance_items(uuid, uuid, uuid) from public, anon, authenticated;
grant execute on function public.balance_items(uuid, uuid, uuid) to authenticated;
comment on function public.balance_items(uuid, uuid, uuid) is
  'Every unpaid share between the caller and one person on one group''s events, each way: expense_id, event_id, event_title, note, expense_cents, people_count, share_cents, direction (i_owe or they_owe) and created_at, oldest first. Errors: RD001 not_signed_in, RD006 not_a_member. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006).';

-- money_activity: a group's, or one event's (a one-off, a guest's event) ----------------

drop function public.money_activity(uuid);

CREATE FUNCTION public.money_activity(target_group_id uuid, target_event_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(expense_id uuid, event_id uuid, event_title text, payer_id uuid, payer_name text, amount_cents integer, note text, created_at timestamp with time zone, people_count integer, my_share_cents integer, my_paid_at timestamp with time zone, owed_to_me_cents bigint, unpaid_user_ids uuid[])
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- Every cost on this group's events the caller is in, as its payer or with
-- a share, newest first, settled ones included, with the same columns as
-- money_activity().
-- Errors: RD001 not_signed_in, RD006 not_a_member.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if money_activity.target_event_id is not null then
    if money_activity.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(money_activity.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif money_activity.target_group_id is null
     or not public.is_group_member(money_activity.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  select x.id,
         x.event_id,
         e.title,
         x.payer_id,
         p.display_name,
         x.amount_cents,
         x.note,
         x.created_at,
         (select pg_catalog.count(*)::integer
            from public.expense_shares c
           where c.expense_id = x.id),
         mine.amount_cents,
         mine.paid_at,
         case when x.payer_id = caller then
           coalesce((select pg_catalog.sum(c.amount_cents)
                       from public.expense_shares c
                      where c.expense_id = x.id
                        and c.paid_at is null), 0)::bigint
         else 0::bigint end,
         case when x.payer_id = caller then
           coalesce((select pg_catalog.array_agg(c.user_id order by c.user_id)
                       from public.expense_shares c
                      where c.expense_id = x.id
                        and c.paid_at is null), '{}')
         else '{}'::uuid[] end
    from public.expenses x
    join public.events e on e.id = x.event_id
    join public.profiles p on p.id = x.payer_id
    left join public.expense_shares mine
      on mine.expense_id = x.id
     and mine.user_id = caller
   where (x.payer_id = caller or mine.user_id is not null)
     and (e.id = money_activity.target_event_id
          or (money_activity.target_event_id is null and e.group_id = money_activity.target_group_id))
   order by x.created_at desc, x.id desc;
end;
$function$;

revoke all on function public.money_activity(uuid, uuid) from public, anon, authenticated;
grant execute on function public.money_activity(uuid, uuid) to authenticated;
comment on function public.money_activity(uuid, uuid) is
  'Every cost on one group''s events the caller paid or has a share in, newest first, settled ones included: expense_id, event_id, event_title, payer_id, payer_name, amount_cents, note, created_at, people_count, my_share_cents, my_paid_at, owed_to_me_cents and unpaid_user_ids (both for the payer only). Errors: RD001 not_signed_in, RD006 not_a_member. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006).';

-- mark_paid: a group's, or one event's (a one-off, a guest's event) ---------------------

drop function public.mark_paid(uuid, text, uuid);

CREATE FUNCTION public.mark_paid(person_id uuid, direction text, target_group_id uuid, target_event_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- As mark_paid(uuid, text), but only shares on this group's events: marks
-- each paid now, by the caller, and tells person_id (balance_paid, in this
-- group) if still an active member of it. Returns the same object:
-- {person_id, direction, paid_at, amount_cents, share_count, event_titles}.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   23514 check_violation  direction isn't i_owe or they_owe
--   RD006 not_a_member     the caller isn't an active member of the group
--   RD036 nothing_to_mark  person_id is null or the caller, or there is no
--                          unpaid share that way between the two here
-- Takes the pair's lock, as mark_paid(uuid, text) does, and holds each cost
-- in share mode while it marks. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  debtor uuid;
  creditor uuid;
  marked_count integer;
  marked_cents bigint;
  cost_count integer;
  one_cost uuid;
  marked_costs uuid[];
  titles jsonb;
  paid_moment text;
  told jsonb;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if mark_paid.direction is null or mark_paid.direction not in ('i_owe', 'they_owe') then
    raise exception using
      errcode = 'check_violation',
      message = 'direction must be i_owe or they_owe',
      constraint = 'mark_paid_direction_known';
  end if;

  if mark_paid.target_event_id is not null then
    if mark_paid.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(mark_paid.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif mark_paid.target_group_id is null
     or not public.is_group_member(mark_paid.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if mark_paid.person_id is null or mark_paid.person_id = caller then
    raise exception using errcode = 'RD036', message = 'nothing_to_mark';
  end if;

  if mark_paid.direction = 'i_owe' then
    debtor := caller;
    creditor := mark_paid.person_id;
  else
    debtor := mark_paid.person_id;
    creditor := caller;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'money_pair:' || debtor::text || ':' || creditor::text, 0));

  perform 1
     from public.expenses x
     join public.events e on e.id = x.event_id
    where x.payer_id = creditor
      and (e.id = mark_paid.target_event_id
          or (mark_paid.target_event_id is null and e.group_id = mark_paid.target_group_id))
      and exists (
        select 1 from public.expense_shares s
         where s.expense_id = x.id
           and s.user_id = debtor
           and s.paid_at is null)
    order by x.id
      for share of x;

  with marked as (
    update public.expense_shares s
       set paid_at = pg_catalog.now(),
           marked_by = caller
      from public.expenses x
      join public.events e on e.id = x.event_id
     where s.expense_id = x.id
       and x.payer_id = creditor
       and s.user_id = debtor
       and s.paid_at is null
       and (e.id = mark_paid.target_event_id
          or (mark_paid.target_event_id is null and e.group_id = mark_paid.target_group_id))
    returning s.expense_id, s.amount_cents
  )
  select pg_catalog.count(*)::integer,
         pg_catalog.sum(m.amount_cents),
         pg_catalog.count(distinct m.expense_id)::integer,
         (pg_catalog.array_agg(m.expense_id))[1],
         pg_catalog.array_agg(m.expense_id)
    into marked_count, marked_cents, cost_count, one_cost, marked_costs
    from marked m;

  if marked_count = 0 then
    raise exception using errcode = 'RD036', message = 'nothing_to_mark';
  end if;

  paid_moment := pg_catalog.to_char(pg_catalog.now() at time zone 'UTC',
                                    'YYYY-MM-DD"T"HH24:MI:SS.US"Z"');

  select pg_catalog.jsonb_agg(t.title order by t.newest desc, t.title, t.event_id)
    into titles
    from (select e.id as event_id, e.title, pg_catalog.max(x.created_at) as newest
            from public.expenses x
            join public.events e on e.id = x.event_id
           where x.id = any (marked_costs)
           group by e.id, e.title) t;

  told := pg_catalog.jsonb_build_object(
    'side', case mark_paid.direction when 'i_owe' then 'debtor' else 'creditor' end,
    'debtor_id', debtor,
    'creditor_id', creditor,
    'amount_cents', marked_cents,
    'share_count', marked_count,
    'paid_at', paid_moment);

  if cost_count = 1 then
    told := told || (
      select pg_catalog.jsonb_build_object('expense_id', x.id, 'note', x.note, 'title', e.title)
        from public.expenses x
        join public.events e on e.id = x.event_id
       where x.id = one_cost);
  end if;

  perform public.notify_people(
    array[mark_paid.person_id], 'balance_paid', mark_paid.target_event_id, caller, told,
    mark_paid.target_group_id);

  return pg_catalog.jsonb_build_object(
    'person_id', mark_paid.person_id,
    'direction', mark_paid.direction,
    'paid_at', paid_moment,
    'amount_cents', marked_cents,
    'share_count', marked_count,
    'event_titles', titles);
end;
$function$;

revoke all on function public.mark_paid(uuid, text, uuid, uuid) from public, anon, authenticated;
grant execute on function public.mark_paid(uuid, text, uuid, uuid) to authenticated;
comment on function public.mark_paid(uuid, text, uuid, uuid) is
  'Marks paid every unpaid share between the caller and person_id one way, on one group''s events only, and tells person_id (balance_paid, in that group). Returns {person_id, direction, paid_at, amount_cents, share_count, event_titles}; Undo sends person_id, direction, paid_at and the group back. Errors: RD001 not_signed_in, 23514 a bad direction, RD006 not_a_member, RD036 nothing_to_mark. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006).';

-- undo_mark_paid: a group's, or one event's (a one-off, a guest's event) ----------------

drop function public.undo_mark_paid(uuid, text, timestamptz, uuid);

CREATE FUNCTION public.undo_mark_paid(person_id uuid, direction text, paid_at timestamp with time zone, target_group_id uuid, target_event_id uuid DEFAULT NULL::uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- As undo_mark_paid(uuid, text, timestamptz), but only shares on this
-- group's events, and only this group's balance_paid row is deleted.
-- Returns how many shares it put back. Tells nobody.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   23514 check_violation  direction isn't i_owe or they_owe
--   RD006 not_a_member     the caller isn't an active member of the group
--   RD037 nothing_to_undo  person_id or paid_at is null, person_id is the
--                          caller, or no such share is still paid here
-- Takes the pair's lock, as mark_paid does. All the writes happen, or none.
declare
  caller constant uuid := auth.uid();
  debtor uuid;
  creditor uuid;
  undone integer;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if undo_mark_paid.direction is null or undo_mark_paid.direction not in ('i_owe', 'they_owe') then
    raise exception using
      errcode = 'check_violation',
      message = 'direction must be i_owe or they_owe',
      constraint = 'mark_paid_direction_known';
  end if;

  if undo_mark_paid.target_event_id is not null then
    if undo_mark_paid.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(undo_mark_paid.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif undo_mark_paid.target_group_id is null
     or not public.is_group_member(undo_mark_paid.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if undo_mark_paid.person_id is null
     or undo_mark_paid.person_id = caller
     or undo_mark_paid.paid_at is null
  then
    raise exception using errcode = 'RD037', message = 'nothing_to_undo';
  end if;

  if undo_mark_paid.direction = 'i_owe' then
    debtor := caller;
    creditor := undo_mark_paid.person_id;
  else
    debtor := undo_mark_paid.person_id;
    creditor := caller;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'money_pair:' || debtor::text || ':' || creditor::text, 0));

  update public.expense_shares s
     set paid_at = null,
         marked_by = null
    from public.expenses x
    join public.events e on e.id = x.event_id
   where s.expense_id = x.id
     and x.payer_id = creditor
     and s.user_id = debtor
     and s.user_id <> x.payer_id
     and s.marked_by = caller
     and s.paid_at = undo_mark_paid.paid_at
     and (e.id = undo_mark_paid.target_event_id
          or (undo_mark_paid.target_event_id is null and e.group_id = undo_mark_paid.target_group_id));

  get diagnostics undone = row_count;

  if undone = 0 then
    raise exception using errcode = 'RD037', message = 'nothing_to_undo';
  end if;

  delete from public.notifications n
   where n.user_id = undo_mark_paid.person_id
     and n.kind = 'balance_paid'
     and n.actor_id = caller
     and ((undo_mark_paid.target_event_id is not null
           and n.event_id = undo_mark_paid.target_event_id)
          or (undo_mark_paid.target_event_id is null
              and n.group_id = undo_mark_paid.target_group_id))
     and (n.data ->> 'debtor_id') = debtor::text
     and (n.data ->> 'creditor_id') = creditor::text
     and (n.data ->> 'paid_at')::timestamptz = undo_mark_paid.paid_at;

  return undone;
end;
$function$;

revoke all on function public.undo_mark_paid(uuid, text, timestamptz, uuid, uuid) from public, anon, authenticated;
grant execute on function public.undo_mark_paid(uuid, text, timestamptz, uuid, uuid) to authenticated;
comment on function public.undo_mark_paid(uuid, text, timestamptz, uuid, uuid) is
  'The person who marked puts back to unpaid exactly the shares one mark_paid(person_id, direction, target_group_id) made in that group, and deletes its balance_paid row. Tells nobody. Returns how many shares. Errors: RD001 not_signed_in, 23514 a bad direction, RD006 not_a_member, RD037 nothing_to_undo. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006).';

-- send_balance_nudge: a group's, or one event's (a one-off, a guest's event) ------------

drop function public.send_balance_nudge(uuid, uuid);

CREATE FUNCTION public.send_balance_nudge(person_id uuid, target_group_id uuid, target_event_id uuid DEFAULT NULL::uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- As send_balance_nudge(uuid), but about what person_id owes the caller on
-- this group's events, while both are active members of it: a nudges row
-- of kind balance with no event, and a balance_nudge to them in this group
-- with that sum. Once in 24 hours per sender and person, whatever group.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD006 not_a_member      the caller isn't an active member of the group
--   RD017 nothing_to_nudge  person_id is null or the caller, or owes the
--                           caller nothing unpaid here, or isn't an active
--                           member of the group
--   RD016 nudge_too_soon    the caller nudged person_id about money in the
--                           last 24 hours
-- Two nudges of the same pair at once take turns on a lock. All the writes
-- happen, or none do.
declare
  caller constant uuid := auth.uid();
  owed bigint;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if send_balance_nudge.target_event_id is not null then
    if send_balance_nudge.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(send_balance_nudge.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif send_balance_nudge.target_group_id is null
     or not public.is_group_member(send_balance_nudge.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if send_balance_nudge.person_id is null or send_balance_nudge.person_id = caller then
    raise exception using errcode = 'RD017', message = 'nothing_to_nudge';
  end if;

  select pg_catalog.sum(s.amount_cents)
    into owed
    from public.expense_shares s
    join public.expenses x on x.id = s.expense_id
    join public.events e on e.id = x.event_id
   where s.user_id = send_balance_nudge.person_id
     and x.payer_id = caller
     and s.paid_at is null
     and (e.id = send_balance_nudge.target_event_id
          or (send_balance_nudge.target_event_id is null and e.group_id = send_balance_nudge.target_group_id))
     and (case when send_balance_nudge.target_event_id is null
               then exists (
                 select 1 from public.memberships m
                  where m.group_id = e.group_id
                    and m.user_id = send_balance_nudge.person_id
                    and m.left_at is null)
               else send_balance_nudge.person_id in (
                 select a.person
                   from public.event_audience(send_balance_nudge.target_event_id) as a(person))
          end);

  if owed is null then
    raise exception using errcode = 'RD017', message = 'nothing_to_nudge';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'nudge:balance:' || caller::text || ':' || send_balance_nudge.person_id::text, 0));

  if exists (
    select 1 from public.nudges n
     where n.from_user = caller
       and n.to_user = send_balance_nudge.person_id
       and n.kind = 'balance'
       and n.event_id is null
       and n.sent_at > pg_catalog.now() - interval '24 hours'
  ) then
    raise exception using errcode = 'RD016', message = 'nudge_too_soon';
  end if;

  insert into public.nudges (from_user, to_user, kind, event_id)
  values (caller, send_balance_nudge.person_id, 'balance', null);

  perform public.notify_people(
    array[send_balance_nudge.person_id], 'balance_nudge', send_balance_nudge.target_event_id, caller,
    pg_catalog.jsonb_build_object('amount_cents', owed),
    send_balance_nudge.target_group_id);
end;
$function$;

revoke all on function public.send_balance_nudge(uuid, uuid, uuid) from public, anon, authenticated;
grant execute on function public.send_balance_nudge(uuid, uuid, uuid) to authenticated;
comment on function public.send_balance_nudge(uuid, uuid, uuid) is
  'Nudges someone who owes the caller something unpaid on one group''s events (balance_nudge in that group, with that sum). Once in 24 hours per sender and person, whatever the group. Errors: RD001 not_signed_in, RD006 not_a_member, RD017 nothing_to_nudge, RD016 nudge_too_soon. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006).';

-- resolve_report: a report from a one-off's chat ----------------------------------------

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
--                  That group is the reported person's active one, provided
--                  the reporter is or was a member of it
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

    select m.group_id into target_group_id
      from public.memberships m
     where m.user_id = report.reported_user_id
       and m.left_at is null
       and exists (
         select 1 from public.memberships x
          where x.group_id = m.group_id
            and x.user_id = report.reporter_id);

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

comment on function public.resolve_report(uuid, text) is
  'Resolves a report from the dashboard: dismiss, or remove_member (removes the reported person from the group they share with the reporter, as remove_member does; for a line in a one-off''s chat, or a guest''s line on a group event, takes them off that event as remove_guest does, never the one-off''s host). Sets resolved_at and resolution. Nobody from the app, nor the service role, may run it. Errors: 23514 a bad action, RD025 report_not_found, RD026 report_resolved, RD023 member_not_found, RD022 owner_must_transfer.';


-- events: a one-off's host settings change on a cancelled or polling event ----------------
-- set_event_muted, leave_event and delete_account write host_muted and
-- host_left_at, which are the host's own and not the event's: a cancelled
-- one-off can still be muted and left. Every other change is refused as
-- before.

drop trigger events_cancelled_stays on public.events;
create trigger events_cancelled_stays
  before update on public.events
  for each row
  when (old.status = 'cancelled'
        and old.host_muted is not distinct from new.host_muted
        and old.host_left_at is not distinct from new.host_left_at)
  execute function public.refuse_change_after_cancel();

drop trigger events_polling_stays on public.events;
create trigger events_polling_stays
  before update on public.events
  for each row
  when (old.status = 'polling' and new.status = 'polling'
        and old.host_muted is not distinct from new.host_muted
        and old.host_left_at is not distinct from new.host_left_at)
  execute function public.refuse_change_while_polling();


-- event_guests triggers ------------------------------------------------------------------

create function public.follow_event_guests()
 returns trigger
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- A guest row that gains or loses an account (claimed, left, removed,
-- deleted) changes who the event reaches. For each account on the old and
-- the new row: when they no longer reach the event (event_audience) and it
-- is scheduled and still to come, their reply and their bring-list claim on
-- it go, as when someone is taken out of a circle; their reminders for it
-- are made again either way. Past events, costs and shares stay.
-- Runs as its owner, because nobody has a grant to write those tables.
declare
  target_event uuid;
  person uuid;
begin
  if tg_op = 'DELETE' then
    target_event := old.event_id;
  else
    target_event := new.event_id;
  end if;

  for person in
    select distinct x.person
      from (values (case when tg_op <> 'INSERT' then old.user_id end),
                   (case when tg_op <> 'DELETE' then new.user_id end)) as x(person)
     where x.person is not null
  loop
    if person not in (
         select a.person from public.event_audience(target_event) as a(person))
       and exists (
         select 1 from public.events e
          where e.id = target_event
            and e.status = 'scheduled'
            and e.ends_at > pg_catalog.now())
    then
      delete from public.rsvps r
       where r.event_id = target_event
         and r.user_id = person;
      update public.slots s
         set claimed_by = null,
             claimed_at = null
       where s.event_id = target_event
         and s.claimed_by = person;
    end if;
    perform public.rebuild_reminders(target_event, person);
  end loop;
  return null;
end;
$function$;

revoke all on function public.follow_event_guests() from public, anon, authenticated;
comment on function public.follow_event_guests() is
  'After a guest row is claimed, left or deleted: an account that no longer reaches the event loses its reply and bring-list claim on it while it is still to come, and its reminders follow.';

create trigger event_guests_follow
  after insert or delete on public.event_guests
  for each row
  execute function public.follow_event_guests();

create trigger event_guests_follow_change
  after update of user_id, left_at on public.event_guests
  for each row
  when (old.user_id is distinct from new.user_id or old.left_at is distinct from new.left_at)
  execute function public.follow_event_guests();

create function public.release_guest_claims()
 returns trigger
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Before a guest row goes, the thing its web guest held is open again
-- (claimed_by_guest and claimed_at both null, so slots_claim_whole holds).
begin
  update public.slots s
     set claimed_by_guest = null,
         claimed_at = null
   where s.claimed_by_guest = old.id;
  return old;
end;
$function$;

revoke all on function public.release_guest_claims() from public, anon, authenticated;
comment on function public.release_guest_claims() is
  'Before a guest row is deleted: the bring-list thing its web guest held is open again.';

create trigger event_guests_release_claims
  before delete on public.event_guests
  for each row
  execute function public.release_guest_claims();


-- create_event: one-offs and guests --------------------------------------------------------
-- Gains event_guests_on, so the old signature goes and the new one is made.

drop function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid);

create function public.create_event(
  event_group_id uuid,
  event_title text,
  event_starts_at timestamptz default null,
  event_starts_on date default null,
  event_place_name text default null,
  event_address text default null,
  event_note text default null,
  secret_santa_on boolean default false,
  new_event_id uuid default null,
  event_time_zone text default null,
  event_repeat_unit text default null,
  event_repeat_every integer default null,
  bring_list_on boolean default false,
  event_circle_id uuid default null,
  event_guests_on boolean default false)
 returns uuid
 language plpgsql
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- new_event_id is the id the phone picked (Sprint 2, decision 23), so a send
-- that is retried can't make a second event. Null: the database makes the
-- id.
--   No event has the id:      the event is made with it.
--   The caller's own event in event_group_id (or their own one-off, for a
--   null event_group_id) has it: a retry. Returns the id and changes
--                             nothing, whatever the other fields say.
--   Any other event has it:   RD008.
-- event_group_id null makes a one-off (Sprint 17): no group, the caller
-- hosts it, it takes guests whatever event_guests_on says, and it has no
-- circle.
-- event_guests_on (Sprint 17) lets a group event take guests too ("the
-- group plus guests"). A null is off. An event that takes guests gets its
-- first link (event_link) as it is made.
-- event_time_zone is the phone's IANA zone name. Null is 'UTC', for a phone
-- built before Sprint 5.
-- event_repeat_unit and event_repeat_every are the repeat: both null for
-- Never, or a unit (day, week, month, year) and 1 to repeat_every_max.
-- event_circle_id (Sprint 16.5) makes the event for a circle the caller is
-- in, in this group and not deleted: only its people see it. Null is the
-- whole group. Its repeats keep the circle.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     event_group_id is set, and the caller isn't an
--                          active member of the group, or there is no such
--                          group
--   RD002 no_profile       a one-off, and the caller has no profile row
--   RD008 event_id_taken   new_event_id belongs to an event that isn't the
--                          caller's own in this group (or their own one-off).
--                          The same error whoever made it and wherever it is
--   RD049 circle_not_found event_circle_id is no circle, is deleted, is
--                          another group's, or the caller isn't in it; or it
--                          is set on a one-off
--   23514 check_violation  the title is empty once trimmed or breaks a name
--                          rule; a place name, address or note breaks its
--                          rule; a field is longer than its app_config
--                          limit; the event has both a time and a day, or
--                          neither; the zone isn't a zone name; the repeat
--                          is half set, an unknown unit, or out of range. A
--                          retry returns before any field is read
-- bring_list_on (Sprint 12) switches the event's bring list on; a null is
-- off.
-- Every text but the zone is trimmed here, and an optional one that is empty
-- once trimmed is stored as null. A null secret_santa_on is off. Runs as the
-- caller, so the access rules decide what it may write. All the writes
-- happen, or none do.
declare
  caller constant uuid := auth.uid();
  made_event_id uuid;
  takes_guests constant boolean :=
    event_group_id is null or coalesce(create_event.event_guests_on, false);
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if event_group_id is not null and not public.is_group_member(event_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if event_group_id is null and not exists (
    select 1 from public.profiles p where p.id = caller
  ) then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  -- A retry of a send that was saved.
  if exists (
    select 1 from public.events e
     where e.id = new_event_id
       and e.creator_id = caller
       and e.group_id is not distinct from event_group_id
  ) then
    return new_event_id;
  end if;

  if event_circle_id is not null and (event_group_id is null or not exists (
    select 1 from public.circles c
     where c.id = event_circle_id
       and c.group_id = event_group_id
       and c.deleted_at is null
       and public.is_circle_member(c.id)
  )) then
    raise exception using errcode = 'RD049', message = 'circle_not_found';
  end if;

  -- An id already in use, even by an event the caller can't see, makes the
  -- insert do nothing rather than fail with a duplicate key.
  insert into public.events as e
    (id, group_id, creator_id, title, note, starts_at, starts_on, place_name, address,
     time_zone, repeat_unit, repeat_every, bring_list_on, circle_id, guests_on)
  values (
    coalesce(new_event_id, gen_random_uuid()),
    event_group_id,
    caller,
    regexp_replace(coalesce(event_title, ''), '^\s+|\s+$', '', 'g'),
    nullif(regexp_replace(coalesce(event_note, ''), '^\s+|\s+$', '', 'g'), ''),
    event_starts_at,
    event_starts_on,
    nullif(regexp_replace(coalesce(event_place_name, ''), '^\s+|\s+$', '', 'g'), ''),
    nullif(regexp_replace(coalesce(event_address, ''), '^\s+|\s+$', '', 'g'), ''),
    coalesce(event_time_zone, 'UTC'),
    event_repeat_unit,
    event_repeat_every,
    coalesce(create_event.bring_list_on, false),
    event_circle_id,
    takes_guests
  )
  on conflict (id) do nothing
  returning e.id into made_event_id;

  if made_event_id is null then
    -- Two sends of the same event at once: the second waits for the first,
    -- then finds it here and is a retry.
    if exists (
      select 1 from public.events e
       where e.id = new_event_id
         and e.creator_id = caller
         and e.group_id is not distinct from event_group_id
    ) then
      return new_event_id;
    end if;
    raise exception using errcode = 'RD008', message = 'event_id_taken';
  end if;

  if coalesce(secret_santa_on, false) then
    insert into public.secret_santa (event_id) values (made_event_id);
  end if;

  if takes_guests then
    perform public.event_link(made_event_id);
  end if;

  return made_event_id;
end;
$function$;

revoke all on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean)
  from public, anon, authenticated;
grant execute on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean)
  to authenticated;
comment on function public.create_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean) is
  'Makes an event in the caller''s group, or a one-off with no group when event_group_id is null, with the caller as host, in the phone''s time zone (UTC if none is sent), with its repeat, its Secret Santa row when secret_santa_on, its bring list on when bring_list_on, for one of the caller''s circles when event_circle_id is set, and taking guests when event_guests_on (always for a one-off), with its first link. Takes the phone''s id in new_event_id, or makes one; sending the same id again returns the same event and changes nothing. Returns the event''s id. Errors: RD001 not_signed_in, RD006 not_a_member, RD002 no_profile (a one-off), RD008 event_id_taken, RD049 circle_not_found, 23514 a bad field.';


-- event links ---------------------------------------------------------------------------

create function public.event_link(event_id uuid)
 returns text
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The event's live link code, made now when it has none (a new code from
-- new_invite_code, tried again on the rare clash with an older one).
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  no such event, or the caller doesn't reach it
--   RD056 not_host         the caller isn't the event's host
--   RD057 guests_off       the event doesn't take guests
-- Holds the event's row, so two calls at once make one link.
declare
  caller constant uuid := auth.uid();
  target record;
  live_code text;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.creator_id, e.guests_on
    into target
    from public.events e
   where e.id = event_link.event_id
     for no key update;

  if not found or not public.can_see_event(event_link.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;
  if target.creator_id <> caller then
    raise exception using errcode = 'RD056', message = 'not_host';
  end if;
  if not target.guests_on then
    raise exception using errcode = 'RD057', message = 'guests_off';
  end if;

  select l.code
    into live_code
    from public.event_links l
   where l.event_id = event_link.event_id
     and l.ended_at is null;
  if found then
    return live_code;
  end if;

  loop
    insert into public.event_links (event_id, code, created_by)
    values (event_link.event_id, public.new_invite_code(), caller)
    on conflict (code) do nothing
    returning code into live_code;
    exit when live_code is not null;
  end loop;
  return live_code;
end;
$function$;

revoke all on function public.event_link(uuid) from public, anon, authenticated;
grant execute on function public.event_link(uuid) to authenticated;
comment on function public.event_link(uuid) is
  'The live link code of an event that takes guests, made when it has none. Host only. Errors: RD001 not_signed_in, RD007 event_not_found, RD056 not_host, RD057 guests_off.';

create function public.replace_event_link(event_id uuid)
 returns text
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Ends the event's live link, if any, and returns a new code. The old code
-- answers nothing on the web from now on; guests who already answered keep
-- their rows and tokens.
-- Errors, checked in this order: RD001 not_signed_in, RD007 event_not_found,
-- RD056 not_host, RD057 guests_off, as event_link.
-- Holds the event's row while it changes the link. All or nothing.
declare
  caller constant uuid := auth.uid();
  target record;
  new_code text;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.creator_id, e.guests_on
    into target
    from public.events e
   where e.id = replace_event_link.event_id
     for no key update;

  if not found or not public.can_see_event(replace_event_link.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;
  if target.creator_id <> caller then
    raise exception using errcode = 'RD056', message = 'not_host';
  end if;
  if not target.guests_on then
    raise exception using errcode = 'RD057', message = 'guests_off';
  end if;

  update public.event_links l
     set ended_at = pg_catalog.now()
   where l.event_id = replace_event_link.event_id
     and l.ended_at is null;

  loop
    insert into public.event_links (event_id, code, created_by)
    values (replace_event_link.event_id, public.new_invite_code(), caller)
    on conflict (code) do nothing
    returning code into new_code;
    exit when new_code is not null;
  end loop;
  return new_code;
end;
$function$;

revoke all on function public.replace_event_link(uuid) from public, anon, authenticated;
grant execute on function public.replace_event_link(uuid) to authenticated;
comment on function public.replace_event_link(uuid) is
  'Ends the event''s live link and returns a new code. Host only. Errors: RD001 not_signed_in, RD007 event_not_found, RD056 not_host, RD057 guests_off.';


-- Guests, from the app ------------------------------------------------------------------

create function public.remove_guest(guest_id uuid)
 returns void
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Deletes a guest row from the caller's event. A web guest's token stops
-- working and the thing they held is open again (release_guest_claims). A
-- claimed guest loses the event as remove_member takes a group away: their
-- reminders, and on an event still to come their reply and their bring-list
-- claim (follow_event_guests). Their costs and shares stay.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD055 guest_not_found  no such guest row, or the caller doesn't reach
--                          its event
--   RD056 not_host         the caller isn't the event's host
-- Holds the event's row, so it takes turns with a claim.
declare
  caller constant uuid := auth.uid();
  target record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select g.event_id, e.creator_id
    into target
    from public.event_guests g
    join public.events e on e.id = g.event_id
   where g.id = remove_guest.guest_id;

  if not found or not public.can_see_event(target.event_id) then
    raise exception using errcode = 'RD055', message = 'guest_not_found';
  end if;
  if target.creator_id <> caller then
    raise exception using errcode = 'RD056', message = 'not_host';
  end if;

  perform 1 from public.events e where e.id = target.event_id for no key update;
  delete from public.event_guests g where g.id = remove_guest.guest_id;
end;
$function$;

revoke all on function public.remove_guest(uuid) from public, anon, authenticated;
grant execute on function public.remove_guest(uuid) to authenticated;
comment on function public.remove_guest(uuid) is
  'The host deletes a guest row: a web guest''s token stops working; a claimed guest loses the event, their reminders, and on an event still to come their reply and bring-list claim. Errors: RD001 not_signed_in, RD055 guest_not_found, RD056 not_host.';

create function public.claim_guest(link_code text, guest_token text)
 returns uuid
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The app, opened from the guest page (rounds://e/<code>?g=<token>), makes
-- the browser's guest row the caller's. The code is read as join_group
-- reads one (any case, spaces and hyphens ignored); an ended link still
-- names its event, since the token is the proof. Returns the event's id.
--   The token matches a guest row on the link's event, and the caller
--   doesn't reach the event yet: the row gets user_id, its answer and
--   plus-ones move into rsvps (not on a cancelled event) with updated_at
--   the time the guest last answered, so make_round reads when they
--   answered, not when they claimed; the thing the
--   guest held becomes the caller's, and the token is cleared.
--   The caller already reaches the event (a member, its host, a guest on
--   another row): the guest row is deleted. Their own answer stays; with
--   none, the guest's answer is theirs. The guest's thing becomes theirs
--   when they hold none on the event.
--   No row matches, and the caller reaches the event: sent again, nothing
--   changes.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD002 no_profile       the caller has no profile row yet
--   RD055 guest_not_found  no link has that code, or no guest row on its
--                          event has that token and the caller doesn't
--                          reach the event: the same error, so a guessed
--                          code learns nothing without a token
-- Holds the caller's profile, then the event's row. All or nothing.
declare
  caller constant uuid := auth.uid();
  normalized constant text :=
    upper(regexp_replace(coalesce(link_code, ''), '[[:space:]-]+', '', 'g'));
  target_event uuid;
  event_status text;
  guest public.event_guests;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1 from public.profiles p
   where p.id = caller and p.deleted_at is null
     for no key update;
  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  select l.event_id into target_event
    from public.event_links l
   where l.code = normalized;
  if not found then
    raise exception using errcode = 'RD055', message = 'guest_not_found';
  end if;

  select e.status into event_status
    from public.events e
   where e.id = target_event
     for no key update;

  select * into guest
    from public.event_guests g
   where g.event_id = target_event
     and g.token_hash = pg_catalog.sha256(convert_to(coalesce(guest_token, ''), 'UTF8'))
     for update;

  if not found then
    if public.can_see_event(target_event) then
      return target_event;
    end if;
    raise exception using errcode = 'RD055', message = 'guest_not_found';
  end if;

  if public.can_see_event(target_event) then
    if event_status <> 'cancelled' then
      insert into public.rsvps (event_id, user_id, response, plus_ones, updated_at)
      values (target_event, caller, guest.answer, guest.plus_ones, guest.updated_at)
      on conflict (event_id, user_id) do nothing;
    end if;
    if not exists (
      select 1 from public.slots s
       where s.event_id = target_event
         and s.claimed_by = caller
    ) then
      update public.slots s
         set claimed_by = caller,
             claimed_by_guest = null
       where s.claimed_by_guest = guest.id;
    end if;
    delete from public.event_guests g where g.id = guest.id;
    return target_event;
  end if;

  update public.event_guests g
     set user_id = caller,
         answer = null,
         plus_ones = 0,
         token_hash = null
   where g.id = guest.id;

  if event_status <> 'cancelled' then
    delete from public.rsvps r
     where r.event_id = target_event
       and r.user_id = caller;
    insert into public.rsvps (event_id, user_id, response, plus_ones, updated_at)
    values (target_event, caller, guest.answer, guest.plus_ones, guest.updated_at);
  end if;

  update public.slots s
     set claimed_by = caller,
         claimed_by_guest = null
   where s.claimed_by_guest = guest.id;

  return target_event;
end;
$function$;

revoke all on function public.claim_guest(text, text) from public, anon, authenticated;
grant execute on function public.claim_guest(text, text) to authenticated;
comment on function public.claim_guest(text, text) is
  'Makes the browser''s guest row (link code and guest token) the caller''s: the answer moves into rsvps, the token is cleared, the guest''s bring-list thing is theirs, and the event''s id is returned. When the caller already reaches the event the guest row is deleted and their own answer kept. Sending it again changes nothing. Errors: RD001 not_signed_in, RD002 no_profile, RD055 guest_not_found (a bad code or a bad token).';

create function public.set_event_muted(event_id uuid, muted boolean)
 returns void
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Mute on a one-off the caller hosts (events.host_muted) or an event they
-- are a claimed guest on (event_guests.muted). A muted event's bell rows
-- are born pushed, so it sends no push (notify_people). A null is false.
-- A group event's members mute its group instead (set_group_muted).
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  no such event, or the caller doesn't reach it
--   RD058 not_a_guest      the caller reaches it as a member of its group
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if not public.can_see_event(set_event_muted.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  update public.events e
     set host_muted = coalesce(set_event_muted.muted, false)
   where e.id = set_event_muted.event_id
     and e.group_id is null
     and e.creator_id = caller
     and e.host_left_at is null;
  if found then
    return;
  end if;

  update public.event_guests g
     set muted = coalesce(set_event_muted.muted, false)
   where g.event_id = set_event_muted.event_id
     and g.user_id = caller
     and g.left_at is null;
  if found then
    return;
  end if;

  raise exception using errcode = 'RD058', message = 'not_a_guest';
end;
$function$;

revoke all on function public.set_event_muted(uuid, boolean) from public, anon, authenticated;
grant execute on function public.set_event_muted(uuid, boolean) to authenticated;
comment on function public.set_event_muted(uuid, boolean) is
  'Mutes or unmutes a one-off the caller hosts, or an event they are a claimed guest on: its bell rows are kept but send no push. Errors: RD001 not_signed_in, RD007 event_not_found, RD058 not_a_guest.';

create function public.leave_event(event_id uuid)
 returns void
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The host of a one-off leaves it once it is over (cancelled, or its
-- ends_at has passed): host_left_at. A claimed guest leaves at any time:
-- their row's left_at, which takes their reminders and, on an event still
-- to come, their reply and bring-list claim (follow_event_guests). Either
-- way the event leaves their selector and they no longer reach it. Costs
-- and shares stay.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  no such event, or the caller doesn't reach it
--   RD059 event_not_over   the caller hosts the one-off and it isn't over
--   RD058 not_a_guest      the caller reaches it as a member of its group
declare
  caller constant uuid := auth.uid();
  target record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id, e.creator_id, e.status, e.ends_at
    into target
    from public.events e
   where e.id = leave_event.event_id
     for no key update;

  if not found or not public.can_see_event(leave_event.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  if target.group_id is null and target.creator_id = caller then
    if not (target.status = 'cancelled' or target.ends_at <= pg_catalog.now()) then
      raise exception using errcode = 'RD059', message = 'event_not_over';
    end if;
    update public.events e
       set host_left_at = pg_catalog.now()
     where e.id = leave_event.event_id;
    perform public.rebuild_reminders(leave_event.event_id, caller);
    return;
  end if;

  update public.event_guests g
     set left_at = pg_catalog.now()
   where g.event_id = leave_event.event_id
     and g.user_id = caller
     and g.left_at is null;
  if not found then
    raise exception using errcode = 'RD058', message = 'not_a_guest';
  end if;
end;
$function$;

revoke all on function public.leave_event(uuid) from public, anon, authenticated;
grant execute on function public.leave_event(uuid) to authenticated;
comment on function public.leave_event(uuid) is
  'The host of a one-off leaves it once it is over; a claimed guest leaves an event at any time. It leaves their selector and they no longer reach it. Errors: RD001 not_signed_in, RD007 event_not_found, RD059 event_not_over, RD058 not_a_guest.';

create function public.my_one_offs()
 returns table(event_id uuid, title text, starts_at timestamptz, starts_on date,
               time_zone text, ends_at timestamptz, status text, muted boolean,
               is_host boolean)
 language plpgsql
 stable security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The one-offs in the caller's selector, by title then id:
--   the one-offs they host and haven't left (is_host true, muted is
--   events.host_muted)
--   every event they are a claimed guest on and haven't left, unless they
--   are an active member of its group (is_host false, muted is
--   event_guests.muted). A group event they are a guest on is a one-off to
--   them
-- ends_at tells the app it is Over (ends_at in the past, or cancelled).
-- Errors: RD001 not_signed_in.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  return query
  select x.id, x.title, x.starts_at, x.starts_on, x.time_zone, x.ends_at, x.status,
         x.muted, x.is_host
    from (
      select e.id, e.title, e.starts_at, e.starts_on, e.time_zone, e.ends_at, e.status,
             e.host_muted as muted, true as is_host
        from public.events e
       where e.group_id is null
         and e.creator_id = caller
         and e.host_left_at is null
      union all
      select e.id, e.title, e.starts_at, e.starts_on, e.time_zone, e.ends_at, e.status,
             g.muted, false
        from public.event_guests g
        join public.events e on e.id = g.event_id
       where g.user_id = caller
         and g.left_at is null
         and (e.group_id is null or not public.is_group_member(e.group_id))
    ) x
   order by x.title, x.id;
end;
$function$;

revoke all on function public.my_one_offs() from public, anon, authenticated;
grant execute on function public.my_one_offs() to authenticated;
comment on function public.my_one_offs() is
  'The one-offs in the caller''s selector: those they host and haven''t left, and the events they are a claimed guest on and haven''t left (outside their groups). event_id, title, starts_at, starts_on, time_zone, ends_at, status, muted, is_host; by title. Errors: RD001 not_signed_in.';

create function public.make_round(event_id uuid, group_name text)
 returns uuid
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Make it a round: the host of a one-off that is over makes a group from
-- it. The group is made as start_group makes one, with the caller as
-- owner; every account whose answer on the event is going, given before it
-- ended (rsvps.updated_at no later than ends_at; a claimed guest's answer
-- keeps the time they gave it on the web), and who still reaches it
-- (event_audience: a claimed guest who hasn't left) joins as a member; the event moves into the group (group_id set, host_muted and
-- host_left_at cleared), so it is among the group's past events; the
-- guest rows of the accounts that joined go (they are members now), and
-- their bell rows about it move into the group. Web guests stay on the
-- event as guests; the app shares the group's invite link for them.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD007 event_not_found  no such event, or the caller doesn't reach it
--   RD056 not_host         the caller isn't its host
--   RD060 not_a_one_off    the event has a group
--   RD015 event_cancelled  the event is cancelled
--   RD059 event_not_over   it hasn't ended yet (or is still polling)
--   RD002 no_profile, 23514 check_violation (the name), as start_group
-- Holds the event's row. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target record;
  new_group_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id, e.creator_id, e.status, e.ends_at
    into target
    from public.events e
   where e.id = make_round.event_id
     for no key update;

  if not found or not public.can_see_event(make_round.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;
  if target.creator_id <> caller then
    raise exception using errcode = 'RD056', message = 'not_host';
  end if;
  if target.group_id is not null then
    raise exception using errcode = 'RD060', message = 'not_a_one_off';
  end if;
  if target.status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;
  if target.ends_at is null or target.ends_at > pg_catalog.now() then
    raise exception using errcode = 'RD059', message = 'event_not_over';
  end if;

  new_group_id := public.start_group(make_round.group_name);

  insert into public.memberships (group_id, user_id, role)
  select new_group_id, r.user_id, 'member'
    from public.rsvps r
    join public.profiles p on p.id = r.user_id and p.deleted_at is null
   where r.event_id = make_round.event_id
     and r.response = 'going'
     and r.updated_at <= target.ends_at
     and r.user_id <> caller
     and r.user_id in (
           select a.person from public.event_audience(make_round.event_id) as a(person))
  on conflict (group_id, user_id) do nothing;

  update public.events e
     set group_id = new_group_id,
         host_muted = false,
         host_left_at = null
   where e.id = make_round.event_id;

  delete from public.event_guests g
   where g.event_id = make_round.event_id
     and g.user_id in (
           select m.user_id from public.memberships m
            where m.group_id = new_group_id and m.left_at is null);

  update public.notifications n
     set group_id = new_group_id
   where n.event_id = make_round.event_id
     and n.user_id in (
           select m.user_id from public.memberships m
            where m.group_id = new_group_id and m.left_at is null);

  return new_group_id;
end;
$function$;

revoke all on function public.make_round(uuid, text) from public, anon, authenticated;
grant execute on function public.make_round(uuid, text) to authenticated;
comment on function public.make_round(uuid, text) is
  'Make it a round: the host of a finished one-off makes a group (the caller owner), adds every account that answered going before it ended and still reaches the event, moves the event into the group and returns the group''s id. Errors: RD001 not_signed_in, RD007 event_not_found, RD056 not_host, RD060 not_a_one_off, RD015 event_cancelled, RD059 event_not_over, RD002 no_profile, 23514 a bad name.';

create function public.event_people(event_id uuid)
 returns table(kind text, user_id uuid, guest_id uuid, display_name text, avatar_path text,
               answer text, plus_ones integer, answered_by_link boolean, is_host boolean,
               venmo text, cashapp text, zelle text)
 language plpgsql
 stable security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
#variable_conflict use_column
-- Everyone on an event, for its guest list, who's coming and the Money tab:
--   the host                 kind member, is_host true, with their answer or
--                            null
--   members who answered     kind member: accounts with an rsvps row who
--                            still reach the event (event_audience) and
--                            aren't a guest on it
--   every guest still on it  kind guest, left_at null. A web guest: user_id
--                            null, their name, answer and plus-ones from the
--                            web, answered_by_link true. A claimed guest:
--                            user_id, their profile's name and photo, their
--                            answer from rsvps, answered_by_link false
-- display_name and avatar_path (profiles.avatar_url, a path in
-- profile-photos) for an account. venmo, cashapp and zelle, the account's
-- pay links, only on a one-off, so its host and claimed guests can pay each
-- other, or for a caller who is an active member of the event's group;
-- null for a guest on a group event, who sees no member's pay links.
-- Never a birthday. Host first, then members, then guests,
-- each by name.
-- Errors: RD001 not_signed_in, RD007 event_not_found (no such event, or the
-- caller doesn't reach it).
declare
  caller constant uuid := auth.uid();
  host_id uuid;
  show_pay boolean;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if not public.can_see_event(event_people.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  select e.creator_id, e.group_id is null or public.is_group_member(e.group_id)
    into host_id, show_pay
    from public.events e
   where e.id = event_people.event_id;

  return query
  select x.kind, x.user_id, x.guest_id, x.display_name, x.avatar_path, x.answer,
         x.plus_ones, x.answered_by_link, x.is_host,
         case when show_pay then x.venmo end,
         case when show_pay then x.cashapp end,
         case when show_pay then x.zelle end
    from (
      select 'member'::text as kind, p.id as user_id, null::uuid as guest_id,
             p.display_name, p.avatar_url as avatar_path, r.response as answer,
             coalesce(r.plus_ones, 0) as plus_ones, false as answered_by_link,
             true as is_host, p.venmo, p.cashapp, p.zelle, 0 as place
        from public.profiles p
        left join public.rsvps r
          on r.event_id = event_people.event_id
         and r.user_id = p.id
       where p.id = host_id
      union all
      select 'member', p.id, null, p.display_name, p.avatar_url, r.response, r.plus_ones,
             false, false, p.venmo, p.cashapp, p.zelle, 1
        from public.rsvps r
        join public.profiles p on p.id = r.user_id
       where r.event_id = event_people.event_id
         and r.user_id <> host_id
         and r.user_id in (
               select a.person from public.event_audience(event_people.event_id) as a(person))
         and not exists (
               select 1 from public.event_guests g
                where g.event_id = event_people.event_id
                  and g.user_id = r.user_id)
      union all
      select 'guest', g.user_id, g.id, coalesce(p.display_name, g.name), p.avatar_url,
             case when g.user_id is null then g.answer else r.response end,
             case when g.user_id is null then g.plus_ones else coalesce(r.plus_ones, 0) end,
             g.user_id is null, false, p.venmo, p.cashapp, p.zelle, 2
        from public.event_guests g
        left join public.profiles p on p.id = g.user_id
        left join public.rsvps r
          on r.event_id = g.event_id
         and r.user_id = g.user_id
       where g.event_id = event_people.event_id
         and g.left_at is null
    ) x
   order by x.place, x.display_name, coalesce(x.user_id, x.guest_id);
end;
$function$;

revoke all on function public.event_people(uuid) from public, anon, authenticated;
grant execute on function public.event_people(uuid) to authenticated;
comment on function public.event_people(uuid) is
  'Everyone on an event the caller reaches: the host, members who answered, and every guest (web or claimed), with kind (member, guest), user_id (null for a web guest), guest_id, display_name, avatar_path, answer, plus_ones, answered_by_link, is_host and the account''s pay links (venmo, cashapp, zelle), these only on a one-off or for a member of the event''s group. Never a birthday. Errors: RD001 not_signed_in, RD007 event_not_found.';


-- Guests, from the web (service role only) ---------------------------------------------------
-- The guest Edge Function checks Turnstile, reads the browser's network
-- address as invite_preview does (cf-connecting-ip, else the last
-- x-forwarded-for entry, else x-real-ip) and calls these with the service
-- key, passing it. Only its sha256 is kept, in rate_counts. There is no
-- signed-in caller: the grant is the caller check, the link code opens the
-- event and the guest token names the guest row.

create function public.guest_address_limit(address text, kind text)
 returns bytea
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Returns the sha256 of the address (trimmed, lower case; null is ''),
-- after checking its limits, with the address's guest calls taking turns on
-- a lock keyed on it:
--   RD052 too_many_guest_tries    guest_misses_max_count unknown or ended
--                                 codes from the address in the last
--                                 guest_misses_window_minutes. Every guest
--                                 call from it is refused, the right code
--                                 included
--   RD053 too_many_guest_answers  kind guest_answers only: the address
--                                 already has guest_answers_max_count
--                                 answers in guest_answers_window_minutes
-- kind guest_answers also counts this answer: one rate_counts row, after
-- the address's rows that left their window, and up to 100 of anyone's,
-- are deleted. kind guest_misses counts nothing here: the caller records
-- the miss when the code is wrong.
-- Only the database's owner runs it: the guest_ functions.
declare
  hashed constant bytea :=
    pg_catalog.sha256(convert_to(lower(btrim(coalesce(address, ''))), 'UTF8'));
  misses_max integer;
  misses_window interval;
  answers_max integer;
  answers_window interval;
begin
  if kind is null or kind not in ('guest_misses', 'guest_answers') then
    raise exception 'guest_address_limit has no limit for kind %', kind;
  end if;

  select (c.value #>> '{}')::integer into misses_max
    from public.app_config c where c.key = 'guest_misses_max_count';
  select pg_catalog.make_interval(mins => (c.value #>> '{}')::integer) into misses_window
    from public.app_config c where c.key = 'guest_misses_window_minutes';
  select (c.value #>> '{}')::integer into answers_max
    from public.app_config c where c.key = 'guest_answers_max_count';
  select pg_catalog.make_interval(mins => (c.value #>> '{}')::integer) into answers_window
    from public.app_config c where c.key = 'guest_answers_window_minutes';
  if misses_max is null or misses_window is null
     or answers_max is null or answers_window is null then
    raise exception 'app_config has no value for a guest address limit';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('guest:' || encode(hashed, 'hex'), 0));

  if (
    select count(*)
      from public.rate_counts r
     where r.address_hash = hashed
       and r.kind = 'guest_misses'
       and r.counted_at > pg_catalog.now() - misses_window
  ) >= misses_max then
    raise exception using errcode = 'RD052', message = 'too_many_guest_tries';
  end if;

  if kind = 'guest_answers' then
    if (
      select count(*)
        from public.rate_counts r
       where r.address_hash = hashed
         and r.kind = 'guest_answers'
         and r.counted_at > pg_catalog.now() - answers_window
    ) >= answers_max then
      raise exception using errcode = 'RD053', message = 'too_many_guest_answers';
    end if;

    delete from public.rate_counts r
     where r.address_hash = hashed
       and r.kind = 'guest_answers'
       and r.counted_at <= pg_catalog.now() - answers_window;
    delete from public.rate_counts r
     where r.id in (
       select stale.id
         from public.rate_counts stale
        where stale.address_hash is not null
          and stale.counted_at <= pg_catalog.now() - greatest(misses_window, answers_window)
        limit 100
          for update skip locked);
    insert into public.rate_counts (kind, address_hash) values ('guest_answers', hashed);
  end if;

  return hashed;
end;
$function$;

revoke all on function public.guest_address_limit(text, text) from public, anon, authenticated, service_role;
comment on function public.guest_address_limit(text, text) is
  'The guest_ functions'' per-address limits: refuses with RD052 too_many_guest_tries (too many unknown or ended codes) or RD053 too_many_guest_answers, counts an answer, and returns the address''s sha256. Nobody may call it from the app or an Edge Function.';

create function public.guest_count_miss(address_hash bytea)
 returns void
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Records one unknown or ended code against an address (guest_misses),
-- after deleting the address's misses that left the window. Its caller
-- holds guest_address_limit's lock and returns without raising, so the row
-- commits. Only the database's owner runs it: the guest_ functions.
declare
  misses_window interval;
begin
  select pg_catalog.make_interval(mins => (c.value #>> '{}')::integer) into misses_window
    from public.app_config c where c.key = 'guest_misses_window_minutes';
  delete from public.rate_counts r
   where r.address_hash = guest_count_miss.address_hash
     and r.kind = 'guest_misses'
     and r.counted_at <= pg_catalog.now() - misses_window;
  insert into public.rate_counts (kind, address_hash)
  values ('guest_misses', guest_count_miss.address_hash);
end;
$function$;

revoke all on function public.guest_count_miss(bytea) from public, anon, authenticated, service_role;
comment on function public.guest_count_miss(bytea) is
  'Records an unknown or ended guest link code against an address''s sha256 (rate_counts, guest_misses). Nobody may call it from the app or an Edge Function.';

create function public.guest_event(code text, guest_token text, address text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The guest page. The code is read as join_group reads one: any case,
-- spaces and hyphens ignored. Outcomes, checked in this order:
--   RD052 too_many_guest_tries  the address is over its miss limit
--                               (guest_address_limit). Not a miss
--   {"status": "unknown"}       no link has that code. A miss is recorded
--   {"status": "ended"}         the link was replaced. A miss is recorded
--   {"status": "live", ...}     the link works:
--     event   title, note, starts_at, starts_on, ends_at, time_zone,
--             place_name, address, status (scheduled, polling, cancelled),
--             bring_list_on, host_first_name (the first word of the host's
--             display_name; every first_name here is a first word).
--             Never its id, its group or anything else of the group
--     counts  {going, maybe}: the people with that answer, plus-ones
--             included, members and guests together
--     guest   when guest_token matches a web guest row on the event: {id,
--             name, answer, plus_ones}; else null, and so are people and
--             slots
--     people  who's coming: [{first_name, answer, plus_ones, is_host,
--             is_you}] for each going or maybe, host first, then going
--             before maybe, then by when they answered
--     slots   with the bring list on: [{id, label, claimer_first_name,
--             mine}] by when each was added; else []
-- An unknown or ended code returns a status rather than raising, so the
-- miss it records commits. A miss writes one row; a refusal writes nothing.
declare
  normalized constant text :=
    upper(regexp_replace(coalesce(code, ''), '[[:space:]-]+', '', 'g'));
  hashed bytea;
  link record;
  ev record;
  guest public.event_guests;
  counts jsonb;
  people_list jsonb;
  slot_list jsonb;
begin
  hashed := public.guest_address_limit(address, 'guest_misses');

  select l.event_id, l.ended_at into link
    from public.event_links l
   where l.code = normalized;
  if not found or link.ended_at is not null then
    perform public.guest_count_miss(hashed);
    return pg_catalog.jsonb_build_object(
      'status', case when link.event_id is null then 'unknown' else 'ended' end);
  end if;

  select e.id, e.title, e.note, e.starts_at, e.starts_on, e.ends_at, e.time_zone,
         e.place_name, e.address, e.status, e.bring_list_on, e.creator_id,
         pg_catalog.split_part(p.display_name, ' ', 1) as host_name
    into ev
    from public.events e
    join public.profiles p on p.id = e.creator_id
   where e.id = link.event_id;

  select * into guest
    from public.event_guests g
   where g.event_id = ev.id
     and g.user_id is null
     and g.token_hash = pg_catalog.sha256(convert_to(coalesce(guest_token, ''), 'UTF8'));

  with answers as (
    select r.user_id as person, null::uuid as guest_id,
           pg_catalog.split_part(p.display_name, ' ', 1) as first_name,
           r.response as answer, r.plus_ones, r.user_id = ev.creator_id as is_host,
           r.updated_at as answered_at
      from public.rsvps r
      join public.profiles p on p.id = r.user_id
     where r.event_id = ev.id
       and r.user_id in (select a.person from public.event_audience(ev.id) as a(person))
    union all
    select null, g.id, pg_catalog.split_part(g.name, ' ', 1), g.answer, g.plus_ones, false,
           g.updated_at
      from public.event_guests g
     where g.event_id = ev.id
       and g.user_id is null
  )
  select pg_catalog.jsonb_build_object(
           'going', coalesce(sum(1 + a.plus_ones) filter (where a.answer = 'going'), 0),
           'maybe', coalesce(sum(1 + a.plus_ones) filter (where a.answer = 'maybe'), 0)),
         case when guest.id is null then null
              else coalesce(pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
                     'first_name', a.first_name,
                     'answer', a.answer,
                     'plus_ones', a.plus_ones,
                     'is_host', a.is_host,
                     'is_you', a.guest_id is not distinct from guest.id)
                   order by a.is_host desc, a.answer, a.answered_at,
                            coalesce(a.person, a.guest_id))
                   filter (where a.answer in ('going', 'maybe')), '[]'::jsonb) end
    into counts, people_list
    from answers a;

  if guest.id is not null then
    select coalesce(pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
             'id', s.id,
             'label', s.label,
             'claimer_first_name',
               pg_catalog.split_part(coalesce(cp.display_name, cg.name), ' ', 1),
             'mine', s.claimed_by_guest is not distinct from guest.id)
           order by s.created_at, s.id), '[]'::jsonb)
      into slot_list
      from public.slots s
      left join public.profiles cp on cp.id = s.claimed_by
      left join public.event_guests cg on cg.id = s.claimed_by_guest
     where s.event_id = ev.id
       and ev.bring_list_on;
  end if;

  return pg_catalog.jsonb_build_object(
    'status', 'live',
    'event', pg_catalog.jsonb_build_object(
      'title', ev.title,
      'note', ev.note,
      'starts_at', ev.starts_at,
      'starts_on', ev.starts_on,
      'ends_at', ev.ends_at,
      'time_zone', ev.time_zone,
      'place_name', ev.place_name,
      'address', ev.address,
      'status', ev.status,
      'bring_list_on', ev.bring_list_on,
      'host_first_name', ev.host_name),
    'counts', counts,
    'guest', case when guest.id is null then null
                  else pg_catalog.jsonb_build_object(
                         'id', guest.id,
                         'name', guest.name,
                         'answer', guest.answer,
                         'plus_ones', guest.plus_ones) end,
    'people', people_list,
    'slots', slot_list);
end;
$function$;

revoke all on function public.guest_event(text, text, text) from public, anon, authenticated;
grant execute on function public.guest_event(text, text, text) to service_role;
comment on function public.guest_event(text, text, text) is
  'The guest page behind a link code, as jsonb: status unknown or ended (a miss counted against the address), or live with the event, the going and maybe counts, and for a matching guest token that guest, who''s coming and the bring list. Errors: RD052 too_many_guest_tries. Service role only: the guest Edge Function.';

create function public.guest_answer(code text, guest_token text, name text, answer text,
                                    plus_ones integer, address text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- A guest answers on the web. Outcomes, checked in this order:
--   RD052 too_many_guest_tries    the address is over its miss limit
--   RD053 too_many_guest_answers  the address is over its answer limit.
--                                 Every other call counts one answer
--   {"status": "unknown"|"ended"} as guest_event; a miss is recorded
--   RD015 event_cancelled         the event is cancelled
--   {"status": "over"}            the event has ended (ends_at passed):
--                                 nobody answers a finished event. Not a
--                                 miss; the answer was counted
--   23514 check_violation         the name breaks a display-name rule or is
--                                 longer than guest_name_max_length; the
--                                 answer isn't going, maybe or no;
--                                 plus_ones is over plus_ones_max or below 0
--   {"status": "saved", "guest_id": ..., "token": ...}
--     guest_token matches a web guest row on the event: that row's name,
--     answer and plus-ones change, and token is guest_token. Otherwise a new
--     row is made with a new token (64 hex characters from 32 random bytes;
--     only its sha256 is kept), for the browser to keep.
-- The name is trimmed. plus_ones is 0 unless the answer is going; null is
-- 0. A new row, or a change of answer or plus-ones, tells the host
-- (guest_answered, with actor_name the guest's name), as a push.
declare
  normalized constant text :=
    upper(regexp_replace(coalesce(code, ''), '[[:space:]-]+', '', 'g'));
  hashed bytea;
  link record;
  ev record;
  guest public.event_guests;
  clean_name constant text := regexp_replace(coalesce(name, ''), '^\s+|\s+$', '', 'g');
  clean_plus_ones constant integer :=
    case when answer = 'going' then coalesce(plus_ones, 0) else 0 end;
  token text := guest_token;
  changed boolean := true;
begin
  hashed := public.guest_address_limit(address, 'guest_answers');

  select l.id, l.event_id, l.ended_at into link
    from public.event_links l
   where l.code = normalized;
  if not found or link.ended_at is not null then
    perform public.guest_count_miss(hashed);
    return pg_catalog.jsonb_build_object(
      'status', case when link.event_id is null then 'unknown' else 'ended' end);
  end if;

  select e.id, e.status, e.creator_id, e.ends_at into ev
    from public.events e
   where e.id = link.event_id
     for no key update;
  if ev.status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;
  if ev.ends_at <= pg_catalog.now() then
    return pg_catalog.jsonb_build_object('status', 'over');
  end if;

  select * into guest
    from public.event_guests g
   where g.event_id = ev.id
     and g.user_id is null
     and g.token_hash = pg_catalog.sha256(convert_to(coalesce(guest_token, ''), 'UTF8'))
     for update;

  if found then
    changed := guest.answer is distinct from guest_answer.answer
               or guest.plus_ones is distinct from clean_plus_ones;
    update public.event_guests g
       set name = clean_name,
           answer = guest_answer.answer,
           plus_ones = clean_plus_ones
     where g.id = guest.id;
  else
    token := encode(extensions.gen_random_bytes(32), 'hex');
    insert into public.event_guests (event_id, name, answer, plus_ones, token_hash, link_id)
    values (ev.id, clean_name, guest_answer.answer, clean_plus_ones,
            pg_catalog.sha256(convert_to(token, 'UTF8')), link.id)
    returning * into guest;
  end if;

  if changed then
    perform public.notify_people(
      array[ev.creator_id], 'guest_answered', ev.id, null,
      pg_catalog.jsonb_build_object(
        'guest_id', guest.id,
        'actor_name', clean_name,
        'answer', guest_answer.answer,
        'plus_ones', clean_plus_ones));
  end if;

  return pg_catalog.jsonb_build_object(
    'status', 'saved',
    'guest_id', guest.id,
    'token', token);
end;
$function$;

revoke all on function public.guest_answer(text, text, text, text, integer, text) from public, anon, authenticated;
grant execute on function public.guest_answer(text, text, text, text, integer, text) to service_role;
comment on function public.guest_answer(text, text, text, text, integer, text) is
  'A web guest''s answer on a live link: makes their event_guests row with a new token, or changes the row their token names, tells the host (guest_answered) and returns {status saved, guest_id, token}; {status unknown|ended} for a bad code, counted as a miss; {status over} once the event has ended. Counted per address. Errors: RD052 too_many_guest_tries, RD053 too_many_guest_answers, RD015 event_cancelled, 23514 a bad name, answer or plus_ones. Service role only: the guest Edge Function.';

create function public.guest_claim_slot(code text, guest_token text, slot_id uuid)
 returns public.slots
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- A web guest claims a bring-list thing, as claim_slot does for a person:
-- one update that only takes an open thing, so of two claims at once exactly
-- one wins. Claiming the thing they already hold changes nothing.
-- Errors, checked in this order:
--   RD055 guest_not_found  no live link has that code, or no web guest row
--                          on its event has that token: the same error, so
--                          a guessed code learns nothing without a token
--   RD040 slot_not_found   no such slot on that event
--   RD015 event_cancelled  the event is cancelled
--   RD039 bring_list_off   the event's bring list is off
--   RD042 already_claimed  the guest holds another thing on this event
--   RD041 slot_taken       someone else holds it
declare
  normalized constant text :=
    upper(regexp_replace(coalesce(code, ''), '[[:space:]-]+', '', 'g'));
  target_event uuid;
  holder uuid;
  event_status text;
  list_on boolean;
  claimed public.slots;
begin
  select l.event_id into target_event
    from public.event_links l
   where l.code = normalized
     and l.ended_at is null;
  if not found then
    raise exception using errcode = 'RD055', message = 'guest_not_found';
  end if;

  select g.id into holder
    from public.event_guests g
   where g.event_id = target_event
     and g.user_id is null
     and g.token_hash = pg_catalog.sha256(convert_to(coalesce(guest_token, ''), 'UTF8'));
  if not found then
    raise exception using errcode = 'RD055', message = 'guest_not_found';
  end if;

  select e.status, e.bring_list_on
    into event_status, list_on
    from public.slots s
    join public.events e on e.id = s.event_id
   where s.id = guest_claim_slot.slot_id
     and s.event_id = target_event;
  if not found then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;
  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;
  if not list_on then
    raise exception using errcode = 'RD039', message = 'bring_list_off';
  end if;

  if exists (
    select 1 from public.slots s
     where s.event_id = target_event
       and s.claimed_by_guest = holder
       and s.id <> guest_claim_slot.slot_id
  ) then
    raise exception using errcode = 'RD042', message = 'already_claimed';
  end if;

  begin
    update public.slots s
       set claimed_by_guest = holder,
           claimed_at = pg_catalog.now()
     where s.id = guest_claim_slot.slot_id
       and s.claimed_by is null
       and s.claimed_by_guest is null
    returning * into claimed;
  exception when unique_violation then
    raise exception using errcode = 'RD042', message = 'already_claimed';
  end;

  if claimed.id is not null then
    return claimed;
  end if;

  select * into claimed from public.slots s where s.id = guest_claim_slot.slot_id;
  if claimed.id is null then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;
  if claimed.claimed_by_guest = holder then
    return claimed;
  end if;
  raise exception using errcode = 'RD041', message = 'slot_taken';
end;
$function$;

revoke all on function public.guest_claim_slot(text, text, uuid) from public, anon, authenticated;
grant execute on function public.guest_claim_slot(text, text, uuid) to service_role;
comment on function public.guest_claim_slot(text, text, uuid) is
  'A web guest claims a bring-list thing on the live link''s event and gets its slots row. Errors: RD055 guest_not_found (a bad code or a bad token), RD040 slot_not_found, RD015 event_cancelled, RD039 bring_list_off, RD042 already_claimed, RD041 slot_taken. Service role only: the guest Edge Function.';

create function public.guest_unclaim_slot(code text, guest_token text, slot_id uuid)
 returns void
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- A web guest gives back the thing they hold.
-- Errors, checked in this order:
--   RD055 guest_not_found  no live link has that code, or no web guest row
--                          on its event has that token: the same error, so
--                          a guessed code learns nothing without a token
--   RD040 slot_not_found   no such slot on that event
--   RD015 event_cancelled  the event is cancelled
--   RD043 not_your_slot    the guest doesn't hold it
declare
  normalized constant text :=
    upper(regexp_replace(coalesce(code, ''), '[[:space:]-]+', '', 'g'));
  target_event uuid;
  holder uuid;
  event_status text;
begin
  select l.event_id into target_event
    from public.event_links l
   where l.code = normalized
     and l.ended_at is null;
  if not found then
    raise exception using errcode = 'RD055', message = 'guest_not_found';
  end if;

  select g.id into holder
    from public.event_guests g
   where g.event_id = target_event
     and g.user_id is null
     and g.token_hash = pg_catalog.sha256(convert_to(coalesce(guest_token, ''), 'UTF8'));
  if not found then
    raise exception using errcode = 'RD055', message = 'guest_not_found';
  end if;

  select e.status into event_status
    from public.slots s
    join public.events e on e.id = s.event_id
   where s.id = guest_unclaim_slot.slot_id
     and s.event_id = target_event;
  if not found then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;
  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  update public.slots s
     set claimed_by_guest = null,
         claimed_at = null
   where s.id = guest_unclaim_slot.slot_id
     and s.claimed_by_guest = holder;
  if not found then
    raise exception using errcode = 'RD043', message = 'not_your_slot';
  end if;
end;
$function$;

revoke all on function public.guest_unclaim_slot(text, text, uuid) from public, anon, authenticated;
grant execute on function public.guest_unclaim_slot(text, text, uuid) to service_role;
comment on function public.guest_unclaim_slot(text, text, uuid) is
  'A web guest gives back the bring-list thing they hold. Errors: RD055 guest_not_found (a bad code or a bad token), RD040 slot_not_found, RD015 event_cancelled, RD043 not_your_slot. Service role only: the guest Edge Function.';


-- Profile photos between people on the same guests event --------------------------------------

create function public.shares_event_with(person_id uuid)
 returns boolean
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- True when the caller reaches an event that takes guests (a one-off, or a
-- group event with guests) and person_id is on its guest list: its host, a
-- guest who claimed their row and hasn't left, or someone who answered it
-- and still reaches it. So on a one-off everyone on it shares photos; on a
-- group event a guest shares with the host, the members who answered and
-- the other guests, never with a member who didn't answer. Members already
-- share with each other through their group. False when signed out.
  select exists (
    select 1
      from public.events e
     where e.guests_on
       and e.id = any ((select public.my_event_ids())::uuid[])
       and (e.creator_id = shares_event_with.person_id
            or exists (
                 select 1 from public.event_guests g
                  where g.event_id = e.id
                    and g.user_id = shares_event_with.person_id
                    and g.left_at is null)
            or (exists (
                  select 1 from public.rsvps r
                   where r.event_id = e.id
                     and r.user_id = shares_event_with.person_id)
                and shares_event_with.person_id in (
                  select a.person from public.event_audience(e.id) as a(person)))));
$function$;

revoke all on function public.shares_event_with(uuid) from public, anon, authenticated;
grant execute on function public.shares_event_with(uuid) to authenticated;
comment on function public.shares_event_with(uuid) is
  'True when the caller reaches an event that takes guests and person_id is on its guest list: its host, a claimed guest still on it, or someone who answered it and still reaches it. The profile-photos read policy asks it alongside shares_group_with.';

alter policy "People read their own and their crewmates' photos" on storage.objects
  using (bucket_id = 'profile-photos'
         and (public.profile_photo_user_id(name) = (select auth.uid())
              or public.shares_group_with(public.profile_photo_user_id(name))
              or public.shares_event_with(public.profile_photo_user_id(name))));


-- send-push: who reaches an event outside its group -------------------------------------------

create function public.event_guest_reach(event_ids uuid[])
 returns table(event_id uuid, user_id uuid, muted boolean)
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- For send-push, which checks again as it sends that a row's person may
-- still hear of it: everyone who reaches one of event_ids other than as a
-- member of its group, by can_see_event's rule. A one-off's host who hasn't
-- left it (muted is events.host_muted), and each guest who claimed their row
-- and hasn't left (muted is event_guests.muted). Members are read from
-- memberships, as before. Only the service role may run it.
  select e.id, e.creator_id, e.host_muted
    from public.events e
   where e.id = any (event_guest_reach.event_ids)
     and e.group_id is null
     and e.host_left_at is null
  union all
  select g.event_id, g.user_id, g.muted
    from public.event_guests g
   where g.event_id = any (event_guest_reach.event_ids)
     and g.user_id is not null
     and g.left_at is null;
$function$;

revoke all on function public.event_guest_reach(uuid[]) from public, anon, authenticated;
grant execute on function public.event_guest_reach(uuid[]) to service_role;
comment on function public.event_guest_reach(uuid[]) is
  'For send-push: who reaches each of event_ids outside its group (a one-off''s host who hasn''t left, a claimed guest who hasn''t left), with their mute. Service role only.';
