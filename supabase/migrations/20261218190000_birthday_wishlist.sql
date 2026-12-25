-- Birthday piece 2 · Part A: the wishlist's server (docs/sprints/bday-2-plan.md).
--
-- Everyone can keep a short wishlist of links on their own profile. During a
-- friend's birthday plan, friends open it from the plan and claim one so
-- nobody doubles up. A claimed wish reads Taken to friends, with no name on
-- it, and never changes for its owner. Caleb approved the plan on Dec 17,
-- 2026.
--
-- New tables (names.json and the spec's data model, Caleb's edit with the plan):
--   wishlist_items   one person's wishlist, one list for every group (Builds
--                    2): up to wish_links_max_count (10) links, each an
--                    http or https link and an optional name, with Secret
--                    Santa's wish link limits (Decided 3), in the owner's
--                    order, newest at the end (Decided 4)
--   wishlist_claims  a friend's claim on a wish for one birthday plan, so
--                    one group and one birthday (Builds 4): one claim per
--                    wish per plan
--
-- Who reads and writes what (Builds 2, 5):
--   the owner        reads, adds, changes and removes their own links, any
--                    time, straight on wishlist_items. They never read a
--                    claim, before, on or after the day: nothing they can
--                    call names one, and their own plan is hidden from them
--   friends          read the list only through plan_wishlist, for a plan
--                    they see (sees_birthday_plan: an active member of its
--                    group, not its birthday person, from opens_at until
--                    closes_at), each wish open, taken or yours; never who
--                    took one but themselves. They claim and undo through
--                    claim_wish and unclaim_wish, and may read their own
--                    claims on wishlist_claims
--   nobody           writes wishlist_claims from the phone
--
-- New server functions:
--   plan_wishlist   a plan's wishes, each with its state for the caller
--   claim_wish      claims a wish on a plan
--   unclaim_wish    undoes the caller's own claim
--   and three triggers' functions: wishlist_place_item (the order and the
--   count), wishlist_drop_claims_on_leave and wishlist_follow_profile.
--
-- Removing a claimed wish removes its claims with it, and nobody is told
-- (Builds 8). A friend who leaves the group loses their claims on its
-- plans, so the wish reads open again. A deleted account takes its list and
-- its claims.
--
-- New errors (the next free code was RD088; bday-3 takes RD090 on):
--   RD088  wish_not_found  no such wish, or it isn't on the plan's birthday
--                          person's list (removed meanwhile)
--   RD089  wish_taken      another friend claimed it first
-- The next free code after this is RD090.
--
-- No app_config key: the wishlist reads wish_links_max_count,
-- wish_link_name_max_length and wish_link_url_max_length (Decided 3).


-- Tables ----------------------------------------------------------------------------------

create table public.wishlist_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  name text,
  url text not null,
  position integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint wishlist_items_one_place unique (user_id, position),
  -- Secret Santa's link rule (check_wish_links): http or https, a site, and
  -- no space, control or text-direction character anywhere.
  constraint wishlist_items_url_link
    check (url ~* '^https?://[^/?#[:space:]]+'
           and url !~ '[[:space:][:cntrl:]]'
           and url !~ '[‪-‮⁦-⁩]'),
  -- The four name rules of groups.name, as Santa's link names have them.
  constraint wishlist_items_name_trimmed check (name ~ '^\S(.*\S)?$'),
  constraint wishlist_items_name_one_line check (name !~ '[[:cntrl:]  ]'),
  constraint wishlist_items_name_no_direction_override
    check (name !~ '[‪-‮⁦-⁩]'),
  constraint wishlist_items_name_visible
    check (name ~ '[^[:space:]­̀-ͯ؜ᅟᅠ឴឵᠋-᠏᪰-᫿᷀-᷿​-‏⁠-⁯⃐-⃿⠀ㅤ︀-️︠-︯﻿ﾠ\U000E0000-\U000E007F\U000E0100-\U000E01EF]')
);

comment on table public.wishlist_items is
  'One person''s wishlist (bday-2): one list for every group, separate from Secret Santa''s ss_wishes. Up to wish_links_max_count links, each an http or https link (wish_link_url_max_length) and an optional name (wish_link_name_max_length), in the owner''s order. Read and written only by its owner; friends read it only through plan_wishlist, during a birthday plan they see. Removing a wish removes its claims. A deleted account takes it.';
comment on column public.wishlist_items.user_id is
  'The owner: the signed-in person who added it.';
comment on column public.wishlist_items.name is
  'What the owner called it, or null: the tile then shows the link''s site.';
comment on column public.wishlist_items.position is
  'The owner''s order: set by the server as one past the owner''s last, so the newest is at the end (Decided 4). Never changed from the phone.';

create index wishlist_items_user_idx on public.wishlist_items (user_id, position);

create table public.wishlist_claims (
  plan_id uuid not null references public.birthday_plans (id) on delete cascade,
  item_id uuid not null references public.wishlist_items (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (plan_id, item_id)
);

comment on table public.wishlist_claims is
  'A friend''s claim on a wish for one birthday plan (bday-2), so for one group and one birthday: one claim per wish per plan. Written only by claim_wish and unclaim_wish; read by its claimer while they see the plan. The birthday person never reads one. Goes with its wish, its plan, a claimer who leaves the plan''s group, or a deleted account.';
comment on column public.wishlist_claims.user_id is
  'The friend who claimed it. Only they ever learn it.';

create index wishlist_claims_item_idx on public.wishlist_claims (item_id);
create index wishlist_claims_user_idx on public.wishlist_claims (user_id);


-- The rules on a wish --------------------------------------------------------------------------

create trigger wishlist_items_name_max_length
  before insert or update of name on public.wishlist_items
  for each row
  execute function public.enforce_max_length('name', 'wish_link_name_max_length');

create trigger wishlist_items_url_max_length
  before insert or update of url on public.wishlist_items
  for each row
  execute function public.enforce_max_length('url', 'wish_link_url_max_length');

create trigger wishlist_items_updated_at
  before update on public.wishlist_items
  for each row
  execute function public.set_updated_at();


-- A before-insert trigger on wishlist_items: refuses a link past
-- wish_links_max_count on the owner's list (23514, constraint
-- wish_links_max_count, as Santa's links are refused), and puts the new one
-- at the end. Two adds at once by the same person take turns on a lock
-- held to the end of the transaction, so both count right.
-- Runs as the caller, so it counts the rows they read: their own.
-- Nobody calls it directly; it only runs as a trigger.
create function public.wishlist_place_item()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
declare
  max_count integer;
  held integer;
  last integer;
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('wishlist_items:' || new.user_id::text, 0));

  select (c.value #>> '{}')::integer into max_count
    from public.app_config c where c.key = 'wish_links_max_count';
  if max_count is null then
    raise exception 'app_config has no value for wish_links_max_count';
  end if;

  select pg_catalog.count(*)::integer, pg_catalog.max(i.position)
    into held, last
    from public.wishlist_items i
   where i.user_id = new.user_id;

  if held >= max_count then
    raise exception using
      errcode = 'check_violation',
      message = format('a wishlist has at most %s links', max_count),
      table = tg_table_name, column = 'user_id', constraint = 'wish_links_max_count';
  end if;

  new.position := coalesce(last, 0) + 1;
  return new;
end;
$$;

comment on function public.wishlist_place_item() is
  'Trigger: refuses a wish past wish_links_max_count on its owner''s list and puts a new one at the end. Internal.';

revoke all on function public.wishlist_place_item() from public, anon, authenticated;

create trigger wishlist_items_place
  before insert on public.wishlist_items
  for each row
  execute function public.wishlist_place_item();


-- Access rules ------------------------------------------------------------------------------

alter table public.wishlist_items enable row level security;
alter table public.wishlist_claims enable row level security;

-- Supabase grants every privilege on new tables to anon and authenticated.
revoke all on table public.wishlist_items, public.wishlist_claims
  from public, anon, authenticated;

-- The owner writes a link's name and url; the owner (user_id, from
-- auth.uid()), the order and the times are the server's.
grant select, delete on table public.wishlist_items to authenticated;
grant insert (name, url) on public.wishlist_items to authenticated;
grant update (name, url) on public.wishlist_items to authenticated;
grant select on table public.wishlist_claims to authenticated;

create policy "People read their own wishlist"
  on public.wishlist_items
  for select
  to authenticated
  using (user_id = (select auth.uid()));

create policy "People add to their own wishlist"
  on public.wishlist_items
  for insert
  to authenticated
  with check (user_id = (select auth.uid()));

create policy "People change their own wishlist"
  on public.wishlist_items
  for update
  to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "People remove from their own wishlist"
  on public.wishlist_items
  for delete
  to authenticated
  using (user_id = (select auth.uid()));

-- The plan check reads birthday_plans as the caller, so its policy
-- (sees_birthday_plan) applies: a claim shows only to its claimer, and only
-- on a plan they still see. The birthday person sees no plan of their own.
create policy "Friends read their own claims on a plan they see"
  on public.wishlist_claims
  for select
  to authenticated
  using (
    user_id = (select auth.uid())
    and exists (
      select 1
        from public.birthday_plans p
       where p.id = wishlist_claims.plan_id));


-- plan_wishlist -----------------------------------------------------------------------------------

create function public.plan_wishlist(target_plan_id uuid)
returns table (
  id uuid,
  name text,
  url text,
  state text)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The wishlist of target_plan_id's birthday person, in their order, for a
-- friend who sees the plan (sees_birthday_plan), each wish with its state
-- for the caller (Builds 3, 5):
--   open   nobody has claimed it in this plan
--   taken  someone else has; never who
--   yours  the caller has
-- Claims in another group's plan for the same person don't count (Builds
-- 4). No rows: the birthday person hasn't added any yet.
-- Errors, checked in this order:
--   RD001 not_signed_in            no signed-in caller
--   RD086 birthday_plan_not_found  no such plan, or the caller doesn't see
--                                  it: their own, not in its group, not
--                                  open yet, or closed
declare
  caller constant uuid := (select auth.uid());
  plan public.birthday_plans;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select * into plan
    from public.birthday_plans p
   where p.id = plan_wishlist.target_plan_id
     and public.sees_birthday_plan(p.group_id, p.person_id, p.opens_at, p.closes_at);
  if not found then
    raise exception using errcode = 'RD086', message = 'birthday_plan_not_found';
  end if;

  return query
    select i.id,
           i.name,
           i.url,
           case
             when c.user_id is null then 'open'
             when c.user_id = caller then 'yours'
             else 'taken'
           end
      from public.wishlist_items i
      left join public.wishlist_claims c
        on c.plan_id = plan.id
       and c.item_id = i.id
     where i.user_id = plan.person_id
     order by i.position, i.id;
end;
$$;

comment on function public.plan_wishlist(uuid) is
  'The wishlist of a birthday plan''s birthday person, in their order, for a friend who sees the plan: id, name, url and state (open, taken by someone else, or yours), never who took one. Claims count only on this plan. Errors: RD001 not_signed_in, RD086 birthday_plan_not_found (their own, not in its group, not open, closed, no such plan).';

revoke all on function public.plan_wishlist(uuid) from public, anon, authenticated;
grant execute on function public.plan_wishlist(uuid) to authenticated;


-- claim_wish --------------------------------------------------------------------------------------

create function public.claim_wish(target_plan_id uuid, target_item_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Claims target_item_id on target_plan_id for the caller, so nobody else in
-- the plan doubles up (Builds 3). A friend may claim more than one wish
-- (Decided 5). Claiming one the caller already has does nothing. No push
-- and no bell row (Decided 7).
-- Holds the wish's row, so a claim and its owner removing it take turns.
-- Errors, checked in this order:
--   RD001 not_signed_in            no signed-in caller
--   RD086 birthday_plan_not_found  no such plan, or the caller doesn't see
--                                  it: their own, not in its group, not
--                                  open yet, or closed
--   RD088 wish_not_found           no such wish on the plan's birthday
--                                  person's list
--   RD089 wish_taken               another friend claimed it in this plan
declare
  caller constant uuid := (select auth.uid());
  plan public.birthday_plans;
  holder uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select * into plan
    from public.birthday_plans p
   where p.id = claim_wish.target_plan_id
     and public.sees_birthday_plan(p.group_id, p.person_id, p.opens_at, p.closes_at);
  if not found then
    raise exception using errcode = 'RD086', message = 'birthday_plan_not_found';
  end if;

  perform 1
     from public.wishlist_items i
    where i.id = claim_wish.target_item_id
      and i.user_id = plan.person_id
      for share;
  if not found then
    raise exception using errcode = 'RD088', message = 'wish_not_found';
  end if;

  insert into public.wishlist_claims (plan_id, item_id, user_id)
  values (plan.id, claim_wish.target_item_id, caller)
  on conflict (plan_id, item_id) do nothing;

  if not found then
    select c.user_id into holder
      from public.wishlist_claims c
     where c.plan_id = plan.id
       and c.item_id = claim_wish.target_item_id;
    if holder is distinct from caller then
      raise exception using errcode = 'RD089', message = 'wish_taken';
    end if;
  end if;
end;
$$;

comment on function public.claim_wish(uuid, uuid) is
  'The caller claims a wish on a birthday plan they see; one claim per wish per plan, and claiming their own claim again does nothing. Errors: RD001 not_signed_in, RD086 birthday_plan_not_found (their own, not in its group, not open, closed, no such plan), RD088 wish_not_found (not on the birthday person''s list), RD089 wish_taken (another friend has it).';

revoke all on function public.claim_wish(uuid, uuid) from public, anon, authenticated;
grant execute on function public.claim_wish(uuid, uuid) to authenticated;


-- unclaim_wish ------------------------------------------------------------------------------------

create function public.unclaim_wish(target_plan_id uuid, target_item_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Undoes the caller's own claim on target_item_id in target_plan_id
-- (Builds 3's Undo). Only its claimer can: someone else's claim, or none,
-- is left as it is, and nothing is said.
-- Errors, checked in this order:
--   RD001 not_signed_in            no signed-in caller
--   RD086 birthday_plan_not_found  no such plan, or the caller doesn't see
--                                  it: their own, not in its group, not
--                                  open yet, or closed
declare
  caller constant uuid := (select auth.uid());
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not exists (
    select 1
      from public.birthday_plans p
     where p.id = unclaim_wish.target_plan_id
       and public.sees_birthday_plan(p.group_id, p.person_id, p.opens_at, p.closes_at))
  then
    raise exception using errcode = 'RD086', message = 'birthday_plan_not_found';
  end if;

  delete from public.wishlist_claims c
   where c.plan_id = unclaim_wish.target_plan_id
     and c.item_id = unclaim_wish.target_item_id
     and c.user_id = caller;
end;
$$;

comment on function public.unclaim_wish(uuid, uuid) is
  'The caller undoes their own claim on a wish in a birthday plan they see; anyone else''s claim, or none, is left alone. Errors: RD001 not_signed_in, RD086 birthday_plan_not_found (their own, not in its group, not open, closed, no such plan).';

revoke all on function public.unclaim_wish(uuid, uuid) from public, anon, authenticated;
grant execute on function public.unclaim_wish(uuid, uuid) to authenticated;


-- Leaving and deleting --------------------------------------------------------------------------------

create function public.wishlist_drop_claims_on_leave()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Someone left a group (or was removed, or deleted their account): their
-- claims on its birthday plans go, so those wishes read open again and
-- nobody is left holding a claim nobody can undo.
begin
  delete from public.wishlist_claims c
   using public.birthday_plans p
   where c.plan_id = p.id
     and p.group_id = new.group_id
     and c.user_id = new.user_id;
  return null;
end;
$$;

comment on function public.wishlist_drop_claims_on_leave() is
  'Trigger: when someone leaves a group, drops their wishlist claims on its birthday plans. Internal.';

revoke all on function public.wishlist_drop_claims_on_leave()
  from public, anon, authenticated, service_role;

create trigger memberships_drop_wishlist_claims
  after update of left_at on public.memberships
  for each row
  when (old.left_at is null and new.left_at is not null)
  execute function public.wishlist_drop_claims_on_leave();


create function public.wishlist_follow_profile()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- A deleted account: their wishlist goes, with every claim on it, and every
-- claim they made.
begin
  delete from public.wishlist_items i where i.user_id = new.id;
  delete from public.wishlist_claims c where c.user_id = new.id;
  return null;
end;
$$;

comment on function public.wishlist_follow_profile() is
  'Trigger: a deleted account takes its wishlist, the claims on it and the claims it made. Internal.';

revoke all on function public.wishlist_follow_profile()
  from public, anon, authenticated, service_role;

create trigger profiles_wishlist
  after update of deleted_at on public.profiles
  for each row
  when (old.deleted_at is null and new.deleted_at is not null)
  execute function public.wishlist_follow_profile();
