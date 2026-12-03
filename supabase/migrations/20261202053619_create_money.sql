-- Money (Sprint 10): expenses and expense_shares; pay links on profiles; the
-- three money pushes (expense_new, balance_paid, balance_nudge); the balance
-- nudge; and the guard that keeps an event with unpaid shares from being
-- deleted.
--
-- Rounds never moves money. A cost belongs to one event, and whoever adds it
-- is the one who paid. It is split evenly between the people the phone says
-- are in; the payer's own share is born paid. Nothing is netted across
-- people or events, and there are no part payments: what you owe a person is
-- the sum of your unpaid shares on costs they paid, and marking it paid
-- clears all of them at once (build notes, set 7; Caleb, Dec 1).
--
-- profiles gains three nullable columns, from the data model:
--   venmo    a Venmo username, stored without its leading @
--   cashapp  a Cash App $cashtag, stored without its leading $
--   zelle    the phone number or email Zelle knows the person by
-- Each is trimmed and at most pay_link_max_length characters. Venmo and Cash
-- App hold letters, digits, - and _ only, because the phone puts them in a
-- link. They read for the owner and for the active members of a group they
-- are in (Sprint 1's profiles policy), and are written only through
-- set_pay_links, which takes all three and clears one sent null or empty.
--
-- The life of a cost:
--   add_expense       the phone sends the id it picked, the event, the amount
--                     in cents, what it was for and who is in. A retry with
--                     the same id returns the first row and changes nothing.
--                     The split (share_expense): each of the n people in owes
--                     floor(amount / n) cents; the leftover cents (fewer than
--                     n) go on the payer's row when the payer is in. When the
--                     payer is out, the leftover is not charged to anyone, so
--                     the shares add up to a little less than the amount. The
--                     payer's row is born paid (paid_at now, marked_by the
--                     payer). Everyone in but the payer is told (expense_new).
--   update_expense    the payer changes the amount, what it was for, the
--                     event or who is in, while no share but their own is
--                     paid. The shares are worked out again. Nobody is told;
--                     the unread expense_new rows of anyone taken out are
--                     deleted, as they no longer owe it.
--   delete_expense    the payer deletes it, on the same rule. Its unread
--                     expense_new rows go with it.
--   mark_paid         either side marks paid every unpaid share between an
--                     ordered pair, the debtor's shares on costs the creditor
--                     paid, across every event of the caller's groups. The
--                     other side is told (balance_paid). It returns what Undo
--                     needs.
--   undo_mark_paid    the person who marked puts exactly those shares back to
--                     unpaid and deletes the bell row the mark made. Nobody
--                     is told.
--   send_balance_nudge  the creditor nudges a debtor who owes them something
--                     unpaid, once in 24 hours per pair (balance_nudge).
-- A cancelled event keeps its costs until they are settled: they can still
-- be marked paid, changed or deleted, but no cost can be added to it or moved
-- to it. Removing or leaving the group keeps a person's shares on the books;
-- they stop reading them at once, like everything else in the group.
--
-- Reading, for the Money tab, Home, a member's profile and the event page:
--   expenses and expense_shares are read directly by the active members of
--   the event's group, and both are in Realtime. Four read functions add the
--   names of people who have since left, which their profiles no longer
--   show, so "You owe Sam $12" still reads:
--   money_balances    per other person: what I owe them and what they owe me
--                     (unpaid shares only), and when I last nudged them
--   balance_items     the unpaid shares between me and one person, each way
--   money_activity    every cost I'm in, as payer or with a share
--   expense_people    who is in one cost, with their share and whether paid
--
-- The pushes, each through notify_people, so each writes the bell's row
-- first, for active members only and never the actor. notifications.data
-- holds snapshots, amounts in cents, never a written-out amount:
--   expense_new    to everyone in a new cost but the payer. With the event,
--                  so data has the event's title, starts_at or starts_on and
--                  time_zone, actor_name (the payer), and
--                    expense_id    the cost
--                    amount_cents  the whole cost
--                    share_cents   what each person told owes (every share
--                                  but the payer's is the same)
--                    note          what it was for
--   balance_paid   to the other side of a mark. No event, as it can span
--                  events. data has actor_name (who marked), and
--                    side          debtor (the person who owed marked it) or
--                                  creditor (the person owed marked it)
--                    debtor_id, creditor_id
--                    amount_cents  the sum of the shares marked
--                    share_count   how many shares were marked
--                    paid_at       the mark's moment, UTC ISO 8601 with
--                                  microseconds; undo_mark_paid finds the row
--                                  by it
--                  and, when every share marked is on one cost, expense_id,
--                  note and title (the event's title).
--   balance_nudge  to the debtor. No event. data has actor_name (the
--                  creditor) and amount_cents (all they owe the creditor, at
--                  the moment of the nudge).
-- send-push sends balance_nudge only with notification_prefs.
-- balance_reminders on; expense_new and balance_paid always go, as the bell
-- row does.
--
-- Who can do what:
--   Signed out (anon): nothing. No privilege on the two tables, no column of
--   profiles, and no function to call.
--   Signed in, as an active member of the event's group:
--     - expenses and expense_shares: reads every cost of the group's events
--       and every share of them. Writes only through the server functions:
--       there is no insert, update or delete grant;
--     - adds a cost to any event of the group that has a day, past ones
--       included; changes and deletes their own costs while nobody else has
--       paid; marks paid and undoes; nudges someone who owes them;
--     - profiles: reads the pay links of their crewmates, and sets their own.
--   Someone outside the group, someone who has left it or been removed, and
--   someone with no profile read and write nothing in the two tables.
--   Nobody but the database's owner runs share_expense, or deletes an event:
--   events has no delete grant, and refuse_delete_while_owed refuses even the
--   owner while any share on the event is unpaid.
--
-- Every policy asks Sprint 1's one helper, public.is_group_member, whether
-- the caller has a row in memberships for the event's group with no left_at.
-- So do the server and read functions, which run as their owner and check
-- the caller themselves.
--
-- Live: expenses and expense_shares join the supabase_realtime publication.
-- Realtime applies the select policy to each change. A delete carries only
-- the primary key. A change only signals; the phone reads again.
--
-- Limits the app also shows live in app_config: expense_amount_max_cents
-- (1,000,000, $10,000, checked by Sprint 3's enforce_max_value),
-- expense_note_max_length (60, as event_title_max_length) and
-- pay_link_max_length (100), both checked by Sprint 1's enforce_max_length.
--
-- Errors the server functions raise. The app tells outcomes apart by the
-- SQLSTATE (PostgREST returns it as "code"); the message is a stable key,
-- never words to show. RD001 to RD030 are listed at the top of the earlier
-- migrations. New here:
--   RD031  expense_not_found     no cost has that id, or the caller isn't an
--                                active member of its event's group
--                                (update_expense, delete_expense,
--                                expense_people)
--   RD032  expense_id_taken      add_expense was given an id that belongs to
--                                another cost: someone else's, or the
--                                caller's own on another event
--   RD033  not_payer             update_expense, delete_expense: the cost is
--                                someone else's
--   RD034  share_paid            update_expense, delete_expense: someone but
--                                the payer has paid their share
--   RD035  nobody_to_split_with  add_expense, update_expense: nobody but the
--                                payer is in
--   RD036  nothing_to_mark       mark_paid: no unpaid share that way between
--                                the two, or the person is the caller
--   RD037  nothing_to_undo       undo_mark_paid: no share the caller marked
--                                paid at that moment, that way, between the
--                                two, is still paid
--   RD038  unpaid_shares         deleting an event that has an unpaid share
-- Used again here: RD001 not_signed_in; RD002 no_profile (set_pay_links);
-- RD007 event_not_found (add_expense, update_expense: no such event, or the
-- caller isn't an active member of its group); RD015 event_cancelled and
-- RD018 event_polling (add_expense, and update_expense moving a cost to such
-- an event); RD016 nudge_too_soon and RD017 nothing_to_nudge
-- (send_balance_nudge); RD023 member_not_found (add_expense,
-- update_expense: someone in the split isn't an active member of the event's
-- group).
--   23514  check_violation     what it was for is empty once trimmed, or
--                              breaks a name rule; an amount under 1 cent or
--                              over expense_amount_max_cents; a share that
--                              would be under 1 cent
--                              (expense_shares_amount_positive); a pay link
--                              with a character it can't hold, or longer
--                              than pay_link_max_length; a direction that
--                              isn't i_owe or they_owe
--   23502  not_null_violation  no amount
-- The next free code is RD039.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema, as Sprint 1's do (see the
-- top of 20261128163602_create_crew_and_invites.sql for why).


-- Limits ---------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('expense_amount_max_cents', '1000000'),
  ('expense_note_max_length', '60'),
  ('pay_link_max_length', '100');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; chat_message_max_length and chat_keep_days; expense_amount_max_cents, expense_note_max_length and pay_link_max_length. Readable without signing in.';


-- profiles: pay links ----------------------------------------------------------

alter table public.profiles
  add column venmo text,
  add column cashapp text,
  add column zelle text,
  -- Letters, digits, - and _ only: no @ or $, no space, nothing a link
  -- would need to escape.
  add constraint profiles_venmo_handle check (venmo ~ '^[A-Za-z0-9_-]+$'),
  add constraint profiles_cashapp_handle check (cashapp ~ '^[A-Za-z0-9_-]+$'),
  -- A phone number or an email, as the person types it: the four name rules
  -- (see profiles.display_name).
  add constraint profiles_zelle_trimmed check (zelle ~ '^\S(.*\S)?$'),
  add constraint profiles_zelle_one_line check (zelle !~ '[[:cntrl:]  ]'),
  add constraint profiles_zelle_no_direction_override check (zelle !~ '[‪-‮⁦-⁩]'),
  add constraint profiles_zelle_visible check (zelle ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]');

comment on table public.profiles is
  'One row per auth user: first name, birthday and pay links. A person reads their own row and those of people who share an active group with them. Nobody reads birth_year, inbox_seen_at or birthday_reminders directly. Pay links are written only by set_pay_links.';
comment on column public.profiles.venmo is
  'Venmo username, without the @. Letters, digits, - and _. Null: none. Read by crewmates; written only by set_pay_links.';
comment on column public.profiles.cashapp is
  'Cash App $cashtag, without the $. Letters, digits, - and _. Null: none. Read by crewmates; written only by set_pay_links.';
comment on column public.profiles.zelle is
  'The phone number or email Zelle knows the person by, trimmed, one line. Null: none. Read by crewmates; written only by set_pay_links.';

create trigger profiles_venmo_max_length
  before insert or update of venmo on public.profiles
  for each row
  execute function public.enforce_max_length('venmo', 'pay_link_max_length');
create trigger profiles_cashapp_max_length
  before insert or update of cashapp on public.profiles
  for each row
  execute function public.enforce_max_length('cashapp', 'pay_link_max_length');
create trigger profiles_zelle_max_length
  before insert or update of zelle on public.profiles
  for each row
  execute function public.enforce_max_length('zelle', 'pay_link_max_length');

-- Read under Sprint 1's policy: the owner, and the active members of a group
-- they are in. No insert or update grant: set_pay_links writes them.
grant select (venmo, cashapp, zelle) on public.profiles to authenticated;


-- Tables ---------------------------------------------------------------------

create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  -- An event with unpaid shares can't be deleted (refuse_delete_while_owed);
  -- one with every share paid takes its costs with it.
  event_id uuid not null references public.events (id) on delete cascade,
  -- No action on delete, as for events.creator_id: deleting an account
  -- keeps the profile row (data model), so the cost still reads.
  payer_id uuid not null references public.profiles (id),
  amount_cents integer not null,
  note text not null,
  created_at timestamptz not null default now(),

  constraint expenses_amount_positive check (amount_cents > 0),
  -- What it was for follows events.title's four rules, character for
  -- character (see events in 20261129033235_create_events_and_rsvps.sql).
  constraint expenses_note_trimmed check (note ~ '^\S(.*\S)?$'),
  constraint expenses_note_one_line check (note !~ '[[:cntrl:]  ]'),
  constraint expenses_note_no_direction_override check (note !~ '[‪-‮⁦-⁩]'),
  constraint expenses_note_visible check (note ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]')
);

comment on table public.expenses is
  'One cost, on one event, paid by whoever added it. Read by the active members of the event''s group. Written only by add_expense, update_expense and delete_expense. In Realtime.';
comment on column public.expenses.id is
  'Picked by the phone, so a retried add returns the first row.';
comment on column public.expenses.payer_id is
  'Who paid: whoever added it. Only they change or delete it, and only until someone else pays their share.';
comment on column public.expenses.amount_cents is
  'The whole cost in cents, 1 to expense_amount_max_cents. Never a float.';
comment on column public.expenses.note is
  'What it was for, trimmed, one line, at most expense_note_max_length characters.';

create index expenses_event_id_idx on public.expenses (event_id);
create index expenses_payer_id_idx on public.expenses (payer_id);

create trigger expenses_amount_max
  before insert or update of amount_cents on public.expenses
  for each row
  execute function public.enforce_max_value('amount_cents', 'expense_amount_max_cents');

create trigger expenses_note_max_length
  before insert or update of note on public.expenses
  for each row
  execute function public.enforce_max_length('note', 'expense_note_max_length');

create table public.expense_shares (
  expense_id uuid not null references public.expenses (id) on delete cascade,
  -- No action on delete, as for payer_id: shares outlive the account.
  user_id uuid not null references public.profiles (id),
  amount_cents integer not null,
  paid_at timestamptz,
  marked_by uuid references public.profiles (id),

  primary key (expense_id, user_id),
  constraint expense_shares_amount_positive check (amount_cents > 0),
  constraint expense_shares_paid_by_someone check ((paid_at is null) = (marked_by is null))
);

comment on table public.expense_shares is
  'One row per person in a cost, the payer included when they are in. The payer''s row is born paid and carries the leftover cents. Balances are the unpaid rows grouped by the other person; nothing is netted. Read by the active members of the event''s group. Written only by the money server functions. In Realtime.';
comment on column public.expense_shares.amount_cents is
  'This person''s share in cents: floor(amount / people in), plus the leftover on the payer''s row.';
comment on column public.expense_shares.paid_at is
  'When it was marked paid. Null: still owed. Every share one mark_paid call marks has the same paid_at, which undo_mark_paid uses to find them.';
comment on column public.expense_shares.marked_by is
  'Who marked it paid: the debtor, the payer, or for the payer''s own row the payer at once.';

create index expense_shares_user_id_idx on public.expense_shares (user_id) where paid_at is null;
create index expense_shares_user_id_all_idx on public.expense_shares (user_id);
create index expense_shares_marked_by_idx on public.expense_shares (marked_by);


-- notifications: the money kinds -----------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known check (kind in (
    'event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge', 'santa_nudge',
    'santa_drawn', 'reminder', 'poll_new', 'poll_nudge', 'poll_picked', 'birthday',
    'chat_message', 'expense_new', 'balance_paid', 'balance_nudge'));

comment on column public.notifications.kind is
  'event_new, event_changed, event_cancelled, rsvp_nudge, santa_nudge, santa_drawn, reminder, poll_new, poll_nudge, poll_picked, birthday, chat_message, expense_new, balance_paid or balance_nudge.';
comment on column public.notifications.data is
  'Snapshots, so the row reads the same later: title, starts_at (UTC ISO 8601) or starts_on, time_zone, actor_name; changed (time, place) for event_changed; lead (week, day, hours) for reminder. A poll has no day, so poll_new and poll_nudge carry neither starts_at nor starts_on; poll_picked carries the picked one. birthday has no event: actor_name (the birthday person''s first name) and year (the calendar year of the birthday), never a year of birth or age. chat_message is one row per chat until it is read: actor_name (the latest sender), sender_ids (latest first), message_count, and pending and sending ([{message_id, actor_name}], for send-push), never a message''s text. expense_new (with the event): expense_id, amount_cents, share_cents, note. balance_paid (no event): side (debtor or creditor: who marked), debtor_id, creditor_id, amount_cents, share_count, paid_at (UTC ISO 8601, microseconds), and expense_id, note and title when every share marked is on one cost. balance_nudge (no event): amount_cents. Amounts in cents, never written out. Exact moments, never written-out times.';
comment on column public.notifications.actor_id is
  'Who did it: the host for an event, a nudge or a draw; the birthday person for birthday; the latest sender for chat_message; the payer for expense_new; who marked for balance_paid; the creditor for balance_nudge. Null for a reminder.';

-- delete_expense and update_expense find a cost's bell rows by it.
create index notifications_expense_rows_idx
  on public.notifications ((data ->> 'expense_id'))
  where kind = 'expense_new';

comment on column public.nudges.kind is
  'balance, rsvp, poll or santa. rsvp (the guest list) and santa (Secret Santa host setup) from Sprint 6, poll (a poll''s host page) from Sprint 7, balance (Owed to you, with no event) from Sprint 10.';
comment on table public.nudges is
  'One row per nudge sent. rsvp, santa and poll: at most one per person, kind and event in 24 hours (send_nudge). balance: no event, at most one per sender and person in 24 hours (send_balance_nudge). Read by its sender, for an event while an active member of its group, so the guest list, a poll''s host page and Owed to you can show Nudged.';


-- Access rules ---------------------------------------------------------------

alter table public.expenses enable row level security;
alter table public.expense_shares enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back, then give back reading only. Every write goes through
-- a server function.
revoke all on table public.expenses, public.expense_shares
  from public, anon, authenticated;

grant select on table public.expenses, public.expense_shares to authenticated;

create policy "Members read their group's costs"
  on public.expenses
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.events e
       where e.id = expenses.event_id
         and public.is_group_member(e.group_id)
    )
  );

create policy "Members read the shares of their group's costs"
  on public.expense_shares
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.expenses x
        join public.events e on e.id = x.event_id
       where x.id = expense_shares.expense_id
         and public.is_group_member(e.group_id)
    )
  );

-- Realtime applies the select policies to each change, as for rsvps.
alter publication supabase_realtime add table public.expenses, public.expense_shares;


-- Internal functions ---------------------------------------------------------

-- share_expense: the even split, for add_expense and update_expense.
create function public.share_expense(target_expense_id uuid, people uuid[])
returns integer
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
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
--   RD023 member_not_found      someone in people is null or isn't an active
--                               member of the event's group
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
  select x.payer_id, x.amount_cents, e.group_id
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
        or not exists (
          select 1 from public.memberships m
           where m.group_id = target.group_id
             and m.user_id = w.person
             and m.left_at is null)
  ) then
    raise exception using errcode = 'RD023', message = 'member_not_found';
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
$$;

comment on function public.share_expense(uuid, uuid[]) is
  'Replaces a cost''s shares with an even split between people: floor(amount / n) each, the leftover cents on the payer''s row when the payer is in (not charged when the payer is out), the payer''s row born paid. Returns how many shares. Errors: RD035 nobody_to_split_with, RD023 member_not_found, 23514 a share under 1 cent. Internal: only the database''s owner runs it.';

revoke all on function public.share_expense(uuid, uuid[])
  from public, anon, authenticated, service_role;


-- Trigger functions ----------------------------------------------------------

-- A before-delete trigger on events: refuses while any share of any of its
-- costs is unpaid, so no "$14 for ???" is left behind (spec, Expense guard).
-- Nobody can delete an event from the app today; this holds for the
-- database's owner too. An event whose shares are all paid is deleted with
-- its costs. Runs as its owner, so it sees every share whoever deletes.
-- Nobody calls it directly; it only runs as a trigger.
create function public.refuse_delete_while_owed()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
begin
  if exists (
    select 1
      from public.expense_shares s
      join public.expenses x on x.id = s.expense_id
     where x.event_id = old.id
       and s.paid_at is null
  ) then
    raise exception using errcode = 'RD038', message = 'unpaid_shares';
  end if;
  return old;
end;
$$;

revoke all on function public.refuse_delete_while_owed() from public, anon, authenticated;

create trigger events_refuse_delete_while_owed
  before delete on public.events
  for each row
  execute function public.refuse_delete_while_owed();


-- Server functions -----------------------------------------------------------

-- set_pay_links: the caller's three pay links.
create function public.set_pay_links(venmo text, cashapp text, zelle text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Replaces all three of the caller's pay links and returns them as saved:
-- {"venmo": ..., "cashapp": ..., "zelle": ...}, each a string or null.
-- Each is trimmed; one that is null or empty once trimmed is cleared. One
-- leading @ is taken off venmo, and one leading $ off cashapp, with any
-- space after it.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD002 no_profile       the caller has no profile
--   23514 check_violation  venmo or cashapp has a character other than a
--                          letter, a digit, - or _; zelle breaks a name rule;
--                          one is longer than pay_link_max_length
-- Runs as its owner, because the phone has no grant to write the columns; it
-- writes only the caller's row. One write.
declare
  caller constant uuid := auth.uid();
  new_venmo text;
  new_cashapp text;
  new_zelle text;
  saved jsonb;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  new_venmo := nullif(pg_catalog.regexp_replace(
    pg_catalog.regexp_replace(coalesce(set_pay_links.venmo, ''), '^\s+|\s+$', '', 'g'),
    '^@\s*', ''), '');
  new_cashapp := nullif(pg_catalog.regexp_replace(
    pg_catalog.regexp_replace(coalesce(set_pay_links.cashapp, ''), '^\s+|\s+$', '', 'g'),
    '^\$\s*', ''), '');
  new_zelle := nullif(
    pg_catalog.regexp_replace(coalesce(set_pay_links.zelle, ''), '^\s+|\s+$', '', 'g'), '');

  update public.profiles p
     set venmo = new_venmo,
         cashapp = new_cashapp,
         zelle = new_zelle
   where p.id = caller
  returning pg_catalog.jsonb_build_object(
              'venmo', p.venmo, 'cashapp', p.cashapp, 'zelle', p.zelle)
    into saved;

  if saved is null then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  return saved;
end;
$$;

comment on function public.set_pay_links(text, text, text) is
  'Replaces the caller''s Venmo, Cash App and Zelle, trimmed (an @ or $ in front taken off; null or empty clears one), and returns them as saved: {venmo, cashapp, zelle}. Errors: RD001 not_signed_in, RD002 no_profile, 23514 a bad or too long link.';

revoke all on function public.set_pay_links(text, text, text) from public, anon, authenticated;
grant execute on function public.set_pay_links(text, text, text) to authenticated;

-- add_expense: the caller paid for something on an event.
create function public.add_expense(
  expense_id uuid,
  event_id uuid,
  amount_cents integer,
  note text,
  people uuid[]
)
returns public.expenses
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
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
--   RD007 event_not_found       no such event, or the caller isn't an active
--                               member of its group
--   RD032 expense_id_taken      the id is another cost's
--   RD015 event_cancelled       the event is cancelled
--   RD018 event_polling         the event is a date poll with no day yet
--   23502 not_null_violation    no amount
--   23514 check_violation       what it was for is empty once trimmed or
--                               breaks a name rule, or is longer than
--                               expense_note_max_length; the amount is under
--                               1 cent or over expense_amount_max_cents
--   RD035 nobody_to_split_with  nobody but the caller is in
--   RD023 member_not_found      someone in people isn't an active member of
--                               the event's group
--   23514 check_violation       a share would be under 1 cent
-- It takes the event's status lock in shared mode, as a reply does, so an
-- add during a cancel either lands first or waits and is refused. Runs as
-- its owner, because the phone has no grant on the two tables or on
-- notifications; it checks the caller itself. All the writes happen, or
-- none do.
declare
  caller constant uuid := auth.uid();
  event_group_id uuid;
  event_status text;
  made public.expenses;
  told uuid[];
  each_share integer;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id
    into event_group_id
    from public.events e
   where e.id = add_expense.event_id;

  if event_group_id is null or not public.is_group_member(event_group_id) then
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
$$;

comment on function public.add_expense(uuid, uuid, integer, text, uuid[]) is
  'Adds a cost the caller paid to an event of their group that has a day, split evenly between people (floor each, the leftover cents on the payer when in; the payer''s share born paid), and tells everyone in but the caller (expense_new). Takes the phone''s id; sending it again returns the same row. Returns the expenses row. Errors: RD001 not_signed_in, RD007 event_not_found, RD032 expense_id_taken, RD015 event_cancelled, RD018 event_polling, 23502 no amount, 23514 a bad field or a share under 1 cent, RD035 nobody_to_split_with, RD023 member_not_found.';

revoke all on function public.add_expense(uuid, uuid, integer, text, uuid[])
  from public, anon, authenticated;
grant execute on function public.add_expense(uuid, uuid, integer, text, uuid[]) to authenticated;

-- update_expense: the payer changes their cost.
create function public.update_expense(
  expense_id uuid,
  event_id uuid,
  amount_cents integer,
  note text,
  people uuid[]
)
returns public.expenses
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Replaces the cost's event, amount, what it was for and who is in, as
-- add_expense takes them, works the shares out again and returns the row.
-- Send every field on every change. Nobody new is told. Anyone taken out
-- loses their expense_new row for it while it is still unread (made after
-- their profiles.inbox_seen_at).
-- The cost may stay on a cancelled event; it can't be moved to a cancelled
-- event or to a date poll.
-- Errors, checked in this order:
--   RD001 not_signed_in         no signed-in caller
--   RD031 expense_not_found     no such cost, or the caller isn't an active
--                               member of its event's group
--   RD033 not_payer             the cost is someone else's
--   RD034 share_paid            someone but the payer has paid their share
--   RD007 event_not_found       no such event, or the caller isn't an active
--                               member of its group
--   RD015 event_cancelled       moved to a cancelled event
--   RD018 event_polling         moved to a date poll
--   23502, 23514, RD035, RD023  as add_expense
-- It locks the cost's row first, so a mark_paid at the same moment either
-- lands first (and this is refused) or waits for it. Runs as its owner; it
-- checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target record;
  new_event record;
  before_people uuid[];
  changed public.expenses;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select x.payer_id, x.event_id, e.group_id
    into target
    from public.expenses x
    join public.events e on e.id = x.event_id
   where x.id = update_expense.expense_id;

  if not found or not public.is_group_member(target.group_id) then
    raise exception using errcode = 'RD031', message = 'expense_not_found';
  end if;

  if target.payer_id <> caller then
    raise exception using errcode = 'RD033', message = 'not_payer';
  end if;

  perform 1 from public.expenses x where x.id = update_expense.expense_id for update;

  if exists (
    select 1 from public.expense_shares s
     where s.expense_id = update_expense.expense_id
       and s.user_id <> caller
       and s.paid_at is not null
  ) then
    raise exception using errcode = 'RD034', message = 'share_paid';
  end if;

  select e.group_id, e.status
    into new_event
    from public.events e
   where e.id = update_expense.event_id;

  if not found or not public.is_group_member(new_event.group_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  if update_expense.event_id <> target.event_id then
    perform pg_catalog.pg_advisory_xact_lock_shared(
      pg_catalog.hashtextextended('event_status:' || update_expense.event_id::text, 0));

    select e.status into new_event.status
      from public.events e
     where e.id = update_expense.event_id;

    if new_event.status = 'cancelled' then
      raise exception using errcode = 'RD015', message = 'event_cancelled';
    end if;
    if new_event.status = 'polling' then
      raise exception using errcode = 'RD018', message = 'event_polling';
    end if;
  end if;

  if update_expense.amount_cents is null then
    raise exception using
      errcode = 'not_null_violation',
      message = 'amount_cents is required',
      column = 'amount_cents';
  end if;

  select coalesce(pg_catalog.array_agg(s.user_id), '{}')
    into before_people
    from public.expense_shares s
   where s.expense_id = update_expense.expense_id;

  update public.expenses x
     set event_id = update_expense.event_id,
         amount_cents = update_expense.amount_cents,
         note = pg_catalog.regexp_replace(coalesce(update_expense.note, ''), '^\s+|\s+$', '', 'g')
   where x.id = update_expense.expense_id
  returning x.* into changed;

  perform public.share_expense(update_expense.expense_id, update_expense.people);

  delete from public.notifications n
   using public.profiles p
   where p.id = n.user_id
     and n.kind = 'expense_new'
     and (n.data ->> 'expense_id') = update_expense.expense_id::text
     and n.created_at > coalesce(p.inbox_seen_at, '-infinity'::timestamptz)
     and n.user_id = any (before_people)
     and not exists (
       select 1 from public.expense_shares s
        where s.expense_id = update_expense.expense_id
          and s.user_id = n.user_id);

  return changed;
end;
$$;

comment on function public.update_expense(uuid, uuid, integer, text, uuid[]) is
  'The payer replaces their cost''s event, amount, what it was for and who is in, while no share but theirs is paid; the shares are worked out again. Tells nobody; removes the unread expense_new rows of anyone taken out. Returns the expenses row. Errors: RD001 not_signed_in, RD031 expense_not_found, RD033 not_payer, RD034 share_paid, RD007 event_not_found, RD015 event_cancelled, RD018 event_polling, 23502 no amount, 23514 a bad field or a share under 1 cent, RD035 nobody_to_split_with, RD023 member_not_found.';

revoke all on function public.update_expense(uuid, uuid, integer, text, uuid[])
  from public, anon, authenticated;
grant execute on function public.update_expense(uuid, uuid, integer, text, uuid[]) to authenticated;

-- delete_expense: the payer deletes their cost.
create function public.delete_expense(expense_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Deletes the cost and its shares, while no share but the payer's is paid,
-- and the expense_new rows about it that are still unread (made after each
-- person's profiles.inbox_seen_at). Nobody is told.
-- Errors, checked in this order:
--   RD001 not_signed_in      no signed-in caller
--   RD031 expense_not_found  no such cost, or the caller isn't an active
--                            member of its event's group. A second delete of
--                            the same cost gets this too
--   RD033 not_payer          the cost is someone else's
--   RD034 share_paid         someone but the payer has paid their share
-- Locks the cost's row first, as update_expense does. Runs as its owner; it
-- checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select x.payer_id, e.group_id
    into target
    from public.expenses x
    join public.events e on e.id = x.event_id
   where x.id = delete_expense.expense_id;

  if not found or not public.is_group_member(target.group_id) then
    raise exception using errcode = 'RD031', message = 'expense_not_found';
  end if;

  if target.payer_id <> caller then
    raise exception using errcode = 'RD033', message = 'not_payer';
  end if;

  perform 1 from public.expenses x where x.id = delete_expense.expense_id for update;

  if exists (
    select 1 from public.expense_shares s
     where s.expense_id = delete_expense.expense_id
       and s.user_id <> caller
       and s.paid_at is not null
  ) then
    raise exception using errcode = 'RD034', message = 'share_paid';
  end if;

  delete from public.notifications n
   using public.profiles p
   where p.id = n.user_id
     and n.kind = 'expense_new'
     and (n.data ->> 'expense_id') = delete_expense.expense_id::text
     and n.created_at > coalesce(p.inbox_seen_at, '-infinity'::timestamptz);

  delete from public.expenses x where x.id = delete_expense.expense_id;
end;
$$;

comment on function public.delete_expense(uuid) is
  'The payer deletes their cost and its shares while no share but theirs is paid, with its unread expense_new rows. Errors: RD001 not_signed_in, RD031 expense_not_found, RD033 not_payer, RD034 share_paid.';

revoke all on function public.delete_expense(uuid) from public, anon, authenticated;
grant execute on function public.delete_expense(uuid) to authenticated;

-- mark_paid: either side marks what one person owes another as paid.
create function public.mark_paid(person_id uuid, direction text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- direction:
--   i_owe     the caller owes person_id: marks paid every unpaid share of the
--             caller's on costs person_id paid
--   they_owe  person_id owes the caller: marks paid every unpaid share of
--             person_id's on costs the caller paid
-- Only shares on events of groups the caller is an active member of. All of
-- them, across every event, nothing netted against the other way, no part
-- payments. Each gets paid_at now and marked_by the caller. person_id may
-- have left the group: what they owe or are owed stays on the books.
-- Tells person_id (balance_paid), if still an active member of a group.
-- Returns what the phone shows and Undo needs:
--   {"person_id", "direction", "paid_at" (UTC ISO 8601 with microseconds),
--    "amount_cents" (the sum marked), "share_count",
--    "event_titles" (the events of the shares marked, each once, the one
--    with the newest cost first, then by title)}
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   23514 check_violation  direction isn't i_owe or they_owe
--   RD036 nothing_to_mark  person_id is null or the caller, or there is no
--                          unpaid share that way between the two
-- Two marks of the same pair take turns on a lock. It holds each cost's row
-- in share mode while it marks, so an update_expense or delete_expense at
-- the same moment either lands first or waits and is refused. Runs as its
-- owner; it checks the caller itself. All the writes happen, or none do.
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
      and public.is_group_member(e.group_id)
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
       and public.is_group_member(e.group_id)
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
    array[mark_paid.person_id], 'balance_paid', null, caller, told);

  return pg_catalog.jsonb_build_object(
    'person_id', mark_paid.person_id,
    'direction', mark_paid.direction,
    'paid_at', paid_moment,
    'amount_cents', marked_cents,
    'share_count', marked_count,
    'event_titles', titles);
end;
$$;

comment on function public.mark_paid(uuid, text) is
  'Marks paid every unpaid share between the caller and person_id one way (i_owe: the caller''s shares on costs person_id paid; they_owe: person_id''s on costs the caller paid), across every event of the caller''s groups, and tells person_id (balance_paid). Returns {person_id, direction, paid_at, amount_cents, share_count, event_titles}; Undo sends person_id, direction and paid_at back. Errors: RD001 not_signed_in, 23514 a bad direction, RD036 nothing_to_mark.';

revoke all on function public.mark_paid(uuid, text) from public, anon, authenticated;
grant execute on function public.mark_paid(uuid, text) to authenticated;

-- undo_mark_paid: the person who marked takes it back.
create function public.undo_mark_paid(person_id uuid, direction text, paid_at timestamptz)
returns integer
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- person_id, direction and paid_at are what mark_paid returned. Puts back to
-- unpaid exactly the shares that mark made: marked by the caller at paid_at,
-- that way between the two, on events of groups the caller is still an
-- active member of. Deletes the balance_paid row it wrote, if it is still
-- there, and tells nobody. Returns how many shares it put back.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   23514 check_violation  direction isn't i_owe or they_owe
--   RD037 nothing_to_undo  person_id or paid_at is null, person_id is the
--                          caller, or no such share is still paid (someone
--                          else's mark, a second undo, or the wrong moment)
-- Takes the pair's lock, as mark_paid does. Runs as its owner; it checks the
-- caller itself. All the writes happen, or none do.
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
     and public.is_group_member(e.group_id);

  get diagnostics undone = row_count;

  if undone = 0 then
    raise exception using errcode = 'RD037', message = 'nothing_to_undo';
  end if;

  delete from public.notifications n
   where n.user_id = undo_mark_paid.person_id
     and n.kind = 'balance_paid'
     and n.actor_id = caller
     and (n.data ->> 'debtor_id') = debtor::text
     and (n.data ->> 'creditor_id') = creditor::text
     and (n.data ->> 'paid_at')::timestamptz = undo_mark_paid.paid_at;

  return undone;
end;
$$;

comment on function public.undo_mark_paid(uuid, text, timestamptz) is
  'The person who marked puts back to unpaid exactly the shares one mark_paid made (person_id, direction and paid_at as it returned them), and deletes its balance_paid row. Tells nobody. Returns how many shares. Errors: RD001 not_signed_in, 23514 a bad direction, RD037 nothing_to_undo.';

revoke all on function public.undo_mark_paid(uuid, text, timestamptz) from public, anon, authenticated;
grant execute on function public.undo_mark_paid(uuid, text, timestamptz) to authenticated;

-- send_balance_nudge: Owed to you's Nudge.
create function public.send_balance_nudge(person_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Nudges person_id about what they owe the caller: a nudges row of kind
-- balance with no event, and a balance_nudge to them with the sum of their
-- unpaid shares on the caller's costs. Only shares on events of groups both
-- are active members of count. Once in 24 hours per sender and person,
-- whatever they owe for.
-- A function of its own rather than send_nudge's fourth kind: send_nudge is
-- the host's, about one event, and checks the event; this one is about no
-- event, and checks what is owed.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD017 nothing_to_nudge  person_id is null or the caller, or owes the
--                           caller nothing unpaid in a group they are both
--                           active members of
--   RD016 nudge_too_soon    the caller nudged person_id about money in the
--                           last 24 hours
-- Two nudges of the same pair at once take turns on a lock, so the second
-- sees the first and is refused. Runs as its owner, because the phone has no
-- grant on nudges or notifications; it checks the caller itself. All the
-- writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  owed bigint;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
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
     and public.is_group_member(e.group_id)
     and exists (
       select 1 from public.memberships m
        where m.group_id = e.group_id
          and m.user_id = send_balance_nudge.person_id
          and m.left_at is null);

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
    array[send_balance_nudge.person_id], 'balance_nudge', null, caller,
    pg_catalog.jsonb_build_object('amount_cents', owed));
end;
$$;

comment on function public.send_balance_nudge(uuid) is
  'Nudges someone who owes the caller something unpaid (balance_nudge, with the sum they owe). Once in 24 hours per sender and person. Writes the nudge and their notification. Errors: RD001 not_signed_in, RD017 nothing_to_nudge, RD016 nudge_too_soon.';

revoke all on function public.send_balance_nudge(uuid) from public, anon, authenticated;
grant execute on function public.send_balance_nudge(uuid) to authenticated;

-- money_balances: You owe and Owed to you.
create function public.money_balances()
returns table (
  person_id uuid,
  display_name text,
  i_owe_cents bigint,
  they_owe_cents bigint,
  nudged_at timestamptz
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- One row per other person with an unpaid share between them and the
-- caller, on events of groups the caller is an active member of:
--   person_id, display_name  the other person and their first name, read
--                            even after they left the group
--   i_owe_cents              the caller's unpaid shares on their costs
--   they_owe_cents           their unpaid shares on the caller's costs
--   nudged_at                when the caller last nudged them about money,
--                            or null; Nudge is refused until 24 hours after
-- Both sums are shown as they are: nothing is netted. Ordered by name.
-- Errors: RD001 not_signed_in.
-- Runs as its owner, so a person who left still has a name; it reads only
-- the caller's own shares and costs, in groups they are in.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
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
       and public.is_group_member(e.group_id)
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
$$;

comment on function public.money_balances() is
  'Per other person, the caller''s unpaid balances with them: person_id, display_name, i_owe_cents, they_owe_cents (never netted) and nudged_at (the caller''s last balance nudge to them). Only events of groups the caller is an active member of. Errors: RD001 not_signed_in.';

revoke all on function public.money_balances() from public, anon, authenticated;
grant execute on function public.money_balances() to authenticated;

-- balance_items: what is behind one balance, for Settle up and Owed to you.
create function public.balance_items(person_id uuid)
returns table (
  expense_id uuid,
  event_id uuid,
  event_title text,
  note text,
  expense_cents integer,
  people_count integer,
  share_cents integer,
  direction text,
  created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Every unpaid share between the caller and person_id, on events of groups
-- the caller is an active member of, oldest cost first:
--   expense_id, event_id, event_title, note  the cost and its event
--   expense_cents   the whole cost
--   people_count    how many people it is split between
--   share_cents     the share owed
--   direction       i_owe (the caller's share on their cost) or they_owe
--                   (their share on the caller's cost), as mark_paid takes it
--   created_at      when the cost was added
-- None for the caller themselves or for nobody.
-- Errors: RD001 not_signed_in.
-- Runs as its owner, for the same reason as money_balances.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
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
     and public.is_group_member(e.group_id)
   order by x.created_at, x.id;
end;
$$;

comment on function public.balance_items(uuid) is
  'Every unpaid share between the caller and one person, each way: expense_id, event_id, event_title, note, expense_cents, people_count, share_cents, direction (i_owe or they_owe) and created_at, oldest first. Only events of groups the caller is an active member of. Errors: RD001 not_signed_in.';

revoke all on function public.balance_items(uuid) from public, anon, authenticated;
grant execute on function public.balance_items(uuid) to authenticated;

-- money_activity: the Money tab's Activity.
create function public.money_activity()
returns table (
  expense_id uuid,
  event_id uuid,
  event_title text,
  payer_id uuid,
  payer_name text,
  amount_cents integer,
  note text,
  created_at timestamptz,
  people_count integer,
  my_share_cents integer,
  my_paid_at timestamptz,
  owed_to_me_cents bigint,
  unpaid_user_ids uuid[]
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Every cost the caller is in, as its payer or with a share, on events of
-- groups they are an active member of, newest first, settled ones included:
--   expense_id, event_id, event_title, note, amount_cents, created_at
--   payer_id, payer_name  who paid, by first name
--   people_count          how many it is split between
--   my_share_cents        the caller's share; null when they paid and are
--                         out
--   my_paid_at            when the caller's share was marked paid (the
--                         payer's at once); null while owed or with no share
--   owed_to_me_cents      for the payer, what the others still owe; 0
--                         otherwise
--   unpaid_user_ids       for the payer, who still owes; empty otherwise
-- Errors: RD001 not_signed_in.
-- Runs as its owner, so a payer who left still has a name.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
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
     and public.is_group_member(e.group_id)
   order by x.created_at desc, x.id desc;
end;
$$;

comment on function public.money_activity() is
  'Every cost the caller paid or has a share in, newest first, settled ones included: expense_id, event_id, event_title, payer_id, payer_name, amount_cents, note, created_at, people_count, my_share_cents, my_paid_at, owed_to_me_cents and unpaid_user_ids (both for the payer only). Only events of groups the caller is an active member of. Errors: RD001 not_signed_in.';

revoke all on function public.money_activity() from public, anon, authenticated;
grant execute on function public.money_activity() to authenticated;

-- expense_people: who is in one cost, for the expense screen.
create function public.expense_people(expense_id uuid)
returns table (
  user_id uuid,
  display_name text,
  amount_cents integer,
  paid_at timestamptz,
  marked_by uuid
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- One row per share of the cost: the person, their first name (read even
-- after they left), their share, and when and by whom it was marked paid.
-- The payer first when in, then by name.
-- Errors:
--   RD001 not_signed_in      no signed-in caller
--   RD031 expense_not_found  no such cost, or the caller isn't an active
--                            member of its event's group
-- Runs as its owner, so a person who left still has a name.
declare
  caller constant uuid := auth.uid();
  target record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select x.payer_id, e.group_id
    into target
    from public.expenses x
    join public.events e on e.id = x.event_id
   where x.id = expense_people.expense_id;

  if not found or not public.is_group_member(target.group_id) then
    raise exception using errcode = 'RD031', message = 'expense_not_found';
  end if;

  return query
  select s.user_id, p.display_name, s.amount_cents, s.paid_at, s.marked_by
    from public.expense_shares s
    join public.profiles p on p.id = s.user_id
   where s.expense_id = expense_people.expense_id
   order by (s.user_id = target.payer_id) desc, p.display_name, s.user_id;
end;
$$;

comment on function public.expense_people(uuid) is
  'Who is in one cost: user_id, display_name, amount_cents, paid_at and marked_by, the payer first. Errors: RD001 not_signed_in, RD031 expense_not_found.';

revoke all on function public.expense_people(uuid) from public, anon, authenticated;
grant execute on function public.expense_people(uuid) to authenticated;
