-- Photos piece 1 · Part A: event photos on the server
-- (docs/sprints/photos-plan.md, photos-1 Builds 1, 3, 5, 8 and 9, and the
-- cover photos-2 uses). Caleb approved the plan on Dec 25, 2026.
--
-- Photos belong to an event and are kept apart from every chat. The phone
-- makes each one smaller before it sends it, with a small copy for grids,
-- so a photo is one row and two files.
--
-- New tables (names.json and the spec's data model):
--   event_photos       one row per photo: its event, who added it, its size
--                      and whether it is the event's cover
--   event_photo_trash  the files of photos that are gone: the ones still to
--                      delete from Storage, and the ones deleted, whose
--                      names are never used again
--
-- The files, in the private bucket event-photos:
--   <event_id>/<photo_id>.jpg         the photo
--   <event_id>/<photo_id>.small.jpg   the small copy, for grids
-- in lower case, JPEG only, at most 5 MiB each. event_photo_path writes the
-- names and event_photo_id reads them.
--
-- Adding a photo, in three steps:
--   1. start_event_photo keeps a place for it: a row only its adder reads.
--      Every rule about who may add, and the 300 an event holds, is here
--   2. the phone uploads the two files. Storage's insert policy asks
--      event_photo_may_upload: a place the caller kept, on a group that has
--      Rounds+
--   3. finish_event_photo checks both files are there, and everyone who can
--      see the event's photos gets it, live
-- Each step can be sent again. A place not finished in a day is dropped, and
-- one person holds at most event_photos_uploading_max_count of them on an
-- event, so nobody fills it with nothing. A removed photo's id is never
-- taken again, so nobody can put it back from files not deleted yet. A photo
-- on its way when its event is cancelled still arrives.
--
-- Who sees a photo, its row and its files alike: an active member of the
-- event's group who can open the event (its circle included), less the
-- people they blocked, as in chat. So nobody on a one-off, and no guest who
-- isn't a member. A lapsed group still sees and saves its photos and can
-- remove them; it only can't add (Builds 8).
--
-- Deleting the files. Storage's rows can't be deleted with SQL without
-- leaving the file behind, so a deleted photo's file names go to
-- event_photo_trash, however it went: removed, or with its event, its group
-- or its adder's account (Decided 5). kick_clear_photos then wakes the
-- server function clear-photos, which deletes them through the Storage API.
-- Nobody gets a link to a file from the moment its row is gone; a link
-- signed before that works until the file is deleted, in seconds.
--
-- New server functions:
--   my_photo_event_ids         every event whose photos the caller may see
--   event_photo_path           a photo's file name
--   event_photo_id             the photo a file name is for
--   event_photo_may_upload     for the storage insert policy
--   start_event_photo          keeps a place for a photo
--   finish_event_photo         both files are up: everyone sees it
--   remove_event_photo         its adder, the event's host or the group's
--                              owner removes it
--   set_event_cover            the host picks the event's cover, or clears it
--   report_event_photo         reports someone else's photo
--   event_photos_follow_profile  trigger: a deleted account's photos go
--   event_photos_to_trash      trigger: a deleted photo's files are listed
--   kick_clear_photos          wakes clear-photos
--   clear_event_photos         every 15 minutes: drops places never
--                              finished, and wakes clear-photos again if
--                              any file is still waiting
--   event_photo_files_due      clear-photos reads the files to delete
--   event_photo_files_cleared  clear-photos says which are gone
-- and two made again: resolve_report, to know a photo's group, and
-- check_rate, to count photos.
--
-- Also: reports.photo_id and photo_group_id, and in app_config
-- event_photos_max_count (300), event_photos_uploading_max_count (20) and
-- rate_photos_max_count (300 in rate_window_minutes).
--
-- New errors (RD097 to RD099 are left for the parts built beside this one):
--   RD100  photos_need_plus     the event's group doesn't have Rounds+, or
--                               the event has no group
--   RD101  photos_full          the event holds event_photos_max_count
--   RD102  photo_not_found      no such photo, or not one the caller sees
--   RD103  photo_files_missing  finish_event_photo: a file isn't there
--   RD104  not_your_photo       only its adder, the event's host and the
--                               group's owner remove a photo
-- and, as before: RD001 not_signed_in, RD007 event_not_found, RD015
-- event_cancelled, RD029 not_reportable, RD047 too_many_writes (detail
-- photos: too many started this hour, or too many still uploading), RD056
-- not_host, 23514 for a bad size, 23505 for a photo id already used.
-- The next free code after this is RD105.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last,
-- and names every table and function with its schema.


-- app_config -----------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('event_photos_max_count', '300'),
  ('event_photos_uploading_max_count', '20'),
  ('rate_photos_max_count', '300');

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
      || '; event_photos_max_count (the most photos one event holds), event_photos_uploading_max_count (the most one person has uploading to one event) and rate_photos_max_count (the most one person starts in rate_window_minutes).'
      || ending);
end;
$$;


-- Tables ---------------------------------------------------------------------------------

create table public.event_photos (
  -- The phone makes the id, so sending the same photo again is one photo.
  id uuid primary key,
  event_id uuid not null references public.events (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  width integer not null,
  height integer not null,
  is_cover boolean not null default false,
  created_at timestamptz not null default now(),
  uploaded_at timestamptz,
  constraint event_photos_width_in_range check (width between 1 and 10000),
  constraint event_photos_height_in_range check (height between 1 and 10000),
  constraint event_photos_cover_is_uploaded check (not is_cover or uploaded_at is not null)
);

comment on table public.event_photos is
  'A photo on an event (photos-1), apart from any chat. Read by the active members of the event''s group who can open the event, less the people they blocked; a photo still uploading only by its adder. Written only by start_event_photo, finish_event_photo, set_event_cover and remove_event_photo. Its two files are in the private bucket event-photos, named by event_photo_path. Goes with its event, its group and its adder''s account; stays when its adder leaves the group.';
comment on column public.event_photos.user_id is
  'Who added it.';
comment on column public.event_photos.width is
  'The photo''s width in pixels as uploaded, so a screen can lay it out before it loads.';
comment on column public.event_photos.height is
  'The photo''s height in pixels as uploaded.';
comment on column public.event_photos.is_cover is
  'The one photo the host picked as the event''s cover (photos-2), at most one per event. Removing the photo clears the cover.';
comment on column public.event_photos.uploaded_at is
  'When both files were up and everyone could see it. Null while it uploads: it holds a place in the event''s event_photos_max_count, and is dropped after a day.';

create index event_photos_event_idx on public.event_photos (event_id, uploaded_at);
create index event_photos_user_idx on public.event_photos (user_id);
create index event_photos_uploading_idx on public.event_photos (created_at)
  where uploaded_at is null;
create unique index event_photos_one_cover on public.event_photos (event_id) where is_cover;

create table public.event_photo_trash (
  path text primary key,
  clear_after timestamptz not null,
  cleared_at timestamptz
);

comment on table public.event_photo_trash is
  'The files in the bucket event-photos whose photo is gone: to be deleted from Storage by clear-photos, or deleted (cleared_at). A row stays for good, so start_event_photo never takes a removed photo''s id again. Written by the trigger on event_photos. Nobody reads or writes it through the API but the service role''s two functions.';
comment on column public.event_photo_trash.clear_after is
  'When the file may be deleted: at once for a finished photo; an hour later for one still uploading, since Storage can finish an upload it had already let in.';
comment on column public.event_photo_trash.cleared_at is
  'When clear-photos said the file was deleted. Null while it waits.';

create index event_photo_trash_due_idx on public.event_photo_trash (clear_after)
  where cleared_at is null;


-- Reports: a photo -------------------------------------------------------------------------

alter table public.reports
  add column photo_id uuid references public.event_photos (id) on delete set null,
  add column photo_group_id uuid;

comment on column public.reports.photo_id is
  'The reported event photo, set by report_event_photo. Goes null when the photo is removed; the report stays, with who added it.';
comment on column public.reports.photo_group_id is
  'The group of the reported photo''s event, kept when the photo, its event or the group is gone (so no foreign key): the one group resolve_report may remove its adder from. Not read through the API.';

-- One report per person per photo. The second is the foreign key's.
create unique index reports_one_per_photo
  on public.reports (reporter_id, photo_id)
  where photo_id is not null;
create index reports_photo_id_idx on public.reports (photo_id);

-- So the phone can keep a photo its owner reported hidden, as it does a
-- reported message.
grant select (photo_id) on public.reports to authenticated;


-- check_rate: photos ----------------------------------------------------------------------

-- As 20261224030000_write_limits.sql made both, with one more kind.
alter table public.rate_counts
  drop constraint rate_counts_kind_known,
  add constraint rate_counts_kind_known
    check (kind in ('messages', 'reactions', 'answers', 'events', 'event_edits', 'groups',
                    'links', 'expenses', 'devices', 'reports', 'photos',
                    'join_misses', 'guest_misses', 'guest_answers',
                    'web_events_account', 'web_events_address',
                    'email_codes_email', 'email_codes_address', 'email_codes_target',
                    'email_codes_all', 'guest_preview_misses'));

comment on table public.rate_counts is
  'One row per counted write. By user_id: messages, reactions, answers, events, event_edits, groups, links, expenses, devices, reports and photos (check_rate). By a sha256 in address_hash: join_group''s wrong codes (join_misses) and the guest pages'' unknown or ended codes (guest_misses) and answers (guest_answers), of the network address; the web''s one-offs by account (web_events_account, of ''account:'' and the account''s id) and by address (web_events_address); codes sent to an email (email_codes_email, of the email) asked for from an address (email_codes_address), asked for by one web guest or account (email_codes_target, of ''guest:'' or ''account:'' and its id) and all of them together (email_codes_all) (count_by_hash); and link previews of unknown or ended codes from every address together (guest_preview_misses, of ''guest_preview''). Read and written only by check_rate, join_group, count_by_hash and the guest_ functions; nobody reads it through the API. Each counter prunes only its own kinds'' rows older than their window.';

create or replace function public.check_rate(kind text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- kind is messages, reactions, answers, events, event_edits, groups, links,
-- expenses, devices, reports or photos. Reads rate_<kind>_max_count and rate_window_minutes from
-- app_config.
-- No signed-in caller: returns and counts nothing (pg_cron, the dashboard).
-- The callers check sign-in themselves first.
-- Outcomes:
--   RD047 too_many_writes  the caller already has rate_<kind>_max_count
--                          counts of this kind in the window. detail is the
--                          kind. The raise rolls back the whole write
--   returns                the write is counted: one row, after the caller's
--                          rows of this kind that left the window, and up to
--                          100 of anyone's, are deleted
-- One caller's counts of one kind take turns on an advisory lock, so the
-- count and the insert can't be split by another of their writes.
declare
  caller constant uuid := auth.uid();
  max_count integer;
  rate_window interval;
begin
  if caller is null then
    return;
  end if;

  if check_rate.kind is null
     or check_rate.kind not in ('messages', 'reactions', 'answers', 'events', 'event_edits',
                                'groups', 'links', 'expenses', 'devices', 'reports', 'photos')
  then
    raise exception 'check_rate has no limit for kind %', check_rate.kind;
  end if;

  select (c.value #>> '{}')::integer
    into max_count
    from public.app_config c
   where c.key = 'rate_' || check_rate.kind || '_max_count';
  select pg_catalog.make_interval(mins => (c.value #>> '{}')::integer)
    into rate_window
    from public.app_config c
   where c.key = 'rate_window_minutes';
  if max_count is null or rate_window is null then
    raise exception 'app_config has no value for the % rate limit', check_rate.kind;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('check_rate:' || check_rate.kind || ':' || caller::text, 0));

  if (
    select count(*)
      from public.rate_counts r
     where r.user_id = caller
       and r.kind = check_rate.kind
       and r.counted_at > now() - rate_window
  ) >= max_count then
    raise exception using
      errcode = 'RD047',
      message = 'too_many_writes',
      detail = check_rate.kind;
  end if;

  delete from public.rate_counts r
   where r.user_id = caller
     and r.kind = check_rate.kind
     and r.counted_at <= now() - rate_window;
  delete from public.rate_counts r
   where r.id in (
     select stale.id
       from public.rate_counts stale
      where stale.user_id is not null
        and stale.counted_at <= now() - rate_window
      limit 100
        for update skip locked);

  insert into public.rate_counts (kind, user_id) values (check_rate.kind, caller);
end;
$function$;

comment on function public.check_rate(text) is
  'Counts one write of kind (messages, reactions, answers, events, event_edits, groups, links, expenses, devices, reports, photos) by the caller, or refuses it with RD047 too_many_writes (detail: the kind) when they already have rate_<kind>_max_count in the last rate_window_minutes. No caller: counts nothing. Called by send_message, send_group_message, ask_headcount, start_chat_poll, react_to_message, react_to_group_message, answer_headcount, vote_in_chat_poll, headcount_to_event, create_poll, start_group, replace_group_invite, replace_event_link, add_expense, register_device, report_message, report_group_message, report_event_photo, start_event_photo and check_rate_on_insert; nobody may call it from the app.';


-- Who sees an event's photos ---------------------------------------------------------------

create function public.my_photo_event_ids()
returns uuid[]
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- my_event_ids, less what the caller reaches only as a guest or as the host
-- of a one-off: an active member of the event's group, and nobody else.
  select coalesce(pg_catalog.array_agg(e.id), '{}'::uuid[])
    from public.memberships m
    join public.events e on e.group_id = m.group_id
   where m.user_id = (select auth.uid())
     and m.left_at is null
     and e.id = any ((select public.my_event_ids())::uuid[]);
$$;

comment on function public.my_photo_event_ids() is
  'Every event whose photos the caller may see: the events they reach (my_event_ids) in groups they are an active member of. As an array, for the policies'' once-per-query form. Empty when signed out.';

revoke all on function public.my_photo_event_ids() from public, anon, authenticated;
grant execute on function public.my_photo_event_ids() to authenticated;


-- The files' names --------------------------------------------------------------------------

create function public.event_photo_path(event_id uuid, photo_id uuid, small boolean)
returns text
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
  select event_photo_path.event_id::text || '/' || event_photo_path.photo_id::text
         || case when event_photo_path.small then '.small.jpg' else '.jpg' end;
$$;

comment on function public.event_photo_path(uuid, uuid, boolean) is
  'The name of a photo''s file in the bucket event-photos: <event_id>/<photo_id>.jpg, or .small.jpg for the small copy. The app writes the same names (EventPhoto.path).';

revoke all on function public.event_photo_path(uuid, uuid, boolean) from public, anon, authenticated;
grant execute on function public.event_photo_path(uuid, uuid, boolean) to authenticated;

create function public.event_photo_id(object_name text)
returns uuid
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
  select case
    when object_name ~ '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}(\.small)?\.jpg$'
    then pg_catalog.substr(object_name, 38, 36)::uuid
  end;
$$;

comment on function public.event_photo_id(text) is
  'The photo a file name in event-photos is for, or null when the name isn''t one event_photo_path writes. Never fails, so a storage policy can ask it about any name.';

revoke all on function public.event_photo_id(text) from public, anon, authenticated;
grant execute on function public.event_photo_id(text) to authenticated;


-- Access rules: the tables -------------------------------------------------------------------

alter table public.event_photos enable row level security;
alter table public.event_photo_trash enable row level security;

revoke all on table public.event_photos, public.event_photo_trash
  from public, anon, authenticated;

grant select on table public.event_photos to authenticated;

create policy "Members see their events' photos, less the people they blocked"
  on public.event_photos
  for select
  to authenticated
  using (
    event_id = any ((select public.my_photo_event_ids())::uuid[])
    and (uploaded_at is not null or user_id = (select auth.uid()))
    and not exists (
      select 1
        from public.blocks b
       where b.blocker_id = (select auth.uid())
         and b.blocked_id = event_photos.user_id)
  );

-- No insert, update or delete, by grant or by policy: the functions below
-- write. event_photo_trash has neither a grant nor a policy.

-- Live: a finished photo, a removed one and a new cover reach every phone
-- that may read the row.
alter publication supabase_realtime add table public.event_photos;


-- Access rules: the files ----------------------------------------------------------------------

create function public.event_photo_may_upload(object_name text)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- True when the file is one of the two of a photo the caller has a place
-- for (start_event_photo), not finished yet, on an event whose photos they
-- still see and whose group still has Rounds+.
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
       and public.group_has_plus(e.group_id)
  );
$$;

comment on function public.event_photo_may_upload(text) is
  'For the storage insert policy: whether the caller may upload this file to event-photos. True only for the two files of a photo they started and haven''t finished, on an event whose photos they see, in a group that has Rounds+.';

revoke all on function public.event_photo_may_upload(text) from public, anon, authenticated;
grant execute on function public.event_photo_may_upload(text) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('event-photos', 'event-photos', false, 5242880, array['image/jpeg'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- The row's own policy decides who opens a file: the row is read here as
-- the caller. Only the calls that name their files are let in, so nobody
-- lists the bucket (as 20261224030000_write_limits.sql set for the others;
-- an upload reads its own row back).
create policy "Whoever sees an event photo opens its files"
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'event-photos'
    and (select coalesce(storage.operation(), '') in (
           'storage.object.sign', 'storage.object.sign_many',
           'storage.object.get_authenticated',
           'object.get_authenticated_info', 'object.head_authenticated_info',
           'storage.object.upload'))
    and exists (
      select 1
        from public.event_photos p
       where p.id = public.event_photo_id(objects.name)
         and objects.name in (public.event_photo_path(p.event_id, p.id, false),
                              public.event_photo_path(p.event_id, p.id, true)))
  );

create policy "Members of a Rounds+ group add an event photo's files"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'event-photos'
    and (select coalesce(storage.operation(), '') = 'storage.object.upload')
    and public.event_photo_may_upload(name)
  );

-- A plain upload only: a signed upload link or a resumable upload stays
-- good for hours after this check, past a photo's removal. No update and no
-- delete from the phone: a file never changes, and clear-photos deletes it
-- once its photo is gone.


-- Adding a photo ---------------------------------------------------------------------------------

create function public.start_event_photo(event_id uuid, photo_id uuid, width integer, height integer)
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
-- Before, during and after the event alike (Caleb, Dec 25), and while its
-- date is being polled.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   no such event, or the caller doesn't reach it
--   RD100 photos_need_plus  its group doesn't have Rounds+, or it is a
--                           one-off, which has no group
--   RD007 event_not_found   the caller reaches it only as a guest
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
  max_count integer;
  uploading_max_count integer;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select e.group_id, e.status into target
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
  if not public.group_has_plus(target.group_id) then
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

  insert into public.event_photos (id, event_id, user_id, width, height)
  values (start_event_photo.photo_id, start_event_photo.event_id, caller,
          start_event_photo.width, start_event_photo.height);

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

comment on function public.start_event_photo(uuid, uuid, integer, integer) is
  'Keeps a place on an event for a photo about to be uploaded, under the id the phone made. Only its adder sees it until finish_event_photo. Safe to send again. Errors: RD001 not_signed_in, RD007 event_not_found, RD100 photos_need_plus, RD015 event_cancelled, RD101 photos_full, RD047 too_many_writes, 23514 a size out of range, 23505 an id already used, a removed photo''s included.';

revoke all on function public.start_event_photo(uuid, uuid, integer, integer) from public, anon, authenticated;
grant execute on function public.start_event_photo(uuid, uuid, integer, integer) to authenticated;

create function public.finish_event_photo(photo_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Both files are up: everyone who sees the event's photos sees this one.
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
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select p.event_id, p.uploaded_at into photo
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
end;
$$;

comment on function public.finish_event_photo(uuid) is
  'Shows a photo to everyone who sees the event''s photos, once its two files are in Storage. Its adder only. Safe to send again. Errors: RD001 not_signed_in, RD102 photo_not_found, RD103 photo_files_missing.';

revoke all on function public.finish_event_photo(uuid) from public, anon, authenticated;
grant execute on function public.finish_event_photo(uuid) to authenticated;


-- Removing a photo, and the cover ------------------------------------------------------------------

create function public.remove_event_photo(photo_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Removes a photo for everyone, and its files (event_photos_to_trash). Its
-- adder, the event's host or the group's owner (Builds 4). With or without
-- Rounds+. A photo still uploading is its adder's alone.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD102 photo_not_found  no such photo, or on an event whose photos the
--                          caller doesn't see; or someone else's, still
--                          uploading
--   RD104 not_your_photo   none of the three
declare
  caller constant uuid := auth.uid();
  photo record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select p.user_id, e.creator_id, e.group_id into photo
    from public.event_photos p
    join public.events e on e.id = p.event_id
   where p.id = remove_event_photo.photo_id
     and p.event_id = any (public.my_photo_event_ids())
     and (p.uploaded_at is not null or p.user_id = caller);
  if not found then
    raise exception using errcode = 'RD102', message = 'photo_not_found';
  end if;

  if caller not in (photo.user_id, photo.creator_id)
     and not public.is_group_owner(photo.group_id) then
    raise exception using errcode = 'RD104', message = 'not_your_photo';
  end if;

  delete from public.event_photos p where p.id = remove_event_photo.photo_id;
end;
$$;

comment on function public.remove_event_photo(uuid) is
  'Removes a photo and its files for everyone: its adder, the event''s host or the group''s owner. Clears the cover when it was the cover. Errors: RD001 not_signed_in, RD102 photo_not_found, RD104 not_your_photo.';

revoke all on function public.remove_event_photo(uuid) from public, anon, authenticated;
grant execute on function public.remove_event_photo(uuid) to authenticated;

create function public.set_event_cover(event_id uuid, photo_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The host picks one of the event's photos as its cover, in place of the
-- one it had, or clears it with a null photo_id. Before the event as well.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   no such event, or not one whose photos the
--                           caller sees
--   RD056 not_host          the caller isn't the event's host
--   and to pick one:
--   RD100 photos_need_plus  the group doesn't have Rounds+ (Decided 9)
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
    if not public.group_has_plus(target.group_id) then
      raise exception using errcode = 'RD100', message = 'photos_need_plus';
    end if;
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
end;
$$;

comment on function public.set_event_cover(uuid, uuid) is
  'The host makes one of the event''s photos its cover, or clears it with null. One cover per event. Picking needs Rounds+; clearing doesn''t. Errors: RD001 not_signed_in, RD007 event_not_found, RD056 not_host, RD100 photos_need_plus, RD015 event_cancelled, RD102 photo_not_found.';

revoke all on function public.set_event_cover(uuid, uuid) from public, anon, authenticated;
grant execute on function public.set_event_cover(uuid, uuid) to authenticated;


-- Reporting a photo -----------------------------------------------------------------------------------

create function public.report_event_photo(photo_id uuid)
returns uuid
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Writes a report of someone else's photo, with its adder as
-- reported_user_id, and returns the report's id. Reporting the same photo
-- again returns the first report's id and writes nothing. The adder isn't
-- told. The Rounds team opens the photo by its file's name (message_body)
-- while it is there: a report keeps no copy of it.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD102 photo_not_found  no such photo, not one the caller sees, or by
--                          someone they blocked
--   RD029 not_reportable   the photo is the caller's own
--   RD047 too_many_writes  a photo not yet reported, and the caller has made
--                          rate_reports_max_count reports in the last
--                          rate_window_minutes
#variable_conflict use_column
declare
  caller constant uuid := auth.uid();
  adder_id uuid;
  photo_event_id uuid;
  photo_group_id uuid;
  report_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select p.user_id, p.event_id, e.group_id into adder_id, photo_event_id, photo_group_id
    from public.event_photos p
    join public.events e on e.id = p.event_id
   where p.id = report_event_photo.photo_id
     and p.event_id = any (public.my_photo_event_ids())
     and (p.uploaded_at is not null or p.user_id = caller)
     and not exists (
       select 1 from public.blocks b
        where b.blocker_id = caller
          and b.blocked_id = p.user_id);
  if not found then
    raise exception using errcode = 'RD102', message = 'photo_not_found';
  end if;
  if adder_id = caller then
    raise exception using errcode = 'RD029', message = 'not_reportable';
  end if;

  if not exists (
    select 1 from public.reports r
     where r.reporter_id = caller
       and r.photo_id = report_event_photo.photo_id
  ) then
    perform public.check_rate('reports');
  end if;

  -- message_body holds the file's name. It keeps a photo report apart from
  -- a member report once photo_id has gone null (reports_one_open_per_person
  -- counts reports with no message_body).
  insert into public.reports as r (reporter_id, reported_user_id, photo_id, photo_group_id,
                                   message_body)
  values (caller, adder_id, report_event_photo.photo_id, photo_group_id,
          public.event_photo_path(photo_event_id, report_event_photo.photo_id, false))
  on conflict (reporter_id, photo_id) where photo_id is not null do nothing
  returning r.id into report_id;

  if report_id is null then
    select r.id into report_id
      from public.reports r
     where r.reporter_id = caller
       and r.photo_id = report_event_photo.photo_id;
  end if;

  return report_id;
end;
$$;

comment on function public.report_event_photo(uuid) is
  'Reports someone else''s event photo: a report with its adder, its id and its file''s name. A second report of the same photo returns the first. Errors: RD001 not_signed_in, RD102 photo_not_found, RD029 not_reportable, RD047 too_many_writes.';

revoke all on function public.report_event_photo(uuid) from public, anon, authenticated;
grant execute on function public.report_event_photo(uuid) to authenticated;


-- resolve_report: a photo's group ------------------------------------------------------------------

-- As 20261213233320_chat_2_audit_fixes.sql made it, and now removing the
-- adder of a reported photo takes them out of the photo's group and no
-- other, also once the photo is gone.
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
--                  For an event photo (photos-1), its event's group only.
--                  Otherwise a crew message's group (chat-2), when the
--                  reported person is still in it; else the reported
--                  person's active group, provided the reporter is or was a
--                  member of it.
--                  With more than one, the one the reporter joined first,
--                  then by group id (chat-2 audit)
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
--                              or was in, or of the reported photo's group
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

  select r.reporter_id, r.reported_user_id, r.resolved_at, r.message_id, r.photo_group_id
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

    -- An event photo (photos-1): the group of its event, and no other.
    if report.photo_group_id is not null then
      select m.group_id into target_group_id
        from public.memberships m
       where m.group_id = report.photo_group_id
         and m.user_id = report.reported_user_id
         and m.left_at is null;
    end if;

    if target_group_id is null and report.photo_group_id is null then
      select m.group_id into target_group_id
        from public.memberships m
       where m.user_id = report.reported_user_id
         and m.left_at is null
         and exists (
           select 1 from public.memberships x
            where x.group_id = m.group_id
              and x.user_id = report.reporter_id)
       order by (select x.joined_at
                   from public.memberships x
                  where x.group_id = m.group_id
                    and x.user_id = report.reporter_id),
                m.group_id
       limit 1;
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


-- Deleting an account ----------------------------------------------------------------------------------

create function public.event_photos_follow_profile()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- A deleted account takes every photo it added, in every group (Decided 5).
-- Leaving a group takes none.
begin
  delete from public.event_photos p where p.user_id = new.id;
  return null;
end;
$$;

comment on function public.event_photos_follow_profile() is
  'Trigger: a deleted account takes every event photo it added, and their files. Internal.';

revoke all on function public.event_photos_follow_profile()
  from public, anon, authenticated, service_role;

create trigger profiles_event_photos
  after update of deleted_at on public.profiles
  for each row
  when (old.deleted_at is null and new.deleted_at is not null)
  execute function public.event_photos_follow_profile();


-- Deleting the files --------------------------------------------------------------------------------------

create function public.kick_clear_photos()
returns boolean
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- Wakes the server function clear-photos through pg_net, after the
-- transaction commits and never if it rolls back; once per transaction.
-- It is beside send-push and shares its secret, so the address and the
-- secret come from the Vault secrets kick_send_push uses, send_push_url and
-- send_push_secret, and there is nothing more to set up. Returns false and
-- does nothing when either is missing (the local stack): the files wait in
-- event_photo_trash.
declare
  push_url text;
  push_secret text;
begin
  select s.decrypted_secret into push_url
    from vault.decrypted_secrets s
   where s.name = 'send_push_url';
  select s.decrypted_secret into push_secret
    from vault.decrypted_secrets s
   where s.name = 'send_push_secret';

  if coalesce(push_secret, '') = '' or coalesce(push_url, '') !~ '/send-push/?$' then
    return false;
  end if;

  if pg_catalog.current_setting('rounds.clear_photos_kicked', true) = 'on' then
    return true;
  end if;

  perform net.http_post(
    url := pg_catalog.regexp_replace(push_url, '/send-push/?$', '/clear-photos'),
    body := '{}'::jsonb,
    headers := pg_catalog.jsonb_build_object(
      'Content-Type', 'application/json',
      'x-send-push-secret', push_secret),
    timeout_milliseconds := 5000);

  perform pg_catalog.set_config('rounds.clear_photos_kicked', 'on', true);
  return true;
end;
$$;

comment on function public.kick_clear_photos() is
  'Wakes clear-photos through pg_net, at the address of send_push_url with its last part changed, with send_push_secret; once per transaction. Returns false and does nothing when either Vault secret is missing. Internal: only the database''s owner runs it.';

revoke all on function public.kick_clear_photos()
  from public, anon, authenticated, service_role;

create function public.event_photos_to_trash()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- After a delete of event_photos, by whatever way it came: both files of
-- each photo are listed for clear-photos, which is woken. Runs as its
-- owner, as the delete may come from a cascade the caller started.
begin
  insert into public.event_photo_trash (path, clear_after)
  select public.event_photo_path(gone.event_id, gone.id, size.small),
         case when gone.uploaded_at is null then now() + interval '1 hour' else now() end
    from gone
   cross join (values (false), (true)) as size(small)
      on conflict (path) do nothing;

  if exists (select 1 from gone where gone.uploaded_at is not null) then
    perform public.kick_clear_photos();
  end if;
  return null;
end;
$$;

comment on function public.event_photos_to_trash() is
  'Trigger: lists the files of deleted event photos in event_photo_trash and wakes clear-photos. Internal.';

revoke all on function public.event_photos_to_trash()
  from public, anon, authenticated, service_role;

create trigger event_photos_gone
  after delete on public.event_photos
  referencing old table as gone
  for each statement
  execute function public.event_photos_to_trash();

create function public.clear_event_photos()
returns void
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- Drops the places kept for photos that never finished uploading in a day,
-- and wakes clear-photos while any file is due: one that waited its hour,
-- or one an earlier wake couldn't delete.
begin
  delete from public.event_photos p
   where p.uploaded_at is null
     and p.created_at < now() - interval '1 day';

  if exists (select 1 from public.event_photo_trash t where t.cleared_at is null and t.clear_after <= now()) then
    perform public.kick_clear_photos();
  end if;
end;
$$;

comment on function public.clear_event_photos() is
  'Every 15 minutes: drops event photos not finished within a day of starting, and wakes clear-photos while any file is due to be deleted. Internal: only the database''s owner runs it.';

revoke all on function public.clear_event_photos()
  from public, anon, authenticated, service_role;

create function public.event_photo_files_due()
returns setof text
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- At most 1,000, which is what the Storage API deletes in one call.
  select t.path
    from public.event_photo_trash t
   where t.cleared_at is null
     and t.clear_after <= now()
   order by t.clear_after, t.path
   limit 1000;
$$;

comment on function public.event_photo_files_due() is
  'The files clear-photos is to delete from event-photos now, oldest first, 1,000 at a time. The service role only.';

revoke all on function public.event_photo_files_due() from public, anon, authenticated;
grant execute on function public.event_photo_files_due() to service_role;

create function public.event_photo_files_cleared(paths text[])
returns void
language sql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
  update public.event_photo_trash t
     set cleared_at = now()
   where t.path = any (event_photo_files_cleared.paths)
     and t.cleared_at is null
     and t.clear_after <= now();
$$;

comment on function public.event_photo_files_cleared(text[]) is
  'clear-photos has deleted these files from Storage: they are marked cleared, and their names stay used. The service role only.';

revoke all on function public.event_photo_files_cleared(text[]) from public, anon, authenticated;
grant execute on function public.event_photo_files_cleared(text[]) to service_role;

-- cron.schedule with a job name replaces a job of that name, so this can
-- run again.
select cron.schedule(
  'clear_event_photos',
  '*/15 * * * *',
  'select public.clear_event_photos()'
);
