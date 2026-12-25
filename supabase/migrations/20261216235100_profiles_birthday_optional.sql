-- Sprint 18, Part A: a profile may have no birthday yet.
--
-- Caleb chose this on Dec 13 for the website: someone who signs up on
-- roundsapp.net to make a one-off gets a profile from their name alone, and
-- the app asks for the birthday later. Until now every live profile needed
-- one (profiles_birthday_unless_deleted, Sprint 13).
--
-- Changed:
--   profiles        profiles_birthday_unless_deleted becomes
--                   profiles_birthday_whole: the month and day are both set
--                   or both null, for a live account as for a deleted one.
--                   The range and day-in-month checks are unchanged.
--   calendar_feed   leaves out a crewmate with no birthday yet.
--   web_create_event's comment: the birthday is optional.
--
-- queue_birthday_pushes needs nothing: it matches on the birthday, so a
-- profile without one is never told about or told of. No new errors.

alter table public.profiles
  drop constraint profiles_birthday_unless_deleted,
  add constraint profiles_birthday_whole
    check ((birth_month is null) = (birth_day is null));

comment on column public.profiles.birth_month is
  'Month of birth, 1 to 12. Null with birth_day: not given yet (a profile made on the website, Sprint 18), or the account is deleted.';
comment on column public.profiles.birth_day is
  'Day of birth, valid for the month; Feb 29 allowed. Null with birth_month: not given yet (a profile made on the website, Sprint 18), or the account is deleted.';

CREATE OR REPLACE FUNCTION public.calendar_feed(token text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Null for an unknown or replaced token, and for a deleted account's.
-- Otherwise:
--   display_name  the person's first name
--   events        their groups' scheduled events, the one-offs they host
--                 and the events they are a claimed guest on, each only
--                 while they reach it (event_audience) (no open poll,
--                 nothing cancelled) that ended less than 90 days ago or are still to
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
       where (e.group_id in (
                select m.group_id from public.memberships m
                 where m.user_id = p.id and m.left_at is null)
              or (e.group_id is null and e.creator_id = p.id)
              or e.id in (
                select g.event_id from public.event_guests g
                 where g.user_id = p.id))
         and p.id in (select a.person from public.event_audience(e.id) as a(person))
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
         and c.birth_month is not null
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
$function$;

comment on function public.calendar_feed(text) is
  'The calendar feed behind a token, as jsonb: display_name; events (id, title, note, place_name, address, starts_at, starts_on, ends_at, time_zone, updated_at), the scheduled events of the person''s groups they haven''t said no to, ended under 90 days ago or still to come; birthdays (person_id, display_name, birth_month, birth_day) of their active crewmates who have given one, when ics_birthdays is on, else []. Null for an unknown, replaced or deleted token. Service role only.';

comment on function public.web_create_event(uuid, text, smallint, smallint, text, text, timestamptz, text, text, text, text, boolean, uuid) is
  'The website makes a one-off for a signed-in host (create_event as the host: null group, guests on, a start time only), making their profile from host_name, and the birthday when it is given, when they have none, within web_events_account_max_count per account and web_events_address_max_count per address a day. Returns {status made, event_id, code}; a retry of new_event_id returns the same and counts nothing. Errors: RD052 too_many_guest_tries, RD001 not_signed_in, RD002 no_profile, RD047 too_many_writes, RD008 event_id_taken, 23514 a bad field (a month without a day too). Service role only: the host Edge Function.';
