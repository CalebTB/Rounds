-- Raised limits piece 1 · Part A: the limits on the server
-- (docs/sprints/limits-search-plan.md, limits-1, Builds 1, 2 and 5). Caleb
-- approved the plan on Dec 25, 2026.
--
-- A free group keeps every limit it has today. A group with Rounds+ gets
-- more, and when its pass ends the limits go back:
--
--                    free (as before)        Rounds+
--   crew chat        cleared after 365 days  kept
--   reactions        the six                 any emoji
--   wishlist         10 links                30
--   chat poll        6 choices               12
--   Find a date      5 days                  10
--
-- One place for each limit: group_limit(group_id, limit_key) reads
-- app_config's limit_key, or its plus_<limit_key> while group_has_plus. No
-- group (a one-off event) is free. group_limits is the phone's read of them
-- all. The event chat's month is photos-2's.
--
-- A wishlist belongs to a person, not a group: it takes the best limit of
-- the groups its owner is in. Secret Santa's own wish lists keep
-- wish_links_max_count, 10, for everyone.
--
-- When a pass has ended (the plan's Builds 5):
--   - what is over a limit stays as it is and can't be added to: every
--     limit is checked only as something is added
--   - crew messages older than crew_chat_keep_days are locked: nobody reads
--     them or acts on them, and they open again the moment the group has
--     Rounds+ again
--   - they are deleted only once the group has been without Rounds+ for
--     crew_chat_lapse_days (60), and never before a grey line in the chat
--     has warned of it for crew_chat_warn_days (14)
-- A group that never had Rounds+ is cleared exactly as before: no lock, no
-- warning, no wait.
--
-- New app_config keys: plus_wish_links_max_count (30),
-- plus_poll_choices_max_count (12), plus_poll_max_days (10),
-- crew_chat_lapse_days (60), crew_chat_warn_days (14).
--
-- New server functions:
--   group_limit            one limit of one group
--   wishlist_limit         one person's most wishlist links
--   group_limits           a group's limits, as a member's phone reads them
--   is_emoji               whether a text is exactly one emoji
--   group_plus_until       when a group's last pass ends, or ended
--   crew_chat_locks_before the moment crew_chat_keep_days ago
--   crew_chat_locked       whether a group's old crew chat is locked
--   my_locked_crew_chats   the caller's groups whose is
--   crew_chat_clears_at    when a lapsed group's locked messages go
--   refuse_locked_crew_message  trigger: nothing is added to a locked one
-- Changed: react_to_message, react_to_group_message, start_chat_poll,
-- create_poll, enforce_poll_max_days, wishlist_place_item (now security
-- definer, as it reads its owner's groups' passes) and
-- clear_old_group_chats. The read policies of group_messages and chat_polls.
--
-- New error (the pass took RD094 to RD096, search has up to RD099, photos
-- RD100 to RD104):
--   RD105  plus_only  an emoji that isn't one of the six, in a chat whose
--                     group doesn't have Rounds+


-- app_config -----------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('plus_wish_links_max_count', '30'),
  ('plus_poll_choices_max_count', '12'),
  ('plus_poll_max_days', '10'),
  ('crew_chat_lapse_days', '60'),
  ('crew_chat_warn_days', '14');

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
      || '; plus_wish_links_max_count, plus_poll_choices_max_count and plus_poll_max_days (the same limits without plus_, for a group with Rounds+: group_limit picks), crew_chat_lapse_days (how many days after its pass ended a group''s crew messages older than crew_chat_keep_days are kept, locked) and crew_chat_warn_days (how many days before they go the crew chat says so).'
      || ending);
end;
$$;


-- Each limit, in one place ------------------------------------------------------------------

create function public.group_limit(group_id uuid, limit_key text)
returns integer
language plpgsql
stable
set search_path = pg_catalog, pg_temp
as $$
-- app_config's plus_<limit_key> while the group has Rounds+, else its
-- limit_key. A null group (a one-off event) is free. A key with no plus_
-- one is the same for everyone.
declare
  value integer;
begin
  if public.group_has_plus(group_limit.group_id) then
    select (c.value #>> '{}')::integer into value
      from public.app_config c
     where c.key = 'plus_' || group_limit.limit_key;
  end if;

  if value is null then
    select (c.value #>> '{}')::integer into value
      from public.app_config c
     where c.key = group_limit.limit_key;
  end if;

  if value is null then
    raise exception 'app_config has no value for %', group_limit.limit_key;
  end if;
  return value;
end;
$$;

comment on function public.group_limit(uuid, text) is
  'One limit of one group: app_config''s plus_<limit_key> while the group has Rounds+ (group_has_plus), else its limit_key. No group is free. The one place a limit Rounds+ raises is read (limits-1). Internal: the phone reads group_limits.';

revoke all on function public.group_limit(uuid, text) from public, anon, authenticated;

create function public.wishlist_limit(person_id uuid)
returns integer
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  select coalesce(
    (select max(public.group_limit(m.group_id, 'wish_links_max_count'))
       from public.memberships m
      where m.user_id = wishlist_limit.person_id
        and m.left_at is null),
    public.group_limit(null, 'wish_links_max_count'));
$$;

comment on function public.wishlist_limit(uuid) is
  'The most links one person''s wishlist takes: the best wish_links_max_count (group_limit) of the groups they are an active member of, since one list serves them all. In no group: the free one. Internal: called by wishlist_place_item and group_limits.';

revoke all on function public.wishlist_limit(uuid) from public, anon, authenticated;

create function public.is_emoji(value text)
returns boolean
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
-- Exactly one emoji as a keyboard sends it: a flag of two letters, a
-- keycap, or a picture with its skin tone, or several joined into one
-- (a family), or a flag spelled in tags (Scotland). The set is Unicode's
-- Extended_Pictographic, which holds places for emoji not yet drawn, so a
-- new phone's emoji needs no change here. Never a letter, a digit alone,
-- a space or two emoji.
  select coalesce(
    char_length(value) <= 24
    and value ~ (
      '^(?:[\U0001F1E6-\U0001F1FF]{2}'
      || '|[0-9#*]\uFE0F?\u20E3'
      || '|' || p.one || '(?:[\U000E0020-\U000E007E]{1,6}\U000E007F)?'
      || '|' || p.one || '(?:\u200D' || p.one || '){1,7}'
      || ')$'),
    false)
    from (select '[\u00A9\u00AE\u203C\u2049\u2122\u2139\u2194-\u2199\u21A9-\u21AA\u231A-\u231B\u2328\u23CF\u23E9-\u23F3\u23F8-\u23FA\u24C2\u25AA-\u25AB\u25B6\u25C0\u25FB-\u25FE\u2600-\u2604\u260E\u2611\u2614-\u2615\u2618\u261D\u2620\u2622-\u2623\u2626\u262A\u262E-\u262F\u2638-\u263A\u2640\u2642\u2648-\u2653\u265F-\u2660\u2663\u2665-\u2666\u2668\u267B\u267E-\u267F\u2692-\u2697\u2699\u269B-\u269C\u26A0-\u26A1\u26A7\u26AA-\u26AB\u26B0-\u26B1\u26BD-\u26BE\u26C4-\u26C5\u26C8\u26CE-\u26CF\u26D1\u26D3-\u26D4\u26E9-\u26EA\u26F0-\u26F5\u26F7-\u26FA\u26FD\u2702\u2705\u2708-\u270D\u270F\u2712\u2714\u2716\u271D\u2721\u2728\u2733-\u2734\u2744\u2747\u274C\u274E\u2753-\u2755\u2757\u2763-\u2764\u2795-\u2797\u27A1\u27B0\u27BF\u2934-\u2935\u2B05-\u2B07\u2B1B-\u2B1C\u2B50\u2B55\u3030\u303D\u3297\u3299\U0001F004\U0001F02C-\U0001F02F\U0001F094-\U0001F09F\U0001F0AF-\U0001F0B0\U0001F0C0\U0001F0CF-\U0001F0D0\U0001F0F6-\U0001F0FF\U0001F170-\U0001F171\U0001F17E-\U0001F17F\U0001F18E\U0001F191-\U0001F19A\U0001F1AE-\U0001F1E5\U0001F201-\U0001F20F\U0001F21A\U0001F22F\U0001F232-\U0001F23A\U0001F23C-\U0001F23F\U0001F249-\U0001F25F\U0001F266-\U0001F321\U0001F324-\U0001F393\U0001F396-\U0001F397\U0001F399-\U0001F39B\U0001F39E-\U0001F3F0\U0001F3F3-\U0001F3F5\U0001F3F7-\U0001F3FA\U0001F400-\U0001F4FD\U0001F4FF-\U0001F53D\U0001F549-\U0001F54E\U0001F550-\U0001F567\U0001F56F-\U0001F570\U0001F573-\U0001F57A\U0001F587\U0001F58A-\U0001F58D\U0001F590\U0001F595-\U0001F596\U0001F5A4-\U0001F5A5\U0001F5A8\U0001F5B1-\U0001F5B2\U0001F5BC\U0001F5C2-\U0001F5C4\U0001F5D1-\U0001F5D3\U0001F5DC-\U0001F5DE\U0001F5E1\U0001F5E3\U0001F5E8\U0001F5EF\U0001F5F3\U0001F5FA-\U0001F64F\U0001F680-\U0001F6C5\U0001F6CB-\U0001F6D2\U0001F6D5-\U0001F6E5\U0001F6E9\U0001F6EB-\U0001F6F0\U0001F6F3-\U0001F6FF\U0001F7DA-\U0001F7FF\U0001F80C-\U0001F80F\U0001F848-\U0001F84F\U0001F85A-\U0001F85F\U0001F888-\U0001F88F\U0001F8AE-\U0001F8AF\U0001F8BC-\U0001F8BF\U0001F8C2-\U0001F8CF\U0001F8D9-\U0001F8FF\U0001F90C-\U0001F93A\U0001F93C-\U0001F945\U0001F947-\U0001F9FF\U0001FA58-\U0001FA5F\U0001FA6E-\U0001FAFF\U0001FC00-\U0001FFFD]\uFE0F?[\U0001F3FB-\U0001F3FF]?\uFE0F?' as one) p;
$$;

comment on function public.is_emoji(text) is
  'Whether a text is exactly one emoji (limits-1): one picture with its skin tone, several joined into one, a flag or a keycap. False for null, words, a bare digit and two emoji. Used by the reactions'' check constraints and functions.';

revoke all on function public.is_emoji(text) from public, anon, authenticated;


-- When a pass ended, and what that does to the crew chat ----------------------------------------

create function public.group_plus_until(group_id uuid)
returns timestamptz
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
-- The latest end of the group's passes, by pass_is_on's rules: the end of
-- the paid period; or of Apple's grace days, cut short when the buyer left;
-- or the refund, if that came first. In the past for a lapsed group. Null
-- for a group that never had a pass that counts here (a test pass counts
-- only where the test switch is on).
  select max(least(
           coalesce(p.revoked_at, 'infinity'::timestamptz),
           case
             when p.grace_until is not null and m.user_id is not null
               then greatest(p.expires_at,
                             least(p.grace_until, coalesce(m.left_at, 'infinity'::timestamptz)))
             else p.expires_at
           end))
    from public.group_passes p
    left join public.memberships m
      on m.group_id = p.group_id
     and m.user_id = p.buyer_id
   where p.group_id = group_plus_until.group_id
     and (p.environment <> 'test'
          or exists (
            select 1
              from public.app_config c
             where c.key = 'plus_test_switch'
               and c.value #>> '{}' = 'true'));
$$;

comment on function public.group_plus_until(uuid) is
  'When the last of a group''s Rounds+ passes ends or ended, by the same rules as pass_is_on; null when it never had one. Says how long a group has been lapsed, never whether it has Rounds+: that is group_has_plus. Internal.';

revoke all on function public.group_plus_until(uuid) from public, anon, authenticated;

create function public.crew_chat_locks_before()
returns timestamptz
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  select now() - make_interval(hours => (c.value #>> '{}')::integer * 24)
    from public.app_config c
   where c.key = 'crew_chat_keep_days';
$$;

comment on function public.crew_chat_locks_before() is
  'crew_chat_keep_days days of 24 hours ago: a crew message sent at or before it is an old one, cleared in a free group, kept with Rounds+ and locked in a group whose pass has ended.';

revoke all on function public.crew_chat_locks_before() from public, anon, authenticated;
grant execute on function public.crew_chat_locks_before() to authenticated;

create function public.crew_chat_locked(group_id uuid)
returns boolean
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  select not public.group_has_plus(crew_chat_locked.group_id)
     and public.group_plus_until(crew_chat_locked.group_id) is not null;
$$;

comment on function public.crew_chat_locked(uuid) is
  'Whether a group''s old crew messages (sent at or before crew_chat_locks_before) are locked: it had Rounds+ and doesn''t now. False for a group that never had it, whose old messages are cleared as they always were. Internal.';

revoke all on function public.crew_chat_locked(uuid) from public, anon, authenticated;

create function public.my_locked_crew_chats()
returns uuid[]
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
  select coalesce(array_agg(m.group_id), '{}')
    from public.memberships m
   where m.user_id = auth.uid()
     and m.left_at is null
     and public.crew_chat_locked(m.group_id);
$$;

comment on function public.my_locked_crew_chats() is
  'The caller''s own groups whose old crew messages are locked (crew_chat_locked). For group_messages'' read policy, which asks it once for a whole read, not once a message. Signed out: none.';

revoke all on function public.my_locked_crew_chats() from public, anon, authenticated;
grant execute on function public.my_locked_crew_chats() to authenticated;

create function public.crew_chat_clears_at(group_id uuid, at timestamptz default now())
returns timestamptz
language plpgsql
stable
set search_path = pg_catalog, pg_temp
as $$
-- The moment a lapsed group's locked messages may be deleted, counted from
-- at: crew_chat_lapse_days after its pass ended, and crew_chat_warn_days
-- after the chat's warning, whichever is later. With no warning yet, as if
-- it were given at at, so it is always ahead of at.
-- Once the group has been lapsed for crew_chat_keep_days, every message
-- sent under the pass has had its warning, and what is left was sent in a
-- free group: no warning is needed again.
-- Null for a group with Rounds+ now, or that never had it.
declare
  ended constant timestamptz := public.group_plus_until(crew_chat_clears_at.group_id);
  keep interval;
  lapse interval;
  warn interval;
  warned timestamptz;
begin
  if ended is null or public.group_has_plus(crew_chat_clears_at.group_id) then
    return null;
  end if;

  keep := make_interval(hours => 24 * public.group_limit(null, 'crew_chat_keep_days'));
  lapse := make_interval(hours => 24 * public.group_limit(null, 'crew_chat_lapse_days'));
  warn := make_interval(hours => 24 * public.group_limit(null, 'crew_chat_warn_days'));

  if ended + keep <= crew_chat_clears_at.at then
    return ended + lapse;
  end if;

  select max(m.created_at)
    into warned
    from public.group_messages m
   where m.group_id = crew_chat_clears_at.group_id
     and m.kind = 'system'
     and m.data ->> 'line' = 'chat_clearing'
     and m.created_at >= ended;

  return greatest(ended + lapse, coalesce(warned, crew_chat_clears_at.at) + warn);
end;
$$;

comment on function public.crew_chat_clears_at(uuid, timestamptz) is
  'When a lapsed group''s crew messages older than crew_chat_keep_days are deleted: crew_chat_lapse_days after its pass ended, and never sooner than crew_chat_warn_days after the chat''s chat_clearing line of this lapse. Null for a group with Rounds+ or that never had it. Internal: called by clear_old_group_chats and group_limits.';

revoke all on function public.crew_chat_clears_at(uuid, timestamptz) from public, anon, authenticated;

-- The warning is a system line of its own: ids and names of nobody, just
-- the moment the locked messages go.
alter table public.group_messages
  add constraint group_messages_clearing_line_known check (
    kind <> 'system'
    or coalesce(data ->> 'line', '') <> 'chat_clearing'
    or (data - 'line' - 'clears_at' = '{}'::jsonb
        and coalesce(jsonb_typeof(data -> 'clears_at'), '') = 'string'));

-- Its column's comment lists every line; add this one.
do $$
declare
  words constant text := pg_catalog.col_description(
    'public.group_messages'::pg_catalog.regclass,
    (select a.attnum
       from pg_catalog.pg_attribute a
      where a.attrelid = 'public.group_messages'::pg_catalog.regclass
        and a.attname = 'data'));
begin
  if words is null then
    raise exception 'group_messages.data has no comment to add to';
  end if;
  execute pg_catalog.format(
    'comment on column public.group_messages.data is %L',
    pg_catalog.rtrim(words, '.')
      || '; or, before a lapsed group''s locked messages go (limits-1), line chat_clearing and clears_at, the moment they do.');
end;
$$;

-- pg_cron's nightly job, unchanged, calls it.
create or replace function public.clear_old_group_chats(at timestamptz default now())
returns integer
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- Whether a group has Rounds+ is always asked as of now.
-- Deletes crew messages, of every kind, sent crew_chat_keep_days days of 24
-- hours or more before at:
--   a group with Rounds+         none
--   one that never had it        all of them
--   one whose pass has ended     all of them, once crew_chat_clears_at has
--                                come; until then they are locked
-- Before that, it writes a lapsed group one grey line in its crew chat
-- (data.line chat_clearing, clears_at), crew_chat_warn_days before the
-- first message would go. Nobody is pushed.
-- A message's reactions, its headcount or poll with their answers and
-- votes, go with it; an event made from a headcount stays. reports keep
-- their copy; their message_id goes null.
-- Returns how many messages it deleted.
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  keep constant interval :=
    make_interval(hours => 24 * public.group_limit(null, 'crew_chat_keep_days'));
  lapse constant interval :=
    make_interval(hours => 24 * public.group_limit(null, 'crew_chat_lapse_days'));
  warn constant interval :=
    make_interval(hours => 24 * public.group_limit(null, 'crew_chat_warn_days'));
  cleared integer;
begin
  insert into public.group_messages (group_id, user_id, kind, data, created_at)
  select l.group_id,
         null,
         'system',
         jsonb_build_object(
           'line', 'chat_clearing',
           'clears_at', public.crew_chat_clears_at(l.group_id, clear_old_group_chats.at)),
         clear_old_group_chats.at
    from (
      select g.id as group_id, public.group_plus_until(g.id) as ended
        from public.groups g
       where exists (select 1 from public.group_passes p where p.group_id = g.id)
         and not public.group_has_plus(g.id)
    ) l
   where l.ended + lapse - warn <= clear_old_group_chats.at
     and l.ended + keep > clear_old_group_chats.at
     and not exists (
       select 1
         from public.group_messages w
        where w.group_id = l.group_id
          and w.kind = 'system'
          and w.data ->> 'line' = 'chat_clearing'
          and w.created_at >= l.ended)
     and exists (
       select 1
         from public.group_messages o
        where o.group_id = l.group_id
          and o.created_at <= clear_old_group_chats.at - keep + warn);

  delete from public.group_messages m
   where m.created_at <= clear_old_group_chats.at - keep
     and m.group_id in (
       select g.id
         from public.groups g
        where not public.group_has_plus(g.id)
          and coalesce(
                public.crew_chat_clears_at(g.id, clear_old_group_chats.at)
                  <= clear_old_group_chats.at,
                true));

  get diagnostics cleared = row_count;
  return cleared;
end;
$$;

comment on function public.clear_old_group_chats(timestamptz) is
  'Deletes the crew messages sent crew_chat_keep_days or more days before at (now() by default), with what hangs on them; an event made from a headcount stays. Skips a group with Rounds+. A group whose pass has ended keeps them, locked, until crew_chat_clears_at, and is warned first by a chat_clearing line (limits-1). Run nightly by pg_cron; nobody else may run it. Returns how many messages it deleted.';


-- Locked messages: nobody reads them, and nothing is added to them ------------------------------

-- Both subqueries run once for the whole read, and the second only when it
-- meets a message more than a year old.
alter policy "Members read their crew chat, less the people they blocked"
  on public.group_messages
  using (
    public.is_group_member(group_id)
    and (created_at > (select public.crew_chat_locks_before())
         or group_id <> all ((select public.my_locked_crew_chats())::uuid[]))
    and not exists (
      select 1
        from public.blocks b
       where b.blocker_id = (select auth.uid())
         and (b.blocked_id = group_messages.user_id
              or (group_messages.user_id is null
                  and b.blocked_id::text = group_messages.data ->> 'actor_id')))
  );

-- A crew chat's poll is read with its message, as a headcount is, so it
-- locks with it. Its choices and votes already follow the poll.
alter policy "People in the chat read its polls, less the people they blocked"
  on public.chat_polls
  using (
    case
      when group_id is not null then
        public.is_group_member(group_id)
        and exists (
          select 1
            from public.group_messages m
           where m.id = chat_polls.group_message_id)
      else event_id = any ((select public.my_event_ids())::uuid[])
    end
    and not exists (
      select 1
        from public.blocks b
       where b.blocker_id = (select auth.uid())
         and b.blocked_id = chat_polls.asker_id)
  );

create function public.refuse_locked_crew_message()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
-- Before a reaction, a reply, a headcount answer or a poll vote is written:
-- refuses it when the crew message it is for is locked, with the error the
-- calling function gives for a message the caller can't read:
--   RD027 message_not_found  a reaction
--   RD062 bad_reply          a reply
--   RD066 card_not_found     an answer or a vote
declare
  written constant jsonb := to_jsonb(new);
  target_id uuid;
begin
  target_id := case tg_table_name
    when 'group_message_reactions' then (written ->> 'message_id')::uuid
    when 'group_messages' then (written ->> 'reply_to_id')::uuid
    when 'headcount_answers' then (
      select h.message_id from public.headcounts h
       where h.id = (written ->> 'headcount_id')::uuid)
    when 'chat_poll_votes' then (
      select p.group_message_id from public.chat_polls p
       where p.id = (written ->> 'poll_id')::uuid)
  end;

  if exists (
    select 1
      from public.group_messages m
     where m.id = target_id
       and m.created_at <= public.crew_chat_locks_before()
       and public.crew_chat_locked(m.group_id))
  then
    case tg_table_name
      when 'group_message_reactions' then
        raise exception using errcode = 'RD027', message = 'message_not_found';
      when 'group_messages' then
        raise exception using errcode = 'RD062', message = 'bad_reply';
      else
        raise exception using errcode = 'RD066', message = 'card_not_found';
    end case;
  end if;
  return new;
end;
$$;

comment on function public.refuse_locked_crew_message() is
  'Trigger (limits-1): refuses a reaction, reply, headcount answer or poll vote on a crew message that is locked (crew_chat_locked), as one the caller can''t read. Internal.';

revoke all on function public.refuse_locked_crew_message() from public, anon, authenticated;

create trigger group_message_reactions_not_locked
  before insert on public.group_message_reactions
  for each row
  execute function public.refuse_locked_crew_message();

create trigger group_messages_reply_not_locked
  before insert on public.group_messages
  for each row
  when (new.reply_to_id is not null)
  execute function public.refuse_locked_crew_message();

create trigger headcount_answers_not_locked
  before insert on public.headcount_answers
  for each row
  execute function public.refuse_locked_crew_message();

create trigger chat_poll_votes_not_locked
  before insert on public.chat_poll_votes
  for each row
  when (new.group_id is not null)
  execute function public.refuse_locked_crew_message();


-- What the phone asks ------------------------------------------------------------------------

create function public.group_limits(group_id uuid)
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
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   no such group, or the caller isn't an active
--                        member of it
declare
  caller constant uuid := auth.uid();
  locks_before constant timestamptz := public.crew_chat_locks_before();
  has_plus boolean;
  locked_before timestamptz;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if not public.is_group_member(group_limits.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  has_plus := public.group_has_plus(group_limits.group_id);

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
                        then public.crew_chat_clears_at(group_limits.group_id) end));
end;
$$;

comment on function public.group_limits(uuid) is
  'A group''s limits right now, as a member''s phone reads them (limits-1): {has_plus, any_emoji, wish_links_max_count (the caller''s own wishlist, from all their groups), poll_choices_max_count, poll_max_days, with_plus {the same three with Rounds+}, crew_chat {keep_days (null: kept), locked_before, clears_at}}. The server checks each limit itself; this is for what the phone shows. Errors: RD001 not_signed_in, RD006 not_a_member.';

revoke all on function public.group_limits(uuid) from public, anon, authenticated;
grant execute on function public.group_limits(uuid) to authenticated;


-- Reactions: the six for everyone, any emoji with Rounds+ -------------------------------------------

alter table public.message_reactions
  drop constraint message_reactions_reaction_known,
  add constraint message_reactions_reaction_known check (
    reaction in ('like', 'love', 'dislike', 'haha', 'wow', 'question')
    or public.is_emoji(reaction));

alter table public.group_message_reactions
  drop constraint group_message_reactions_reaction_known,
  add constraint group_message_reactions_reaction_known check (
    reaction in ('like', 'love', 'dislike', 'haha', 'wow', 'question')
    or public.is_emoji(reaction));

comment on column public.message_reactions.reaction is
  'like, love, dislike, haha, wow or question: the Rounds reaction pack. Or, given while the event''s group had Rounds+, any one emoji, as its own characters (limits-1).';
comment on column public.group_message_reactions.reaction is
  'like, love, dislike, haha, wow or question: the Rounds reaction pack. Or, given while the group had Rounds+, any one emoji, as its own characters (limits-1).';

create or replace function public.react_to_message(message_id uuid, reaction text)
returns message_reactions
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
--   RD105 plus_only           reaction is an emoji, and the event's group
--                             doesn't have Rounds+, or it is a one-off
--                             (limits-1)
--   RD047 too_many_writes     the caller has made rate_reactions_max_count
--                             reactions in the last rate_window_minutes
--   23514 check_violation     reaction isn't like, love, dislike, haha, wow
--                             or question, nor one emoji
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
  event_group_id uuid;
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

  select e.status, e.group_id
    into event_status, event_group_id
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

  if public.is_emoji(react_to_message.reaction)
     and not public.group_has_plus(event_group_id)
  then
    raise exception using errcode = 'RD105', message = 'plus_only';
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
  'Puts the caller''s reaction (like, love, dislike, haha, wow, question, or any one emoji where the event''s group has Rounds+) on a text message or a poll''s line they can read, or swaps the one they had, and returns the row. A new reaction to someone else''s message pushes to its writer (a poll''s asker) once (chat_reaction): not when they muted the chat, never across a block. No bell row. Errors: RD001 not_signed_in, RD027 message_not_found, RD064 not_reactable, RD015 event_cancelled, RD105 plus_only, RD047 too_many_writes, 23514 an unknown reaction, 23502 no reaction.';

create or replace function public.react_to_group_message(message_id uuid, reaction text)
returns group_message_reactions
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
--                             active member of its group, its writer is
--                             someone the caller blocked, or it is locked
--                             (refuse_locked_crew_message)
--   RD064 not_reactable       the message is a grey system line
--   RD105 plus_only           reaction is an emoji, and the group doesn't
--                             have Rounds+ (limits-1)
--   RD047 too_many_writes     the caller has made rate_reactions_max_count
--                             reactions in the last rate_window_minutes
--   23514 check_violation     reaction isn't like, love, dislike, haha, wow
--                             or question, nor one emoji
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

  if public.is_emoji(react_to_group_message.reaction)
     and not public.group_has_plus(target.group_id)
  then
    raise exception using errcode = 'RD105', message = 'plus_only';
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
  'Puts the caller''s reaction (like, love, dislike, haha, wow, question, or any one emoji where the group has Rounds+) on a crew message or card they can read, or swaps the one they had, and returns the row. A new reaction to someone else''s message pushes to its writer once (chat_reaction): not when they muted the crew chat, never across a block. No bell row. Errors: RD001 not_signed_in, RD027 message_not_found, RD064 not_reactable, RD105 plus_only, RD047 too_many_writes, 23514 an unknown reaction, 23502 no reaction.';


-- A chat poll's choices, Find a date's days, a wishlist's links ----------------------------------------

create or replace function public.start_chat_poll(client_id uuid, question text, choices text[], many boolean default false, event_id uuid default null, group_id uuid default null)
returns chat_polls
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
--   RD069 bad_choices         fewer than 2 choices, more than the group's
--                             poll_choices_max_count (group_limit: more
--                             with Rounds+; an event's group's, and the
--                             free one for a one-off), or an empty one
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
  limits_group_id uuid := start_chat_poll.group_id;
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
    select e.status, e.group_id into event_status, limits_group_id
      from public.events e where e.id = start_chat_poll.event_id;
    if event_status = 'cancelled' then
      raise exception using errcode = 'RD015', message = 'event_cancelled';
    end if;
  end if;

  choices_max := public.group_limit(limits_group_id, 'poll_choices_max_count');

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
  'Puts a poll of 2 to poll_choices_max_count choices (group_limit: more with Rounds+), one pick or many, in an event''s chat (event_id: a grey line) or a group''s crew chat (group_id: a poll card), and returns it. Tells the chat as a message. A retry with the same client_id returns the first. Errors: RD001 not_signed_in, 23514 not exactly one chat or a bad question or choice, RD007 event_not_found, RD006 not_a_member, RD030 client_id_taken, RD015 event_cancelled, RD069 bad_choices, RD047 too_many_writes, 23502 no client_id.';

create or replace function public.create_poll(target_group_id uuid, poll_event_id uuid, poll_title text, poll_days date[], poll_time time, poll_time_zone text, poll_place_name text, poll_address text, poll_note text)
returns uuid
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- As the v1 create_poll (20261201025648_create_date_polls.sql), but sent to
-- target_group_id, a group the caller is an active member of. Makes an
-- event with status polling there, with the caller as host, one
-- date_poll_options row per day, and the host's Can on every one of them.
-- poll_event_id is the id the phone picked, so a send that is retried can't
-- make a second poll. Null: the database makes the id.
--   No event has the id:      the poll is made with it.
--   The caller's own event in this group has it: a retry. Returns the id
--                             and changes nothing, whatever the other fields
--                             say.
--   Any other event has it:   RD008.
-- poll_days are the offered dates, poll_time the one time for all of them,
-- poll_time_zone the phone's IANA zone. Each day plus the time is turned
-- into a moment on the clock in that zone. A null poll_time stores the
-- plain dates.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     the caller isn't an active member of the group
--   RD008 event_id_taken   poll_event_id belongs to an event that isn't the
--                          caller's own in this group
--   23514 check_violation  the zone is null or not an IANA name; a day is
--                          null; a day is offered twice; fewer days than
--                          poll_min_days or more than the group's
--                          poll_max_days (group_limit: more with Rounds+); the
--                          title, place name, address or note breaks its rule
--                          or limit, as create_event. A retry returns before
--                          any field is read
--   RD020 day_passed       a day is before today in poll_time_zone
--   RD047 too_many_writes  the caller has made rate_events_max_count events
--                          and polls in the last rate_window_minutes
-- Text is trimmed and blanks become null, as in create_event. Runs as its
-- owner, because the phone has no grant on status or on the two poll
-- tables; it checks the caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  caller_group constant uuid := create_poll.target_group_id;
  min_days integer;
  max_days integer;
  made_event_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if caller_group is null or not public.is_group_member(caller_group) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  -- A retry of a send that was saved.
  if exists (
    select 1 from public.events e
     where e.id = poll_event_id
       and e.creator_id = caller
       and e.group_id = caller_group
  ) then
    return poll_event_id;
  end if;

  if not public.known_time_zone(poll_time_zone) then
    raise exception using
      errcode = 'check_violation',
      message = 'time_zone is not a known time zone name',
      table = 'events',
      column = 'time_zone',
      constraint = 'events_time_zone_known';
  end if;

  if pg_catalog.array_position(poll_days, null::date) is not null then
    raise exception using
      errcode = 'check_violation',
      message = 'a day is null',
      table = 'date_poll_options',
      constraint = 'date_poll_options_one_start';
  end if;

  if (select count(distinct d) from pg_catalog.unnest(poll_days) as u(d))
     <> coalesce(pg_catalog.cardinality(poll_days), 0)
  then
    raise exception using
      errcode = 'check_violation',
      message = 'a day is offered twice',
      table = 'date_poll_options',
      constraint = 'date_poll_options_one_per_day';
  end if;

  select (c.value #>> '{}')::integer into min_days
    from public.app_config c where c.key = 'poll_min_days';
  if min_days is null then
    raise exception 'app_config has no value for poll_min_days';
  end if;
  max_days := public.group_limit(caller_group, 'poll_max_days');

  if coalesce(pg_catalog.cardinality(poll_days), 0) < min_days then
    raise exception using
      errcode = 'check_violation',
      message = format('a poll has fewer than %s days', min_days),
      table = 'date_poll_options',
      constraint = 'poll_min_days';
  end if;

  if pg_catalog.cardinality(poll_days) > max_days then
    raise exception using
      errcode = 'check_violation',
      message = format('a poll has more than %s days', max_days),
      table = 'date_poll_options',
      constraint = 'poll_max_days';
  end if;

  if exists (
    select 1 from pg_catalog.unnest(poll_days) as u(d)
     where u.d < (pg_catalog.now() at time zone poll_time_zone)::date
  ) then
    raise exception using errcode = 'RD020', message = 'day_passed';
  end if;

  -- An id already in use, even by an event the caller can't see, makes the
  -- insert do nothing rather than fail with a duplicate key.
  insert into public.events as e
    (id, group_id, creator_id, title, note, place_name, address, time_zone, status)
  values (
    coalesce(poll_event_id, gen_random_uuid()),
    caller_group,
    caller,
    regexp_replace(coalesce(poll_title, ''), '^\s+|\s+$', '', 'g'),
    nullif(regexp_replace(coalesce(poll_note, ''), '^\s+|\s+$', '', 'g'), ''),
    nullif(regexp_replace(coalesce(poll_place_name, ''), '^\s+|\s+$', '', 'g'), ''),
    nullif(regexp_replace(coalesce(poll_address, ''), '^\s+|\s+$', '', 'g'), ''),
    poll_time_zone,
    'polling'
  )
  on conflict (id) do nothing
  returning e.id into made_event_id;

  if made_event_id is null then
    -- Two sends of the same poll at once: the second waits for the first,
    -- then finds it here and is a retry.
    if exists (
      select 1 from public.events e
       where e.id = poll_event_id
         and e.creator_id = caller
         and e.group_id = caller_group
    ) then
      return poll_event_id;
    end if;
    raise exception using errcode = 'RD008', message = 'event_id_taken';
  end if;

  perform public.check_rate('events');

  insert into public.date_poll_options (event_id, starts_at, starts_on)
  select made_event_id,
         case when poll_time is not null
              then (u.d + poll_time) at time zone poll_time_zone end,
         case when poll_time is null then u.d end
    from pg_catalog.unnest(poll_days) as u(d)
   order by u.d;

  insert into public.date_poll_votes (option_id, user_id, available)
  select o.id, caller, true
    from public.date_poll_options o
   where o.event_id = made_event_id;

  return made_event_id;
end;
$$;

create or replace function public.enforce_poll_max_days()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
declare
  max_days integer;
  already integer;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('poll_options:' || new.event_id::text, 0));

  max_days := public.group_limit(
    (select e.group_id from public.events e where e.id = new.event_id),
    'poll_max_days');

  select count(*)
    into already
    from public.date_poll_options o
   where o.event_id = new.event_id;

  if already >= max_days then
    raise exception using
      errcode = 'check_violation',
      message = format('a poll has more than %s days', max_days),
      table = tg_table_name,
      constraint = 'poll_max_days';
  end if;

  return new;
end;
$$;

create or replace function public.wishlist_place_item()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
declare
  max_count integer;
  held integer;
  last integer;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('wishlist_items:' || new.user_id::text, 0));

  max_count := public.wishlist_limit(new.user_id);

  select pg_catalog.count(*)::integer, pg_catalog.max(i.position)
    into held, last
    from public.wishlist_items i
   where i.user_id = new.user_id;

  if held >= max_count then
    raise exception using
      errcode = 'check_violation',
      message = format('a wishlist has at most %s links', max_count),
      table = tg_table_name, column = 'user_id', constraint = 'wish_links_max_count';
  end if;

  new.position := coalesce(last, 0) + 1;
  return new;
end;
$$;

comment on function public.wishlist_place_item() is
  'Trigger: refuses a wish past its owner''s wishlist_limit (wish_links_max_count, more with Rounds+) and puts a new one at the end. Runs as its owner, to read the passes of the owner''s groups. Internal.';

comment on table public.wishlist_items is
  'One person''s wishlist (bday-2): one list for every group, separate from Secret Santa''s ss_wishes. Up to wishlist_limit links (wish_links_max_count, or plus_wish_links_max_count while any group its owner is in has Rounds+; over it, what is there stays), each an http or https link (wish_link_url_max_length) and an optional name (wish_link_name_max_length), in the owner''s order. Read and written only by its owner; friends read it only through plan_wishlist, during a birthday plan they see. Removing a wish removes its claims. A deleted account takes it.';
comment on table public.group_messages is
  'Each group''s one crew chat (chat-2): text messages, which may answer another message (reply_to_id) and mention people (data.mentions); grey system lines; and cards: headcount, poll, and event (the event a headcount became). Read by the group''s active members, less the messages of anyone the reader blocked, and, in a group whose Rounds+ has ended, less those older than crew_chat_keep_days (limits-1). Written only by send_group_message, delete_group_message, ask_headcount, start_chat_poll, headcount_to_event and clear_old_group_chats. In Realtime.';
comment on column public.group_messages.created_at is
  'When it was posted. After group_chat_state.last_read_at is new. Cleared crew_chat_keep_days after it, unless the group has Rounds+ (kept) or had it (locked, then cleared: crew_chat_clears_at).';
