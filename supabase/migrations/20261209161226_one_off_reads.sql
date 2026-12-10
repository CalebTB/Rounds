-- One-off reads (Sprint 17 follow-up). Two reads gain a trailing column:
--   my_one_offs()         host_name text: the host's display name, from their
--                         profile, for "Sat, Dec 5 · Maya invited you"
--   event_people(uuid)    invited_at timestamptz: a guest row's created_at;
--                         null for the host and members
-- A function's result columns can't change in place, so each is dropped and
-- re-created. Each body is its definition in 20261209150829 with only those
-- lines changed; arguments, rules, errors, ordering and grants are as they
-- were, and each comment gains the new column.

drop function public.my_one_offs();

create function public.my_one_offs()
 returns table(event_id uuid, title text, starts_at timestamptz, starts_on date,
               time_zone text, ends_at timestamptz, status text, muted boolean,
               is_host boolean, host_name text)
 language plpgsql
 stable security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- The one-offs in the caller's selector, by title then id:
--   the one-offs they host and haven't left (is_host true, muted is
--   events.host_muted)
--   every event they are a claimed guest on and haven't left, unless they
--   are an active member of its group (is_host false, muted is
--   event_guests.muted). A group event they are a guest on is a one-off to
--   them
-- ends_at tells the app it is Over (ends_at in the past, or cancelled).
-- host_name is the host's display name, from their profile.
-- Errors: RD001 not_signed_in.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  return query
  select x.id, x.title, x.starts_at, x.starts_on, x.time_zone, x.ends_at, x.status,
         x.muted, x.is_host, p.display_name
    from (
      select e.id, e.title, e.starts_at, e.starts_on, e.time_zone, e.ends_at, e.status,
             e.host_muted as muted, true as is_host, e.creator_id
        from public.events e
       where e.group_id is null
         and e.creator_id = caller
         and e.host_left_at is null
      union all
      select e.id, e.title, e.starts_at, e.starts_on, e.time_zone, e.ends_at, e.status,
             g.muted, false, e.creator_id
        from public.event_guests g
        join public.events e on e.id = g.event_id
       where g.user_id = caller
         and g.left_at is null
         and (e.group_id is null or not public.is_group_member(e.group_id))
    ) x
    left join public.profiles p on p.id = x.creator_id
   order by x.title, x.id;
end;
$function$;

revoke all on function public.my_one_offs() from public, anon, authenticated;
grant execute on function public.my_one_offs() to authenticated;
comment on function public.my_one_offs() is
  'The one-offs in the caller''s selector: those they host and haven''t left, and the events they are a claimed guest on and haven''t left (outside their groups). event_id, title, starts_at, starts_on, time_zone, ends_at, status, muted, is_host, host_name (the host''s display name); by title. Errors: RD001 not_signed_in.';

drop function public.event_people(uuid);

create function public.event_people(event_id uuid)
 returns table(kind text, user_id uuid, guest_id uuid, display_name text, avatar_path text,
               answer text, plus_ones integer, answered_by_link boolean, is_host boolean,
               venmo text, cashapp text, zelle text, invited_at timestamptz)
 language plpgsql
 stable security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
#variable_conflict use_column
-- Everyone on an event, for its guest list, who's coming and the Money tab:
--   the host                 kind member, is_host true, with their answer or
--                            null
--   members who answered     kind member: accounts with an rsvps row who
--                            still reach the event (event_audience) and
--                            aren't a guest on it
--   every guest still on it  kind guest, left_at null. A web guest: user_id
--                            null, their name, answer and plus-ones from the
--                            web, answered_by_link true. A claimed guest:
--                            user_id, their profile's name and photo, their
--                            answer from rsvps, answered_by_link false
-- display_name and avatar_path (profiles.avatar_url, a path in
-- profile-photos) for an account. venmo, cashapp and zelle, the account's
-- pay links, only on a one-off, so its host and claimed guests can pay each
-- other, or for a caller who is an active member of the event's group;
-- null for a guest on a group event, who sees no member's pay links.
-- invited_at, the guest row's created_at, for a guest; null for the host
-- and members.
-- Never a birthday. Host first, then members, then guests,
-- each by name.
-- Errors: RD001 not_signed_in, RD007 event_not_found (no such event, or the
-- caller doesn't reach it).
declare
  caller constant uuid := auth.uid();
  host_id uuid;
  show_pay boolean;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if not public.can_see_event(event_people.event_id) then
    raise exception using errcode = 'RD007', message = 'event_not_found';
  end if;

  select e.creator_id, e.group_id is null or public.is_group_member(e.group_id)
    into host_id, show_pay
    from public.events e
   where e.id = event_people.event_id;

  return query
  select x.kind, x.user_id, x.guest_id, x.display_name, x.avatar_path, x.answer,
         x.plus_ones, x.answered_by_link, x.is_host,
         case when show_pay then x.venmo end,
         case when show_pay then x.cashapp end,
         case when show_pay then x.zelle end,
         x.invited_at
    from (
      select 'member'::text as kind, p.id as user_id, null::uuid as guest_id,
             p.display_name, p.avatar_url as avatar_path, r.response as answer,
             coalesce(r.plus_ones, 0) as plus_ones, false as answered_by_link,
             true as is_host, p.venmo, p.cashapp, p.zelle,
             null::timestamptz as invited_at, 0 as place
        from public.profiles p
        left join public.rsvps r
          on r.event_id = event_people.event_id
         and r.user_id = p.id
       where p.id = host_id
      union all
      select 'member', p.id, null, p.display_name, p.avatar_url, r.response, r.plus_ones,
             false, false, p.venmo, p.cashapp, p.zelle, null, 1
        from public.rsvps r
        join public.profiles p on p.id = r.user_id
       where r.event_id = event_people.event_id
         and r.user_id <> host_id
         and r.user_id in (
               select a.person from public.event_audience(event_people.event_id) as a(person))
         and not exists (
               select 1 from public.event_guests g
                where g.event_id = event_people.event_id
                  and g.user_id = r.user_id)
      union all
      select 'guest', g.user_id, g.id, coalesce(p.display_name, g.name), p.avatar_url,
             case when g.user_id is null then g.answer else r.response end,
             case when g.user_id is null then g.plus_ones else coalesce(r.plus_ones, 0) end,
             g.user_id is null, false, p.venmo, p.cashapp, p.zelle, g.created_at, 2
        from public.event_guests g
        left join public.profiles p on p.id = g.user_id
        left join public.rsvps r
          on r.event_id = g.event_id
         and r.user_id = g.user_id
       where g.event_id = event_people.event_id
         and g.left_at is null
    ) x
   order by x.place, x.display_name, coalesce(x.user_id, x.guest_id);
end;
$function$;

revoke all on function public.event_people(uuid) from public, anon, authenticated;
grant execute on function public.event_people(uuid) to authenticated;
comment on function public.event_people(uuid) is
  'Everyone on an event the caller reaches: the host, members who answered, and every guest (web or claimed), with kind (member, guest), user_id (null for a web guest), guest_id, display_name, avatar_path, answer, plus_ones, answered_by_link, is_host, the account''s pay links (venmo, cashapp, zelle), these only on a one-off or for a member of the event''s group, and invited_at (a guest row''s created_at; null for the host and members). Never a birthday. Errors: RD001 not_signed_in, RD007 event_not_found.';
