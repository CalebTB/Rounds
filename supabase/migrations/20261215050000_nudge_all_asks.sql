-- Nudges piece 1 (nudges-1), Part A, a change Caleb approved on Dec 14, 2026
-- (11:00 PM Central, "Approve all, with Nudges changes";
-- chat-4-6-together.md, "Changes to nudges-1", 1):
--
--   nudge_all takes an optional asks (answer, pay, bring). Without it, it asks
--   for everything, as before. Chat piece 6's event card calls it with
--   answer alone, so it needs no server part of its own.
--
-- The one-argument nudge_all is dropped, so a call by name with one argument
-- reaches the new one through its default. No new error codes: a bad asks is
-- 23514. The next free code is still RD071.

drop function public.nudge_all(uuid);

create function public.nudge_all(event_id uuid, asks text[] default null)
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
-- asks narrows it to some lists: any of answer, pay and bring. Null, the
-- default, means all three. Chat's event card asks for answers only. Who is
-- left out is not nudged and not counted; the 24 hours below still count per
-- host and event, whatever was asked.
-- Returns nudged, how many people that is, and back_at, when Nudge all
-- comes back: 24 hours from now, or null when nothing was new to send.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   23514                   asks is empty, or holds a null or anything but
--                           answer, pay and bring
--   RD007 event_not_found   no such event, or the caller isn't its host or
--                           doesn't reach it
--   RD016 nudge_too_soon    the host pressed Nudge all on this event in the
--                           last 24 hours; detail is when it comes back
--                           (UTC ISO 8601)
--   RD017 nothing_to_nudge  nobody is waiting on the lists asked for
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
  wanted constant text[] := coalesce(nudge_all.asks, array['answer', 'pay', 'bring']);
  this_kind text;
  sent integer := 0;
  wrote boolean := false;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if pg_catalog.cardinality(wanted) = 0
     or pg_catalog.array_position(wanted, null) is not null
     or not (wanted <@ array['answer', 'pay', 'bring']) then
    raise exception using errcode = '23514', message = 'bad_asks';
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
     where p.ask = any (wanted)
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

comment on function public.nudge_all(uuid, text[]) is
  'The host''s Nudge all (nudges-1): one event_nudge to each person the event is waiting on, covering every list they are on (or only those in asks: answer, pay, bring), once in 24 hours per host and event whatever was asked; a kind someone was nudged about in the last 24 hours is skipped and they count as nudged. Returns how many people, and when it comes back. Errors: RD001 not_signed_in, 23514 bad_asks, RD007 event_not_found, RD016 nudge_too_soon (detail: when it comes back), RD017 nothing_to_nudge.';

revoke all on function public.nudge_all(uuid, text[]) from public, anon, authenticated;
grant execute on function public.nudge_all(uuid, text[]) to authenticated;
