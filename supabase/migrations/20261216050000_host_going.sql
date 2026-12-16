-- The host is Going on every event they make. Caleb chose this on Dec 15,
-- 2026 (10:52 PM Central, "Host is Going, every event"): Going
-- automatically, and the host can still change it later.
--
-- Until now making an event left the host with no reply, so the event page
-- counted them among the people it waits on. Now the database sets it, on
-- every way an event is made: create_event (the phone, the crew chat's
-- headcount, a message made into an event, the website), a direct insert,
-- and make_next_repeats (the next event of a repeat).
--
-- A date poll's event (status polling) gets no reply here: a polling event
-- takes no replies (rsvps_cancelled_event_closed, RD018), and pick_poll_day
-- already marks the host Going when the day is picked.
--
-- It only adds the reply. The host changes it afterwards like anyone else,
-- through the rsvps policies, and nothing here runs again for that event.
-- A reply already there (none can be, as the event is new) is left alone.
-- No new error codes. The next free code is still RD071.

create function public.host_is_going()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- After an event is inserted: its host's reply is Going, when the event is
-- scheduled and the host is someone it reaches (event_audience). Runs as its
-- owner, so it works the same whoever inserts the event: the phone through
-- create_event or a direct insert (which the events policy already limits to
-- the caller as host), or the owner in make_next_repeats. It writes only the
-- host's own reply, on the event just made.
begin
  if new.status = 'scheduled' then
    insert into public.rsvps (event_id, user_id, response)
    select new.id, new.creator_id, 'going'
     where new.creator_id in (
       select a.person from public.event_audience(new.id) as a(person))
    on conflict (event_id, user_id) do nothing;
  end if;
  return null;
end;
$$;

comment on function public.host_is_going() is
  'Trigger: after an event is made scheduled, its host''s reply is Going. Skipped for a polling event (pick_poll_day does it) and for a host the event doesn''t reach. The host can change the reply afterwards.';

revoke all on function public.host_is_going() from public, anon, authenticated;

create trigger events_host_going
  after insert on public.events
  for each row
  execute function public.host_is_going();
