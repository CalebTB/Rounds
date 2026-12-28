-- Themes piece 1 · Part C: the theme a group wears, and who may pick it
-- (docs/sprints/themes-plan.md, Builds 4 and 5; the hidden Rounds+ plan's
-- "themes-1 Part C", Builds 3). Caleb approved both, the second on
-- Dec 27, 2026.
--
-- The owner of a group with Rounds+ picks how the app looks for everyone in
-- it. The phone hides the row from anyone else, and hiding isn't a rule:
-- this is.
--
-- New table (names.json and the spec's data model):
--   group_themes  one row per group whose owner has ever picked: the theme,
--                 who picked it and when. A group with no row wears the
--                 original look
--
-- A table of its own because groups isn't sent live, and a member's phone
-- has to hear a pick within seconds (Done when 4).
--
-- Who reads what:
--   members   read their group's row (is_group_member), and hear it change
--             live (supabase_realtime)
--   nobody    writes it from the phone but through set_group_theme
--   nobody    signed out reads or runs anything here
--
-- New server function:
--   set_group_theme  the owner of a group with Rounds+ picks its theme.
--                    Picking the original look keeps the row and says
--                    "original", so other phones hear it as they hear any
--                    pick (default C2)
--
-- When Rounds+ ends the row stays as it is, and nobody can change it until
-- Rounds+ is back (Decided: the pick is kept). The phone shows the original
-- look meanwhile: whether a group has Rounds+ is group_has_plus's answer,
-- not this table's, so a member of such a group can still read the pick.
--
-- Errors: no new code.
--   RD001 not_signed_in, RD006 not_a_member, RD021 not_owner, as every
--   owner's change in a group answers
--   RD105 plus_only  the group doesn't have Rounds+ now: the code the
--                    reactions, search and place search already use
--   23514            a theme that isn't one of the five
--   23502            no theme
-- The next free code is still RD110.


-- Table ----------------------------------------------------------------------------------

create table public.group_themes (
  group_id uuid primary key references public.groups (id) on delete cascade,
  theme text not null,
  picked_by uuid references public.profiles (id) on delete set null,
  picked_at timestamptz not null default now(),
  constraint group_themes_theme_known
    check (theme in ('original', 'ocean', 'forest', 'sunset', 'mono'))
);

comment on table public.group_themes is
  'The theme a group wears (themes-1): one row per group whose owner has ever picked one; no row is the original look. Members read their group''s row and hear it change live. Written only by set_group_theme. Kept when Rounds+ ends, and shown again when it is back; goes with its group.';
comment on column public.group_themes.theme is
  'original, ocean, forest, sunset or mono: the ids in design/system/themes/themes.json, and original for the app''s own look.';
comment on column public.group_themes.picked_by is
  'The owner who picked it. They may have handed the group on since. Null only once their profile is gone.';

create index group_themes_picked_by_idx on public.group_themes (picked_by);


-- Access rules ---------------------------------------------------------------------------

alter table public.group_themes enable row level security;

revoke all on table public.group_themes from public, anon, authenticated;
grant select on table public.group_themes to authenticated;

create policy "Members read their group's theme"
  on public.group_themes
  for select
  to authenticated
  using (public.is_group_member(group_id));

-- Live: a pick reaches every member's phone as it is made. A deleted
-- group's row goes too, and Realtime sends a delete to everyone listening,
-- with the row's key alone: the id of a group that is no longer there.
alter publication supabase_realtime add table public.group_themes;


-- Picking --------------------------------------------------------------------------------

create function public.set_group_theme(group_id uuid, theme text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The theme on now again succeeds and changes nothing, so no phone hears
-- of it.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     the caller isn't an active member of the group,
--                          or there is no such group
--   RD021 not_owner        the caller isn't the group's owner
--   RD105 plus_only        the group doesn't have Rounds+ now
--   23502 not_null_violation, 23514 check_violation
--                          no theme, or not one of the five
-- Holds the group's row, so it takes turns with a transfer and with the
-- same owner's other phone. One write.
declare
  caller constant uuid := auth.uid();
  current_owner uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(set_group_theme.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  select g.owner_id into current_owner
    from public.groups g
   where g.id = set_group_theme.group_id
     for no key update;

  if current_owner is distinct from caller then
    raise exception using errcode = 'RD021', message = 'not_owner';
  end if;

  if not public.group_has_plus(set_group_theme.group_id) then
    raise exception using errcode = 'RD105', message = 'plus_only';
  end if;

  insert into public.group_themes as kept (group_id, theme, picked_by, picked_at)
  values (set_group_theme.group_id, set_group_theme.theme, caller, now())
  on conflict on constraint group_themes_pkey do update
     set theme = excluded.theme,
         picked_by = excluded.picked_by,
         picked_at = excluded.picked_at
   where kept.theme is distinct from excluded.theme;
end;
$$;

comment on function public.set_group_theme(uuid, text) is
  'The owner of a group with Rounds+ picks its theme: original, ocean, forest, sunset or mono (themes-1). Picking the one on now changes nothing. Errors: RD001 not_signed_in, RD006 not_a_member, RD021 not_owner, RD105 plus_only, 23502 no theme, 23514 not one of the five.';

revoke all on function public.set_group_theme(uuid, text) from public, anon, authenticated;
grant execute on function public.set_group_theme(uuid, text) to authenticated;
