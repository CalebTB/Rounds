-- Chat piece 2 (chat-2), Part A, second of two: the headcount ("Ask who's
-- free", in a crew chat) and chat polls (in any chat).
--
-- New here:
--   headcounts           one per headcount card in a crew chat: the
--                        question, an optional day, who asked, when it
--                        closed and the event it became. Goes with its
--                        message; the event it became stays
--   headcount_answers    one per person per headcount: in, maybe or out
--   chat_polls           one per poll card, in an event chat or a crew chat
--                        (exactly one of event_message_id, group_message_id)
--   chat_poll_choices    2 to poll_choices_max_count (6) per poll, in order
--   chat_poll_votes      one per person per choice picked; one per poll
--                        when the poll isn't many
--   ask_headcount, answer_headcount, close_headcount, headcount_to_event,
--   start_chat_poll, vote_in_chat_poll, close_chat_poll
--   react_to_message, delete_message, report_message
--                        learn an event chat's poll line: anyone may react
--                        to it, its asker may delete it, anyone else may
--                        report it
--   push_message_texts   adds a card's question
--   check_rate           a new kind, answers (headcount answers and poll
--                        votes)
--
-- In an event chat a poll's message is a grey system line,
-- data {line: 'poll', poll_id, actor_id}, with no user: a 1.5 phone leaves
-- out a system line it doesn't know, where it would fail on a kind it
-- doesn't know. In a crew chat the card is a group_messages row of kind
-- headcount or poll, data {headcount_id} or {poll_id}, by the asker.
--
-- Access: every new table has row-level security, and the phone may only
-- read it. A card's rows are read by whoever can read its chat (a crew
-- chat: the group's active members, is_group_member; an event chat: the
-- people the event reaches, my_event_ids), less the cards, answers and
-- votes of anyone the reader blocked, one way, as messages are.
--
-- Live: headcounts, headcount_answers, chat_polls and chat_poll_votes join
-- supabase_realtime with the default replica identity, so a close and an
-- answer land live. Each has a random id as its key, so a delete, which
-- Realtime sends with the key alone and to every subscriber, says nothing
-- of who: the phone reads the card again on one. headcount_answers carries
-- the group, chat_polls and chat_poll_votes the event or the group, copied,
-- for the Realtime filter.
--
-- Limits the app also shows live in app_config: poll_choices_max_count (6),
-- poll_choice_max_length (40); a headcount's or poll's question follows
-- event_title_max_length, as the headcount's becomes an event's title;
-- rate_answers_max_count (300 in rate_window_minutes: answers and votes).
-- Asking a headcount or a poll counts as a message (kind messages); making
-- an event from a headcount as an event (kind events).
--
-- Errors the server functions raise. New here:
--   RD065  already_an_event  headcount_to_event: the headcount is already an
--                            event (someone else made it first)
--   RD066  card_not_found    no such headcount, poll or choice, or the
--                            caller can't read it (not in its chat, or they
--                            blocked whoever asked it)
--   RD067  card_closed       answer_headcount, vote_in_chat_poll,
--                            headcount_to_event: it is closed
--   RD068  not_asker         close_headcount, close_chat_poll: only whoever
--                            asked may close it
--   RD069  bad_choices       start_chat_poll: fewer than 2 choices, more
--                            than poll_choices_max_count, or an empty one
--   RD070  nobody_in         headcount_to_event: nobody has answered In
-- Used again here: RD001 not_signed_in, RD006 not_a_member, RD007
-- event_not_found, RD008 event_id_taken, RD015 event_cancelled, RD027
-- message_not_found, RD028 not_your_message, RD029 not_reportable, RD030
-- client_id_taken, RD047 too_many_writes, RD064 not_reactable, and
-- create_event's own.
-- The next free code is RD071.


-- Shared values and the answers rate --------------------------------------------------

insert into public.app_config (key, value) values
  ('poll_choices_max_count', '6'),
  ('poll_choice_max_length', '40'),
  ('rate_answers_max_count', '300');

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; crew_chat_keep_days and crew_pushes_min_app_version; poll_choices_max_count and poll_choice_max_length; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_reactions_max_count, rate_answers_max_count, rate_events_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days; circle_name_max_length; slot_label_max_length and slots_max_per_event; guest_name_max_length, guest_misses_max_count, guest_misses_window_minutes, guest_answers_max_count and guest_answers_window_minutes. Readable without signing in.';

alter table public.rate_counts
  drop constraint rate_counts_kind_known,
  add constraint rate_counts_kind_known
    check (kind in ('messages', 'reactions', 'answers', 'events', 'expenses', 'devices',
                    'reports', 'join_misses', 'guest_misses', 'guest_answers'));

comment on table public.rate_counts is
  'One row per counted write: messages, reactions, answers, events, expenses, devices and reports by user_id (check_rate); join_group''s wrong codes (join_misses), and the guest pages'' unknown or ended codes (guest_misses) and answers (guest_answers), by a sha256 of the network address. Read and written only by check_rate, join_group and the guest_ functions; nobody reads it through the API. Rows older than their window are pruned as new ones are written.';

create or replace function public.check_rate(kind text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- kind is messages, reactions, answers, events, expenses, devices or
-- reports. Reads rate_<kind>_max_count and rate_window_minutes from
-- app_config.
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
     or check_rate.kind not in ('messages', 'reactions', 'answers', 'events', 'expenses',
                                'devices', 'reports')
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
$$;

comment on function public.check_rate(text) is
  'Counts one write of kind (messages, reactions, answers, events, expenses, devices, reports) by the caller, or refuses it with RD047 too_many_writes (detail: the kind) when they already have rate_<kind>_max_count in the last rate_window_minutes. No caller: counts nothing. Called by send_message, send_group_message, ask_headcount, start_chat_poll, react_to_message, react_to_group_message, answer_headcount, vote_in_chat_poll, headcount_to_event, add_expense, register_device, report_message, report_group_message and check_rate_on_insert; nobody may call it from the app.';


-- headcounts ----------------------------------------------------------------------------

create table public.headcounts (
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null unique references public.group_messages (id) on delete cascade,
  group_id uuid not null references public.groups (id) on delete cascade,
  asker_id uuid not null references public.profiles (id) on delete cascade,
  question text not null,
  day date,
  closed_at timestamptz,
  event_id uuid references public.events (id) on delete set null,

  constraint headcounts_question_trimmed check (question ~ '^\S(.*\S)?$'),
  constraint headcounts_question_one_line check (question !~ '[[:cntrl:]  ]'),
  constraint headcounts_question_no_direction_override
    check (question !~ '[‪-‮⁦-⁩]'),
  constraint headcounts_question_visible
    check (question ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]'),
  constraint headcounts_event_closes check (event_id is null or closed_at is not null)
);

create index headcounts_group_id_idx on public.headcounts (group_id);
create index headcounts_asker_id_idx on public.headcounts (asker_id);
create index headcounts_event_id_idx on public.headcounts (event_id) where event_id is not null;

create trigger headcounts_question_max_length
  before insert or update of question on public.headcounts
  for each row
  execute function public.enforce_max_length('question', 'event_title_max_length');

comment on table public.headcounts is
  '"Ask who''s free" in a crew chat (chat-2): one per headcount card. Read by whoever can read its card. Written only by ask_headcount, close_headcount and headcount_to_event; goes with its message (deleted, or cleared after a year); the event it became stays. In Realtime.';
comment on column public.headcounts.message_id is
  'Its card: a group_messages row of kind headcount.';
comment on column public.headcounts.group_id is
  'The group whose crew chat it is in, copied from the card, for the policy and the Realtime filter.';
comment on column public.headcounts.question is
  'What was asked, trimmed, one line, at most event_title_max_length: it becomes the event''s name.';
comment on column public.headcounts.day is
  'The day it asks about, or null. Its passing doesn''t close it.';
comment on column public.headcounts.closed_at is
  'When its asker closed it, or it became an event. Null: open, taking answers.';
comment on column public.headcounts.event_id is
  'The event it became (headcount_to_event). Null: not an event, or the event is gone.';


-- headcount_answers -------------------------------------------------------------------------

create table public.headcount_answers (
  -- Its own id, so a delete sent by Realtime names nothing else.
  id uuid primary key default gen_random_uuid(),
  headcount_id uuid not null references public.headcounts (id) on delete cascade,
  group_id uuid not null references public.groups (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  answer text not null,
  updated_at timestamptz not null default now(),

  constraint headcount_answers_one_each unique (headcount_id, user_id),
  constraint headcount_answers_answer_known check (answer in ('in', 'maybe', 'out'))
);

create index headcount_answers_group_id_idx on public.headcount_answers (group_id);
create index headcount_answers_user_id_idx on public.headcount_answers (user_id);

comment on table public.headcount_answers is
  'One answer per person per headcount (chat-2): in, maybe or out. Read by whoever can read the headcount, less the answers of anyone the reader blocked. Written only by answer_headcount; goes with its headcount and its person. In Realtime.';
comment on column public.headcount_answers.id is
  'Its own id: the only thing Realtime sends of a deleted answer.';
comment on column public.headcount_answers.group_id is
  'The headcount''s group, copied, for the policy and the Realtime filter.';
comment on column public.headcount_answers.answer is
  'in, maybe or out.';
comment on column public.headcount_answers.updated_at is
  'When the person answered, or last changed their answer.';


-- chat_polls --------------------------------------------------------------------------------

create table public.chat_polls (
  id uuid primary key default gen_random_uuid(),
  event_message_id uuid unique references public.event_messages (id) on delete cascade,
  group_message_id uuid unique references public.group_messages (id) on delete cascade,
  -- The chat, copied from the message, for the policy and the Realtime
  -- filter: exactly one, matching the message.
  event_id uuid references public.events (id) on delete cascade,
  group_id uuid references public.groups (id) on delete cascade,
  asker_id uuid not null references public.profiles (id) on delete cascade,
  question text not null,
  many boolean not null default false,
  closed_at timestamptz,

  constraint chat_polls_question_trimmed check (question ~ '^\S(.*\S)?$'),
  constraint chat_polls_question_one_line check (question !~ '[[:cntrl:]  ]'),
  constraint chat_polls_question_no_direction_override
    check (question !~ '[‪-‮⁦-⁩]'),
  constraint chat_polls_question_visible
    check (question ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]'),
  constraint chat_polls_one_chat
    check ((event_message_id is null) <> (group_message_id is null)
           and (event_message_id is null) = (event_id is null)
           and (group_message_id is null) = (group_id is null))
);

create index chat_polls_event_id_idx on public.chat_polls (event_id) where event_id is not null;
create index chat_polls_group_id_idx on public.chat_polls (group_id) where group_id is not null;
create index chat_polls_asker_id_idx on public.chat_polls (asker_id);

create trigger chat_polls_question_max_length
  before insert or update of question on public.chat_polls
  for each row
  execute function public.enforce_max_length('question', 'event_title_max_length');

comment on table public.chat_polls is
  'A poll in a chat (chat-2): in an event chat, its message is a grey system line (data.line poll); in a crew chat, a group_messages row of kind poll. Not Find a date''s date poll. Read by whoever can read the chat, less the polls of anyone the reader blocked. Written only by start_chat_poll and close_chat_poll; goes with its message. In Realtime.';
comment on column public.chat_polls.event_message_id is
  'Its line in an event chat, or null.';
comment on column public.chat_polls.group_message_id is
  'Its card in a crew chat, or null.';
comment on column public.chat_polls.event_id is
  'The event whose chat it is in, copied, or null.';
comment on column public.chat_polls.group_id is
  'The group whose crew chat it is in, copied, or null.';
comment on column public.chat_polls.question is
  'What was asked, trimmed, one line, at most event_title_max_length.';
comment on column public.chat_polls.many is
  'People can pick more than one ("Pick any"). False: one each ("Pick one").';
comment on column public.chat_polls.closed_at is
  'When its asker closed it. Null: open, taking votes.';


-- chat_poll_choices -------------------------------------------------------------------------

create table public.chat_poll_choices (
  id uuid primary key default gen_random_uuid(),
  poll_id uuid not null references public.chat_polls (id) on delete cascade,
  position smallint not null,
  label text not null,

  constraint chat_poll_choices_label_trimmed check (label ~ '^\S(.*\S)?$'),
  constraint chat_poll_choices_label_one_line check (label !~ '[[:cntrl:]  ]'),
  constraint chat_poll_choices_label_no_direction_override
    check (label !~ '[‪-‮⁦-⁩]'),
  constraint chat_poll_choices_label_visible
    check (label ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]'),
  constraint chat_poll_choices_one_place unique (poll_id, position),
  constraint chat_poll_choices_position_range check (position between 1 and 20)
);

create trigger chat_poll_choices_label_max_length
  before insert or update of label on public.chat_poll_choices
  for each row
  execute function public.enforce_max_length('label', 'poll_choice_max_length');

comment on table public.chat_poll_choices is
  'A poll''s choices (chat-2): 2 to poll_choices_max_count, in order. Read by whoever can read the poll. Written only by start_chat_poll; goes with its poll.';
comment on column public.chat_poll_choices.position is
  'Its place in the poll, from 1.';
comment on column public.chat_poll_choices.label is
  'The choice, trimmed, one line, at most poll_choice_max_length.';


-- chat_poll_votes ---------------------------------------------------------------------------

create table public.chat_poll_votes (
  -- Its own id, so a delete sent by Realtime names nothing else.
  id uuid primary key default gen_random_uuid(),
  choice_id uuid not null references public.chat_poll_choices (id) on delete cascade,
  poll_id uuid not null references public.chat_polls (id) on delete cascade,
  event_id uuid references public.events (id) on delete cascade,
  group_id uuid references public.groups (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),

  constraint chat_poll_votes_one_each unique (choice_id, user_id),
  constraint chat_poll_votes_one_chat check ((event_id is null) <> (group_id is null))
);

create index chat_poll_votes_poll_id_user_id_idx on public.chat_poll_votes (poll_id, user_id);
create index chat_poll_votes_event_id_idx on public.chat_poll_votes (event_id) where event_id is not null;
create index chat_poll_votes_group_id_idx on public.chat_poll_votes (group_id) where group_id is not null;
create index chat_poll_votes_user_id_idx on public.chat_poll_votes (user_id);

comment on table public.chat_poll_votes is
  'One row per person per choice they picked (chat-2); one per poll when it isn''t many. Read by whoever can read the poll, less the votes of anyone the reader blocked. Written only by vote_in_chat_poll; goes with its choice and its person. In Realtime.';
comment on column public.chat_poll_votes.id is
  'Its own id: the only thing Realtime sends of a deleted vote.';
comment on column public.chat_poll_votes.event_id is
  'The poll''s event, copied, for the Realtime filter; or null.';
comment on column public.chat_poll_votes.group_id is
  'The poll''s group, copied, for the Realtime filter; or null.';


-- An event chat's poll line goes with its poll ----------------------------------------------

create function public.chat_polls_take_line()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- After a poll of an event chat is deleted other than with its line (its
-- asker's account deleted): its grey line goes too, so no line names a
-- poll that isn't there. Runs as its owner, as the delete may come from a
-- cascade the caller started.
begin
  delete from public.event_messages m where m.id = old.event_message_id;
  return null;
end;
$$;

comment on function public.chat_polls_take_line() is
  'Trigger: after an event chat''s poll is deleted, deletes its grey line. Internal.';

revoke all on function public.chat_polls_take_line() from public, anon, authenticated;

create trigger chat_polls_take_line
  after delete on public.chat_polls
  for each row
  when (old.event_message_id is not null)
  execute function public.chat_polls_take_line();


-- Access rules ------------------------------------------------------------------------------

alter table public.headcounts enable row level security;
alter table public.headcount_answers enable row level security;
alter table public.chat_polls enable row level security;
alter table public.chat_poll_choices enable row level security;
alter table public.chat_poll_votes enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back, then give back reading only. Every write goes through
-- a server function. The service role keeps Supabase's table privileges.
revoke all on table public.headcounts, public.headcount_answers, public.chat_polls,
  public.chat_poll_choices, public.chat_poll_votes
  from public, anon, authenticated;

grant select on table public.headcounts, public.headcount_answers, public.chat_polls,
  public.chat_poll_choices, public.chat_poll_votes
  to authenticated;

-- The card check reads group_messages as the caller, so its policy applies:
-- a headcount shows only where its card does, so not when the reader
-- blocked its asker.
create policy "Members read their crew chat's headcounts"
  on public.headcounts
  for select
  to authenticated
  using (
    public.is_group_member(group_id)
    and exists (
      select 1
        from public.group_messages m
       where m.id = headcounts.message_id)
  );

-- The block check reads blocks as the caller, whose own policy shows only
-- the blocks they made.
create policy "Members read headcount answers, less the people they blocked"
  on public.headcount_answers
  for select
  to authenticated
  using (
    public.is_group_member(group_id)
    and exists (
      select 1
        from public.headcounts h
       where h.id = headcount_answers.headcount_id)
    and not exists (
      select 1
        from public.blocks b
       where b.blocker_id = (select auth.uid())
         and b.blocked_id = headcount_answers.user_id)
  );

create policy "People in the chat read its polls, less the people they blocked"
  on public.chat_polls
  for select
  to authenticated
  using (
    case when group_id is not null then public.is_group_member(group_id)
         else event_id = any ((select public.my_event_ids())::uuid[]) end
    and not exists (
      select 1
        from public.blocks b
       where b.blocker_id = (select auth.uid())
         and b.blocked_id = chat_polls.asker_id)
  );

create policy "People read the choices of the polls they read"
  on public.chat_poll_choices
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.chat_polls p
       where p.id = chat_poll_choices.poll_id)
  );

create policy "Chat readers read poll votes, less the people they blocked"
  on public.chat_poll_votes
  for select
  to authenticated
  using (
    case when group_id is not null then public.is_group_member(group_id)
         else event_id = any ((select public.my_event_ids())::uuid[]) end
    and exists (
      select 1
        from public.chat_polls p
       where p.id = chat_poll_votes.poll_id)
    and not exists (
      select 1
        from public.blocks b
       where b.blocker_id = (select auth.uid())
         and b.blocked_id = chat_poll_votes.user_id)
  );

alter publication supabase_realtime add table public.headcounts;
alter publication supabase_realtime add table public.headcount_answers;
alter publication supabase_realtime add table public.chat_polls;
alter publication supabase_realtime add table public.chat_poll_votes;


-- group_messages: a card names its row ------------------------------------------------------

alter table public.group_messages
  add constraint group_messages_card_names_its_row
    check ((kind <> 'headcount' or jsonb_typeof(data -> 'headcount_id') = 'string')
           and (kind <> 'poll' or jsonb_typeof(data -> 'poll_id') = 'string'));


-- push_message_texts: a card's question -----------------------------------------------------

create or replace function public.push_message_texts(message_ids uuid[])
returns table (id uuid, body text)
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  -- The words send-push puts in a chat push, for each of message_ids still
  -- there: a text message's body, of either chat; a headcount's or a
  -- poll's question for its card or line.
  select m.id, m.body
    from public.event_messages m
   where m.id = any (push_message_texts.message_ids)
     and m.kind = 'text'
  union all
  select m.id, m.body
    from public.group_messages m
   where m.id = any (push_message_texts.message_ids)
     and m.kind = 'text'
  union all
  select h.message_id, h.question
    from public.headcounts h
   where h.message_id = any (push_message_texts.message_ids)
  union all
  select coalesce(p.event_message_id, p.group_message_id), p.question
    from public.chat_polls p
   where p.event_message_id = any (push_message_texts.message_ids)
      or p.group_message_id = any (push_message_texts.message_ids);
$$;


-- ask_headcount -----------------------------------------------------------------------------

create function public.ask_headcount(
  group_id uuid,
  client_id uuid,
  question text,
  day date default null)
returns public.group_messages
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Puts a headcount card in the group's crew chat ("Ask who's free"), and
-- returns the card's message; its data.headcount_id names the headcount.
-- The question is trimmed; day is optional. Counts as a message: it tells
-- the group as a crew message does (crew_message, card headcount: "Priya
-- asked who's free").
-- A retry: when the caller already asked with this client_id in this group,
-- that card is returned and nothing is written.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD006 not_a_member        there is no such group, or the caller isn't
--                             an active member of it
--   RD030 client_id_taken     the caller used this client_id for another
--                             message
--   RD047 too_many_writes     the caller has sent rate_messages_max_count
--                             messages in the last rate_window_minutes
--   23514 check_violation     the question, once trimmed, is empty, more
--                             than one line, or longer than
--                             event_title_max_length
--   23502 not_null_violation  no client_id
-- It takes the crew chat's lock, as send_group_message does. Runs as its
-- owner; it checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  posted public.group_messages;
  new_headcount_id constant uuid := gen_random_uuid();
  people uuid[];
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(ask_headcount.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('group_chat:' || ask_headcount.group_id::text, 0));

  select m.*
    into posted
    from public.group_messages m
   where m.user_id = caller
     and m.client_id = ask_headcount.client_id;

  if found then
    if posted.group_id <> ask_headcount.group_id or posted.kind <> 'headcount' then
      raise exception using errcode = 'RD030', message = 'client_id_taken';
    end if;
    return posted;
  end if;

  perform public.check_rate('messages');

  insert into public.group_messages as m (group_id, user_id, kind, client_id, data)
  values (
    ask_headcount.group_id,
    caller,
    'headcount',
    ask_headcount.client_id,
    pg_catalog.jsonb_build_object('headcount_id', new_headcount_id))
  returning m.* into posted;

  insert into public.headcounts (id, message_id, group_id, asker_id, question, day)
  values (
    new_headcount_id,
    posted.id,
    ask_headcount.group_id,
    caller,
    pg_catalog.regexp_replace(coalesce(ask_headcount.question, ''), '^\s+|\s+$', '', 'g'),
    ask_headcount.day);

  select pg_catalog.array_agg(m.user_id)
    into people
    from public.memberships m
   where m.group_id = ask_headcount.group_id
     and m.left_at is null;

  perform public.notify_people(
    people, 'crew_message', null, caller,
    pg_catalog.jsonb_build_object('message_id', posted.id, 'card', 'headcount'),
    ask_headcount.group_id);

  return posted;
end;
$$;

comment on function public.ask_headcount(uuid, uuid, text, date) is
  'Puts a headcount card ("Ask who''s free") in the group''s crew chat and returns its message (data.headcount_id). Tells the group as a crew message. A retry with the same client_id returns the first card. Errors: RD001 not_signed_in, RD006 not_a_member, RD030 client_id_taken, RD047 too_many_writes, 23514 a bad question, 23502 no client_id.';

revoke all on function public.ask_headcount(uuid, uuid, text, date) from public, anon, authenticated;
grant execute on function public.ask_headcount(uuid, uuid, text, date) to authenticated;


-- answer_headcount --------------------------------------------------------------------------

create function public.answer_headcount(headcount_id uuid, answer text)
returns public.headcount_answers
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Saves the caller's answer to an open headcount (in, maybe or out), or
-- changes it, and returns the row. A null answer takes theirs back and
-- returns null; with none to take back that is fine. Sends nothing.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD066 card_not_found   there is no such headcount, the caller isn't an
--                          active member of its group, or they blocked its
--                          asker
--   RD067 card_closed      it is closed (or became an event)
--   RD047 too_many_writes  the caller has made rate_answers_max_count
--                          answers and votes in the last rate_window_minutes
--   23514 check_violation  answer isn't in, maybe or out
-- It holds the headcount's row, so an answer and a close take turns. Runs
-- as its owner; it writes only the caller's row.
declare
  caller constant uuid := auth.uid();
  target public.headcounts;
  saved public.headcount_answers;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select h.*
    into target
    from public.headcounts h
   where h.id = answer_headcount.headcount_id
     for share;

  if not found
     or not public.is_group_member(target.group_id)
     or exists (
       select 1 from public.blocks b
        where b.blocker_id = caller
          and b.blocked_id = target.asker_id)
  then
    raise exception using errcode = 'RD066', message = 'card_not_found';
  end if;

  if target.closed_at is not null then
    raise exception using errcode = 'RD067', message = 'card_closed';
  end if;

  perform public.check_rate('answers');

  if answer_headcount.answer is null then
    delete from public.headcount_answers a
     where a.headcount_id = target.id
       and a.user_id = caller;
    return null;
  end if;

  insert into public.headcount_answers as a (headcount_id, group_id, user_id, answer)
  values (target.id, target.group_id, caller, answer_headcount.answer)
  on conflict on constraint headcount_answers_one_each do update
    set answer = excluded.answer,
        updated_at = pg_catalog.now()
  returning a.* into saved;

  return saved;
end;
$$;

comment on function public.answer_headcount(uuid, text) is
  'Saves, changes or (with a null answer) takes back the caller''s answer to an open headcount: in, maybe or out. Returns the row, or null when taken back. Sends nothing. Errors: RD001 not_signed_in, RD066 card_not_found, RD067 card_closed, RD047 too_many_writes, 23514 an unknown answer.';

revoke all on function public.answer_headcount(uuid, text) from public, anon, authenticated;
grant execute on function public.answer_headcount(uuid, text) to authenticated;


-- close_headcount ---------------------------------------------------------------------------

create function public.close_headcount(headcount_id uuid)
returns public.headcounts
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Closes the caller's own headcount and returns it: it takes no more
-- answers. Closing one already closed returns it unchanged. Sends nothing.
-- Errors, checked in this order:
--   RD001 not_signed_in   no signed-in caller
--   RD066 card_not_found  there is no such headcount, or the caller isn't an
--                         active member of its group
--   RD068 not_asker       someone else asked it
-- Runs as its owner; one write.
declare
  caller constant uuid := auth.uid();
  target public.headcounts;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select h.*
    into target
    from public.headcounts h
   where h.id = close_headcount.headcount_id
     for update;

  if not found or not public.is_group_member(target.group_id) then
    raise exception using errcode = 'RD066', message = 'card_not_found';
  end if;

  if target.asker_id <> caller then
    raise exception using errcode = 'RD068', message = 'not_asker';
  end if;

  if target.closed_at is null then
    update public.headcounts h
       set closed_at = pg_catalog.now()
     where h.id = target.id
    returning h.* into target;
  end if;

  return target;
end;
$$;

comment on function public.close_headcount(uuid) is
  'Closes the caller''s own headcount, which then takes no more answers, and returns it. Already closed: unchanged. Errors: RD001 not_signed_in, RD066 card_not_found, RD068 not_asker.';

revoke all on function public.close_headcount(uuid) from public, anon, authenticated;
grant execute on function public.close_headcount(uuid) to authenticated;


-- headcount_to_event ------------------------------------------------------------------------

create function public.headcount_to_event(
  headcount_id uuid,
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
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Makes an event from an open headcount, in the headcount's group, and
-- returns its id. Anyone in the group may; whoever does hosts it. The event
-- goes through create_event, so it is checked exactly as one from the New
-- event form, with the same arguments but the group. Then:
--   everyone who answered In, is still in the group and is reached by the
--   event (a circle's people, for a circle's event) is marked Going, but
--   not anyone who blocked the maker or whom the maker blocked: they get
--   the invite like everyone else
--   the headcount is closed, and names the event
--   the crew chat gets a grey line (data.line headcount_event, with the
--   maker, the event's title and id) and an event card (kind event, by the
--   maker, data.event_id). Neither is pushed: the new event tells the group
--   itself (event_new)
-- A retry: when the headcount already became the caller's event with this
-- new_event_id, that id is returned and nothing is written.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD066 card_not_found   there is no such headcount, the caller isn't an
--                          active member of its group, or they blocked its
--                          asker
--   RD065 already_an_event the headcount is already an event: someone made
--                          it first. No second event is made
--   RD067 card_closed      its asker closed it
--   RD070 nobody_in        nobody has answered In
--   RD008 event_id_taken   new_event_id is already an event's
--   RD047 too_many_writes  the caller has made rate_events_max_count events
--                          in the last rate_window_minutes
--   and create_event's own: RD049 circle_not_found, 23514 a bad field
-- It holds the headcount's row, so two at once take turns and the second
-- is refused with RD065. Runs as its owner, as the phone has no grant to
-- write rsvps for others or the crew chat; it checks the caller itself.
-- All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target public.headcounts;
  made_event_id uuid;
  made_title text;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select h.*
    into target
    from public.headcounts h
   where h.id = headcount_to_event.headcount_id
     for update;

  if not found
     or not public.is_group_member(target.group_id)
     or exists (
       select 1 from public.blocks b
        where b.blocker_id = caller
          and b.blocked_id = target.asker_id)
  then
    raise exception using errcode = 'RD066', message = 'card_not_found';
  end if;

  if target.event_id is not null then
    if target.event_id = headcount_to_event.new_event_id
       and exists (
         select 1 from public.events e
          where e.id = target.event_id
            and e.creator_id = caller)
    then
      return target.event_id;
    end if;
    raise exception using errcode = 'RD065', message = 'already_an_event';
  end if;

  if target.closed_at is not null then
    raise exception using errcode = 'RD067', message = 'card_closed';
  end if;

  if not exists (
    select 1
      from public.headcount_answers a
      join public.memberships m
        on m.group_id = target.group_id
       and m.user_id = a.user_id
       and m.left_at is null
     where a.headcount_id = target.id
       and a.answer = 'in')
  then
    raise exception using errcode = 'RD070', message = 'nobody_in';
  end if;

  -- create_event would take an id already in use by the caller as a retry
  -- of that other event; here it is refused.
  if exists (select 1 from public.events e where e.id = headcount_to_event.new_event_id) then
    raise exception using errcode = 'RD008', message = 'event_id_taken';
  end if;

  -- This runs as the owner, so the events insert trigger's rate check
  -- (which counts only the phone's own inserts) doesn't: count it here.
  perform public.check_rate('events');

  made_event_id := public.create_event(
    event_group_id => target.group_id,
    event_title => headcount_to_event.event_title,
    event_starts_at => headcount_to_event.event_starts_at,
    event_starts_on => headcount_to_event.event_starts_on,
    event_place_name => headcount_to_event.event_place_name,
    event_address => headcount_to_event.event_address,
    event_note => headcount_to_event.event_note,
    secret_santa_on => headcount_to_event.secret_santa_on,
    new_event_id => headcount_to_event.new_event_id,
    event_time_zone => headcount_to_event.event_time_zone,
    event_repeat_unit => headcount_to_event.event_repeat_unit,
    event_repeat_every => headcount_to_event.event_repeat_every,
    bring_list_on => headcount_to_event.bring_list_on,
    event_circle_id => headcount_to_event.event_circle_id,
    event_guests_on => headcount_to_event.event_guests_on);

  insert into public.rsvps as r (event_id, user_id, response)
  select made_event_id, a.user_id, 'going'
    from public.headcount_answers a
    join public.memberships m
      on m.group_id = target.group_id
     and m.user_id = a.user_id
     and m.left_at is null
   where a.headcount_id = target.id
     and a.answer = 'in'
     and a.user_id in (
       select x.person from public.event_audience(made_event_id) as x(person))
     and not public.blocked_either_way(a.user_id, caller)
  on conflict on constraint rsvps_pkey do update
    set response = 'going';

  update public.headcounts h
     set closed_at = pg_catalog.now(),
         event_id = made_event_id
   where h.id = target.id;

  select e.title into made_title from public.events e where e.id = made_event_id;

  insert into public.group_messages (group_id, user_id, kind, data, created_at)
  values (
    target.group_id,
    null,
    'system',
    pg_catalog.jsonb_build_object(
      'line', 'headcount_event',
      'actor_id', caller,
      'actor_name', (select p.display_name from public.profiles p where p.id = caller),
      'title', made_title,
      'event_id', made_event_id,
      'headcount_id', target.id),
    pg_catalog.clock_timestamp());

  insert into public.group_messages (group_id, user_id, kind, data, created_at)
  values (
    target.group_id,
    caller,
    'event',
    pg_catalog.jsonb_build_object('event_id', made_event_id, 'headcount_id', target.id),
    pg_catalog.clock_timestamp());

  return made_event_id;
end;
$$;

comment on function public.headcount_to_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean) is
  'Makes an event from an open headcount, through create_event''s rules, in its group, hosted by the caller; marks the In people Going (not across a block with the caller), closes the headcount, and puts a grey line and an event card in the crew chat. Once only: a second call is refused with RD065. Returns the event''s id. Errors: RD001 not_signed_in, RD066 card_not_found, RD065 already_an_event, RD067 card_closed, RD070 nobody_in, RD008 event_id_taken, RD047 too_many_writes, and create_event''s.';

revoke all on function public.headcount_to_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean) from public, anon, authenticated;
grant execute on function public.headcount_to_event(uuid, text, timestamptz, date, text, text, text, boolean, uuid, text, text, integer, boolean, uuid, boolean) to authenticated;


-- start_chat_poll ---------------------------------------------------------------------------

create function public.start_chat_poll(
  client_id uuid,
  question text,
  choices text[],
  many boolean default false,
  event_id uuid default null,
  group_id uuid default null)
returns public.chat_polls
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Puts a poll in a chat the caller can write in: an event's (event_id) or a
-- group's crew chat (group_id), exactly one. The question and each choice
-- are trimmed; choices keep their order (position 1 on). many: people can
-- pick more than one; null is false. Returns the poll; its
-- event_message_id or group_message_id names its message: in an event chat
-- a grey line (data {line: poll, poll_id, actor_id}), in a crew chat a card
-- of kind poll (data {poll_id}). Counts as a message: it tells the chat as
-- a message does (chat_message or crew_message, card poll).
-- A retry: when the caller already started a poll with this client_id in
-- this chat, it is returned and nothing is written.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   23514 check_violation     neither or both of event_id and group_id
--                             (chat_polls_one_chat)
--   RD007 event_not_found     an event chat: no such event, or the caller
--                             can't see it
--   RD006 not_a_member        a crew chat: no such group, or the caller
--                             isn't an active member of it
--   RD030 client_id_taken     the caller used this client_id for another
--                             message
--   RD015 event_cancelled     an event chat: the event is cancelled
--   RD069 bad_choices         fewer than 2 choices, more than
--                             poll_choices_max_count, or an empty one
--   RD047 too_many_writes     the caller has sent rate_messages_max_count
--                             messages in the last rate_window_minutes
--   23514 check_violation     the question or a choice, once trimmed, is
--                             empty, more than one line, or too long
--                             (event_title_max_length,
--                             poll_choice_max_length)
--   23502 not_null_violation  no client_id
-- It takes the chat's locks, as sending a message there does. Runs as its
-- owner; it checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  new_poll_id constant uuid := gen_random_uuid();
  choices_max integer;
  found_poll public.chat_polls;
  event_status text;
  message_id uuid;
  people uuid[];
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if (start_chat_poll.event_id is null) = (start_chat_poll.group_id is null) then
    raise exception using
      errcode = 'check_violation',
      message = 'a poll goes in exactly one chat: an event''s or a group''s',
      table = 'chat_polls',
      constraint = 'chat_polls_one_chat';
  end if;

  if start_chat_poll.event_id is not null then
    perform 1 from public.events e where e.id = start_chat_poll.event_id;
    if not found or not public.can_see_event(start_chat_poll.event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;

    perform pg_catalog.pg_advisory_xact_lock_shared(
      pg_catalog.hashtextextended('event_status:' || start_chat_poll.event_id::text, 0));
    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('chat:' || start_chat_poll.event_id::text, 0));

    select p.*
      into found_poll
      from public.chat_polls p
      join public.event_messages m on m.id = p.event_message_id
     where p.asker_id = caller
       and m.client_id = start_chat_poll.client_id;

    if found then
      if found_poll.event_id <> start_chat_poll.event_id then
        raise exception using errcode = 'RD030', message = 'client_id_taken';
      end if;
      return found_poll;
    end if;
  else
    if not public.is_group_member(start_chat_poll.group_id) then
      raise exception using errcode = 'RD006', message = 'not_a_member';
    end if;

    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('group_chat:' || start_chat_poll.group_id::text, 0));

    select p.*
      into found_poll
      from public.chat_polls p
      join public.group_messages m on m.id = p.group_message_id
     where m.user_id = caller
       and m.client_id = start_chat_poll.client_id;

    if found then
      if found_poll.group_id <> start_chat_poll.group_id then
        raise exception using errcode = 'RD030', message = 'client_id_taken';
      end if;
      return found_poll;
    end if;
  end if;

  if exists (
       select 1 from public.event_messages m
        where m.user_id = caller and m.client_id = start_chat_poll.client_id)
     or exists (
       select 1 from public.group_messages m
        where m.user_id = caller and m.client_id = start_chat_poll.client_id)
     or exists (
       select 1
         from public.chat_polls p
         join public.event_messages m on m.id = p.event_message_id
        where p.asker_id = caller and m.client_id = start_chat_poll.client_id)
  then
    raise exception using errcode = 'RD030', message = 'client_id_taken';
  end if;

  if start_chat_poll.event_id is not null then
    select e.status into event_status from public.events e where e.id = start_chat_poll.event_id;
    if event_status = 'cancelled' then
      raise exception using errcode = 'RD015', message = 'event_cancelled';
    end if;
  end if;

  select (c.value #>> '{}')::integer
    into choices_max
    from public.app_config c
   where c.key = 'poll_choices_max_count';

  if choices_max is null then
    raise exception 'app_config has no value for poll_choices_max_count';
  end if;

  if coalesce(pg_catalog.cardinality(start_chat_poll.choices), 0) < 2
     or pg_catalog.cardinality(start_chat_poll.choices) > choices_max
     or pg_catalog.array_ndims(start_chat_poll.choices) <> 1
     or exists (
       select 1 from pg_catalog.unnest(start_chat_poll.choices) as c(label)
        where c.label is null
           or pg_catalog.regexp_replace(c.label, '^\s+|\s+$', '', 'g') = '')
  then
    raise exception using errcode = 'RD069', message = 'bad_choices';
  end if;

  perform public.check_rate('messages');

  if start_chat_poll.event_id is not null then
    insert into public.event_messages as m (event_id, user_id, kind, client_id, data)
    values (
      start_chat_poll.event_id,
      null,
      'system',
      start_chat_poll.client_id,
      pg_catalog.jsonb_build_object('line', 'poll', 'poll_id', new_poll_id, 'actor_id', caller))
    returning m.id into message_id;
  else
    insert into public.group_messages as m (group_id, user_id, kind, client_id, data)
    values (
      start_chat_poll.group_id,
      caller,
      'poll',
      start_chat_poll.client_id,
      pg_catalog.jsonb_build_object('poll_id', new_poll_id))
    returning m.id into message_id;
  end if;

  insert into public.chat_polls as p
    (id, event_message_id, group_message_id, event_id, group_id, asker_id, question, many)
  values (
    new_poll_id,
    case when start_chat_poll.event_id is not null then message_id end,
    case when start_chat_poll.group_id is not null then message_id end,
    start_chat_poll.event_id,
    start_chat_poll.group_id,
    caller,
    pg_catalog.regexp_replace(coalesce(start_chat_poll.question, ''), '^\s+|\s+$', '', 'g'),
    coalesce(start_chat_poll.many, false))
  returning p.* into found_poll;

  insert into public.chat_poll_choices (poll_id, position, label)
  select new_poll_id,
         c.place,
         pg_catalog.regexp_replace(c.label, '^\s+|\s+$', '', 'g')
    from pg_catalog.unnest(start_chat_poll.choices) with ordinality as c(label, place);

  if start_chat_poll.event_id is not null then
    select pg_catalog.array_agg(a.person)
      into people
      from public.event_audience(start_chat_poll.event_id) as a(person);

    perform public.notify_people(
      people, 'chat_message', start_chat_poll.event_id, caller,
      pg_catalog.jsonb_build_object('message_id', message_id, 'card', 'poll'));
  else
    select pg_catalog.array_agg(m.user_id)
      into people
      from public.memberships m
     where m.group_id = start_chat_poll.group_id
       and m.left_at is null;

    perform public.notify_people(
      people, 'crew_message', null, caller,
      pg_catalog.jsonb_build_object('message_id', message_id, 'card', 'poll'),
      start_chat_poll.group_id);
  end if;

  return found_poll;
end;
$$;

comment on function public.start_chat_poll(uuid, text, text[], boolean, uuid, uuid) is
  'Puts a poll of 2 to poll_choices_max_count choices, one pick or many, in an event''s chat (event_id: a grey line) or a group''s crew chat (group_id: a poll card), and returns it. Tells the chat as a message. A retry with the same client_id returns the first. Errors: RD001 not_signed_in, 23514 not exactly one chat or a bad question or choice, RD007 event_not_found, RD006 not_a_member, RD030 client_id_taken, RD015 event_cancelled, RD069 bad_choices, RD047 too_many_writes, 23502 no client_id.';

revoke all on function public.start_chat_poll(uuid, text, text[], boolean, uuid, uuid) from public, anon, authenticated;
grant execute on function public.start_chat_poll(uuid, text, text[], boolean, uuid, uuid) to authenticated;


-- vote_in_chat_poll -------------------------------------------------------------------------

create function public.vote_in_chat_poll(choice_id uuid)
returns boolean
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Toggles the caller's vote on one choice of an open poll, and returns
-- whether they now pick it. Picking a choice they hadn't takes back their
-- other pick first when the poll is one pick (so the vote moves); tapping
-- a choice they had takes it back. Sends nothing.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD066 card_not_found   there is no such choice, the caller can't read
--                          its chat, or they blocked its asker
--   RD067 card_closed      the poll is closed
--   RD047 too_many_writes  the caller has made rate_answers_max_count
--                          answers and votes in the last rate_window_minutes
-- It holds the poll's row, so a vote and a close take turns, and the
-- caller's own votes on one poll take turns. Runs as its owner; it writes
-- only the caller's rows.
declare
  caller constant uuid := auth.uid();
  target public.chat_polls;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select p.*
    into target
    from public.chat_poll_choices c
    join public.chat_polls p on p.id = c.poll_id
   where c.id = vote_in_chat_poll.choice_id
     for share of p;

  if not found
     or not (case when target.group_id is not null
                  then public.is_group_member(target.group_id)
                  else public.can_see_event(target.event_id) end)
     or exists (
       select 1 from public.blocks b
        where b.blocker_id = caller
          and b.blocked_id = target.asker_id)
  then
    raise exception using errcode = 'RD066', message = 'card_not_found';
  end if;

  if target.closed_at is not null then
    raise exception using errcode = 'RD067', message = 'card_closed';
  end if;

  perform public.check_rate('answers');

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('chat_poll_vote:' || target.id::text || ':' || caller::text, 0));

  delete from public.chat_poll_votes v
   where v.choice_id = vote_in_chat_poll.choice_id
     and v.user_id = caller;

  if found then
    return false;
  end if;

  if not target.many then
    delete from public.chat_poll_votes v
     where v.poll_id = target.id
       and v.user_id = caller;
  end if;

  insert into public.chat_poll_votes (choice_id, poll_id, event_id, group_id, user_id)
  values (vote_in_chat_poll.choice_id, target.id, target.event_id, target.group_id, caller);

  return true;
end;
$$;

comment on function public.vote_in_chat_poll(uuid) is
  'Toggles the caller''s vote on a choice of an open poll and returns whether they now pick it; in a one-pick poll a new pick moves their vote. Sends nothing. Errors: RD001 not_signed_in, RD066 card_not_found, RD067 card_closed, RD047 too_many_writes.';

revoke all on function public.vote_in_chat_poll(uuid) from public, anon, authenticated;
grant execute on function public.vote_in_chat_poll(uuid) to authenticated;


-- close_chat_poll ---------------------------------------------------------------------------

create function public.close_chat_poll(poll_id uuid)
returns public.chat_polls
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Closes the caller's own poll and returns it: it takes no more votes.
-- Closing one already closed returns it unchanged. Sends nothing; the phone
-- words the result from the votes.
-- Errors, checked in this order:
--   RD001 not_signed_in   no signed-in caller
--   RD066 card_not_found  there is no such poll, or the caller can't read
--                         its chat
--   RD068 not_asker       someone else asked it
-- Runs as its owner; one write.
declare
  caller constant uuid := auth.uid();
  target public.chat_polls;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select p.*
    into target
    from public.chat_polls p
   where p.id = close_chat_poll.poll_id
     for update;

  if not found
     or not (case when target.group_id is not null
                  then public.is_group_member(target.group_id)
                  else public.can_see_event(target.event_id) end)
  then
    raise exception using errcode = 'RD066', message = 'card_not_found';
  end if;

  if target.asker_id <> caller then
    raise exception using errcode = 'RD068', message = 'not_asker';
  end if;

  if target.closed_at is null then
    update public.chat_polls p
       set closed_at = pg_catalog.now()
     where p.id = target.id
    returning p.* into target;
  end if;

  return target;
end;
$$;

comment on function public.close_chat_poll(uuid) is
  'Closes the caller''s own poll, which then takes no more votes, and returns it. Already closed: unchanged. Errors: RD001 not_signed_in, RD066 card_not_found, RD068 not_asker.';

revoke all on function public.close_chat_poll(uuid) from public, anon, authenticated;
grant execute on function public.close_chat_poll(uuid) to authenticated;


-- The event chat's functions learn its poll line --------------------------------------------

-- A poll line has no user; its writer is the poll's asker.
CREATE OR REPLACE FUNCTION public.react_to_message(message_id uuid, reaction text)
returns public.message_reactions
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Puts the caller's reaction on a text message, or a poll's line (chat-2),
-- they can read, or swaps the one they had, and returns the row. On a new
-- reaction to someone else's message (a poll's: its asker's), tells its
-- writer (chat_reaction, through notify_people): not when they muted the
-- chat, never across a block either way, and only the first time this
-- person reacts to this message, so taking a reaction back and giving it
-- again pushes nothing more. A swap tells nobody.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD027 message_not_found   there is no such message, the caller doesn't
--                             reach its event, or its writer is someone the
--                             caller blocked (the same error, so nothing is
--                             revealed)
--   RD064 not_reactable       the message is a grey system line other than
--                             a poll's
--   RD015 event_cancelled     the event is cancelled
--   RD047 too_many_writes     the caller has made rate_reactions_max_count
--                             reactions in the last rate_window_minutes
--   23514 check_violation     reaction isn't like, love, dislike, haha, wow
--                             or question
--   23502 not_null_violation  no reaction
-- It takes the event's status lock in shared mode, as send_message does, so
-- a reaction during a cancel either lands first (and goes with the
-- messages) or waits and is refused. Runs as its owner, because the phone
-- has no grant to write message_reactions or notifications; it checks the
-- caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target public.event_messages;
  writer uuid;
  event_status text;
  saved public.message_reactions;
  is_new boolean;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select m.*
    into target
    from public.event_messages m
   where m.id = react_to_message.message_id;

  writer := coalesce(
    target.user_id,
    (select p.asker_id from public.chat_polls p where p.event_message_id = target.id));

  if target.id is null
     or not public.can_see_event(target.event_id)
     or exists (
       select 1
         from public.blocks b
        where b.blocker_id = caller
          and b.blocked_id = writer)
  then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  if target.kind <> 'text'
     and not (target.kind = 'system' and coalesce(target.data ->> 'line', '') = 'poll')
  then
    raise exception using errcode = 'RD064', message = 'not_reactable';
  end if;

  perform pg_catalog.pg_advisory_xact_lock_shared(
    pg_catalog.hashtextextended('event_status:' || target.event_id::text, 0));

  select e.status
    into event_status
    from public.events e
   where e.id = target.event_id;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  -- Deleted while this waited for the lock.
  perform 1 from public.event_messages m where m.id = target.id;
  if not found then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  perform public.check_rate('reactions');

  insert into public.message_reactions as r (message_id, event_id, user_id, reaction)
  values (target.id, target.event_id, caller, react_to_message.reaction)
  on conflict on constraint message_reactions_pkey do update
    set reaction = excluded.reaction,
        created_at = pg_catalog.now()
  returning (r.xmax = 0) into is_new;

  select r.*
    into saved
    from public.message_reactions r
   where r.message_id = target.id
     and r.user_id = caller;

  if is_new
     and writer is not null
     and writer <> caller
     and not exists (
       select 1
         from public.notifications n
        where n.user_id = writer
          and n.kind = 'chat_reaction'
          and n.actor_id = caller
          and n.event_id = target.event_id
          and (n.data ->> 'message_id') = target.id::text)
  then
    perform public.notify_people(
      array[writer], 'chat_reaction', target.event_id, caller,
      pg_catalog.jsonb_build_object('message_id', target.id, 'reaction', saved.reaction));
  end if;

  return saved;
end;
$$;

comment on function public.react_to_message(uuid, text) is
  'Puts the caller''s reaction (like, love, dislike, haha, wow, question) on a text message or a poll''s line they can read, or swaps the one they had, and returns the row. A new reaction to someone else''s message pushes to its writer (a poll''s asker) once (chat_reaction): not when they muted the chat, never across a block. No bell row. Errors: RD001 not_signed_in, RD027 message_not_found, RD064 not_reactable, RD015 event_cancelled, RD047 too_many_writes, 23514 an unknown reaction, 23502 no reaction.';

CREATE OR REPLACE FUNCTION public.delete_message(message_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Deletes the caller's own text message, or the line of a poll they asked
-- (chat-2), with the poll. A report of it keeps its copy, with message_id
-- null; a push still waiting for it is never sent.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD027 message_not_found there is no such message, or the caller isn't
--                           an active member of its event's group. A second
--                           delete of the same message gets this too
--   RD028 not_your_message  the message is someone else's, or a system line
--                           other than their own poll's
-- Runs as its owner, because the phone has no grant to delete. One write.
declare
  caller constant uuid := auth.uid();
  target record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select m.event_id,
         coalesce(m.user_id,
                  (select p.asker_id from public.chat_polls p where p.event_message_id = m.id))
           as writer
    into target
    from public.event_messages m
   where m.id = delete_message.message_id;

  if not found or not public.can_see_event(target.event_id) then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  if target.writer is distinct from caller then
    raise exception using errcode = 'RD028', message = 'not_your_message';
  end if;

  delete from public.event_messages m
   where m.id = delete_message.message_id;
end;
$function$;

comment on function public.delete_message(uuid) is
  'Deletes the caller''s own message in an event''s chat, or the line of a poll they asked, with the poll. Errors: RD001 not_signed_in, RD027 message_not_found, RD028 not_your_message.';

CREATE OR REPLACE FUNCTION public.report_message(message_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Writes a report with the sender (for a poll's line, chat-2: its asker) as
-- reported_user_id, the message's id and a copy of its text (a poll's: its
-- question), and returns the report's id. Reporting the same message again
-- returns the first report's id and writes nothing. The sender isn't told.
-- The reporter reads the report's message_id, so the phone hides the
-- message for them; nobody else's view changes.
-- Errors, checked in this order:
--   RD001 not_signed_in      no signed-in caller
--   RD027 message_not_found  there is no such message, the caller isn't an
--                            active member of its event's group, or its
--                            sender is someone the caller blocked
--   RD029 not_reportable     the message is the caller's own, or a system
--                            line other than a poll's
--   RD047 too_many_writes    a message not yet reported, and the caller has
--                            made rate_reports_max_count reports in the last
--                            rate_window_minutes (check_rate, Sprint 14.5)
-- Runs as its owner, because the phone has no grant on message_id or
-- message_body; it checks the caller itself. One write, or none.
#variable_conflict use_column
declare
  caller constant uuid := auth.uid();
  target record;
  report_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select m.event_id, m.kind,
         coalesce(m.user_id, p.asker_id) as writer,
         case when m.kind = 'text' then m.body else p.question end as words,
         (m.kind = 'system' and p.id is not null) as is_poll
    into target
    from public.event_messages m
    left join public.chat_polls p on p.event_message_id = m.id
   where m.id = report_message.message_id;

  if not found
     or not public.can_see_event(target.event_id)
     or exists (
       select 1 from public.blocks b
        where b.blocker_id = caller
          and b.blocked_id = target.writer)
  then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  if (target.kind <> 'text' and not target.is_poll) or target.writer = caller then
    raise exception using errcode = 'RD029', message = 'not_reportable';
  end if;

  if not exists (
    select 1 from public.reports r
     where r.reporter_id = caller
       and r.message_id = report_message.message_id
  ) then
    perform public.check_rate('reports');
  end if;

  insert into public.reports as r (reporter_id, reported_user_id, message_id, message_body)
  values (caller, target.writer, report_message.message_id, target.words)
  on conflict (reporter_id, message_id) where message_id is not null do nothing
  returning r.id into report_id;

  if report_id is null then
    select r.id
      into report_id
      from public.reports r
     where r.reporter_id = caller
       and r.message_id = report_message.message_id;
  end if;

  return report_id;
end;
$function$;

comment on function public.report_message(uuid) is
  'Reports someone else''s message in an event''s chat, or a poll''s line (its asker): a report with the writer, the id and a copy of its words. A second report of the same message returns the first. Errors: RD001 not_signed_in, RD027 message_not_found, RD029 not_reportable, RD047 too_many_writes.';
