-- Chat piece 5 (chat-5), Part A: the server side of the live cards.
--
-- New here:
--   chat_card_events   one read for the chat's event and date poll cards:
--                      for each event the caller reaches, its name, day,
--                      place and state, the answer counts and faces, the
--                      caller's own answer, how many have answered of how
--                      many are asked, and for a date poll its days
--   date_poll_votes    joins Realtime, so a vote lands on every phone with
--                      the card open
--
-- No table, column, policy or trigger is added or changed. The cards answer
-- and vote through the event page's own writes (rsvps, vote_on_poll), so
-- nothing new is written from the phone.
--
-- Errors: RD080 too_many_ids. RD081 to RD084 stay set aside for this piece.
--
-- Realtime and deletes: Realtime sends a delete to every listener with the
-- row's key and without the read policy (piece 1's /rls-audit). Votes are
-- only ever upserted by vote_on_poll; a delete comes only from a cascade (a
-- day, an event or an account going). date_poll_votes keeps its key
-- (option_id, user_id) and the default replica identity, as rsvps does, so
-- a delete carries those two ids and nothing else. The phone hears a delete
-- only as "read the card again" (chat-5 plan, Part A).


-- chat_card_events ------------------------------------------------------------------------------

create function public.chat_card_events(event_ids uuid[])
returns table (
  event_id uuid,
  title text,
  state text,
  starts_at timestamptz,
  starts_on date,
  place_name text,
  address text,
  going integer,
  maybe integer,
  no integer,
  going_faces uuid[],
  maybe_faces uuid[],
  no_faces uuid[],
  my_answer text,
  answered integer,
  asked integer,
  days jsonb,
  host_id uuid)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
#variable_conflict use_column
-- The chat's event and date poll cards, one row per event in event_ids that
-- the caller reaches (my_event_ids, can_see_event's rule). An event they
-- can't reach, or that doesn't exist, has no row, so a card can't learn its
-- name: the phone keeps piece 4's grey line for it. A cancelled event still
-- has its row, so its card can dim. Rows come in event_ids' order; an id
-- given twice comes once.
--   title, starts_at, starts_on, place_name, address   from events, as the
--                      event page shows them. starts_at and starts_on are
--                      both null while it is a date poll
--   state              'open' (status scheduled), 'polling' or 'cancelled'
--   going, maybe, no   how many answered each way: rsvps of people the
--                      event still reaches (event_audience), as the event
--                      page's guest list counts them, less anyone the caller
--                      blocked
--   *_faces            up to five of those people's ids for each answer,
--                      the newest answer first
--   my_answer          the caller's own rsvps.response, or null
--   asked              how many people the event reaches (event_audience):
--                      its group's active members (cut to its circle's
--                      people), a one-off's host, its claimed guests. Less
--                      anyone the caller blocked
--   answered           how many of those asked have answered: an rsvps row
--                      for an event that isn't polling, at least one vote on
--                      one of its days for a date poll
--   days               null unless polling. Else its days, earliest first,
--                      each {option_id, starts_at, starts_on, can, mine}:
--                      can is how many of those asked said they can (votes
--                      with available true), mine the caller's own vote
--                      (true, false, or null when they haven't voted that
--                      day)
--   host_id            events.creator_id, so only the host's phone shows the
--                      host's row on the card (piece 6)
-- A block is one way, as everywhere in the chat: the caller's own blocks
-- hide the people they blocked; someone who blocked the caller is still
-- counted. Web guests (no account) answer on the web page and aren't
-- counted here.
-- Errors:
--   RD001 not_signed_in  no signed-in caller
--   RD080 too_many_ids   more than 50 ids at once
-- Runs as its owner so that it can count everyone the event reaches; the
-- caller is checked first, and every row is cut to the events they reach.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if pg_catalog.cardinality(chat_card_events.event_ids) > 50 then
    raise exception using errcode = 'RD080', message = 'too_many_ids';
  end if;

  return query
  with wanted as (
    select w.id, pg_catalog.min(w.place) as place
      from pg_catalog.unnest(chat_card_events.event_ids) with ordinality as w(id, place)
     where w.id = any ((select public.my_event_ids())::uuid[])
     group by w.id
  ),
  shown as (
    select e.id, e.title, e.status, e.starts_at, e.starts_on, e.place_name,
           e.address, e.time_zone, e.creator_id, w.place
      from wanted w
      join public.events e on e.id = w.id
  ),
  hidden as (
    select b.blocked_id as person
      from public.blocks b
     where b.blocker_id = caller
  ),
  reach as (
    select s.id as event_id, a.person
      from shown s
     cross join lateral public.event_audience(s.id) as a(person)
     where a.person not in (select h.person from hidden h)
  ),
  answers as (
    select r.event_id, r.user_id, r.response, r.updated_at
      from public.rsvps r
      join reach x on x.event_id = r.event_id and x.person = r.user_id
  ),
  counted as (
    select s.id as event_id,
           pg_catalog.count(a.user_id) filter (where a.response = 'going')::integer as going,
           pg_catalog.count(a.user_id) filter (where a.response = 'maybe')::integer as maybe,
           pg_catalog.count(a.user_id) filter (where a.response = 'no')::integer as no,
           (pg_catalog.array_agg(a.user_id order by a.updated_at desc, a.user_id)
              filter (where a.response = 'going'))[1:5] as going_faces,
           (pg_catalog.array_agg(a.user_id order by a.updated_at desc, a.user_id)
              filter (where a.response = 'maybe'))[1:5] as maybe_faces,
           (pg_catalog.array_agg(a.user_id order by a.updated_at desc, a.user_id)
              filter (where a.response = 'no'))[1:5] as no_faces
      from shown s
      left join answers a on a.event_id = s.id
     group by s.id
  ),
  votes as (
    select o.event_id, v.option_id, v.user_id, v.available
      from shown s
      join public.date_poll_options o on o.event_id = s.id
      join public.date_poll_votes v on v.option_id = o.id
      join reach x on x.event_id = o.event_id and x.person = v.user_id
     where s.status = 'polling'
  ),
  poll_days as (
    select o.event_id,
           pg_catalog.jsonb_agg(
             pg_catalog.jsonb_build_object(
               'option_id', o.id,
               'starts_at', o.starts_at,
               'starts_on', o.starts_on,
               'can', (select pg_catalog.count(*)::integer
                         from votes v
                        where v.option_id = o.id
                          and v.available),
               'mine', (select dv.available
                          from public.date_poll_votes dv
                         where dv.option_id = o.id
                           and dv.user_id = caller))
             order by coalesce(o.starts_on, (o.starts_at at time zone s.time_zone)::date),
                      o.starts_at, o.id) as days
      from shown s
      join public.date_poll_options o on o.event_id = s.id
     where s.status = 'polling'
     group by o.event_id
  )
  select s.id,
         s.title,
         case s.status when 'scheduled' then 'open' else s.status end,
         s.starts_at,
         s.starts_on,
         s.place_name,
         s.address,
         c.going,
         c.maybe,
         c.no,
         coalesce(c.going_faces, '{}'::uuid[]),
         coalesce(c.maybe_faces, '{}'::uuid[]),
         coalesce(c.no_faces, '{}'::uuid[]),
         (select r.response
            from public.rsvps r
           where r.event_id = s.id
             and r.user_id = caller),
         case
           when s.status = 'polling' then
             (select pg_catalog.count(distinct v.user_id)::integer
                from votes v
               where v.event_id = s.id)
           else
             (select pg_catalog.count(*)::integer
                from answers a
               where a.event_id = s.id)
         end,
         (select pg_catalog.count(*)::integer
            from reach x
           where x.event_id = s.id),
         case
           when s.status = 'polling' then coalesce(d.days, '[]'::jsonb)
         end,
         s.creator_id
    from shown s
    join counted c on c.event_id = s.id
    left join poll_days d on d.event_id = s.id
   order by s.place;
end;
$$;

comment on function public.chat_card_events(uuid[]) is
  'The chat''s event and date poll cards: one row per event the caller reaches, with its name, day, place, state (open, polling, cancelled), answer counts and up to five faces each, the caller''s answer, how many of those asked have answered, and a date poll''s days with their Can counts and the caller''s votes, and its host. Nothing for an event they can''t reach. People the caller blocked are never counted. Errors: RD001 not_signed_in, RD080 too_many_ids.';

revoke all on function public.chat_card_events(uuid[]) from public, anon, authenticated;
grant execute on function public.chat_card_events(uuid[]) to authenticated;


-- date_poll_votes in Realtime -------------------------------------------------------------------

alter publication supabase_realtime add table public.date_poll_votes;
