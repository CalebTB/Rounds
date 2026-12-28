-- Photos piece 2 · Part C: event covers are free for every group
-- (docs/sprints/photos-plan.md, Decided 10, 15 and 16; Amendment 1,
-- approved by Caleb on Dec 27, 2026. Caleb, Dec 25, 2026: "covers free for
-- everyone").
--
-- 20261226020000_event_photos.sql made covers part of Rounds+. Now the host
-- of an event in any group can give it a cover from their phone's library.
-- Everything else about photos still needs Rounds+, and a one-off, which
-- has no group, still gets no cover (Decided 15).
--
-- In a group without Rounds+ the cover is the only picture the event
-- holds: a new cover replaces the old one, and removing the cover deletes
-- the picture. With Rounds+ a cover counts as the event's first photo, and
-- removing the cover keeps the photo (Decided 10). So, as one rule, in
-- finish_event_photo and in set_event_cover alike: once a cover added
-- without Rounds+ is no longer the cover, it is settled by whether the
-- group has Rounds+ at that moment. It stays as an ordinary photo if so,
-- and is deleted if not. A group whose pass lapsed keeps the photos it
-- added with Rounds+, and its hosts can still change covers.
--
-- event_photos gains:
--   for_cover  added to be the cover, which it becomes once it is finished
--   free       a cover added without Rounds+, not yet settled
--
-- Made again: start_event_photo (a fifth argument, for_cover, false when
-- left out), finish_event_photo, set_event_cover and
-- event_photo_may_upload. The storage insert policy calls that last one,
-- so it lets a cover's files in too; it keeps its name, "Members of a
-- Rounds+ group add an event photo's files", because Supabase lets a
-- migration change a policy on storage.objects but not rename it. No new
-- function, table or error code. RD056 not_host is what start_event_photo
-- answers when someone else adds a cover.


alter table public.event_photos
  add column for_cover boolean not null default false,
  add column free boolean not null default false,
  add constraint event_photos_free_is_for_cover check (for_cover or not free);

comment on column public.event_photos.for_cover is
  'Added by the host to be the event''s cover: finish_event_photo makes it so.';
comment on column public.event_photos.free is
  'A cover added while the group didn''t have Rounds+. Once it is no longer the cover (finish_event_photo, set_event_cover) it is deleted, or, if the group has Rounds+ by then, kept as an ordinary photo with this set false. Always false on a photo not added for the cover.';


drop function public.start_event_photo(uuid, uuid, integer, integer);

create function public.start_event_photo(
  event_id uuid, photo_id uuid, width integer, height integer, for_cover boolean default false)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Keeps a place on the event for a photo the caller is about to upload.
-- The phone makes photo_id; sent again for the same event it changes
-- nothing, whatever has happened to the event since. A removed photo's id
-- is used for good: its files may still be in Storage, and taking the id
-- again would put them back.
-- With for_cover the photo becomes the event's cover when it is finished.
-- Only the host adds one, and any group's host may: without Rounds+ it is
-- the one picture the event holds (Caleb, Dec 25), and the row is marked
-- free.
-- Before, during and after the event alike (Caleb, Dec 25), and while its
-- date is being polled.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   no such event, or the caller doesn't reach it
--   RD100 photos_need_plus  it is a one-off, which has no group
--   RD007 event_not_found   the caller reaches it only as a guest
--   RD056 not_host          for_cover, and the caller isn't its host
--   RD100 photos_need_plus  its group doesn't have Rounds+, and it isn't
--                           for the cover
--   RD015 event_cancelled   it was cancelled
--   RD101 photos_full       it holds event_photos_max_count photos, those
--                           still uploading included
--   RD047 too_many_writes   detail photos: the caller has
--                           event_photos_uploading_max_count photos still
--                           uploading to this event, or started
--                           rate_photos_max_count in the last
--                           rate_window_minutes
--   23514                   a width or height out of range
--   23505                   photo_id is another photo's, or was a removed
--                           photo's
-- Two starts on one event take turns, so they can't both take the last
-- place, and the same one sent twice at once is one.
#variable_conflict use_column
declare
  caller constant uuid := auth.uid();
  target record;
  has_plus boolean;
  max_count integer;
  uploading_max_count integer;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id, e.creator_id, e.status into target
    from public.events e
   where e.id = start_event_photo.event_id;
  if not found or not public.can_see_event(start_event_photo.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('event_photos:' || start_event_photo.event_id::text, 0));

  if exists (
    select 1
      from public.event_photos p
     where p.id = start_event_photo.photo_id
       and p.event_id = start_event_photo.event_id
       and p.user_id = caller
  ) then
    return;
  end if;

  if target.group_id is null then
    raise exception using errcode = 'RD100', message = 'photos_need_plus';
  end if;
  if not public.is_group_member(target.group_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;
  if start_event_photo.for_cover and target.creator_id is distinct from caller then
    raise exception using errcode = 'RD056', message = 'not_host';
  end if;
  has_plus := public.group_has_plus(target.group_id);
  if not has_plus and not start_event_photo.for_cover then
    raise exception using errcode = 'RD100', message = 'photos_need_plus';
  end if;
  if target.status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  select (c.value #>> '{}')::integer into max_count
    from public.app_config c
   where c.key = 'event_photos_max_count';
  select (c.value #>> '{}')::integer into uploading_max_count
    from public.app_config c
   where c.key = 'event_photos_uploading_max_count';
  if max_count is null or uploading_max_count is null then
    raise exception 'app_config has no value for event_photos_max_count or event_photos_uploading_max_count';
  end if;

  if (select count(*) from public.event_photos p
       where p.event_id = start_event_photo.event_id) >= max_count then
    raise exception using errcode = 'RD101', message = 'photos_full';
  end if;
  if (select count(*) from public.event_photos p
       where p.event_id = start_event_photo.event_id
         and p.user_id = caller
         and p.uploaded_at is null) >= uploading_max_count then
    raise exception using errcode = 'RD047', message = 'too_many_writes', detail = 'photos';
  end if;
  perform public.check_rate('photos');

  insert into public.event_photos (id, event_id, user_id, width, height, for_cover, free)
  values (start_event_photo.photo_id, start_event_photo.event_id, caller,
          start_event_photo.width, start_event_photo.height,
          start_event_photo.for_cover, not has_plus);

  -- After the insert, which waits for a removal of this id that is under
  -- way, so that removal is seen here.
  if exists (
    select 1 from public.event_photo_trash t
     where t.path = public.event_photo_path(start_event_photo.event_id,
                                            start_event_photo.photo_id, false)
  ) then
    raise exception using
      errcode = 'unique_violation',
      message = 'photo_id was a removed photo''s';
  end if;
end;
$$;

comment on function public.start_event_photo(uuid, uuid, integer, integer, boolean) is
  'Keeps a place on an event for a photo about to be uploaded, under the id the phone made. Only its adder sees it until finish_event_photo. Needs Rounds+, unless it is for the cover (for_cover, the host only). Safe to send again. Errors: RD001 not_signed_in, RD007 event_not_found, RD056 not_host, RD100 photos_need_plus, RD015 event_cancelled, RD101 photos_full, RD047 too_many_writes, 23514 a size out of range, 23505 an id already used, a removed photo''s included.';

revoke all on function public.start_event_photo(uuid, uuid, integer, integer, boolean)
  from public, anon, authenticated;
grant execute on function public.start_event_photo(uuid, uuid, integer, integer, boolean)
  to authenticated;


create or replace function public.finish_event_photo(photo_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Both files are up: everyone who sees the event's photos sees this one.
-- One added for the cover becomes it, in place of the one before. A cover
-- added without Rounds+ (free) that is no longer the cover is then settled,
-- as in set_event_cover: the group has Rounds+ now, and it stays as an
-- ordinary photo; it doesn't, and it is deleted, since such an event holds
-- one picture (event_photos_to_trash lists its files). A photo added with
-- Rounds+ always stays. A free one still uploading is left alone.
-- Sent again it changes nothing. A pass that lapsed since the upload was
-- let in doesn't stop it.
-- Errors, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD102 photo_not_found      no such photo, not the caller's, or on an
--                              event whose photos they no longer see
--   RD103 photo_files_missing  one of its two files isn't in Storage
declare
  caller constant uuid := auth.uid();
  photo record;
  cover_group uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  -- The event's row first, as set_event_cover does, so two covers take
  -- turns and neither waits for the other.
  select e.group_id into cover_group
     from public.events e
    where e.id = (select p.event_id
                    from public.event_photos p
                   where p.id = finish_event_photo.photo_id
                     and p.user_id = caller
                     and p.for_cover)
      for no key update;

  select p.event_id, p.uploaded_at, p.for_cover, p.free into photo
    from public.event_photos p
   where p.id = finish_event_photo.photo_id
     and p.user_id = caller
     and p.event_id = any (public.my_photo_event_ids())
     for update;
  if not found then
    raise exception using errcode = 'RD102', message = 'photo_not_found';
  end if;

  if photo.uploaded_at is not null then
    return;
  end if;

  if (select count(distinct o.name)
        from storage.objects o
       where o.bucket_id = 'event-photos'
         and o.name in (public.event_photo_path(photo.event_id, finish_event_photo.photo_id, false),
                        public.event_photo_path(photo.event_id, finish_event_photo.photo_id, true))) < 2 then
    raise exception using errcode = 'RD103', message = 'photo_files_missing';
  end if;

  update public.event_photos p
     set uploaded_at = now()
   where p.id = finish_event_photo.photo_id;

  if photo.for_cover then
    update public.event_photos p
       set is_cover = false
     where p.event_id = photo.event_id
       and p.is_cover;
    update public.event_photos p
       set is_cover = true
     where p.id = finish_event_photo.photo_id;

    if public.group_has_plus(cover_group) then
      update public.event_photos p
         set free = false
       where p.event_id = photo.event_id
         and p.free
         and p.uploaded_at is not null
         and not p.is_cover;
    else
      delete from public.event_photos p
       where p.event_id = photo.event_id
         and p.free
         and p.uploaded_at is not null
         and not p.is_cover;
    end if;
  end if;
end;
$$;

comment on function public.finish_event_photo(uuid) is
  'Shows a photo to everyone who sees the event''s photos, once its two files are in Storage. One added for the cover becomes the cover, in place of the one before; a cover added without Rounds+ that it replaces is deleted, or stays as a photo if the group has Rounds+ by then. Its adder only. Safe to send again. Errors: RD001 not_signed_in, RD102 photo_not_found, RD103 photo_files_missing.';


create or replace function public.set_event_cover(event_id uuid, photo_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The host picks one of the event's photos as its cover, in place of the
-- one it had, or clears it with a null photo_id. Before the event as well,
-- and with or without Rounds+ (Caleb, Dec 25).
-- A cover added without Rounds+ (free) that is no longer the cover is then
-- settled, as in finish_event_photo: the group has Rounds+ now, and it
-- stays as an ordinary photo; it doesn't, and it is deleted, since such an
-- event holds one picture (event_photos_to_trash lists its files). So in a
-- group without Rounds+ clearing the cover deletes the picture, and with
-- Rounds+ it keeps the photo. A free one still uploading is left alone.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   no such event, or not one whose photos the
--                           caller sees
--   RD056 not_host          the caller isn't the event's host
--   and to pick one:
--   RD015 event_cancelled   the event was cancelled
--   RD102 photo_not_found   no such photo on this event, or still uploading
-- Holds the event's row, so two picks take turns.
#variable_conflict use_column
declare
  caller constant uuid := auth.uid();
  target record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.creator_id, e.group_id, e.status into target
    from public.events e
   where e.id = set_event_cover.event_id
     and e.id = any (public.my_photo_event_ids())
     for no key update;
  if not found then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;
  if target.creator_id <> caller then
    raise exception using errcode = 'RD056', message = 'not_host';
  end if;

  if set_event_cover.photo_id is not null then
    if target.status = 'cancelled' then
      raise exception using errcode = 'RD015', message = 'event_cancelled';
    end if;
    perform 1
       from public.event_photos p
      where p.id = set_event_cover.photo_id
        and p.event_id = set_event_cover.event_id
        and p.uploaded_at is not null
        for update;
    if not found then
      raise exception using errcode = 'RD102', message = 'photo_not_found';
    end if;
  end if;

  update public.event_photos p
     set is_cover = false
   where p.event_id = set_event_cover.event_id
     and p.is_cover
     and p.id is distinct from set_event_cover.photo_id;
  update public.event_photos p
     set is_cover = true
   where p.id = set_event_cover.photo_id
     and not p.is_cover;

  if public.group_has_plus(target.group_id) then
    update public.event_photos p
       set free = false
     where p.event_id = set_event_cover.event_id
       and p.free
       and p.uploaded_at is not null
       and not p.is_cover;
  else
    delete from public.event_photos p
     where p.event_id = set_event_cover.event_id
       and p.free
       and p.uploaded_at is not null
       and not p.is_cover;
  end if;
end;
$$;

comment on function public.set_event_cover(uuid, uuid) is
  'The host makes one of the event''s photos its cover, or clears it with null. One cover per event. With or without Rounds+. With Rounds+ the photo that was the cover stays; a cover added without Rounds+ is deleted once it is no longer the cover, unless the group has Rounds+ by then. Errors: RD001 not_signed_in, RD007 event_not_found, RD056 not_host, RD015 event_cancelled, RD102 photo_not_found.';


create or replace function public.event_photo_may_upload(object_name text)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- True when the file is one of the two of a photo the caller has a place
-- for (start_event_photo), not finished yet, on an event whose photos they
-- still see and whose group still has Rounds+, or for a cover started
-- without it.
  select exists (
    select 1
      from public.event_photos p
      join public.events e on e.id = p.event_id
     where p.id = public.event_photo_id(object_name)
       and object_name in (public.event_photo_path(p.event_id, p.id, false),
                           public.event_photo_path(p.event_id, p.id, true))
       and p.user_id = (select auth.uid())
       and p.uploaded_at is null
       and public.is_group_member(e.group_id)
       and public.can_see_event(e.id)
       and (p.free or public.group_has_plus(e.group_id))
  );
$$;

comment on function public.event_photo_may_upload(text) is
  'For the storage insert policy: whether the caller may upload this file to event-photos. True only for the two files of a photo they started and haven''t finished, on an event whose photos they see, in a group that has Rounds+ or for a cover started without it.';
