-- Raised limits piece 1 · Part A: a locked card stays as it is
-- (docs/sprints/limits-search-plan.md, limits-1, Builds 5: what is locked
-- can't be added to). Found by the access audit of
-- 20261225233000_plus_limits.sql, which refused only what is written under
-- a locked crew message: a reaction, a reply, an answer, a vote.
--
-- Someone who remembered a locked card's id could still:
--   - make an event from a locked headcount, whose In answers then showed
--     as Going
--   - close their own locked headcount or poll, and be given its question
--   - mark something as made from a locked message, which wrote a grey line
-- All are refused now, with the error for a card or message the caller
-- can't read. One trigger function says so for every way in.
--
-- Taking something of your own away still works while it is locked: your
-- message, your reaction, your answer or your vote.
--
-- Changed: refuse_locked_crew_message. Two new triggers, headcounts and
-- chat_polls, and group_messages' own now also covers source_id. No table,
-- function, policy or error code is new.

create or replace function public.refuse_locked_crew_message()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
-- Before something is added to a crew message or its card: refuses it when
-- that message is locked, with the error the calling function gives for one
-- the caller can't read:
--   RD027 message_not_found  a reaction
--   RD062 bad_reply          a reply
--   RD072 message_not_found  the grey line for something made from it
--   RD066 card_not_found     a headcount answer or a poll vote, or closing
--                            the headcount (as making it an event does) or
--                            the poll
declare
  written constant jsonb := to_jsonb(new);
  target_id uuid;
begin
  target_id := case tg_table_name
    when 'group_message_reactions' then (written ->> 'message_id')::uuid
    when 'group_messages' then
      -- A source_id of another shape is left to the line's own check.
      coalesce(written ->> 'reply_to_id',
               substring(written -> 'data' ->> 'source_id'
                         from '^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$'))::uuid
    when 'headcounts' then (written ->> 'message_id')::uuid
    when 'chat_polls' then (written ->> 'group_message_id')::uuid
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
    if tg_table_name = 'group_message_reactions' then
      raise exception using errcode = 'RD027', message = 'message_not_found';
    elsif tg_table_name = 'group_messages' and written ->> 'reply_to_id' is not null then
      raise exception using errcode = 'RD062', message = 'bad_reply';
    elsif tg_table_name = 'group_messages' then
      raise exception using errcode = 'RD072', message = 'message_not_found';
    end if;
    raise exception using errcode = 'RD066', message = 'card_not_found';
  end if;
  return new;
end;
$$;

comment on function public.refuse_locked_crew_message() is
  'Trigger (limits-1): refuses a reaction, a reply, a headcount answer, a poll vote, a grey line for something made from it, or closing its card, on a crew message that is locked (crew_chat_locked), as one the caller can''t read. Internal.';

drop trigger group_messages_reply_not_locked on public.group_messages;

create trigger group_messages_source_not_locked
  before insert on public.group_messages
  for each row
  when (new.reply_to_id is not null or new.data ? 'source_id')
  execute function public.refuse_locked_crew_message();

-- Only the moment a card closes: a deleted event clears headcounts.event_id
-- on its own, and must never be stopped here.
create trigger headcounts_not_locked
  before update of closed_at on public.headcounts
  for each row
  when (old.closed_at is null and new.closed_at is not null)
  execute function public.refuse_locked_crew_message();

create trigger chat_polls_not_locked
  before update of closed_at on public.chat_polls
  for each row
  when (new.group_message_id is not null
        and old.closed_at is null and new.closed_at is not null)
  execute function public.refuse_locked_crew_message();
