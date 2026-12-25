-- Fix: a changed birthday moves an open birthday plan into the right year
-- (found in the phone steps on staging, Dec 20, 2026; Caleb asked for the fix).
--
-- birthday_plans_follow_profile, as 20261218180000_birthday_card.sql made
-- it, moved each unsent plan to the new day in the plan's own year. Across
-- New Year that is a year off: a plan for Jan 1, 2027 whose person changes
-- their birthday to Dec 20 moved to Dec 20, 2027, so the card waited a year
-- and this year's went missing. Now the plan moves to the new day nearest
-- the plan's own: Dec 20, 2026 there, and Jan 2, 2027 for a plan on
-- Dec 30, 2026 changed to Jan 2. Within one year nothing changes.
--
-- Everything else is as before: notes kept, opens, sends and closes move
-- with it, and the plan is dropped when the new day has already passed on
-- its calendar, there is no birthday now, or that day already has a plan
-- (Builds 4).
--
-- No new tables, functions or names. The trigger itself is unchanged.

create or replace function public.birthday_plans_follow_profile()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- A deleted account: every plan for them goes, sent cards too (cards stay
-- while the account does, Builds 19), and every note they wrote (Decided
-- 12).
-- A changed birthday: each unsent plan for them moves to the new day
-- nearest its own (the year before, its year or the year after), opens,
-- sends and closes with it, notes kept; it is dropped when the new day has
-- already passed on the plan's calendar, or there is no birthday now, or
-- that day already has a plan (Builds 4).
declare
  plan public.birthday_plans;
  plan_year integer;
  moved date;
begin
  if new.deleted_at is not null and old.deleted_at is null then
    delete from public.birthday_plans p where p.person_id = new.id;
    delete from public.birthday_card_notes n where n.user_id = new.id;
    return null;
  end if;

  if new.deleted_at is not null then
    return null;
  end if;

  for plan in
    select * from public.birthday_plans p
     where p.person_id = new.id
       and p.sent_at is null
     order by p.id
       for update
  loop
    plan_year := pg_catalog.date_part('year', plan.birthday)::integer;
    moved := case when new.birth_month is null or new.birth_day is null then null
                  else (select c.day
                          from (values (public.birthday_on(plan_year - 1, new.birth_month, new.birth_day)),
                                       (public.birthday_on(plan_year, new.birth_month, new.birth_day)),
                                       (public.birthday_on(plan_year + 1, new.birth_month, new.birth_day)))
                               as c(day)
                         order by pg_catalog.abs(c.day - plan.birthday), c.day
                         limit 1) end;
    if moved is null
       or moved < (pg_catalog.now() at time zone plan.time_zone)::date
       or exists (
            select 1 from public.birthday_plans o
             where o.group_id = plan.group_id
               and o.person_id = plan.person_id
               and o.birthday = moved
               and o.id <> plan.id)
    then
      delete from public.birthday_plans p where p.id = plan.id;
    elsif moved <> plan.birthday then
      update public.birthday_plans p
         set birthday = moved,
             opens_at = (moved - (plan.birthday - (plan.opens_at at time zone plan.time_zone)::date))
                          ::timestamp at time zone plan.time_zone,
             sends_at = moved::timestamp at time zone plan.time_zone,
             closes_at = (moved + ((plan.closes_at at time zone plan.time_zone)::date - plan.birthday))
                          ::timestamp at time zone plan.time_zone
       where p.id = plan.id;
    end if;
  end loop;
  return null;
end;
$$;

comment on function public.birthday_plans_follow_profile() is
  'Trigger: a deleted account takes every birthday plan for it and every note it wrote; a changed birthday moves each unsent plan to the new day nearest its own, across New Year too (dropped when that day has passed, there is none, or it already has a plan). Internal.';

revoke all on function public.birthday_plans_follow_profile()
  from public, anon, authenticated, service_role;
