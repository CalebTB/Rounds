-- Photos piece 2 · Part C: a free cover is not an album
-- (docs/sprints/photos-plan.md, Decided 10 and 16).
--
-- 20261228020000_free_event_covers.sql lets the host of an event in any
-- group give it a cover. photo_album counted that picture, so a group that
-- never had Rounds+ would have got the album's Crew card and Group settings
-- row, "1 photo", from its first cover. The rest of photos stays Rounds+.
--
-- Made again: photo_album, which leaves out a cover added without Rounds+
-- (event_photos.free) while the group doesn't have it. Once the group has
-- Rounds+ the cover counts as the event's first photo. Photos a group added
-- with Rounds+ stay in its album after the pass lapses, as before. Nothing
-- else changes.

create or replace function public.photo_album(group_id uuid)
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
-- blocked, or one they reported. Nor a cover added without Rounds+ while the
-- group doesn't have it: that is the event's face, and no album.
-- Nobody signed in, or not a member: no rows.
  with seen as (
    select p.event_id, p.id, p.user_id, p.width, p.height, p.is_cover, p.uploaded_at,
           pg_catalog.row_number() over (partition by p.event_id
                                         order by p.uploaded_at desc, p.id) as place
      from public.event_photos p
      join public.events e on e.id = p.event_id
     where e.group_id = photo_album.group_id
       and p.uploaded_at is not null
       and (not p.free or (select public.group_has_plus(photo_album.group_id)))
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
  'A group''s album: its events that have photos the caller sees, newest event first, each with its count and its six newest photos. Runs as the caller, under event_photos'' own rules, less the photos they reported and, while the group doesn''t have Rounds+, covers added without it. No rows for anyone else.';
