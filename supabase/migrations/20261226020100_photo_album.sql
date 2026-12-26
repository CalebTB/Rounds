-- Photos piece 1 · Part A: the group album's read
-- (docs/sprints/photos-plan.md, photos-1 Builds 6: "newest event first,
-- photos under their event … It shows only events you can open").
--
-- New server function:
--   photo_album   a group's events that have photos, newest event first,
--                 each with how many it has and its first six
--
-- One call for the Crew card, the Group settings row and the album itself.
-- No table, policy or error code changes. It runs as the caller, so the
-- rules of 20261225230000_event_photos.sql decide what it reads.

create function public.photo_album(group_id uuid)
returns table (
  event_id uuid,
  title text,
  starts_at timestamptz,
  starts_on date,
  photo_count integer,
  photos jsonb
)
language sql
stable
security invoker
set search_path = pg_catalog, pg_temp
as $$
-- The group's events that have a photo the caller sees, the latest first by
-- the event's own date; one with no day yet by its newest photo. Cancelled
-- events keep theirs.
-- photos: the event's six newest, in the order its Photos page shows them,
-- as [{id, user_id, width, height, is_cover, uploaded_at}].
-- Counts what the caller sees: not a photo still uploading, by someone they
-- blocked, or one they reported.
-- Nobody signed in, or not a member: no rows.
  with seen as (
    select p.event_id, p.id, p.user_id, p.width, p.height, p.is_cover, p.uploaded_at,
           pg_catalog.row_number() over (partition by p.event_id
                                         order by p.uploaded_at desc, p.id) as place
      from public.event_photos p
      join public.events e on e.id = p.event_id
     where e.group_id = photo_album.group_id
       and p.uploaded_at is not null
       and not exists (
         select 1
           from public.reports r
          where r.photo_id = p.id
            and r.reporter_id = (select auth.uid()))
  ), by_event as (
    select s.event_id,
           count(*)::integer as photo_count,
           max(s.uploaded_at) as newest,
           pg_catalog.jsonb_agg(
             pg_catalog.jsonb_build_object(
               'id', s.id, 'user_id', s.user_id, 'width', s.width, 'height', s.height,
               'is_cover', s.is_cover, 'uploaded_at', s.uploaded_at)
             order by s.place) filter (where s.place <= 6) as photos
      from seen s
     group by s.event_id
  )
  select e.id, e.title, e.starts_at, e.starts_on, b.photo_count, b.photos
    from by_event b
    join public.events e on e.id = b.event_id
   order by coalesce(e.starts_at,
                     e.starts_on::timestamp at time zone coalesce(e.time_zone, 'UTC'),
                     b.newest) desc,
            e.id;
$$;

comment on function public.photo_album(uuid) is
  'A group''s album: its events that have photos the caller sees, newest event first, each with its count and its six newest photos. Runs as the caller, under event_photos'' own rules, less the photos they reported. No rows for anyone else.';

revoke all on function public.photo_album(uuid) from public, anon, authenticated;
grant execute on function public.photo_album(uuid) to authenticated;
