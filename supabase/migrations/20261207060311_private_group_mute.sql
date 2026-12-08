-- Sprint 16, after 20261207053516_multiple_groups.sql:
--   memberships.muted is private: nobody reads it from the table, not even
--   its owner. The phone reads its own through my_groups().
--   my_groups' waiting_count leaves out the events the caller hosts.

-- memberships: every column but muted ----------------------------------------------
-- Realtime applies the same grants, so a member hearing their group's
-- memberships change never hears anyone's muted either.

revoke select on table public.memberships from authenticated;
grant select (group_id, user_id, role, joined_at, left_at)
  on public.memberships to authenticated;

comment on column public.memberships.muted is
  'The person has muted this group: send-push sends none of its pushes, though the bell still gets every row. A birthday push is held back only when every group shared with the birthday person is muted. Private: no select grant; the person reads their own through my_groups(). Set only by set_group_muted; false again on coming back.';


-- my_groups: waiting_count without the caller's own events ---------------------------

create or replace function public.my_groups()
returns table (
  group_id uuid,
  name text,
  photo_path text,
  role text,
  muted boolean,
  joined_at timestamptz,
  member_count integer,
  owner_name text,
  next_event_id uuid,
  next_event_title text,
  next_event_starts_at timestamptz,
  next_event_starts_on date,
  waiting_count integer
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- One row per group the caller is an active member of, oldest joined first:
--   group_id, name, photo_path (groups.photo_url, a path in group-photos)
--   role, muted, joined_at    the caller's own membership
--   member_count              the group's active members, the caller included
--   owner_name                the owner's first name
--   next_event_*              the soonest scheduled event to come, as
--                             invite_preview finds it; null when none
--   waiting_count             scheduled events not yet ended that the caller
--                             hasn't answered, plus open date polls (status
--                             polling) they haven't voted in; never an event
--                             the caller hosts
-- Errors: RD001 not_signed_in.
-- Runs as its owner, so it reads the caller's own muted, which nobody has a
-- select grant on; it reads only groups the caller is in.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  return query
  select g.id,
         g.name,
         g.photo_url,
         m.role,
         m.muted,
         m.joined_at,
         (select pg_catalog.count(*)::integer
            from public.memberships c
           where c.group_id = g.id
             and c.left_at is null),
         o.display_name,
         nx.id,
         nx.title,
         nx.starts_at,
         nx.starts_on,
         ((select pg_catalog.count(*)::integer
             from public.events e
            where e.group_id = g.id
              and e.status = 'scheduled'
              and e.ends_at > pg_catalog.now()
              and e.creator_id <> caller
              and not exists (
                select 1 from public.rsvps r
                 where r.event_id = e.id
                   and r.user_id = caller))
          + (select pg_catalog.count(*)::integer
               from public.events e
              where e.group_id = g.id
                and e.status = 'polling'
                and e.creator_id <> caller
                and not exists (
                  select 1
                    from public.date_poll_options po
                    join public.date_poll_votes v on v.option_id = po.id
                   where po.event_id = e.id
                     and v.user_id = caller)))
    from public.memberships m
    join public.groups g on g.id = m.group_id
    left join public.profiles o on o.id = g.owner_id
    left join lateral (
      select e.id, e.title, e.starts_at, e.starts_on
        from public.events e
       where e.group_id = g.id
         and e.status = 'scheduled'
         and (e.starts_at >= pg_catalog.now()
              or e.starts_on >= (pg_catalog.now() at time zone e.time_zone)::date)
       order by coalesce(e.starts_at, e.starts_on::timestamp at time zone e.time_zone),
                e.id
       limit 1
    ) nx on true
   where m.user_id = caller
     and m.left_at is null
   order by m.joined_at, g.id;
end;
$$;

comment on function public.my_groups() is
  'The caller''s active groups, oldest joined first: group_id, name, photo_path, role, muted, joined_at, member_count, owner_name, next_event_id, next_event_title, next_event_starts_at, next_event_starts_on and waiting_count (upcoming events with no answer from the caller plus open date polls they haven''t voted in, never their own events). Errors: RD001 not_signed_in.';

revoke all on function public.my_groups() from public, anon, authenticated;
grant execute on function public.my_groups() to authenticated;
