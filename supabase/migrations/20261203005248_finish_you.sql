-- You (Sprint 11): your profile's photo and birth year, Settings, the
-- calendar feed, deleting your account, and the birthday push's new meaning.
--
-- profiles gains four columns, from the data model:
--   avatar_url     the profile photo's path in the private bucket
--                  profile-photos, <user_id>/<file name>; not a URL, as for
--                  groups.photo_url. Read by the owner and their crewmates.
--                  Written only by set_profile_photo
--   ics_token      the secret in the person's calendar feed link: 24 random
--                  bytes as 48 hex characters (192 bits). Never readable
--                  from the app; the owner reads it through my_calendar_feed
--                  and replaces it with replace_calendar_link
--   ics_birthdays  whether the feed carries crewmates' birthdays. Off by
--                  default. Read through my_calendar_feed, written through
--                  set_calendar_birthdays
--   deleted_at     when the account was deleted. Never readable from the app
--
-- Deleting an account (delete_account) keeps the profile row, scrubbed to its
-- id and first name, so costs, events and chat history still name the
-- person; everything else of theirs goes, and so does their auth.users row.
-- So profiles no longer references auth.users, and birth_month and birth_day
-- may be null once deleted_at is set. A deleted profile can't be changed, and
-- can't join or come back to a group (refuse_deleted_account), so a sign-in
-- token still alive for its last minutes can't bring the account back.
--
-- profiles.birthday_reminders changes meaning (Caleb, Sprint 11 decision 5):
-- it now says whether the person's group is told about THEIR birthday.
-- queue_birthday_pushes tells every other active member of the birthday
-- person's group, at 09:00 in each one's zone, seven days before.
--
-- Errors the server functions raise. The app tells outcomes apart by the
-- SQLSTATE (PostgREST returns it as "code"); the message is a stable key,
-- never words to show. Nothing new here; used again:
--   RD001  not_signed_in        every function the app calls
--   RD002  no_profile           the caller has no profile, or it is deleted
--                               (set_profile_photo, set_notification_prefs,
--                               my_calendar_feed, set_calendar_birthdays,
--                               replace_calendar_link; refuse_deleted_account)
--   RD022  owner_must_transfer  delete_account: the caller owns a group
--   RD024  photo_not_found      set_profile_photo: no such object in
--                               profile-photos
--   23514  check_violation      set_profile_photo: a path outside the
--                               caller's folder (profiles_avatar_url_own_folder);
--                               set_notification_prefs: a lead time other than
--                               week, day or hours
--                               (notification_prefs_lead_times_known)
--   23502  not_null_violation   a null switch or lead_times list


-- profiles: photo, calendar feed and deletion ------------------------------------

alter table public.profiles
  add column avatar_url text,
  -- Volatile, so each existing row gets its own value.
  add column ics_token text not null default encode(extensions.gen_random_bytes(24), 'hex'),
  add column ics_birthdays boolean not null default false,
  add column deleted_at timestamptz,
  add constraint profiles_avatar_url_own_folder
    check (avatar_url is null or avatar_url ~ ('^' || id::text || '/[^/]+$')),
  add constraint profiles_ics_token_unique unique (ics_token),
  add constraint profiles_ics_token_sane check (ics_token ~ '^[0-9a-f]{48}$');

-- The scrubbed row outlives its auth.users row.
alter table public.profiles drop constraint profiles_id_fkey;

-- A birthday stays required for everyone who hasn't deleted their account.
alter table public.profiles
  alter column birth_month drop not null,
  alter column birth_day drop not null,
  add constraint profiles_birthday_unless_deleted
    check (deleted_at is not null or (birth_month is not null and birth_day is not null));

comment on table public.profiles is
  'One row per person: first name, birthday, pay links and photo. A person reads their own row and those of people who share an active group with them. Nobody reads birth_year, inbox_seen_at, birthday_reminders, ics_token, ics_birthdays or deleted_at directly. Pay links are written only by set_pay_links, the photo only by set_profile_photo. A deleted account keeps its row, scrubbed to id and display_name, with no auth.users row behind it.';
comment on column public.profiles.id is
  'The auth user''s id. No foreign key: a deleted account''s row outlives its auth.users row. The insert policy makes it the caller''s own.';
comment on column public.profiles.birth_month is
  'Month of birth, 1 to 12. Required, unless the account is deleted (then null).';
comment on column public.profiles.birth_day is
  'Day of birth, valid for the month; Feb 29 allowed. Required, unless the account is deleted (then null).';
comment on column public.profiles.birthday_reminders is
  'Whether the person''s group is told about their birthday (the birthday push, 7 days before). On by default. Updated by its owner; no select grant, so read with birthday_reminders_on(). Settings shows it.';
comment on column public.profiles.avatar_url is
  'The profile photo''s path in the private storage bucket profile-photos, <user_id>/<file name>; not a URL. Null: the letter avatar. The owner and their crewmates get a signed URL for it from the storage API. Set only by set_profile_photo.';
comment on column public.profiles.ics_token is
  'The secret in the person''s calendar feed link: 48 hex characters, 192 random bits. No select grant: the owner reads it with my_calendar_feed and replaces it with replace_calendar_link; the ics edge function looks it up with calendar_feed.';
comment on column public.profiles.ics_birthdays is
  'Whether the calendar feed carries crewmates'' birthdays. Off by default. Read with my_calendar_feed, set with set_calendar_birthdays.';
comment on column public.profiles.deleted_at is
  'When the account was deleted with delete_account. Null: a live account. A deleted row can''t be changed. Not readable from the app.';

-- Crewmates read the photo's path; the row policy limits it to self and
-- active crewmates. ics_token, ics_birthdays and deleted_at stay unreadable.
grant select (avatar_url) on public.profiles to authenticated;


-- notifications: the birthday push's lead ------------------------------------------

comment on column public.notifications.data is
  'Snapshots, so the row reads the same later: title, starts_at (UTC ISO 8601) or starts_on, time_zone, actor_name; changed (time, place) for event_changed; lead (week, day, hours) for reminder. A poll has no day, so poll_new and poll_nudge carry neither starts_at nor starts_on; poll_picked carries the picked one. birthday has no event: actor_name (the birthday person''s first name), year (the calendar year of the birthday) and days_before (7: it is told a week ahead), never a year of birth or age. chat_message is one row per chat until it is read: actor_name (the latest sender), sender_ids (latest first), message_count, and pending and sending ([{message_id, actor_name}], for send-push), never a message''s text. expense_new (with the event): expense_id, amount_cents, share_cents, note. balance_paid (no event): side (debtor or creditor: who marked), debtor_id, creditor_id, amount_cents, share_count, paid_at (UTC ISO 8601, microseconds), and expense_id, note and title when every share marked is on one cost. balance_nudge (no event): amount_cents. Amounts in cents, never written out. Exact moments, never written-out times.';


-- Helpers ----------------------------------------------------------------------

-- The person a profile-photos object belongs to: the uuid that is its path's
-- first segment, when the path is exactly <lower-case uuid>/<file name>.
-- Null for any other path, so a policy never fails on a strange name.
create function public.profile_photo_user_id(object_name text)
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

comment on function public.profile_photo_user_id(text) is
  'The user id a profile-photos object path belongs to: its first segment, when the path is <lower-case user id>/<file name>; null otherwise. Used by the storage policies and set_profile_photo.';

revoke all on function public.profile_photo_user_id(text) from public, anon, authenticated;
grant execute on function public.profile_photo_user_id(text) to authenticated;


-- Storage: profile photos ------------------------------------------------------------

-- Private: every read goes through a policy and a signed URL.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('profile-photos', 'profile-photos', false, 5242880,
        array['image/jpeg', 'image/png', 'image/webp', 'image/heic'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- shares_group_with is true for the caller themselves only while they are in
-- a group, so the owner is named apart.
create policy "People read their own and their crewmates' photos"
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'profile-photos'
    and (
      public.profile_photo_user_id(name) = (select auth.uid())
      or public.shares_group_with(public.profile_photo_user_id(name))
    )
  );

create policy "People add their own photo"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'profile-photos'
    and public.profile_photo_user_id(name) = (select auth.uid())
  );

create policy "People replace their own photo"
  on storage.objects
  for update
  to authenticated
  using (
    bucket_id = 'profile-photos'
    and public.profile_photo_user_id(name) = (select auth.uid())
  )
  with check (
    bucket_id = 'profile-photos'
    and public.profile_photo_user_id(name) = (select auth.uid())
  );

create policy "People delete their own photo"
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'profile-photos'
    and public.profile_photo_user_id(name) = (select auth.uid())
  );


-- Trigger functions ----------------------------------------------------------

-- A before trigger on profiles (any update of a deleted row) and on
-- memberships (joining, or coming back) that refuses a deleted account with
-- RD002 no_profile. After delete_account the person's sign-in token can stay
-- valid for its last minutes; this keeps it from changing the scrubbed row or
-- bringing the person back into a group. Runs as its owner, because nobody
-- has a select grant on deleted_at.
-- Nobody calls it directly; it only runs as a trigger.
create function public.refuse_deleted_account()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
begin
  if tg_table_name = 'profiles' then
    if old.deleted_at is not null then
      raise exception using errcode = 'RD002', message = 'no_profile';
    end if;
  elsif exists (
    select 1 from public.profiles p
     where p.id = new.user_id
       and p.deleted_at is not null
  ) then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;
  return new;
end;
$$;

revoke all on function public.refuse_deleted_account() from public, anon, authenticated;

create trigger profiles_refuse_deleted
  before update on public.profiles
  for each row
  when (old.deleted_at is not null)
  execute function public.refuse_deleted_account();

create trigger memberships_refuse_deleted
  before insert or update of left_at on public.memberships
  for each row
  when (new.left_at is null)
  execute function public.refuse_deleted_account();


-- Server functions: your profile ------------------------------------------------

-- my_birth_year: the caller's own birth year, for the edit form.
create function public.my_birth_year()
returns smallint
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Null when the caller gave none, or has no profile.
-- Errors:
--   RD001 not_signed_in  no signed-in caller
-- Runs as its owner, because nobody has a select grant on birth_year. It
-- reads the caller's own row and nobody else's.
declare
  caller constant uuid := auth.uid();
  found_year smallint;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select p.birth_year into found_year
    from public.profiles p
   where p.id = caller;
  return found_year;
end;
$$;

comment on function public.my_birth_year() is
  'The caller''s own birth year, or null with none. Nobody else''s, ever. Errors: RD001 not_signed_in.';

revoke all on function public.my_birth_year() from public, anon, authenticated;
grant execute on function public.my_birth_year() to authenticated;

-- set_profile_photo: the caller sets or clears their photo.
create function public.set_profile_photo(photo_path text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- photo_path is the object's path in profile-photos, <user_id>/<file name>,
-- uploaded first through the storage API; null clears the photo. The old
-- object isn't touched: the app deletes it once this succeeds.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD002 no_profile       the caller has no profile, or it is deleted
--   23514 check_violation  photo_path isn't <the caller's id>/<file name>
--                          (constraint profiles_avatar_url_own_folder)
--   RD024 photo_not_found  no object in profile-photos has that path
-- Holds the caller's row. One write.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1 from public.profiles p
   where p.id = caller and p.deleted_at is null
     for no key update;
  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  if photo_path is not null then
    if public.profile_photo_user_id(photo_path) is distinct from caller then
      raise exception using
        errcode = 'check_violation',
        message = 'photo_path must be <user_id>/<file name>',
        table = 'profiles',
        column = 'avatar_url',
        constraint = 'profiles_avatar_url_own_folder';
    end if;

    if not exists (
      select 1 from storage.objects o
       where o.bucket_id = 'profile-photos'
         and o.name = set_profile_photo.photo_path
    ) then
      raise exception using errcode = 'RD024', message = 'photo_not_found';
    end if;
  end if;

  update public.profiles p
     set avatar_url = set_profile_photo.photo_path
   where p.id = caller;
end;
$$;

comment on function public.set_profile_photo(text) is
  'The caller sets their photo to an object already uploaded to profile-photos at <user_id>/<file name>, or clears it with null. Saves the path in profiles.avatar_url; the app deletes the old object. Errors: RD001 not_signed_in, RD002 no_profile, 23514 a path outside the caller''s folder, RD024 photo_not_found.';

revoke all on function public.set_profile_photo(text) from public, anon, authenticated;
grant execute on function public.set_profile_photo(text) to authenticated;

comment on function public.birthday_reminders_on() is
  'Whether the caller''s group is told about the caller''s birthday (profiles.birthday_reminders); null with no profile. Errors: RD001 not_signed_in.';


-- Server functions: Settings ----------------------------------------------------

-- my_notification_prefs: the caller's switches and lead times.
create function public.my_notification_prefs()
returns table (
  event_reminders boolean,
  rsvp_nudges boolean,
  chat_messages boolean,
  balance_reminders boolean,
  lead_times text[]
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Always one row: the caller's notification_prefs, or the defaults (all on,
-- every lead time) when they have none.
-- Errors:
--   RD001 not_signed_in  no signed-in caller
-- Runs as its owner; reads the caller's own row only.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  return query
  select coalesce(np.event_reminders, true),
         coalesce(np.rsvp_nudges, true),
         coalesce(np.chat_messages, true),
         coalesce(np.balance_reminders, true),
         coalesce(np.lead_times, array['week', 'day', 'hours']::text[])
    from (select 1) d
    left join public.notification_prefs np on np.user_id = caller;
end;
$$;

comment on function public.my_notification_prefs() is
  'One row: the caller''s event_reminders, rsvp_nudges, chat_messages, balance_reminders and lead_times, or the defaults (all on, {week,day,hours}) with no row. Errors: RD001 not_signed_in.';

revoke all on function public.my_notification_prefs() from public, anon, authenticated;
grant execute on function public.my_notification_prefs() to authenticated;

-- set_notification_prefs: Settings saves the whole row.
create function public.set_notification_prefs(
  event_reminders boolean,
  rsvp_nudges boolean,
  chat_messages boolean,
  balance_reminders boolean,
  lead_times text[]
)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Writes all five. lead_times is any of week, day and hours, each once,
-- kept in that order; empty means no reminders. A change of lead times
-- rebuilds the caller's reminders (the trigger
-- notification_prefs_reminders_moved), so the row is made first when
-- missing and then updated, never inserted with the new list.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD002 no_profile          the caller has no profile, or it is deleted
--   23514 check_violation     a lead time that isn't week, day or hours
--                             (constraint notification_prefs_lead_times_known)
--   23502 not_null_violation  any argument null
-- Holds the caller's profile row. Writes all or nothing.
declare
  caller constant uuid := auth.uid();
  known constant text[] := array['week', 'day', 'hours'];
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1 from public.profiles p
   where p.id = caller and p.deleted_at is null
     for no key update;
  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  if not (set_notification_prefs.lead_times <@ known) then
    raise exception using
      errcode = 'check_violation',
      message = 'lead_times must be any of week, day and hours',
      table = 'notification_prefs',
      column = 'lead_times',
      constraint = 'notification_prefs_lead_times_known';
  end if;

  insert into public.notification_prefs (user_id)
  values (caller)
  on conflict (user_id) do nothing;

  update public.notification_prefs np
     set event_reminders = set_notification_prefs.event_reminders,
         rsvp_nudges = set_notification_prefs.rsvp_nudges,
         chat_messages = set_notification_prefs.chat_messages,
         balance_reminders = set_notification_prefs.balance_reminders,
         lead_times = case
           when set_notification_prefs.lead_times is null then null
           else array(select k.lead
                        from pg_catalog.unnest(known) with ordinality as k(lead, n)
                       where k.lead = any (set_notification_prefs.lead_times)
                       order by k.n)
         end
   where np.user_id = caller;
end;
$$;

comment on function public.set_notification_prefs(boolean, boolean, boolean, boolean, text[]) is
  'Saves the caller''s four notification switches and lead times (any of week, day, hours; empty for none), making the row if missing. A change of lead times rebuilds their reminders. Errors: RD001 not_signed_in, RD002 no_profile, 23514 an unknown lead time, 23502 a null argument.';

revoke all on function public.set_notification_prefs(boolean, boolean, boolean, boolean, text[])
  from public, anon, authenticated;
grant execute on function public.set_notification_prefs(boolean, boolean, boolean, boolean, text[])
  to authenticated;


-- Server functions: the calendar feed ---------------------------------------------

-- my_calendar_feed: the caller's feed token and birthdays switch.
create function public.my_calendar_feed()
returns table (token text, birthdays boolean)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Always exactly one row.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD002 no_profile     the caller has no profile, or it is deleted
-- Runs as its owner, because nobody has a select grant on the columns. It
-- reads the caller's own row only.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  return query
  select p.ics_token, p.ics_birthdays
    from public.profiles p
   where p.id = caller
     and p.deleted_at is null;
  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;
end;
$$;

comment on function public.my_calendar_feed() is
  'One row: the caller''s calendar feed token and whether it carries birthdays. Errors: RD001 not_signed_in, RD002 no_profile.';

revoke all on function public.my_calendar_feed() from public, anon, authenticated;
grant execute on function public.my_calendar_feed() to authenticated;

-- set_calendar_birthdays: the feed's birthdays switch.
create function public.set_calendar_birthdays(birthdays boolean)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD002 no_profile          the caller has no profile, or it is deleted
--   23502 not_null_violation  birthdays null
-- One write, to the caller's own row.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  update public.profiles p
     set ics_birthdays = set_calendar_birthdays.birthdays
   where p.id = caller
     and p.deleted_at is null;
  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;
end;
$$;

comment on function public.set_calendar_birthdays(boolean) is
  'Turns crewmates'' birthdays in the caller''s calendar feed on or off. Errors: RD001 not_signed_in, RD002 no_profile, 23502 null.';

revoke all on function public.set_calendar_birthdays(boolean) from public, anon, authenticated;
grant execute on function public.set_calendar_birthdays(boolean) to authenticated;

-- replace_calendar_link: a new feed token; the old one stops working.
create function public.replace_calendar_link()
returns text
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Returns the new token. The old one matches nothing from the moment this
-- commits, so a calendar subscribed to the old link gets nothing more.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD002 no_profile     the caller has no profile, or it is deleted
-- One write, to the caller's own row.
declare
  caller constant uuid := auth.uid();
  new_token text;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  update public.profiles p
     set ics_token = pg_catalog.encode(extensions.gen_random_bytes(24), 'hex')
   where p.id = caller
     and p.deleted_at is null
  returning p.ics_token into new_token;
  if not found then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;

  return new_token;
end;
$$;

comment on function public.replace_calendar_link() is
  'Gives the caller a new calendar feed token and returns it; the old link stops working at once. Errors: RD001 not_signed_in, RD002 no_profile.';

revoke all on function public.replace_calendar_link() from public, anon, authenticated;
grant execute on function public.replace_calendar_link() to authenticated;

-- calendar_feed: what the ics edge function turns into a calendar.
create function public.calendar_feed(token text)
returns jsonb
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Null for an unknown or replaced token, and for a deleted account's.
-- Otherwise:
--   display_name  the person's first name
--   events        their groups' scheduled events (no open poll, nothing
--                 cancelled) that ended less than 90 days ago or are still to
--                 come, unless they answered no (no answer counts as in),
--                 by end then id: id, title, note, place_name, address,
--                 starts_at (or null), starts_on (or null), ends_at,
--                 time_zone, and updated_at (events have no updated_at, so
--                 their created_at)
--   birthdays     only with ics_birthdays on, else []: their active
--                 crewmates, not themself, not deleted, by month, day and
--                 name: person_id, display_name, birth_month, birth_day.
--                 Never the year someone was born
-- Only the service role may run it (the grants below): the ics edge function
-- calls it with the service key. The grant is the caller check; there is no
-- signed-in caller, the token is the key.
  select pg_catalog.jsonb_build_object(
    'display_name', p.display_name,
    'events', coalesce((
      select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
               'id', e.id,
               'title', e.title,
               'note', e.note,
               'place_name', e.place_name,
               'address', e.address,
               'starts_at', e.starts_at,
               'starts_on', e.starts_on,
               'ends_at', e.ends_at,
               'time_zone', e.time_zone,
               'updated_at', e.created_at)
             order by e.ends_at, e.id)
        from public.events e
       where e.group_id in (
               select m.group_id from public.memberships m
                where m.user_id = p.id and m.left_at is null)
         and e.status = 'scheduled'
         and e.ends_at > pg_catalog.now() - interval '90 days'
         and not exists (
               select 1 from public.rsvps r
                where r.event_id = e.id
                  and r.user_id = p.id
                  and r.response = 'no')
    ), '[]'::jsonb),
    'birthdays', case when p.ics_birthdays then coalesce((
      select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
               'person_id', c.id,
               'display_name', c.display_name,
               'birth_month', c.birth_month,
               'birth_day', c.birth_day)
             order by c.birth_month, c.birth_day, c.display_name, c.id)
        from public.profiles c
       where c.id <> p.id
         and c.deleted_at is null
         and exists (
               select 1
                 from public.memberships cm
                 join public.memberships pm on pm.group_id = cm.group_id
                where cm.user_id = c.id and cm.left_at is null
                  and pm.user_id = p.id and pm.left_at is null)
    ), '[]'::jsonb) else '[]'::jsonb end)
    from public.profiles p
   where p.ics_token = calendar_feed.token
     and p.deleted_at is null;
$$;

comment on function public.calendar_feed(text) is
  'The calendar feed behind a token, as jsonb: display_name; events (id, title, note, place_name, address, starts_at, starts_on, ends_at, time_zone, updated_at), the scheduled events of the person''s groups they haven''t said no to, ended under 90 days ago or still to come; birthdays (person_id, display_name, birth_month, birth_day) of their active crewmates when ics_birthdays is on, else []. Null for an unknown, replaced or deleted token. Service role only.';

revoke all on function public.calendar_feed(text) from public, anon, authenticated;
grant execute on function public.calendar_feed(text) to service_role;


-- Server functions: deleting your account ---------------------------------------------

create function public.delete_account()
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Deletes the caller's account. In order, all or nothing:
--   1. leaves every group they are in, as leave_group does: left_at, which
--      deletes their reminders still to come; the live invite stays
--   2. deletes their RSVPs, date poll votes, chat messages and chat state,
--      wish lists, phones, reminders, notifications, notification settings,
--      the blocks they made and the nudges they sent or got
--   3. scrubs the profile to id and display_name: deleted_at now; birthday,
--      birth year, pay links and photo null; birthday reminders and calendar
--      birthdays off; inbox_seen_at null; a fresh ics_token nobody is told
--   4. deletes their auth.users row (and with it Auth's own rows for them)
-- Their costs and shares stay, so friends still see what is owed; so do the
-- events they host, their Secret Santa places and the reports they made.
-- The app deletes the photo object first; storage isn't touched here.
-- Someone with no profile only loses their auth.users row.
-- Errors, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD022 owner_must_transfer  the caller owns a group: they transfer it
--                              first, as for leave_group
-- Holds the rows of the groups they are in, as leave_group does, so it
-- takes turns with a transfer and a removal; then their profile.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1
     from public.groups g
    where g.id in (
            select m.group_id from public.memberships m
             where m.user_id = caller and m.left_at is null)
    order by g.id
      for no key update;

  if exists (select 1 from public.groups g where g.owner_id = caller) then
    raise exception using errcode = 'RD022', message = 'owner_must_transfer';
  end if;

  perform 1 from public.profiles p
   where p.id = caller and p.deleted_at is null
     for update;

  if found then
    update public.memberships m
       set left_at = now()
     where m.user_id = caller
       and m.left_at is null;

    delete from public.rsvps r where r.user_id = caller;
    delete from public.date_poll_votes v where v.user_id = caller;
    delete from public.event_messages em where em.user_id = caller;
    delete from public.event_chat_state cs where cs.user_id = caller;
    delete from public.ss_wishes w where w.user_id = caller;
    delete from public.device_tokens d where d.user_id = caller;
    delete from public.reminders r where r.user_id = caller;
    delete from public.notifications n where n.user_id = caller;
    delete from public.notification_prefs np where np.user_id = caller;
    delete from public.blocks b where b.blocker_id = caller;
    delete from public.nudges n where n.from_user = caller or n.to_user = caller;

    update public.profiles p
       set deleted_at = now(),
           birth_month = null,
           birth_day = null,
           birth_year = null,
           birthday_reminders = false,
           venmo = null,
           cashapp = null,
           zelle = null,
           avatar_url = null,
           ics_birthdays = false,
           ics_token = pg_catalog.encode(extensions.gen_random_bytes(24), 'hex'),
           inbox_seen_at = null
     where p.id = caller;
  end if;

  delete from auth.users u where u.id = caller;
end;
$$;

comment on function public.delete_account() is
  'Deletes the caller''s account at once: leaves their group, deletes their RSVPs, votes, chat messages, wish lists, phones, reminders, notifications, settings, blocks and nudges, scrubs the profile to id and first name, and deletes the auth user. Costs and shares stay. Errors: RD001 not_signed_in, RD022 owner_must_transfer.';

revoke all on function public.delete_account() from public, anon, authenticated;
grant execute on function public.delete_account() to authenticated;


-- The birthday push, told a week ahead ---------------------------------------------

create or replace function public.queue_birthday_pushes(at timestamptz default now())
returns integer
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- at is the time to count from: now() for pg_cron, any moment for a test.
-- For each active member (the person told): the local time at at in their
-- zone, which is the zone of their most recently registered phone, or UTC
-- with none. When that local time is 09:00 or later, every other active
-- member of their group with birthday_reminders on whose birthday is seven
-- days after that local date gets them a birthday notification, actor the
-- birthday person, data year the birthday's year and days_before 7, unless
-- they already have one for that person and year. A Feb 29 birthday is Feb
-- 28 in a year without a Feb 29, so it is told on Feb 21. Deleted profiles
-- are never told nor told about.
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
       and p.deleted_at is null
  ),
  ahead as (
    select t.user_id, t.group_id, (t.local_time::date + 7) as birthday
      from told t
     where t.local_time::time >= time '09:00'
  ),
  due as (
    select a.user_id as person_told,
           b.user_id as birthday_person,
           pg_catalog.date_part('year', a.birthday)::integer as birthday_year
      from ahead a
      join public.memberships b
        on b.group_id = a.group_id
       and b.left_at is null
       and b.user_id <> a.user_id
      join public.profiles bp on bp.id = b.user_id
     where bp.birthday_reminders
       and bp.deleted_at is null
       and (
         (bp.birth_month = pg_catalog.date_part('month', a.birthday)
          and bp.birth_day = pg_catalog.date_part('day', a.birthday))
         or (bp.birth_month = 2 and bp.birth_day = 29
             and pg_catalog.date_part('month', a.birthday) = 2
             and pg_catalog.date_part('day', a.birthday) = 28
             -- No Feb 29 that year: the day before Mar 1 is the 28th.
             and pg_catalog.date_part('day',
                   pg_catalog.make_date(pg_catalog.date_part('year', a.birthday)::integer, 3, 1)
                   - 1) = 28)
       )
       and not exists (
         select 1 from public.notifications n
          where n.kind = 'birthday'
            and n.user_id = a.user_id
            and n.actor_id = b.user_id
            and (n.data ->> 'year') = pg_catalog.date_part('year', a.birthday)::integer::text)
  ),
  batches as (
    select d.birthday_person, d.birthday_year,
           pg_catalog.array_agg(d.person_told order by d.person_told) as people
      from due d
     group by d.birthday_person, d.birthday_year
  )
  select coalesce(sum(public.notify_people(
           b.people, 'birthday', null, b.birthday_person,
           pg_catalog.jsonb_build_object('year', b.birthday_year, 'days_before', 7))), 0)::integer
    into made
    from batches b;

  return made;
end;
$$;

comment on function public.queue_birthday_pushes(timestamptz) is
  'Writes a birthday notification, once a year, to every other active member of the group of each person with birthday_reminders on, seven days before their birthday, from 09:00 in the zone of the person told (latest phone''s, else UTC). Feb 29 is counted from Feb 28 in other years. Deleted profiles are skipped. Run by pg_cron every 15 minutes; nobody else may run it. Returns how many notifications it wrote.';

revoke all on function public.queue_birthday_pushes(timestamptz)
  from public, anon, authenticated, service_role;
