-- Chat piece 2 (chat-2), Part A, first of two: the crew chat.
--
-- New here:
--   group_messages            each group's one crew chat: text messages,
--                             grey system lines, and the cards (headcount,
--                             poll, and the event a headcount became; their
--                             tables are in the next migration). As
--                             event_messages, with group_id for event_id and
--                             reply_to_id from the start. Cleared
--                             crew_chat_keep_days (365) after it was sent
--   group_message_reactions   as message_reactions, for crew messages
--   group_chat_state          one row per person per crew chat: muted, and
--                             last_read_at
--   device_tokens.app_version the version of Rounds the phone runs, as it
--                             told register_device; null for a build before
--                             1.6.0
--   send_group_message, delete_group_message, report_group_message,
--   react_to_group_message, take_back_group_reaction,
--   set_group_chat_muted, mark_group_chat_read, group_chat_summary
--                             the event chat's functions, for the crew chat
--   clear_old_group_chats     the nightly clear (pg_cron)
--   push_message_texts        internal, for send-push: a message's words,
--                             from either chat
--   crew_message              a notification kind: one bell row per person
--                             per crew chat until they read it, merged as
--                             chat_message is, keyed by the group. Pushes
--                             stop when the crew chat or the whole group is
--                             muted; the bell row is still written
--   chat_reaction, chat_mention  now also for a crew message: no event,
--                             the group in group_id
--   register_device           takes the app version, optional, so the
--                             three-argument call of 1.5 phones still works
--   send_message              drops a mention of someone blocked either way
--                             with the sender (piece 1's /rls-audit)
--   reports.message_id        loses its foreign key, so it can name a crew
--                             message too; it still goes null when the
--                             message goes, now by a trigger on each chat
--   resolve_report            finds a crew message's group
--
-- Access: every new table has row-level security, and the phone may only
-- read it. group_messages: the group's active members (is_group_member, the
-- one membership helper), less the messages of anyone the reader blocked,
-- one way, as in an event chat. group_message_reactions: on a message the
-- reader can read, less the people the reader blocked. group_chat_state:
-- its owner, while an active member. Someone who left reads nothing; on
-- coming back they read it all again.
--
-- Live: group_messages and group_message_reactions join supabase_realtime
-- with the default replica identity. Realtime applies the select policy to
-- each insert and update, so a phone may filter them by group_id. A delete
-- reaches every subscriber with the primary key alone, and both keys are
-- a random id, so a delete says nothing of who or what: the phone reads
-- the chat again on one.
--
-- Limits the app also shows live in app_config: crew_chat_keep_days (365),
-- crew_pushes_min_app_version ("1.6.0": send-push sends crew, headcount and
-- poll pushes only to a phone at or above it). Messages are rate-limited as
-- the event chat's are (kind messages), reactions too (kind reactions).
--
-- Errors the server functions raise, all used before: RD001 not_signed_in,
-- RD006 not_a_member, RD027 message_not_found, RD028 not_your_message,
-- RD029 not_reportable, RD030 client_id_taken, RD047 too_many_writes,
-- RD062 bad_reply, RD063 bad_mentions, RD064 not_reactable. New codes start
-- in the next migration, at RD065.


-- Shared values ---------------------------------------------------------------

insert into public.app_config (key, value) values
  ('crew_chat_keep_days', '365'),
  ('crew_pushes_min_app_version', '"1.6.0"');


-- group_messages ----------------------------------------------------------------

create table public.group_messages (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups (id) on delete cascade,
  -- Null for a system line.
  user_id uuid references public.profiles (id) on delete cascade,
  kind text not null,
  body text not null default '',
  -- From the phone for a message or a card; the server's own otherwise.
  client_id uuid not null default gen_random_uuid(),
  reply_to_id uuid references public.group_messages (id) on delete set null,
  data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),

  constraint group_messages_kind_known
    check (kind in ('text', 'system', 'headcount', 'poll', 'event')),
  constraint group_messages_system_has_no_user check ((kind = 'system') = (user_id is null)),
  constraint group_messages_one_send unique (user_id, client_id),
  constraint group_messages_data_object check (jsonb_typeof(data) = 'object'),
  -- A text message follows event_messages' rules, character for character.
  constraint group_messages_body_trimmed
    check (kind <> 'text' or body ~ '^\S(.*\S)?$'),
  constraint group_messages_body_no_control
    check (kind <> 'text' or translate(body, E'\t\n\r', '') !~ '[[:cntrl:]]'),
  constraint group_messages_body_no_direction_override
    check (kind <> 'text' or body !~ '[‪-‮⁦-⁩]'),
  constraint group_messages_body_visible
    check (kind <> 'text' or body ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]'),
  -- A system line and a card have no words of their own: the phone words a
  -- line from data, and a card from its table.
  constraint group_messages_only_text_has_body check (kind = 'text' or body = ''),
  constraint group_messages_reply_is_text check (kind = 'text' or reply_to_id is null),
  constraint group_messages_reply_not_itself check (reply_to_id is distinct from id),
  constraint group_messages_text_data_known
    check (kind <> 'text'
           or ((data - 'reply_to' - 'mentions') = '{}'::jsonb
               and (not (data ? 'reply_to') or jsonb_typeof(data -> 'reply_to') = 'string')
               and (not (data ? 'mentions')
                    or (jsonb_typeof(data -> 'mentions') = 'array'
                        and jsonb_array_length(data -> 'mentions') between 1 and 20)))),
  constraint group_messages_event_card_has_event
    check (kind <> 'event' or jsonb_typeof(data -> 'event_id') = 'string')
);

comment on table public.group_messages is
  'Each group''s one crew chat (chat-2): text messages, which may answer another message (reply_to_id) and mention people (data.mentions); grey system lines; and cards: headcount, poll, and event (the event a headcount became). Read by the group''s active members, less the messages of anyone the reader blocked. Written only by send_group_message, delete_group_message, ask_headcount, start_chat_poll, headcount_to_event and clear_old_group_chats. In Realtime.';
comment on column public.group_messages.user_id is
  'Who sent it, or whose card it is. Null for a system line.';
comment on column public.group_messages.kind is
  'text, system, headcount, poll or event.';
comment on column public.group_messages.body is
  'A text message''s words, trimmed, at most chat_message_max_length characters. Empty for a system line or a card.';
comment on column public.group_messages.client_id is
  'The phone''s own id for the send, so a retried send returns the first row and never posts twice. Unique per sender.';
comment on column public.group_messages.reply_to_id is
  'The message of the same chat (text, headcount or poll) this text message answers; null when it answers none, or when that one has gone (data.reply_to still holds its id).';
comment on column public.group_messages.data is
  'A text message''s: reply_to (the id, as text, of the message it answers, kept when that one goes) and mentions (the ids, as text, of the 1 to 20 people it mentions). A headcount card''s: headcount_id. A poll card''s: poll_id. An event card''s: event_id and headcount_id. A system line''s snapshot: line (headcount_event), actor_id, actor_name, title, event_id, headcount_id.';
comment on column public.group_messages.created_at is
  'When it was posted. After group_chat_state.last_read_at is new. Cleared crew_chat_keep_days after it.';

create index group_messages_group_id_created_at_idx
  on public.group_messages (group_id, created_at, id);
create index group_messages_user_id_idx on public.group_messages (user_id);
create index group_messages_created_at_idx on public.group_messages (created_at);
create index group_messages_reply_to_id_idx
  on public.group_messages (reply_to_id)
  where reply_to_id is not null;

create trigger group_messages_body_max_length
  before insert or update of body on public.group_messages
  for each row
  when (new.kind = 'text')
  execute function public.enforce_max_length('body', 'chat_message_max_length');


-- group_message_reactions ---------------------------------------------------------

create table public.group_message_reactions (
  -- Its own id, so a delete sent by Realtime names nothing else.
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null references public.group_messages (id) on delete cascade,
  -- The message's group, copied, for the Realtime filter and the policy.
  group_id uuid not null references public.groups (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  reaction text not null,
  created_at timestamptz not null default now(),

  constraint group_message_reactions_one_each unique (message_id, user_id),
  constraint group_message_reactions_reaction_known
    check (reaction in ('like', 'love', 'dislike', 'haha', 'wow', 'question'))
);

create index group_message_reactions_group_id_idx on public.group_message_reactions (group_id);
create index group_message_reactions_user_id_idx on public.group_message_reactions (user_id);

comment on table public.group_message_reactions is
  'One reaction per person per crew message (chat-2). Read by the people who can read the message, less the reactions of anyone the reader blocked. Written only by react_to_group_message and take_back_group_reaction; goes with its message and its person. In Realtime.';
comment on column public.group_message_reactions.id is
  'Its own id: the only thing Realtime sends of a deleted reaction.';
comment on column public.group_message_reactions.group_id is
  'The message''s group, copied from it, so a phone can listen to one crew chat''s reactions.';
comment on column public.group_message_reactions.reaction is
  'like, love, dislike, haha, wow or question: the Rounds reaction pack.';
comment on column public.group_message_reactions.created_at is
  'When the person reacted, or last swapped their reaction.';


-- group_chat_state ------------------------------------------------------------------

create table public.group_chat_state (
  group_id uuid not null references public.groups (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  muted boolean not null default false,
  last_read_at timestamptz,

  primary key (group_id, user_id)
);

create index group_chat_state_user_id_idx on public.group_chat_state (user_id);

comment on table public.group_chat_state is
  'One row per person per crew chat (chat-2), made the first time they mute it or read it: the bell, and where the New line starts. Read by its owner while an active member of the group. Written only by set_group_chat_muted and mark_group_chat_read.';
comment on column public.group_chat_state.muted is
  'The crew chat''s bell is off: its messages still reach the bell''s list, but are not pushed.';
comment on column public.group_chat_state.last_read_at is
  'When the person last read the crew chat. Messages after it are new, and the next one after it starts a new bell row. Null: never.';


-- Access rules ---------------------------------------------------------------------

alter table public.group_messages enable row level security;
alter table public.group_message_reactions enable row level security;
alter table public.group_chat_state enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back, then give back reading only. Every write goes through
-- a server function. The service role keeps Supabase's table privileges,
-- for send-push.
revoke all on table public.group_messages, public.group_message_reactions,
  public.group_chat_state
  from public, anon, authenticated;

grant select on table public.group_messages, public.group_message_reactions,
  public.group_chat_state
  to authenticated;

-- The block check reads blocks as the caller, whose own policy shows only
-- the blocks they made: it hides exactly the senders the reader blocked,
-- and the blocked person reads everything as before.
create policy "Members read their crew chat, less the people they blocked"
  on public.group_messages
  for select
  to authenticated
  using (
    public.is_group_member(group_id)
    and (
      user_id is null
      or not exists (
        select 1
          from public.blocks b
         where b.blocker_id = (select auth.uid())
           and b.blocked_id = group_messages.user_id)
    )
  );

-- The message check reads group_messages as the caller, so its policy
-- applies: a reaction shows only on a message the reader can read.
create policy "Members read crew reactions, less the people they blocked"
  on public.group_message_reactions
  for select
  to authenticated
  using (
    public.is_group_member(group_id)
    and exists (
      select 1
        from public.group_messages m
       where m.id = group_message_reactions.message_id)
    and not exists (
      select 1
        from public.blocks b
       where b.blocker_id = (select auth.uid())
         and b.blocked_id = group_message_reactions.user_id)
  );

create policy "People read their own crew chat state"
  on public.group_chat_state
  for select
  to authenticated
  using (
    user_id = (select auth.uid())
    and public.is_group_member(group_id)
  );

alter publication supabase_realtime add table public.group_messages;
alter publication supabase_realtime add table public.group_message_reactions;


-- reports: a crew message too -------------------------------------------------------

-- message_id names a message of either chat. The foreign key to
-- event_messages goes; a trigger on each chat nulls it when the message
-- goes, as the foreign key's set null did. message_body keeps the words.
alter table public.reports drop constraint reports_message_id_fkey;

create function public.reports_forget_messages()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- After a delete of event_messages or group_messages: every report of a
-- deleted message keeps its copy, with message_id null. Runs as its owner,
-- as the delete may come from a cascade the caller started.
begin
  update public.reports r
     set message_id = null
   where r.message_id in (select gone.id from gone);
  return null;
end;
$$;

comment on function public.reports_forget_messages() is
  'Trigger: after messages of either chat are deleted, sets reports.message_id to null for each, as a foreign key''s set null would. Internal.';

revoke all on function public.reports_forget_messages() from public, anon, authenticated;

create trigger event_messages_forget_reports
  after delete on public.event_messages
  referencing old table as gone
  for each statement
  execute function public.reports_forget_messages();

create trigger group_messages_forget_reports
  after delete on public.group_messages
  referencing old table as gone
  for each statement
  execute function public.reports_forget_messages();

-- reports_one_open_per_person (hardening) allows one open member report per
-- reporter and reported person, where message_id is null. A message report
-- whose message is deleted gets a null message_id too, so a second deleted
-- message from the same sender, reported by the same person, broke the
-- delete, a cancel or the clear with a unique violation. A message report
-- always has message_body; a member report never does. Only member reports
-- count now.
drop index public.reports_one_open_per_person;
create unique index reports_one_open_per_person
  on public.reports (reporter_id, reported_user_id)
  where message_id is null and message_body is null and resolved_at is null;

comment on column public.reports.message_id is
  'The reported chat message, of an event chat (event_messages) or a crew chat (group_messages), set by report_message or report_group_message. Goes null when the message is deleted; message_body keeps its words.';


-- resolve_report: a crew message's group --------------------------------------------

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
--                  A crew message's group (chat-2), when the reported
--                  person is still in it; else the reported person's active
--                  group, provided the reporter is or was a member of it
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

    -- A crew message (chat-2): the group of its crew chat.
    select gm.group_id into target_group_id
      from public.group_messages gm
      join public.memberships m
        on m.group_id = gm.group_id
       and m.user_id = report.reported_user_id
       and m.left_at is null
     where gm.id = report.message_id;

    if target_group_id is null then
      select m.group_id into target_group_id
        from public.memberships m
       where m.user_id = report.reported_user_id
         and m.left_at is null
         and exists (
           select 1 from public.memberships x
            where x.group_id = m.group_id
              and x.user_id = report.reporter_id);
    end if;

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


-- device_tokens: the app version ------------------------------------------------------

alter table public.device_tokens
  add column app_version text,
  add constraint device_tokens_app_version_sane
    check (app_version is null or app_version ~ '^[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}$');

comment on column public.device_tokens.app_version is
  'The version of Rounds on the phone (major.minor.patch), as it told register_device (chat-2). Null: a build before 1.6.0, which doesn''t send it. send-push sends crew, headcount and poll pushes only to a phone at or above crew_pushes_min_app_version.';

-- Dropped and made again, as the new argument changes its signature. The
-- phones out there call it by name with three arguments, which the default
-- keeps working.
drop function public.register_device(text, text, text);

create function public.register_device(
  device_token text,
  device_platform text,
  device_time_zone text,
  device_app_version text default null)
returns void
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Called whenever the app opens with pushes allowed. Saves the token for
-- the caller with the phone's platform and IANA zone, its app version
-- (chat-2; null from a build that doesn't send one, which is what a 1.5
-- phone's three-argument call saves), and the time. A token someone else
-- registered moves to the caller: a phone that changed hands, or two test
-- people on one phone, pushes only to whoever signed in last.
-- A token that is new, or moves to the caller, is counted (devices); the
-- caller re-registering their own token, as every app open does, isn't.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD002 no_profile       the caller has no profile row yet
--   23514 check_violation  the token is empty, has a space or is too long;
--                          the platform isn't ios or android; the zone isn't
--                          a zone name Postgres knows; the app version isn't
--                          major.minor.patch
--   RD047 too_many_writes  a new token, and the caller has added
--                          rate_devices_max_count in the last
--                          rate_window_minutes (check_rate, Sprint 14.5)
-- Runs as its owner, because the phone has no grant on device_tokens; it
-- writes only the caller's row. One write.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not exists (select 1 from public.profiles p where p.id = caller) then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  if device_time_zone is null
     or not exists (
       select 1 from pg_catalog.pg_timezone_names z where z.name = device_time_zone)
  then
    raise exception using
      errcode = 'check_violation',
      message = 'time_zone is not a known time zone name',
      table = 'device_tokens',
      column = 'time_zone',
      constraint = 'device_tokens_time_zone_known';
  end if;

  if not exists (
    select 1 from public.device_tokens d
     where d.token = device_token
       and d.user_id = caller
  ) then
    perform public.check_rate('devices');
  end if;

  insert into public.device_tokens as d (token, user_id, platform, time_zone, app_version, updated_at)
  values (device_token, caller, device_platform, device_time_zone, device_app_version, now())
  on conflict (token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        time_zone = excluded.time_zone,
        app_version = excluded.app_version,
        updated_at = excluded.updated_at;
end;
$$;

comment on function public.register_device(text, text, text, text) is
  'Saves the caller''s push token with the phone''s platform, IANA time zone and, from 1.6.0, its app version (optional: null for an older build). Errors: RD001 not_signed_in, RD002 no_profile, RD047 too_many_writes, 23514 a bad token, platform, zone or version.';

revoke all on function public.register_device(text, text, text, text) from public, anon, authenticated;
grant execute on function public.register_device(text, text, text, text) to authenticated;


-- notifications: crew_message ---------------------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known
    check (kind in ('event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge',
                    'santa_nudge', 'santa_drawn', 'reminder', 'poll_new', 'poll_nudge',
                    'poll_picked', 'birthday', 'chat_message', 'expense_new',
                    'balance_paid', 'balance_nudge', 'slot_removed', 'guest_answered',
                    'chat_reaction', 'chat_mention', 'crew_message'));

create index notifications_crew_rows_idx
  on public.notifications (user_id, group_id, created_at desc)
  where kind = 'crew_message';

-- A crew_message row's push list moves to sending as send-push claims it,
-- as a chat_message row's does.
drop trigger notifications_claim_chat_pushes on public.notifications;
create trigger notifications_claim_chat_pushes
  before update of pushed_at on public.notifications
  for each row
  when (old.pushed_at is null and new.pushed_at is not null
        and new.kind in ('chat_message', 'crew_message'))
  execute function public.claim_chat_pushes();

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
--   with no event and a group   target_group_id (balance_paid, balance_nudge,
--                               and the crew chat's kinds)
--   with neither                the oldest active group, by the recipient's
--                               joined_at, that they share with the actor
--                               (birthday); with no actor, their oldest group
-- data is the kind's own fields; the event's title, starts_at or starts_on
-- and time_zone and the actor's name are added from the rows as they are
-- now, so the bell reads the same later; a crew chat's rows (crew_message,
-- and chat_reaction and chat_mention with no event) add the group's name as
-- group_name. An event that doesn't exist writes nothing. Returns how many
-- rows it wrote or merged into; the insert wakes send-push (wake_send_push).
--
-- chat_message (data is {message_id, mentions?, card?}, with an event and
-- an actor, the sender) also skips anyone who has blocked the sender, and
-- merges into each recipient's open row for the event instead of
-- inserting: the newest chat_message row created after their
-- event_chat_state.last_read_at. The merge takes the snapshot again, makes
-- the sender the actor and the latest of sender_ids, counts the message
-- and moves created_at to now. A recipient whose chat isn't muted also gets
-- the message added to pending ({message_id, actor_name, card?}: card is
-- poll for a poll, chat-2), and the row's pushed_at set back to null so
-- send-push sends it; a muted one gets no pending and keeps pushed_at.
-- Muting the one-off or the guest row counts as muting the chat. Someone
-- in data.mentions who gets the chat_mention push (neither of the two
-- blocked the other) is treated as muted here, so the mention is their one
-- push for the message (chat-1). A merge that needs a push wakes send-push
-- itself, as an update doesn't fire wake_send_push. The caller holds
-- send_message's lock on the event's chat, so two messages never both
-- start a row for the same person.
--
-- crew_message (chat-2; data is {message_id, mentions?, card?}, with no
-- event, target_group_id the group and an actor, the sender) works as
-- chat_message does, for the group's crew chat: only the group's active
-- members, never anyone who has blocked the sender, merged into the open
-- crew_message row of that group (after group_chat_state.last_read_at).
-- Muted, so no pending and no push, when the person muted the crew chat
-- (group_chat_state.muted) or the whole group (memberships.muted), or gets
-- the chat_mention push instead. card is headcount or poll for a card. The
-- caller holds the crew chat's lock.
--
-- chat_reaction and chat_mention (data has message_id, with an actor, and
-- an event, or for a crew message no event and target_group_id) skip anyone
-- who blocked the actor or whom the actor blocked; chat_reaction also skips
-- anyone who muted the chat, the one-off or their guest row (a crew
-- message: the crew chat). Then they are written as any other kind. The
-- phone never reads them (the notifications read policy): they are pushes
-- only.
-- Only the database's owner runs it: the triggers and functions that tell.
declare
  event_group_id uuid;
  snapshot jsonb := '{}'::jsonb;
  written integer;
  chat_item jsonb;
  person record;
  open_row_id uuid;
  needs_wake boolean := false;
  crew_row constant boolean :=
    notify_people.event_id is null
    and notify_people.target_group_id is not null
    and notify_people.kind in ('crew_message', 'chat_reaction', 'chat_mention');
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

  if crew_row then
    select pg_catalog.jsonb_build_object('group_name', g.name)
      into snapshot
      from public.groups g
     where g.id = notify_people.target_group_id;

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

  if notify_people.kind in ('chat_message', 'crew_message') then
    if (notify_people.kind = 'chat_message' and notify_people.event_id is null)
       or (notify_people.kind = 'crew_message' and not crew_row)
       or notify_people.actor_id is null
       or (notify_people.data ->> 'message_id') is null
    then
      raise exception '% needs %, an actor and data.message_id', notify_people.kind,
        case when notify_people.kind = 'chat_message' then 'an event' else 'a group and no event' end;
    end if;

    chat_item := pg_catalog.jsonb_build_object(
      'message_id', notify_people.data -> 'message_id',
      'actor_name', snapshot -> 'actor_name')
      || case when notify_people.data ? 'card'
              then pg_catalog.jsonb_build_object('card', notify_people.data -> 'card')
              else '{}'::jsonb end;
    written := 0;

    for person in
      select r.person_id,
             (case when notify_people.kind = 'crew_message'
                   then coalesce(cs.muted, false) or coalesce(cm.muted, false)
                   else coalesce(s.muted, false)
                        or exists (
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
                             and mg.muted)
              end
               or (r.person_id::text in (
                     select pg_catalog.jsonb_array_elements_text(
                       coalesce(notify_people.data -> 'mentions', '[]'::jsonb)))
                   and not public.blocked_either_way(r.person_id, notify_people.actor_id)))
               as is_muted,
             case when notify_people.kind = 'crew_message'
                  then cm.group_id
                  else (select m.group_id
                          from public.memberships m
                         where m.group_id = event_group_id
                           and m.user_id = r.person_id
                           and m.left_at is null)
             end as person_group,
             case when notify_people.kind = 'crew_message'
                  then cs.last_read_at
                  else s.last_read_at
             end as read_at
        from (select distinct u.person_id
                from pg_catalog.unnest(notify_people.recipients) as u(person_id)) r
        left join public.event_chat_state s
          on s.event_id = notify_people.event_id
         and s.user_id = r.person_id
        left join public.memberships cm
          on notify_people.kind = 'crew_message'
         and cm.group_id = notify_people.target_group_id
         and cm.user_id = r.person_id
         and cm.left_at is null
        left join public.group_chat_state cs
          on notify_people.kind = 'crew_message'
         and cs.group_id = notify_people.target_group_id
         and cs.user_id = r.person_id
       where r.person_id is not null
         and r.person_id is distinct from notify_people.actor_id
         and case when notify_people.kind = 'crew_message'
                  then cm.user_id is not null
                  else r.person_id in (
                         select a.person
                           from public.event_audience(notify_people.event_id) as a(person))
             end
         and not exists (
           select 1
             from public.blocks b
            where b.blocker_id = r.person_id
              and b.blocked_id = notify_people.actor_id)
       order by r.person_id
    loop
      if notify_people.kind = 'crew_message' then
        select n.id
          into open_row_id
          from public.notifications n
         where n.user_id = person.person_id
           and n.kind = 'crew_message'
           and n.event_id is null
           and n.group_id = notify_people.target_group_id
           and n.created_at > coalesce(person.read_at, '-infinity'::timestamptz)
         order by n.created_at desc, n.id desc
         limit 1
           for update;
      else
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
      end if;

      if open_row_id is null then
        insert into public.notifications (user_id, kind, event_id, actor_id, data, group_id)
        values (
          person.person_id,
          notify_people.kind,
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

  if notify_people.kind in ('chat_reaction', 'chat_mention') then
    if (notify_people.event_id is null and not crew_row)
       or notify_people.actor_id is null
       or (notify_people.data ->> 'message_id') is null
    then
      raise exception '% needs an event or a group, an actor and data.message_id', notify_people.kind;
    end if;

    recipients := array(
      select distinct u.person
        from pg_catalog.unnest(notify_people.recipients) as u(person)
       where u.person is not null
         and not public.blocked_either_way(u.person, notify_people.actor_id)
         and (notify_people.kind <> 'chat_reaction'
              or not (
                exists (
                  select 1
                    from public.event_chat_state s
                   where s.event_id = notify_people.event_id
                     and s.user_id = u.person
                     and s.muted)
                or exists (
                  select 1
                    from public.group_chat_state cs
                   where crew_row
                     and cs.group_id = notify_people.target_group_id
                     and cs.user_id = u.person
                     and cs.muted)
                or exists (
                  select 1
                    from public.events me
                   where me.id = notify_people.event_id
                     and me.group_id is null
                     and me.creator_id = u.person
                     and me.host_muted)
                or exists (
                  select 1
                    from public.event_guests mg
                   where mg.event_id = notify_people.event_id
                     and mg.user_id = u.person
                     and mg.left_at is null
                     and mg.muted))));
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

comment on function public.notify_people(uuid[], text, uuid, uuid, jsonb, uuid) is
  'The one writer of notifications: a row per recipient, never the actor, in one group (group_id): the event''s; else target_group_id (balance_paid, balance_nudge, the crew chat''s kinds); else the oldest active group, by the recipient''s joined_at, that they share with the actor (birthday). Only recipients who are active members of that group. The event''s (or crew group''s) and actor''s snapshot is added to data. chat_message and crew_message also skip anyone who blocked the sender, and merge into the recipient''s open row for the chat (pending only when not muted, and not for someone it mentions, who gets chat_mention instead; crew_message is also muted by the group''s mute). chat_reaction and chat_mention skip a block either way; chat_reaction also skips a muted chat. Returns how many it wrote or merged. Internal: only the database''s owner runs it.';


-- send_message: no mention across a block -----------------------------------------------

CREATE OR REPLACE FUNCTION public.send_message(
  event_id uuid,
  client_id uuid,
  body text,
  reply_to_id uuid default null,
  mentions uuid[] default null)
returns public.event_messages
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Posts a text message, trimmed, and returns its row. Tells every person
-- the event reaches but the caller and anyone who has blocked them
-- (chat_message, through notify_people). Works on a scheduled event, an
-- event that is over, and a date poll still picking its day.
-- reply_to_id (chat-1): the text message of this chat it answers, which the
-- caller can read, or (chat-2) a poll's grey line. It is kept in
-- reply_to_id, and as text in data.reply_to.
-- mentions (chat-1): up to 20 people the event reaches, kept once each, in
-- the order given, as text in data.mentions. Each gets a chat_mention push,
-- even with the chat muted, in place of the chat_message one; never the
-- caller. Someone blocked either way with the caller is dropped from the
-- mentions, without an error, so nothing tells the sender of a block
-- (chat-2). Null or empty: no mentions.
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
--   RD062 bad_reply           reply_to_id isn't a text message or a poll's
--                             line of this chat the caller can read
--   RD063 bad_mentions        more than 20 mentions, an empty one, or
--                             someone the event doesn't reach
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
  mentions_max constant integer := 20;
  event_status text;
  posted public.event_messages;
  people uuid[];
  mentioned jsonb;
  message_data jsonb := '{}'::jsonb;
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

  if send_message.reply_to_id is not null then
    perform 1
      from public.event_messages o
     where o.id = send_message.reply_to_id
       and o.event_id = send_message.event_id
       and (o.kind = 'text'
            or (o.kind = 'system' and coalesce(o.data ->> 'line', '') = 'poll'))
       and not exists (
         select 1
           from public.blocks b
          where b.blocker_id = caller
            and b.blocked_id = o.user_id);

    if not found then
      raise exception using errcode = 'RD062', message = 'bad_reply';
    end if;

    message_data := message_data
      || pg_catalog.jsonb_build_object('reply_to', send_message.reply_to_id::text);
  end if;

  if coalesce(pg_catalog.cardinality(send_message.mentions), 0) > 0 then
    if pg_catalog.cardinality(send_message.mentions) > mentions_max
       or exists (
         select 1
           from pg_catalog.unnest(send_message.mentions) as u(person)
          where u.person is null
             or u.person not in (
                  select a.person
                    from public.event_audience(send_message.event_id) as a(person)))
    then
      raise exception using errcode = 'RD063', message = 'bad_mentions';
    end if;

    select pg_catalog.jsonb_agg(x.person::text order by x.place)
      into mentioned
      from (
        select u.person, min(u.place) as place
          from pg_catalog.unnest(send_message.mentions) with ordinality as u(person, place)
         where not public.blocked_either_way(u.person, caller)
         group by u.person
      ) x;

    if mentioned is not null then
      message_data := message_data || pg_catalog.jsonb_build_object('mentions', mentioned);
    end if;
  end if;

  perform public.check_rate('messages');

  insert into public.event_messages as m (event_id, user_id, kind, body, client_id, reply_to_id, data)
  values (
    send_message.event_id,
    caller,
    'text',
    pg_catalog.regexp_replace(coalesce(send_message.body, ''), '^\s+|\s+$', '', 'g'),
    send_message.client_id,
    send_message.reply_to_id,
    message_data)
  returning m.* into posted;

  select pg_catalog.array_agg(a.person)
    into people
    from public.event_audience(send_message.event_id) as a(person);

  perform public.notify_people(
    people, 'chat_message', send_message.event_id, caller,
    pg_catalog.jsonb_build_object('message_id', posted.id)
    || case when mentioned is null then '{}'::jsonb
            else pg_catalog.jsonb_build_object('mentions', mentioned) end);

  if mentioned is not null then
    perform public.notify_people(
      array(select pg_catalog.jsonb_array_elements_text(mentioned)::uuid),
      'chat_mention', send_message.event_id, caller,
      pg_catalog.jsonb_build_object('message_id', posted.id));
  end if;

  return posted;
end;
$$;

comment on function public.send_message(uuid, uuid, text, uuid, uuid[]) is
  'Posts the caller''s text message, trimmed, in an event''s chat and returns its row; tells the group (chat_message). Optionally answers a text message of the same chat (reply_to_id, and data.reply_to) and mentions up to 20 people the event reaches (data.mentions), who get chat_mention in place of chat_message, even with the chat muted; a mention of someone blocked either way is dropped. A retry with the same client_id returns the first row and writes nothing. Errors: RD001 not_signed_in, RD007 event_not_found, RD030 client_id_taken, RD015 event_cancelled, RD062 bad_reply, RD063 bad_mentions, RD047 too_many_writes, 23514 a bad text, 23502 no client_id.';


-- send_group_message --------------------------------------------------------------------

create function public.send_group_message(
  group_id uuid,
  client_id uuid,
  body text,
  reply_to_id uuid default null,
  mentions uuid[] default null)
returns public.group_messages
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Posts a text message, trimmed, in the group's crew chat, and returns its
-- row. Tells every active member of the group but the caller and anyone
-- who has blocked them (crew_message, through notify_people).
-- reply_to_id: a text message or a card (headcount, poll) of this crew chat
-- that the caller can read. It is kept in reply_to_id, and as text in
-- data.reply_to.
-- mentions: up to 20 active members of the group, kept once each, in the
-- order given, as text in data.mentions. Each gets a chat_mention push, even
-- with the crew chat muted, in place of the crew_message one; never the
-- caller. Someone blocked either way with the caller is dropped, without an
-- error. Null or empty: no mentions.
-- A retry: when the caller already posted a message with this client_id in
-- this group, that row is returned, nothing is written and nobody is told
-- again.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD006 not_a_member        there is no such group, or the caller isn't
--                             an active member of it
--   RD030 client_id_taken     the caller used this client_id for another
--                             message
--   RD062 bad_reply           reply_to_id isn't a text message or a card of
--                             this crew chat the caller can read
--   RD063 bad_mentions        more than 20 mentions, an empty one, or
--                             someone who isn't an active member
--   RD047 too_many_writes     the caller has sent rate_messages_max_count
--                             messages in the last rate_window_minutes
--   23514 check_violation     the text, once trimmed, is empty, only spaces
--                             or invisible, has a control or text-direction
--                             character, or is longer than
--                             chat_message_max_length
--   23502 not_null_violation  no client_id
-- It takes the crew chat's lock, so two sends to one chat take turns (one
-- bell row per person, and a retry that finds the first). Runs as its owner,
-- because the phone has no grant on group_messages or notifications; it
-- checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  mentions_max constant integer := 20;
  posted public.group_messages;
  people uuid[];
  mentioned jsonb;
  message_data jsonb := '{}'::jsonb;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(send_group_message.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('group_chat:' || send_group_message.group_id::text, 0));

  select m.*
    into posted
    from public.group_messages m
   where m.user_id = caller
     and m.client_id = send_group_message.client_id;

  if found then
    if posted.group_id <> send_group_message.group_id or posted.kind <> 'text' then
      raise exception using errcode = 'RD030', message = 'client_id_taken';
    end if;
    return posted;
  end if;

  if send_group_message.reply_to_id is not null then
    perform 1
      from public.group_messages o
     where o.id = send_group_message.reply_to_id
       and o.group_id = send_group_message.group_id
       and o.kind in ('text', 'headcount', 'poll')
       and not exists (
         select 1
           from public.blocks b
          where b.blocker_id = caller
            and b.blocked_id = o.user_id);

    if not found then
      raise exception using errcode = 'RD062', message = 'bad_reply';
    end if;

    message_data := message_data
      || pg_catalog.jsonb_build_object('reply_to', send_group_message.reply_to_id::text);
  end if;

  if coalesce(pg_catalog.cardinality(send_group_message.mentions), 0) > 0 then
    if pg_catalog.cardinality(send_group_message.mentions) > mentions_max
       or exists (
         select 1
           from pg_catalog.unnest(send_group_message.mentions) as u(person)
          where u.person is null
             or not exists (
                  select 1
                    from public.memberships m
                   where m.group_id = send_group_message.group_id
                     and m.user_id = u.person
                     and m.left_at is null))
    then
      raise exception using errcode = 'RD063', message = 'bad_mentions';
    end if;

    select pg_catalog.jsonb_agg(x.person::text order by x.place)
      into mentioned
      from (
        select u.person, min(u.place) as place
          from pg_catalog.unnest(send_group_message.mentions) with ordinality as u(person, place)
         where not public.blocked_either_way(u.person, caller)
         group by u.person
      ) x;

    if mentioned is not null then
      message_data := message_data || pg_catalog.jsonb_build_object('mentions', mentioned);
    end if;
  end if;

  perform public.check_rate('messages');

  insert into public.group_messages as m (group_id, user_id, kind, body, client_id, reply_to_id, data)
  values (
    send_group_message.group_id,
    caller,
    'text',
    pg_catalog.regexp_replace(coalesce(send_group_message.body, ''), '^\s+|\s+$', '', 'g'),
    send_group_message.client_id,
    send_group_message.reply_to_id,
    message_data)
  returning m.* into posted;

  select pg_catalog.array_agg(m.user_id)
    into people
    from public.memberships m
   where m.group_id = send_group_message.group_id
     and m.left_at is null;

  perform public.notify_people(
    people, 'crew_message', null, caller,
    pg_catalog.jsonb_build_object('message_id', posted.id)
    || case when mentioned is null then '{}'::jsonb
            else pg_catalog.jsonb_build_object('mentions', mentioned) end,
    send_group_message.group_id);

  if mentioned is not null then
    perform public.notify_people(
      array(select pg_catalog.jsonb_array_elements_text(mentioned)::uuid),
      'chat_mention', null, caller,
      pg_catalog.jsonb_build_object('message_id', posted.id),
      send_group_message.group_id);
  end if;

  return posted;
end;
$$;

comment on function public.send_group_message(uuid, uuid, text, uuid, uuid[]) is
  'Posts the caller''s text message, trimmed, in the group''s crew chat and returns its row; tells the group (crew_message). Optionally answers a message or card of the same chat (reply_to_id, and data.reply_to) and mentions up to 20 of the group''s active members (data.mentions), who get chat_mention in place of crew_message, even with the chat muted; a mention of someone blocked either way is dropped. A retry with the same client_id returns the first row and writes nothing. Errors: RD001 not_signed_in, RD006 not_a_member, RD030 client_id_taken, RD062 bad_reply, RD063 bad_mentions, RD047 too_many_writes, 23514 a bad text, 23502 no client_id.';

revoke all on function public.send_group_message(uuid, uuid, text, uuid, uuid[]) from public, anon, authenticated;
grant execute on function public.send_group_message(uuid, uuid, text, uuid, uuid[]) to authenticated;


-- delete_group_message ------------------------------------------------------------------

create function public.delete_group_message(message_id uuid)
returns void
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Deletes the caller's own text message or card (a headcount or a poll they
-- asked), with its reactions and its card's answers or votes. An event made
-- from a headcount stays. A report of it keeps its copy, with message_id
-- null; a push still waiting for it is never sent.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD027 message_not_found there is no such message, or the caller isn't
--                           an active member of its group. A second delete
--                           of the same message gets this too
--   RD028 not_your_message  the message is someone else's, a system line or
--                           an event card
-- Runs as its owner, because the phone has no grant to delete. One delete.
declare
  caller constant uuid := auth.uid();
  target record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select m.user_id, m.kind, m.group_id
    into target
    from public.group_messages m
   where m.id = delete_group_message.message_id;

  if not found or not public.is_group_member(target.group_id) then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  if target.user_id is distinct from caller
     or target.kind not in ('text', 'headcount', 'poll')
  then
    raise exception using errcode = 'RD028', message = 'not_your_message';
  end if;

  delete from public.group_messages m
   where m.id = delete_group_message.message_id;
end;
$$;

comment on function public.delete_group_message(uuid) is
  'Deletes the caller''s own crew message or card (headcount, poll), with what hangs on it; an event made from a headcount stays. Errors: RD001 not_signed_in, RD027 message_not_found, RD028 not_your_message.';

revoke all on function public.delete_group_message(uuid) from public, anon, authenticated;
grant execute on function public.delete_group_message(uuid) to authenticated;


-- push_message_texts ----------------------------------------------------------------------

create function public.push_message_texts(message_ids uuid[])
returns table (id uuid, body text)
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  -- The words send-push puts in a chat push, for each of message_ids still
  -- there: a text message's body, of either chat. The next migration adds a
  -- card's question.
  select m.id, m.body
    from public.event_messages m
   where m.id = any (push_message_texts.message_ids)
     and m.kind = 'text'
  union all
  select m.id, m.body
    from public.group_messages m
   where m.id = any (push_message_texts.message_ids)
     and m.kind = 'text';
$$;

comment on function public.push_message_texts(uuid[]) is
  'For send-push, as the service role: the words of each of message_ids still there, from either chat. Nobody may call it from the app.';

revoke all on function public.push_message_texts(uuid[]) from public, anon, authenticated;
grant execute on function public.push_message_texts(uuid[]) to service_role;


-- report_group_message --------------------------------------------------------------------

create function public.report_group_message(message_id uuid)
returns uuid
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Writes a report with the sender as reported_user_id, the message's id and
-- a copy of its words (a card's: its question), and returns the report's
-- id. Reporting the same message again returns the first report's id and
-- writes nothing. The sender isn't told. The reporter reads the report's
-- message_id, so the phone hides the message for them.
-- Errors, checked in this order:
--   RD001 not_signed_in      no signed-in caller
--   RD027 message_not_found  there is no such message, the caller isn't an
--                            active member of its group, or its sender is
--                            someone the caller blocked
--   RD029 not_reportable     the message is the caller's own, a system line
--                            or an event card
--   RD047 too_many_writes    a message not yet reported, and the caller has
--                            made rate_reports_max_count reports in the last
--                            rate_window_minutes
-- Runs as its owner, because the phone has no grant on message_id or
-- message_body; it checks the caller itself. One write, or none.
#variable_conflict use_column
declare
  caller constant uuid := auth.uid();
  target record;
  words text;
  report_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select m.id, m.user_id, m.kind, m.body, m.group_id
    into target
    from public.group_messages m
   where m.id = report_group_message.message_id;

  if not found
     or not public.is_group_member(target.group_id)
     or exists (
       select 1 from public.blocks b
        where b.blocker_id = caller
          and b.blocked_id = target.user_id)
  then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  if target.kind not in ('text', 'headcount', 'poll') or target.user_id = caller then
    raise exception using errcode = 'RD029', message = 'not_reportable';
  end if;

  select t.body
    into words
    from public.push_message_texts(array[target.id]) t;

  if not exists (
    select 1 from public.reports r
     where r.reporter_id = caller
       and r.message_id = report_group_message.message_id
  ) then
    perform public.check_rate('reports');
  end if;

  insert into public.reports as r (reporter_id, reported_user_id, message_id, message_body)
  values (caller, target.user_id, report_group_message.message_id, coalesce(words, target.body))
  on conflict (reporter_id, message_id) where message_id is not null do nothing
  returning r.id into report_id;

  if report_id is null then
    select r.id
      into report_id
      from public.reports r
     where r.reporter_id = caller
       and r.message_id = report_group_message.message_id;
  end if;

  return report_id;
end;
$$;

comment on function public.report_group_message(uuid) is
  'Reports someone else''s crew message or card: a report with its sender, its id and a copy of its words (a card''s question). A second report of the same message returns the first. Errors: RD001 not_signed_in, RD027 message_not_found, RD029 not_reportable, RD047 too_many_writes.';

revoke all on function public.report_group_message(uuid) from public, anon, authenticated;
grant execute on function public.report_group_message(uuid) to authenticated;


-- react_to_group_message ------------------------------------------------------------------

create function public.react_to_group_message(message_id uuid, reaction text)
returns public.group_message_reactions
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Puts the caller's reaction on a crew message or card they can read, or
-- swaps the one they had, and returns the row. On a new reaction to someone
-- else's message, tells its writer (chat_reaction, through notify_people,
-- with no event and the group): not when they muted the crew chat, never
-- across a block either way, and only the first time this person reacts to
-- this message. A swap tells nobody.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD027 message_not_found   there is no such message, the caller isn't an
--                             active member of its group, or its writer is
--                             someone the caller blocked
--   RD064 not_reactable       the message is a grey system line
--   RD047 too_many_writes     the caller has made rate_reactions_max_count
--                             reactions in the last rate_window_minutes
--   23514 check_violation     reaction isn't like, love, dislike, haha, wow
--                             or question
--   23502 not_null_violation  no reaction
-- Runs as its owner, because the phone has no grant to write
-- group_message_reactions or notifications; it checks the caller itself.
-- All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  target public.group_messages;
  saved public.group_message_reactions;
  is_new boolean;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select m.*
    into target
    from public.group_messages m
   where m.id = react_to_group_message.message_id
     for key share;

  if not found
     or not public.is_group_member(target.group_id)
     or exists (
       select 1
         from public.blocks b
        where b.blocker_id = caller
          and b.blocked_id = target.user_id)
  then
    raise exception using errcode = 'RD027', message = 'message_not_found';
  end if;

  if target.kind = 'system' then
    raise exception using errcode = 'RD064', message = 'not_reactable';
  end if;

  perform public.check_rate('reactions');

  insert into public.group_message_reactions as r (message_id, group_id, user_id, reaction)
  values (target.id, target.group_id, caller, react_to_group_message.reaction)
  on conflict on constraint group_message_reactions_one_each do update
    set reaction = excluded.reaction,
        created_at = pg_catalog.now()
  returning (r.xmax = 0) into is_new;

  select r.*
    into saved
    from public.group_message_reactions r
   where r.message_id = target.id
     and r.user_id = caller;

  if is_new
     and target.user_id <> caller
     and not exists (
       select 1
         from public.notifications n
        where n.user_id = target.user_id
          and n.kind = 'chat_reaction'
          and n.actor_id = caller
          and n.event_id is null
          and (n.data ->> 'message_id') = target.id::text)
  then
    perform public.notify_people(
      array[target.user_id], 'chat_reaction', null, caller,
      pg_catalog.jsonb_build_object('message_id', target.id, 'reaction', saved.reaction),
      target.group_id);
  end if;

  return saved;
end;
$$;

comment on function public.react_to_group_message(uuid, text) is
  'Puts the caller''s reaction (like, love, dislike, haha, wow, question) on a crew message or card they can read, or swaps the one they had, and returns the row. A new reaction to someone else''s message pushes to its writer once (chat_reaction): not when they muted the crew chat, never across a block. No bell row. Errors: RD001 not_signed_in, RD027 message_not_found, RD064 not_reactable, RD047 too_many_writes, 23514 an unknown reaction, 23502 no reaction.';

revoke all on function public.react_to_group_message(uuid, text) from public, anon, authenticated;
grant execute on function public.react_to_group_message(uuid, text) to authenticated;


-- take_back_group_reaction ----------------------------------------------------------------

create function public.take_back_group_reaction(message_id uuid)
returns void
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Takes the caller's reaction off a crew message. Succeeds, doing nothing,
-- when they have none there. Sends nothing; a chat_reaction push for it
-- that send-push hasn't claimed yet is dropped.
-- Errors:
--   RD001 not_signed_in  no signed-in caller
-- Runs as its owner, because the phone has no grant to write
-- group_message_reactions or notifications; it writes only the caller's
-- rows.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  delete from public.group_message_reactions r
   where r.message_id = take_back_group_reaction.message_id
     and r.user_id = caller;

  delete from public.notifications n
   where n.kind = 'chat_reaction'
     and n.actor_id = caller
     and n.event_id is null
     and n.pushed_at is null
     and (n.data ->> 'message_id') = take_back_group_reaction.message_id::text;
end;
$$;

comment on function public.take_back_group_reaction(uuid) is
  'Takes the caller''s reaction off a crew message; nothing to take back is fine. Sends nothing, and drops a chat_reaction push for it not yet sent. Errors: RD001 not_signed_in.';

revoke all on function public.take_back_group_reaction(uuid) from public, anon, authenticated;
grant execute on function public.take_back_group_reaction(uuid) to authenticated;


-- set_group_chat_muted ----------------------------------------------------------------------

create function public.set_group_chat_muted(group_id uuid, muted boolean)
returns boolean
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Turns the caller's pushes for the group's crew chat off (true) or on
-- (false), and returns the value saved. Setting the value it already has
-- succeeds. The bell's list still gets the crew chat's row either way.
-- Muting the whole group (set_group_muted) is separate, and also stops them.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   23502 not_null_violation  muted is null
--   RD006 not_a_member        there is no such group, or the caller isn't an
--                             active member of it
-- Runs as its owner, because the phone has no grant to write
-- group_chat_state; it writes only the caller's row. One write.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if set_group_chat_muted.muted is null then
    raise exception using
      errcode = 'not_null_violation',
      message = 'muted must be true or false',
      column = 'muted';
  end if;

  if not public.is_group_member(set_group_chat_muted.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  insert into public.group_chat_state as s (group_id, user_id, muted)
  values (set_group_chat_muted.group_id, caller, set_group_chat_muted.muted)
  on conflict on constraint group_chat_state_pkey do update
    set muted = excluded.muted;

  return set_group_chat_muted.muted;
end;
$$;

comment on function public.set_group_chat_muted(uuid, boolean) is
  'Turns the caller''s crew chat pushes for a group off (true) or on (false); the bell row is still written. Returns the value saved. Errors: RD001 not_signed_in, 23502 muted is null, RD006 not_a_member.';

revoke all on function public.set_group_chat_muted(uuid, boolean) from public, anon, authenticated;
grant execute on function public.set_group_chat_muted(uuid, boolean) to authenticated;


-- mark_group_chat_read ------------------------------------------------------------------------

create function public.mark_group_chat_read(group_id uuid)
returns timestamptz
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Sets the caller's last_read_at for the group's crew chat to now and
-- returns the value it had before (null the first time), so the screen
-- that is opening still draws the New line there. The next message after
-- now starts a new bell row. Two at once take turns on the row.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   there is no such group, or the caller isn't an
--                        active member of it
-- Runs as its owner, because the phone has no grant to write
-- group_chat_state; it writes only the caller's row. One write.
declare
  caller constant uuid := auth.uid();
  previous timestamptz;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(mark_group_chat_read.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  insert into public.group_chat_state as s (group_id, user_id)
  values (mark_group_chat_read.group_id, caller)
  on conflict on constraint group_chat_state_pkey do nothing;

  select s.last_read_at
    into previous
    from public.group_chat_state s
   where s.group_id = mark_group_chat_read.group_id
     and s.user_id = caller
     for no key update;

  update public.group_chat_state s
     set last_read_at = pg_catalog.now()
   where s.group_id = mark_group_chat_read.group_id
     and s.user_id = caller;

  return previous;
end;
$$;

comment on function public.mark_group_chat_read(uuid) is
  'Marks the group''s crew chat read for the caller now, and returns when they last read it before (null the first time). Errors: RD001 not_signed_in, RD006 not_a_member.';

revoke all on function public.mark_group_chat_read(uuid) from public, anon, authenticated;
grant execute on function public.mark_group_chat_read(uuid) to authenticated;


-- group_chat_summary ----------------------------------------------------------------------------

create function public.group_chat_summary(group_id uuid)
returns table (
  last_message_id uuid,
  last_message_kind text,
  last_message_user_id uuid,
  last_message_body text,
  last_message_data jsonb,
  last_message_at timestamptz,
  unread_count integer,
  chat_muted boolean,
  chat_read_at timestamptz)
language plpgsql
stable
set search_path = pg_catalog, pg_temp
as $$
-- One row for the group's crew chat, the same shape as chat_summary:
--   last_message_*  the newest message the caller can see: not from someone
--                   they blocked, and not one they reported. All null when
--                   there is none ("Say hi")
--   unread_count    the messages after their last_read_at (all of them if
--                   they never read it) that they can see, not counting
--                   their own, nor a system line for something they did
--   chat_muted      their crew chat bell (false with no row). Muting the
--                   whole group is memberships.muted, read apart
--   chat_read_at    their last_read_at (null with no row)
-- Errors:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   there is no such group, or the caller isn't an
--                        active member of it
-- Runs as the caller, so it reads through the same access rules as a
-- direct read: blocks and membership hide exactly what they hide there.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(group_chat_summary.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  with state as (
    select s.muted, s.last_read_at
      from public.group_chat_state s
     where s.group_id = group_chat_summary.group_id
       and s.user_id = caller
  ),
  shown as (
    select m.id, m.kind, m.user_id, m.body, m.data, m.created_at
      from public.group_messages m
     where m.group_id = group_chat_summary.group_id
       and not exists (
         select 1 from public.reports r
          where r.reporter_id = caller
            and r.message_id = m.id)
  ),
  latest as (
    select v.*
      from shown v
     order by v.created_at desc, v.id desc
     limit 1
  )
  select l.id, l.kind, l.user_id, l.body, l.data, l.created_at,
         (select pg_catalog.count(*)::integer
            from shown v
           where v.created_at > coalesce((select st.last_read_at from state st),
                                         '-infinity'::timestamptz)
             and v.user_id is distinct from caller
             and not (v.kind = 'system'
                      and coalesce(v.data ->> 'actor_id', '') = caller::text)),
         coalesce((select st.muted from state st), false),
         (select st.last_read_at from state st)
    from (select 1) as one
    left join latest l on true;
end;
$$;

comment on function public.group_chat_summary(uuid) is
  'The crew card''s line for the caller: the newest message they can see (all null when none), how many are unread, their crew chat bell and when they last read it. Errors: RD001 not_signed_in, RD006 not_a_member.';

revoke all on function public.group_chat_summary(uuid) from public, anon, authenticated;
grant execute on function public.group_chat_summary(uuid) to authenticated;


-- clear_old_group_chats -------------------------------------------------------------------------

create function public.clear_old_group_chats(at timestamptz default now())
returns integer
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- Deletes every crew message, of every kind, sent crew_chat_keep_days days
-- of 24 hours or more before at. Its reactions, its headcount or poll with
-- their answers and votes, go with it; an event made from a headcount
-- stays. reports keep their copy; their message_id goes null.
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  keep_days integer;
  cleared integer;
begin
  select (c.value #>> '{}')::integer
    into keep_days
    from public.app_config c
   where c.key = 'crew_chat_keep_days';

  if keep_days is null then
    raise exception 'app_config has no value for crew_chat_keep_days';
  end if;

  delete from public.group_messages m
   where m.created_at <= clear_old_group_chats.at
                         - pg_catalog.make_interval(hours => keep_days * 24);

  get diagnostics cleared = row_count;
  return cleared;
end;
$$;

comment on function public.clear_old_group_chats(timestamptz) is
  'Deletes every crew message sent crew_chat_keep_days or more days before at (now() by default), with what hangs on it; an event made from a headcount stays. Run nightly by pg_cron; nobody else may run it. Returns how many messages it deleted.';

revoke all on function public.clear_old_group_chats(timestamptz)
  from public, anon, authenticated, service_role;

-- pg_cron runs a job as the role that scheduled it, the database's owner
-- here. Nightly, at 03:41 UTC. cron.schedule with a job name replaces a job
-- of that name, so this can run again safely.
select cron.schedule(
  'clear_old_group_chats',
  '41 3 * * *',
  'select public.clear_old_group_chats()'
);


-- app_config's comment ----------------------------------------------------------------------------

comment on table public.app_config is
  'Shared values: the oldest supported app version per platform; poll_min_days and poll_max_days; display_name_max_length and group_name_max_length; event_title_max_length, place_name_max_length, address_max_length and event_note_max_length; repeat_every_max and plus_ones_max; secret_santa_min_people and secret_santa_budget_max_cents; wish_note_max_length, wish_links_max_count, wish_link_name_max_length and wish_link_url_max_length; invite_code_misses_max_count and invite_code_misses_window_minutes; invite_code_address_misses_max_count and invite_code_address_misses_window_minutes; invite_preview_misses_max_count, invite_preview_misses_all_max_count and invite_preview_misses_window_minutes; chat_message_max_length, chat_keep_days and chat_clear_lookback_days; crew_chat_keep_days and crew_pushes_min_app_version; expense_amount_max_cents, expense_note_max_length and pay_link_max_length; rate_messages_max_count, rate_reactions_max_count, rate_events_max_count, rate_expenses_max_count, rate_devices_max_count, rate_reports_max_count and rate_window_minutes; photo_folder_max_count; cron_runs_keep_days; circle_name_max_length; slot_label_max_length and slots_max_per_event; guest_name_max_length, guest_misses_max_count, guest_misses_window_minutes, guest_answers_max_count and guest_answers_window_minutes. Readable without signing in.';
