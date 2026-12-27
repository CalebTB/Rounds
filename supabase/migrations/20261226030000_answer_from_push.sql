-- Act from a notification, piece 1 (act-1), Part A: the server side of
-- answering from a button on a notification (docs/sprints/act-plan.md).
--
-- A phone on 2.0 or later draws buttons on four pushes: a new plan and a
-- nudge to answer (Going, Maybe, Can't), and a crew chat's "who's free"
-- (I'm in, Can't). A press saves the answer with the app closed. The phone
-- answers as the person signed in on it, with their own sign-in (Decided
-- 9): a push never carries anything that can answer for someone. It does
-- say who it was sent to, and a press only answers for that person: on a
-- phone someone else has since signed in on, an old notification's button
-- saves nothing.
--
-- New here:
--   answer_from_push   the one function a button calls. It saves the
--                      caller's answer to a plan (rsvps) or to a headcount
--                      (headcount_answers), and says in words the phone can
--                      act on what became of it, so a button on an old
--                      notification is harmless.
--   app_config         push_buttons_min_app_version "2.0.0": send-push puts
--                      buttons only on a push to a phone at or above it. A
--                      phone below it, or one that never told its version,
--                      keeps the plain notification.
--
-- No table, column, policy or trigger is new, and none changes.
--
-- Access: answer_from_push runs as the caller, not as its owner. Every row
-- it reads and writes goes through the row-level security and the triggers
-- already there, exactly as the same answer made in the app does: the
-- caller's own rsvps row for a plan they reach, and answer_headcount for a
-- headcount whose card they can read. It gives a signed-in person nothing
-- they couldn't already do, and a signed-out caller can't run it.
--
-- What it adds to the app's own write is the old-button rule (Builds 5): a
-- plan that is cancelled or over, and a headcount that is closed, say so
-- and change nothing. The app's own screens stop offering an answer there;
-- a notification can sit on a lock screen for days.
--
-- No new error code: an old button's outcome is an answer, not an error.
-- The next free code is still RD105.
-- Used again here: RD001 not_signed_in, RD018 event_polling, RD047
-- too_many_writes, 23514 for an answer that isn't one of the plan's or the
-- headcount's, a call that names both or neither, or one with no sent_to.


-- app_config -----------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('push_buttons_min_app_version', '"2.0.0"');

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
      || '; push_buttons_min_app_version (the first app version whose notifications carry answer buttons).'
      || ending);
end;
$$;


-- answer_from_push -----------------------------------------------------------------------

create function public.answer_from_push(
  answer text,
  sent_to uuid,
  event_id uuid default null,
  headcount_id uuid default null)
returns jsonb
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- Saves the caller's answer from a button on a notification, to a plan
-- (event_id: going, maybe or no) or to a crew chat's headcount
-- (headcount_id: in, maybe or out). Exactly one of the two is given.
-- sent_to is who the notification was sent to, from the push's user_id.
--
-- Returns what became of it, as {outcome, answer, title, event_id}, each
-- key there only when it has a value:
--   saved      the answer is saved, as if made in the app. answer is what
--              is saved; title is the plan's name or the headcount's
--              question. Pressing the answer already held is saved too,
--              and writes nothing for a plan
--   cancelled  the plan was cancelled. Nothing changed. title is its name
--   past       the plan is over (ends_at has passed). Nothing changed.
--              title is its name
--   closed     the headcount was closed, or became a plan. Nothing changed.
--              title is its question; event_id is the plan it became, when
--              it became one that is still there
--   other_account  the notification was sent to someone else: another
--              person has signed in on the phone since. Nothing changed,
--              and nothing is said about it: no title
--   gone       there is no such plan or headcount, or the caller no longer
--              reaches it: they left the group or the plan, were taken out
--              of its circle, blocked whoever asked, or the crew chat is
--              locked. Nothing changed, and nothing is said about it: no
--              title
-- Errors, for what a button can't have sent or what must not be hidden:
--   RD001 not_signed_in    no signed-in caller
--   23514 check_violation  no sent_to; both or neither of event_id and
--                          headcount_id; an answer that isn't one of the
--                          plan's or the headcount's (a null answer too: a
--                          button never takes an answer back)
--   RD018 event_polling    the plan is a date poll still picking its day
--   RD047 too_many_writes  the caller has made rate_answers_max_count
--                          answers in the last rate_window_minutes
-- Runs as the caller. The plan is read through the events policy and the
-- answer written through the rsvps policies and triggers, so it is the
-- app's own write: one row, the caller's. A cancel that lands between the
-- read and the write is caught by rsvps' own check, which waits on the
-- event's status lock, and answered as cancelled. A headcount goes through
-- answer_headcount, which checks the caller itself.
declare
  caller constant uuid := auth.uid();
  plan record;
  card record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if answer_from_push.sent_to is null then
    raise exception using
      errcode = 'check_violation',
      message = 'answer_from_push needs sent_to, the user_id of the push';
  end if;

  if answer_from_push.sent_to <> caller then
    return pg_catalog.jsonb_build_object('outcome', 'other_account');
  end if;

  if (answer_from_push.event_id is null) = (answer_from_push.headcount_id is null) then
    raise exception using
      errcode = 'check_violation',
      message = 'answer_from_push takes an event_id or a headcount_id, and not both';
  end if;

  if answer_from_push.event_id is not null then
    if answer_from_push.answer is null
       or answer_from_push.answer not in ('going', 'maybe', 'no')
    then
      raise exception using
        errcode = 'check_violation',
        message = 'a plan is answered going, maybe or no';
    end if;

    select e.title, e.status, e.ends_at
      into plan
      from public.events e
     where e.id = answer_from_push.event_id;

    if not found then
      return pg_catalog.jsonb_build_object('outcome', 'gone');
    end if;

    if plan.status = 'cancelled' then
      return pg_catalog.jsonb_build_object('outcome', 'cancelled', 'title', plan.title);
    end if;

    if plan.ends_at is not null and plan.ends_at <= pg_catalog.now() then
      return pg_catalog.jsonb_build_object('outcome', 'past', 'title', plan.title);
    end if;

    begin
      insert into public.rsvps as r (event_id, user_id, response)
      values (answer_from_push.event_id, caller, answer_from_push.answer)
      on conflict on constraint rsvps_pkey do update
        set response = excluded.response
      where r.response is distinct from excluded.response;
    exception
      when sqlstate 'RD015' then
        return pg_catalog.jsonb_build_object('outcome', 'cancelled', 'title', plan.title);
    end;

    return pg_catalog.jsonb_build_object(
      'outcome', 'saved', 'answer', answer_from_push.answer, 'title', plan.title);
  end if;

  if answer_from_push.answer is null
     or answer_from_push.answer not in ('in', 'maybe', 'out')
  then
    raise exception using
      errcode = 'check_violation',
      message = 'a headcount is answered in, maybe or out';
  end if;

  select h.question, h.closed_at, h.event_id
    into card
    from public.headcounts h
   where h.id = answer_from_push.headcount_id;

  if not found then
    return pg_catalog.jsonb_build_object('outcome', 'gone');
  end if;

  if card.closed_at is not null then
    return pg_catalog.jsonb_strip_nulls(pg_catalog.jsonb_build_object(
      'outcome', 'closed', 'title', card.question, 'event_id', card.event_id));
  end if;

  begin
    perform public.answer_headcount(answer_from_push.headcount_id, answer_from_push.answer);
  exception
    when sqlstate 'RD066' then
      return pg_catalog.jsonb_build_object('outcome', 'gone');
    when sqlstate 'RD067' then
      -- Closed since the read above; whether it became a plan isn't read again.
      return pg_catalog.jsonb_build_object('outcome', 'closed', 'title', card.question);
  end;

  return pg_catalog.jsonb_build_object(
    'outcome', 'saved', 'answer', answer_from_push.answer, 'title', card.question);
end;
$$;

comment on function public.answer_from_push(text, uuid, uuid, uuid) is
  'Saves the caller''s answer from a button on a notification (act-1): to a plan (event_id: going, maybe or no) or a crew chat''s headcount (headcount_id: in, maybe or out). sent_to is who the notification was sent to. Returns {outcome, answer, title, event_id}: saved; cancelled or past for a plan, closed for a headcount (event_id: the plan it became), with nothing changed; other_account when it was sent to someone else; gone when it isn''t there or the caller no longer reaches it. Runs as the caller, through the same access rules as the app''s own answer. Errors: RD001 not_signed_in, 23514 a bad answer or target or no sent_to, RD018 event_polling, RD047 too_many_writes.';

revoke all on function public.answer_from_push(text, uuid, uuid, uuid) from public, anon, authenticated;
grant execute on function public.answer_from_push(text, uuid, uuid, uuid) to authenticated;
