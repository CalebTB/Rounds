-- Birthday piece 3 · Part C: the chip-in's mark on a wish (docs/sprints/bday-3-plan.md).
--
-- A wish on the birthday person's list whose link is the plan's chip-in's
-- link reads "The group's chip-in" in place of Claim, as V2BdayWish draws
-- it, and can't be claimed (Builds 8, Done when 6). Caleb approved the
-- plan on Dec 17, 2026.
--
-- The match (Decided 8): the two links compared without "https://" (or
-- "http://"), a leading "www." or a trailing slash, trimmed and lower-cased.
-- No link on the chip-in, no match. Only the chip-in of the same plan
-- counts: another group's chip-in for the same person doesn't mark a wish
-- here.
--
-- Changed server functions (bday-2's, replaced with the same signatures):
--   plan_wishlist  a wish's state for the caller gains chip_in, ahead of
--                  open, taken and yours: the chip-in's gift reads the
--                  same to every friend in the plan, whoever had claimed
--                  it. A claim made before the chip-in started is kept,
--                  unseen, and shows again if the chip-in is cancelled or
--                  its link changes
--   claim_wish     refuses the chip-in's gift with RD089 wish_taken, so
--                  the phone reads the list again and shows the mark
--
-- No new table, function, error code or app_config key. The next free
-- code is still RD094.


-- plan_wishlist -----------------------------------------------------------------------------------

create or replace function public.plan_wishlist(target_plan_id uuid)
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
-- for the caller (bday-2 Builds 3, 5; bday-3 Builds 8):
--   chip_in  its link is the plan's chip-in's link (bday-3 Decided 8),
--            whoever had claimed it
--   open     nobody has claimed it in this plan
--   taken    someone else has; never who
--   yours    the caller has
-- Claims in another group's plan for the same person don't count, nor
-- does another plan's chip-in. No rows: the birthday person hasn't added
-- any yet.
-- Errors, checked in this order:
--   RD001 not_signed_in            no signed-in caller
--   RD086 birthday_plan_not_found  no such plan, or the caller doesn't see
--                                  it: their own, not in its group, not
--                                  open yet, or closed
declare
  caller constant uuid := (select auth.uid());
  plan public.birthday_plans;
  gift_key text;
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

  select nullif(regexp_replace(lower(btrim(ci.link)), '^(https?://)?(www\.)?|/+$', '', 'g'), '')
    into gift_key
    from public.birthday_chip_ins ci
   where ci.plan_id = plan.id;

  return query
    select i.id,
           i.name,
           i.url,
           case
             when gift_key is not null
              and regexp_replace(lower(btrim(i.url)), '^(https?://)?(www\.)?|/+$', '', 'g') = gift_key
               then 'chip_in'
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
  'The wishlist of a birthday plan''s birthday person, in their order, for a friend who sees the plan: id, name, url and state (chip_in when its link is the plan''s chip-in''s link, else open, taken by someone else, or yours), never who took one. Claims and the chip-in count only on this plan. Errors: RD001 not_signed_in, RD086 birthday_plan_not_found (their own, not in its group, not open, closed, no such plan).';

revoke all on function public.plan_wishlist(uuid) from public, anon, authenticated;
grant execute on function public.plan_wishlist(uuid) to authenticated;


-- claim_wish --------------------------------------------------------------------------------------

create or replace function public.claim_wish(target_plan_id uuid, target_item_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Claims target_item_id on target_plan_id for the caller, so nobody else in
-- the plan doubles up (bday-2 Builds 3). A friend may claim more than one
-- wish (bday-2 Decided 5). Claiming one the caller already has does
-- nothing. No push and no bell row (bday-2 Decided 7). The plan's chip-in's
-- gift can't be claimed (bday-3 Builds 8).
-- Holds the wish's row, so a claim and its owner removing it take turns.
-- Errors, checked in this order:
--   RD001 not_signed_in            no signed-in caller
--   RD086 birthday_plan_not_found  no such plan, or the caller doesn't see
--                                  it: their own, not in its group, not
--                                  open yet, or closed
--   RD088 wish_not_found           no such wish on the plan's birthday
--                                  person's list
--   RD089 wish_taken               another friend claimed it in this plan,
--                                  or it is the plan's chip-in's gift
declare
  caller constant uuid := (select auth.uid());
  plan public.birthday_plans;
  wish_url text;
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

  select i.url into wish_url
    from public.wishlist_items i
   where i.id = claim_wish.target_item_id
     and i.user_id = plan.person_id
     for share;
  if not found then
    raise exception using errcode = 'RD088', message = 'wish_not_found';
  end if;

  if exists (
    select 1
      from public.birthday_chip_ins ci
     where ci.plan_id = plan.id
       and nullif(regexp_replace(lower(btrim(ci.link)), '^(https?://)?(www\.)?|/+$', '', 'g'), '')
           = regexp_replace(lower(btrim(wish_url)), '^(https?://)?(www\.)?|/+$', '', 'g'))
  then
    raise exception using errcode = 'RD089', message = 'wish_taken';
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
  'The caller claims a wish on a birthday plan they see; one claim per wish per plan, and claiming their own claim again does nothing. The plan''s chip-in''s gift (its link matching the chip-in''s) can''t be claimed. Errors: RD001 not_signed_in, RD086 birthday_plan_not_found (their own, not in its group, not open, closed, no such plan), RD088 wish_not_found (not on the birthday person''s list), RD089 wish_taken (another friend has it, or it is the chip-in''s gift).';

revoke all on function public.claim_wish(uuid, uuid) from public, anon, authenticated;
grant execute on function public.claim_wish(uuid, uuid) to authenticated;
