-- Crew and birthdays, finished (Sprint 8): blocks and reports; the group
-- photo (groups.photo_url and the private storage bucket group-photos);
-- renaming, removing, leaving, transferring and a new invite code, each a
-- server function; a person always reads their own memberships, and
-- memberships is published to Realtime so a removal reaches the removed
-- person's phone; profiles.birthday_reminders and the birthday push.
--
-- Who can do what:
--   Signed out (anon): nothing. No privilege on blocks or reports, no
--   function to call, and no storage policy names anon.
--   Signed in (authenticated):
--     - blocks: inserts a block as themselves of someone who shares an
--       active group with them (never themselves), reads and deletes only
--       their own blocks. The blocked person can't read a block, isn't
--       told, and no error, count or function answers differently for
--       them. Nothing else reads blocks until chat (Sprint 9);
--     - reports: inserts a report as themselves of someone who shares an
--       active group with them (never themselves), and reads their own
--       reports, without message_body, resolved_at or resolution. Nobody
--       else reads reports from the app; Caleb reads them in the dashboard.
--       message_id and message_body have no insert grant, so stay null
--       until chat (Sprint 9);
--     - memberships: reads their own rows always, left ones included, so
--       the update that sets their left_at reaches their phone through
--       Realtime. Their own rows say nothing about anyone else. The rest of
--       their group's rows are read under Sprint 1's policy, while they are
--       an active member;
--     - profiles.birthday_reminders: updates their own (the update policy is
--       own-row only) and reads it through birthday_reminders_on(). There
--       is no select grant on the column, so a crewmate can't read it;
--     - group photos: an active member of the group reads its photo objects
--       in group-photos (the app asks the storage API for a signed URL);
--       only the group's owner adds, replaces and deletes them, and sets
--       groups.photo_url (set_group_photo);
--     - the owner renames the group (rename_group), removes a member
--       (remove_member) and transfers ownership (transfer_ownership); any
--       active member but the owner leaves (leave_group); any active member
--       makes a new invite code (replace_group_invite). groups, memberships
--       and group_invites are still never written directly.
--   Nobody from the app, nor the service role, runs resolve_report,
--   queue_birthday_pushes or remove_from_group: only the database's owner
--   (the dashboard's SQL editor, pg_cron and the functions here).
--
-- Every policy here asks Sprint 1's one helper, public.is_group_member,
-- whether the caller has a row in memberships with no left_at, directly or
-- through the helpers built on it: is_group_owner (the group's owner, and
-- an active member) and shares_group_with (the person is an active member
-- of a group the caller is in).
--
-- Removing and leaving set left_at, and take effect at once: every policy
-- keys on is_group_member, so the person stops reading the group, its
-- events, replies, polls, Secret Santa, invites and other people's
-- profiles in the same moment. Sprint 6's memberships_reminders_moved
-- trigger rebuilds their reminders, which deletes the ones still to come,
-- and notify_people and send-push both skip a person who isn't an active
-- member, so nothing more reaches them about the group. Their past rows
-- (replies, votes, nudges, notifications) stay, so shares still point at a
-- person. Removing (remove_member, and resolve_report's remove_member)
-- also revokes the group's live invite, so the removed person can't walk
-- back in with the code they saw: they come back only with a code made
-- after they went. Leaving doesn't revoke it. join_group already gives a
-- returning person their old row back, as a member, with a fresh
-- joined_at, so they sort last in join order, as someone new would.
--
-- The group photo: one object in the private bucket group-photos, at
--   <group_id>/<file name>      e.g. 3f0c...e1/6b7a...90.jpg
-- the group's id in lower case, then one segment, no deeper folders. The
-- owner uploads it through the storage API, then calls set_group_photo with
-- that path, which checks the object is there and saves the path in
-- groups.photo_url (a path in the bucket, not a URL). The app deletes the
-- old object itself afterwards. Members read groups.photo_url and ask the
-- storage API for a signed URL to show it. JPEG, PNG, WebP or HEIC, at most
-- 5 MiB.
--
-- The birthday push (kind birthday): at 09:00 on someone's birthday, in
-- each recipient's own zone, every other active member of their group with
-- birthday_reminders on is told, once a year. The recipient's zone is the
-- one on their most recently registered phone (device_tokens), or UTC with
-- no phone. A Feb 29 birthday is told on Feb 28 in a year with no Feb 29.
-- queue_birthday_pushes runs every 15 minutes on pg_cron, so a push lands
-- by 09:15. notifications.data for it is actor_name (the birthday person's
-- first name, from notify_people) and year (the calendar year of the
-- birthday being told about); actor_id is the birthday person. Never their
-- year of birth or age.
--
-- Errors the server functions raise. The app tells outcomes apart by the
-- SQLSTATE (PostgREST returns it as "code"); the message is a stable key,
-- never words to show. RD001 to RD020 are listed at the top of the earlier
-- migrations. New here:
--   RD021  not_owner            the caller is an active member of the group,
--                               but not its owner: rename_group,
--                               remove_member, transfer_ownership,
--                               set_group_photo
--   RD022  owner_must_transfer  the person is the group's owner, so can't go
--                               until ownership is transferred: leave_group
--                               for the owner, resolve_report's
--                               remove_member when the reported person owns
--                               the group
--   RD023  member_not_found     the person named isn't an active member of
--                               the group, or is the caller: remove_member,
--                               transfer_ownership; resolve_report when the
--                               reported person isn't an active member of a
--                               group the reporter is or was in
--   RD024  photo_not_found      set_group_photo was given a path with no
--                               object in group-photos
--   RD025  report_not_found     resolve_report: no report has that id
--   RD026  report_resolved      resolve_report: the report is already
--                               resolved
-- Used again here: RD001 not_signed_in, RD006 not_a_member (every server
-- function here), 23514 check_violation (a group name, as start_group; a
-- photo path that isn't <group_id>/<file name>; a resolve_report action that
-- isn't dismiss or remove_member).
-- The next free code is RD027.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema, as Sprint 1's do (see the
-- top of 20261128163602_create_crew_and_invites.sql for why).


-- profiles: birthday reminders -------------------------------------------------

alter table public.profiles
  add column birthday_reminders boolean not null default true;

comment on table public.profiles is
  'One row per auth user: first name and birthday. A person reads their own row and those of people who share an active group with them. Nobody reads birth_year, inbox_seen_at or birthday_reminders directly.';
comment on column public.profiles.birthday_reminders is
  'Whether the person is told about crewmates'' birthdays (the birthday push). On by default. Updated by its owner; no select grant, so read with birthday_reminders_on(). Settings (Sprint 11) shows it.';

-- Own row only: the update policy is id = auth.uid(). No select grant, so a
-- crewmate can't read anyone's switch, and the owner reads it through
-- birthday_reminders_on().
grant update (birthday_reminders) on public.profiles to authenticated;


-- groups: the photo -----------------------------------------------------------

alter table public.groups
  add column photo_url text,
  add constraint groups_photo_url_in_group
    check (photo_url is null or photo_url ~ ('^' || id::text || '/[^/]+$'));

comment on table public.groups is
  'One row in v1. Read by its active members. Written only by start_group, rename_group, transfer_ownership and set_group_photo.';
comment on column public.groups.photo_url is
  'The group photo''s path in the private storage bucket group-photos, <group_id>/<file name>; not a URL. Null: the letter tile. Members get a signed URL for it from the storage API. Set only by set_group_photo.';


-- memberships: your own rows, and Realtime --------------------------------------

comment on table public.memberships is
  'The anchor for every access rule: an active member has a row with no left_at. Read by the group''s active members, and by each person for their own rows always. Written only by start_group, join_group, remove_member, leave_group, transfer_ownership and resolve_report.';

-- Your own rows only: a policy that answers for user_id = auth.uid() says
-- nothing about anyone else. Policies are ORed, so active members still
-- read their whole group under Sprint 1's.
create policy "People read their own memberships"
  on public.memberships
  for select
  to authenticated
  using (user_id = (select auth.uid()));

-- Realtime applies the select policies to each change, so the removed
-- person hears their own row's left_at being set, and active members hear
-- their group's rows change. The phone reads the new row of an update, and
-- a membership is never deleted from the app, so the default replica
-- identity (the primary key) is enough.
alter publication supabase_realtime add table public.memberships;


-- notifications: the birthday kind --------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known check (kind in (
    'event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge', 'santa_nudge',
    'santa_drawn', 'reminder', 'poll_new', 'poll_nudge', 'poll_picked', 'birthday'));

comment on column public.notifications.kind is
  'event_new, event_changed, event_cancelled, rsvp_nudge, santa_nudge, santa_drawn, reminder, poll_new, poll_nudge, poll_picked or birthday.';
comment on column public.notifications.data is
  'Snapshots, so the row reads the same later: title, starts_at (UTC ISO 8601) or starts_on, time_zone, actor_name; changed (time, place) for event_changed; lead (week, day, hours) for reminder. A poll has no day, so poll_new and poll_nudge carry neither starts_at nor starts_on; poll_picked carries the picked one. birthday has no event: actor_name (the birthday person''s first name) and year (the calendar year of the birthday), never a year of birth or age. Exact moments, never written-out times.';
comment on column public.notifications.actor_id is
  'Who did it: the host for an event, a nudge or a draw; the birthday person for birthday. Null for a reminder.';

-- One birthday push per person told, birthday person and year. A backstop:
-- queue_birthday_pushes checks first, and uses this to look.
create unique index notifications_one_birthday_per_year
  on public.notifications (user_id, actor_id, (data ->> 'year'))
  where kind = 'birthday';


-- Tables ---------------------------------------------------------------------

create table public.blocks (
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),

  primary key (blocker_id, blocked_id),
  constraint blocks_not_self check (blocker_id <> blocked_id)
);

comment on table public.blocks is
  'Who has blocked whom. Hides the blocked person''s chat messages from the blocker only, once chat exists (Sprint 9). Read, added and deleted by the blocker alone; the blocked person can''t read it or tell it is there. Both stay in the group.';
comment on column public.blocks.blocker_id is
  'Who blocked: always the caller who inserted it.';
comment on column public.blocks.blocked_id is
  'Who is blocked: someone who shared an active group with the blocker when they blocked.';
comment on column public.blocks.created_at is
  'When they blocked.';

create index blocks_blocked_id_idx on public.blocks (blocked_id);

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  reported_user_id uuid not null references public.profiles (id) on delete cascade,
  -- No foreign key: event_messages comes in Sprint 9, and the message is
  -- deleted 7 days after its event while the report stays.
  message_id uuid,
  message_body text,
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  -- New beyond the data model: what resolve_report did.
  resolution text,

  constraint reports_not_self check (reporter_id <> reported_user_id),
  constraint reports_resolution_known check (resolution in ('dismissed', 'member_removed')),
  constraint reports_resolved_together check ((resolved_at is null) = (resolution is null))
);

comment on table public.reports is
  'A reported member, or (from Sprint 9) a reported message. Added by the reporter; read from the app by its reporter only, so a reported message stays hidden for them. Caleb reads every report in the dashboard and resolves it with resolve_report.';
comment on column public.reports.reporter_id is
  'Who reported: always the caller who inserted it.';
comment on column public.reports.reported_user_id is
  'Who is reported: someone who shared an active group with the reporter when they reported.';
comment on column public.reports.message_id is
  'The reported chat message, from Sprint 9. No foreign key: the message is deleted with its chat. Null until then; no insert grant yet.';
comment on column public.reports.message_body is
  'A copy of the reported message''s text, kept after the chat is deleted. From Sprint 9; no insert or select grant yet.';
comment on column public.reports.created_at is
  'When it was reported.';
comment on column public.reports.resolved_at is
  'When resolve_report handled it. Null: still open. Not readable from the app.';
comment on column public.reports.resolution is
  'dismissed or member_removed: what resolve_report did. Set exactly when resolved_at is. Not readable from the app.';

create index reports_reporter_id_idx on public.reports (reporter_id);
create index reports_reported_user_id_idx on public.reports (reported_user_id);
create index reports_open_idx on public.reports (created_at) where resolved_at is null;


-- Helpers built on is_group_member ---------------------------------------------

-- True when the caller owns this group and is an active member of it.
-- Security definer, so a policy that calls it doesn't recurse into groups'
-- own row-level security. It only ever answers for the caller.
create function public.is_group_owner(group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
  select public.is_group_member(is_group_owner.group_id)
     and exists (
       select 1
         from public.groups g
        where g.id = is_group_owner.group_id
          and g.owner_id = auth.uid()
     );
$$;

comment on function public.is_group_owner(uuid) is
  'True when the caller is this group''s owner and an active member of it. Built on is_group_member; only ever answers for the caller.';

revoke all on function public.is_group_owner(uuid) from public, anon, authenticated;
grant execute on function public.is_group_owner(uuid) to authenticated;

-- True when this person is an active member of a group the caller is an
-- active member of. False for nobody (null). The caller themselves is true
-- while they are in a group; the policies that use it refuse self apart.
create function public.shares_group_with(person_id uuid)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
  select exists (
    select 1
      from public.memberships m
     where m.user_id = shares_group_with.person_id
       and m.left_at is null
       and public.is_group_member(m.group_id)
  );
$$;

comment on function public.shares_group_with(uuid) is
  'True when the person is an active member of a group the caller is an active member of. Built on is_group_member; tells the caller nothing their crewmates'' profiles don''t.';

revoke all on function public.shares_group_with(uuid) from public, anon, authenticated;
grant execute on function public.shares_group_with(uuid) to authenticated;

-- The group a group-photos object belongs to: the uuid that is its path's
-- first segment, when the path is exactly <lower-case uuid>/<file name>.
-- Null for any other path, so a policy never fails on a strange name.
create function public.group_photo_group_id(object_name text)
returns uuid
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
  select case
           when object_name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[^/]+$'
           then pg_catalog.split_part(object_name, '/', 1)::uuid
         end;
$$;

comment on function public.group_photo_group_id(text) is
  'The group id a group-photos object path belongs to: its first segment, when the path is <lower-case group id>/<file name>; null otherwise. Used by the storage policies and set_group_photo.';

revoke all on function public.group_photo_group_id(text) from public, anon, authenticated;
grant execute on function public.group_photo_group_id(text) to authenticated;


-- Access rules: blocks and reports --------------------------------------------

alter table public.blocks enable row level security;
alter table public.reports enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
-- Take them all back, then give back only what each role needs.
revoke all on table public.blocks, public.reports from public, anon, authenticated;

-- blocks: read, add and delete; never change. created_at is the server's.
grant select, delete on table public.blocks to authenticated;
grant insert (blocker_id, blocked_id) on public.blocks to authenticated;

-- reports: add and read back, never change or delete. Nothing about how a
-- report was handled is readable, and message_id and message_body wait for
-- chat (Sprint 9).
grant select (id, reporter_id, reported_user_id, message_id, created_at)
  on public.reports to authenticated;
grant insert (reporter_id, reported_user_id) on public.reports to authenticated;

create policy "Blockers read their own blocks"
  on public.blocks
  for select
  to authenticated
  using (blocker_id = (select auth.uid()));

create policy "People block someone in their group"
  on public.blocks
  for insert
  to authenticated
  with check (
    blocker_id = (select auth.uid())
    and blocked_id <> (select auth.uid())
    and public.shares_group_with(blocked_id)
  );

create policy "Blockers unblock"
  on public.blocks
  for delete
  to authenticated
  using (blocker_id = (select auth.uid()));

create policy "Reporters read their own reports"
  on public.reports
  for select
  to authenticated
  using (reporter_id = (select auth.uid()));

create policy "People report someone in their group"
  on public.reports
  for insert
  to authenticated
  with check (
    reporter_id = (select auth.uid())
    and reported_user_id <> (select auth.uid())
    and public.shares_group_with(reported_user_id)
  );


-- Storage: group photos --------------------------------------------------------

-- Private: every read goes through a policy and a signed URL.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('group-photos', 'group-photos', false, 5242880,
        array['image/jpeg', 'image/png', 'image/webp', 'image/heic'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

create policy "Members read their group's photos"
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'group-photos'
    and public.is_group_member(public.group_photo_group_id(name))
  );

create policy "Owners add their group's photo"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'group-photos'
    and public.is_group_owner(public.group_photo_group_id(name))
  );

create policy "Owners replace their group's photo"
  on storage.objects
  for update
  to authenticated
  using (
    bucket_id = 'group-photos'
    and public.is_group_owner(public.group_photo_group_id(name))
  )
  with check (
    bucket_id = 'group-photos'
    and public.is_group_owner(public.group_photo_group_id(name))
  );

create policy "Owners delete their group's photo"
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'group-photos'
    and public.is_group_owner(public.group_photo_group_id(name))
  );


-- Internal functions ---------------------------------------------------------

-- remove_from_group: how a person is removed, by the owner or by
-- resolve_report.
create function public.remove_from_group(target_group_id uuid, target_user_id uuid)
returns void
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- Sets the person's left_at, when they are an active member, and revokes
-- the group's live invite, so the code they saw no longer lets them back
-- in: they come back with a code made after this. The memberships trigger
-- deletes their reminders still to come. The callers check who may do it,
-- and hold the group's row.
-- Runs as its caller, which can only be the database's owner: remove_member
-- and resolve_report.
begin
  update public.memberships m
     set left_at = now()
   where m.group_id = target_group_id
     and m.user_id = target_user_id
     and m.left_at is null;

  update public.group_invites gi
     set revoked_at = now()
   where gi.group_id = target_group_id
     and gi.revoked_at is null;
end;
$$;

comment on function public.remove_from_group(uuid, uuid) is
  'Sets an active member''s left_at and revokes the group''s live invite. Internal: only the database''s owner runs it, through remove_member and resolve_report.';

revoke all on function public.remove_from_group(uuid, uuid)
  from public, anon, authenticated, service_role;


-- Server functions -----------------------------------------------------------

-- rename_group: the owner renames the group.
create function public.rename_group(group_id uuid, new_name text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The name is trimmed here, and checked as start_group's is: the groups
-- name constraints and group_name_max_length (the groups_name_max_length
-- trigger). The same name again succeeds and changes nothing.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     the caller isn't an active member of the group, or
--                          there is no such group
--   RD021 not_owner        the caller isn't the group's owner
--   23514 check_violation  the name is empty once trimmed, more than one
--                          line, invisible, has a text-direction control, or
--                          is longer than group_name_max_length
-- Holds the group's row, so it takes turns with a transfer. One write.
declare
  caller constant uuid := auth.uid();
  current_owner uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(rename_group.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  select g.owner_id into current_owner
    from public.groups g
   where g.id = rename_group.group_id
     for no key update;

  if current_owner is distinct from caller then
    raise exception using errcode = 'RD021', message = 'not_owner';
  end if;

  update public.groups g
     set name = pg_catalog.regexp_replace(coalesce(new_name, ''), '^\s+|\s+$', '', 'g')
   where g.id = rename_group.group_id;
end;
$$;

comment on function public.rename_group(uuid, text) is
  'The owner renames the group; the name is trimmed and checked as start_group''s. Errors: RD001 not_signed_in, RD006 not_a_member, RD021 not_owner, 23514 bad name.';

revoke all on function public.rename_group(uuid, text) from public, anon, authenticated;
grant execute on function public.rename_group(uuid, text) to authenticated;

-- remove_member: the owner removes someone.
create function public.remove_member(group_id uuid, member_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Sets the member's left_at, and revokes the group's live invite
-- (remove_from_group). From that moment they read nothing of the group;
-- their reminders still to come are deleted. They can come back with a
-- code made after this.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD006 not_a_member      the caller isn't an active member of the group,
--                           or there is no such group
--   RD021 not_owner         the caller isn't the group's owner
--   RD023 member_not_found  member_id is the caller, or isn't an active
--                           member of the group
-- Holds the group's row, so it takes turns with a transfer, a leave and
-- another removal. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  current_owner uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(remove_member.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  select g.owner_id into current_owner
    from public.groups g
   where g.id = remove_member.group_id
     for no key update;

  if current_owner is distinct from caller then
    raise exception using errcode = 'RD021', message = 'not_owner';
  end if;

  if member_id is null
     or member_id = caller
     or not exists (
       select 1 from public.memberships m
        where m.group_id = remove_member.group_id
          and m.user_id = remove_member.member_id
          and m.left_at is null)
  then
    raise exception using errcode = 'RD023', message = 'member_not_found';
  end if;

  perform public.remove_from_group(remove_member.group_id, remove_member.member_id);
end;
$$;

comment on function public.remove_member(uuid, uuid) is
  'The owner removes an active member: sets their left_at, so they lose the group at once, and revokes the live invite. They can rejoin with a newer code. Errors: RD001 not_signed_in, RD006 not_a_member, RD021 not_owner, RD023 member_not_found.';

revoke all on function public.remove_member(uuid, uuid) from public, anon, authenticated;
grant execute on function public.remove_member(uuid, uuid) to authenticated;

-- leave_group: the caller leaves.
create function public.leave_group(group_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Sets the caller's left_at. From that moment they read nothing of the
-- group; their reminders still to come are deleted. The live invite stays.
-- They can come back with a live code. The owner can't leave until they
-- have transferred ownership, so an owner alone in the group can't leave.
-- Errors, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD006 not_a_member         the caller isn't an active member of the
--                              group, or there is no such group
--   RD022 owner_must_transfer  the caller owns the group
-- Holds the group's row, so it takes turns with a transfer and a removal.
-- One write.
declare
  caller constant uuid := auth.uid();
  current_owner uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(leave_group.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  select g.owner_id into current_owner
    from public.groups g
   where g.id = leave_group.group_id
     for no key update;

  -- Asked again under the lock: a removal may have landed meanwhile.
  if not public.is_group_member(leave_group.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if current_owner = caller then
    raise exception using errcode = 'RD022', message = 'owner_must_transfer';
  end if;

  update public.memberships m
     set left_at = now()
   where m.group_id = leave_group.group_id
     and m.user_id = caller
     and m.left_at is null;
end;
$$;

comment on function public.leave_group(uuid) is
  'The caller leaves the group: sets their left_at, so they lose it at once. The owner is refused until they transfer ownership. Errors: RD001 not_signed_in, RD006 not_a_member, RD022 owner_must_transfer.';

revoke all on function public.leave_group(uuid) from public, anon, authenticated;
grant execute on function public.leave_group(uuid) to authenticated;

-- transfer_ownership: the owner hands the group to another member.
create function public.transfer_ownership(group_id uuid, new_owner_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Moves groups.owner_id to new_owner_id, makes their membership owner and
-- the caller's member. The caller stays an active member.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD006 not_a_member      the caller isn't an active member of the group,
--                           or there is no such group
--   RD021 not_owner         the caller isn't the group's owner, which is
--                           also what the second of two transfers at once
--                           gets
--   RD023 member_not_found  new_owner_id is the caller, or isn't an active
--                           member of the group
-- Holds the group's row and reads its owner under that hold, so two
-- transfers, or a transfer and a leave, take turns. All the writes happen,
-- or none do.
declare
  caller constant uuid := auth.uid();
  current_owner uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(transfer_ownership.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  select g.owner_id into current_owner
    from public.groups g
   where g.id = transfer_ownership.group_id
     for no key update;

  if current_owner is distinct from caller then
    raise exception using errcode = 'RD021', message = 'not_owner';
  end if;

  if new_owner_id is null
     or new_owner_id = caller
     or not exists (
       select 1 from public.memberships m
        where m.group_id = transfer_ownership.group_id
          and m.user_id = transfer_ownership.new_owner_id
          and m.left_at is null)
  then
    raise exception using errcode = 'RD023', message = 'member_not_found';
  end if;

  update public.groups g
     set owner_id = transfer_ownership.new_owner_id
   where g.id = transfer_ownership.group_id;

  update public.memberships m
     set role = case when m.user_id = transfer_ownership.new_owner_id then 'owner' else 'member' end
   where m.group_id = transfer_ownership.group_id
     and m.user_id in (caller, transfer_ownership.new_owner_id);
end;
$$;

comment on function public.transfer_ownership(uuid, uuid) is
  'The owner makes another active member the owner: groups.owner_id and both memberships'' roles move together, and the old owner stays as a member. Errors: RD001 not_signed_in, RD006 not_a_member, RD021 not_owner, RD023 member_not_found.';

revoke all on function public.transfer_ownership(uuid, uuid) from public, anon, authenticated;
grant execute on function public.transfer_ownership(uuid, uuid) to authenticated;

-- replace_group_invite: Make a new code.
create function public.replace_group_invite(group_id uuid)
returns table (code text, expires_at timestamptz)
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Any active member can, as any member can invite. Revokes the group's
-- unrevoked invite, live or not, and makes a fresh one good for 7 days.
-- From then on join_group refuses the old code (RD005 invite_code_expired).
-- Returns the new code and when it expires.
-- Errors:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   the caller isn't an active member of the group, or
--                        there is no such group
-- Holds the group's row, so it takes turns with group_invite and another
-- replace. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  attempts integer := 0;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(replace_group_invite.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  perform 1 from public.groups g where g.id = replace_group_invite.group_id for no key update;

  update public.group_invites gi
     set revoked_at = now()
   where gi.group_id = replace_group_invite.group_id
     and gi.revoked_at is null;

  -- A new code that happens to match an old one is drawn again.
  loop
    attempts := attempts + 1;
    if attempts > 10 then
      raise exception 'could not draw an unused invite code';
    end if;

    insert into public.group_invites as gi (group_id, code, created_by, expires_at)
    values (replace_group_invite.group_id, public.new_invite_code(), caller,
            now() + interval '7 days')
    on conflict on constraint group_invites_code_key do nothing
    returning gi.code, gi.expires_at into code, expires_at;

    exit when found;
  end loop;

  return next;
end;
$$;

comment on function public.replace_group_invite(uuid) is
  'Make a new code: revokes the group''s live invite and returns a fresh code good for 7 days, with when it expires. The old code is refused from then on. Any active member. Errors: RD001 not_signed_in, RD006 not_a_member.';

revoke all on function public.replace_group_invite(uuid) from public, anon, authenticated;
grant execute on function public.replace_group_invite(uuid) to authenticated;

-- set_group_photo: the owner sets or clears the group photo.
create function public.set_group_photo(group_id uuid, photo_path text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- photo_path is the object's path in group-photos, <group_id>/<file name>,
-- uploaded first through the storage API; null clears the photo. The old
-- object isn't touched: the app deletes it once this succeeds.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     the caller isn't an active member of the group,
--                          or there is no such group
--   RD021 not_owner        the caller isn't the group's owner
--   23514 check_violation  photo_path isn't <this group's id>/<file name>
--                          (constraint groups_photo_url_in_group)
--   RD024 photo_not_found  no object in group-photos has that path
-- Holds the group's row, so it takes turns with a transfer. One write.
declare
  caller constant uuid := auth.uid();
  current_owner uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(set_group_photo.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  select g.owner_id into current_owner
    from public.groups g
   where g.id = set_group_photo.group_id
     for no key update;

  if current_owner is distinct from caller then
    raise exception using errcode = 'RD021', message = 'not_owner';
  end if;

  if photo_path is not null then
    if public.group_photo_group_id(photo_path) is distinct from set_group_photo.group_id then
      raise exception using
        errcode = 'check_violation',
        message = 'photo_path must be <group_id>/<file name>',
        table = 'groups',
        column = 'photo_url',
        constraint = 'groups_photo_url_in_group';
    end if;

    if not exists (
      select 1 from storage.objects o
       where o.bucket_id = 'group-photos'
         and o.name = set_group_photo.photo_path
    ) then
      raise exception using errcode = 'RD024', message = 'photo_not_found';
    end if;
  end if;

  update public.groups g
     set photo_url = set_group_photo.photo_path
   where g.id = set_group_photo.group_id;
end;
$$;

comment on function public.set_group_photo(uuid, text) is
  'The owner sets the group photo to an object already uploaded to group-photos at <group_id>/<file name>, or clears it with null. Saves the path in groups.photo_url; the app deletes the old object. Errors: RD001 not_signed_in, RD006 not_a_member, RD021 not_owner, 23514 a path outside the group, RD024 photo_not_found.';

revoke all on function public.set_group_photo(uuid, text) from public, anon, authenticated;
grant execute on function public.set_group_photo(uuid, text) to authenticated;

-- birthday_reminders_on: the caller's own birthday switch.
create function public.birthday_reminders_on()
returns boolean
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Null when the caller has no profile yet.
-- Errors:
--   RD001 not_signed_in  no signed-in caller
-- Runs as its owner, because nobody has a select grant on the column.
declare
  caller constant uuid := auth.uid();
  switch_on boolean;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select p.birthday_reminders into switch_on
    from public.profiles p
   where p.id = caller;
  return switch_on;
end;
$$;

comment on function public.birthday_reminders_on() is
  'Whether the caller''s birthday pushes are on; null with no profile. Errors: RD001 not_signed_in.';

revoke all on function public.birthday_reminders_on() from public, anon, authenticated;
grant execute on function public.birthday_reminders_on() to authenticated;


-- Owner-only functions -------------------------------------------------------

-- resolve_report: Caleb handles a report, from the dashboard.
create function public.resolve_report(report_id uuid, action text)
returns void
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- action:
--   dismiss        nothing else changes
--   remove_member  the reported person is removed from the group they share
--                  with the reporter, as the owner's remove does
--                  (remove_from_group: left_at set, the live invite revoked).
--                  That group is the reported person's active one, provided
--                  the reporter is or was a member of it
-- Then the report's resolved_at is set, with resolution dismissed or
-- member_removed. Removing a message comes with chat (Sprint 9).
-- Errors, checked in this order:
--   23514 check_violation      action isn't dismiss or remove_member
--   RD025 report_not_found     no report has that id
--   RD026 report_resolved      the report is already resolved
--   RD023 member_not_found     remove_member, and the reported person isn't
--                              an active member of a group the reporter is
--                              or was in
--   RD022 owner_must_transfer  remove_member, and the reported person owns
--                              that group: ownership has to move first
-- Runs as its caller, which can only be the database's owner (the grants
-- below). All the writes happen, or none do.
declare
  report record;
  target_group_id uuid;
  current_owner uuid;
begin
  if action is null or action not in ('dismiss', 'remove_member') then
    raise exception using
      errcode = 'check_violation',
      message = 'action must be dismiss or remove_member',
      constraint = 'resolve_report_action_known';
  end if;

  select r.reporter_id, r.reported_user_id, r.resolved_at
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
    select m.group_id into target_group_id
      from public.memberships m
     where m.user_id = report.reported_user_id
       and m.left_at is null
       and exists (
         select 1 from public.memberships x
          where x.group_id = m.group_id
            and x.user_id = report.reporter_id);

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
$$;

comment on function public.resolve_report(uuid, text) is
  'Resolves a report from the dashboard: dismiss, or remove_member (removes the reported person from the group they share with the reporter, as remove_member does). Sets resolved_at and resolution. Nobody from the app, nor the service role, may run it. Errors: 23514 a bad action, RD025 report_not_found, RD026 report_resolved, RD023 member_not_found, RD022 owner_must_transfer.';

revoke all on function public.resolve_report(uuid, text)
  from public, anon, authenticated, service_role;

-- queue_birthday_pushes: tells people about their crewmates' birthdays. Run
-- by pg_cron (below). Returns how many notifications it wrote.
create function public.queue_birthday_pushes(at timestamptz default now())
returns integer
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- For each active member with birthday_reminders on (the person told): the
-- local time at at in their zone, which is the zone of their most recently
-- registered phone, or UTC with none. When that local time is 09:00 or
-- later, every other active member of their group whose birthday is that
-- local date gets them a birthday notification, actor the birthday person,
-- data year the local date's year, unless they already have one for that
-- person and year. A Feb 29 birthday is Feb 28 in a year without a Feb 29.
-- notify_people adds actor_name and checks active membership again.
-- Two runs at once take turns on one lock, so nobody is told twice.
-- Runs as its caller, which can only be the database's owner (the grants
-- below), so row-level security doesn't apply.
declare
  made integer;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('queue_birthday_pushes', 0));

  with told as (
    select m.user_id, m.group_id,
           (queue_birthday_pushes.at at time zone coalesce(
              (select d.time_zone
                 from public.device_tokens d
                where d.user_id = m.user_id
                order by d.updated_at desc, d.token
                limit 1),
              'UTC')) as local_time
      from public.memberships m
      join public.profiles p on p.id = m.user_id
     where m.left_at is null
       and p.birthday_reminders
  ),
  due as (
    select t.user_id as person_told,
           b.user_id as birthday_person,
           pg_catalog.date_part('year', t.local_time)::integer as birthday_year
      from told t
      join public.memberships b
        on b.group_id = t.group_id
       and b.left_at is null
       and b.user_id <> t.user_id
      join public.profiles bp on bp.id = b.user_id
     where t.local_time::time >= time '09:00'
       and (
         (bp.birth_month = pg_catalog.date_part('month', t.local_time)
          and bp.birth_day = pg_catalog.date_part('day', t.local_time))
         or (bp.birth_month = 2 and bp.birth_day = 29
             and pg_catalog.date_part('month', t.local_time) = 2
             and pg_catalog.date_part('day', t.local_time) = 28
             -- No Feb 29 this year: the day before Mar 1 is the 28th.
             and pg_catalog.date_part('day',
                   pg_catalog.make_date(pg_catalog.date_part('year', t.local_time)::integer, 3, 1)
                   - 1) = 28)
       )
       and not exists (
         select 1 from public.notifications n
          where n.kind = 'birthday'
            and n.user_id = t.user_id
            and n.actor_id = b.user_id
            and (n.data ->> 'year') = pg_catalog.date_part('year', t.local_time)::integer::text)
  ),
  batches as (
    select d.birthday_person, d.birthday_year,
           pg_catalog.array_agg(d.person_told order by d.person_told) as people
      from due d
     group by d.birthday_person, d.birthday_year
  )
  select coalesce(sum(public.notify_people(
           b.people, 'birthday', null, b.birthday_person,
           pg_catalog.jsonb_build_object('year', b.birthday_year))), 0)::integer
    into made
    from batches b;

  return made;
end;
$$;

comment on function public.queue_birthday_pushes(timestamptz) is
  'Writes a birthday notification, once a year, to each active member with birthday_reminders on for every other active member of their group whose birthday it is in their zone (latest phone''s, else UTC), from 09:00 there. Feb 29 is told on Feb 28 in other years. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many notifications it wrote.';

revoke all on function public.queue_birthday_pushes(timestamptz)
  from public, anon, authenticated, service_role;


-- Schedule -------------------------------------------------------------------

-- pg_cron runs a job as the role that scheduled it, the database's owner
-- here. Every 15 minutes, so a birthday push lands by 09:15 in each zone.
-- The insert's trigger wakes send-push. cron.schedule with a job name
-- replaces a job of that name, so this can run again safely.
select cron.schedule(
  'queue_birthday_pushes',
  '*/15 * * * *',
  'select public.queue_birthday_pushes()'
);
