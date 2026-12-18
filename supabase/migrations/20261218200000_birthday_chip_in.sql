-- Birthday piece 3 · Part A: the gift chip-in's server (docs/sprints/bday-3-plan.md).
--
-- During a birthday plan one friend starts a chip-in for one gift with a
-- target. Friends choose their own amount, pay the organiser through the
-- organiser's pay links, and mark it paid; everyone in the plan sees who's
-- in and what's left. Rounds never moves the money, and the birthday person
-- never sees it. Caleb approved the plan on Dec 17, 2026.
--
-- New tables (names.json and the spec's data model, Caleb's edit with the plan):
--   birthday_chip_ins        one per birthday plan (Builds 1): its organiser
--                            (whoever started it), the gift, its link if
--                            there is one, and the target in cents
--   birthday_chip_in_shares  one per chip-in and person: the amount they
--                            chose and marked paid, and when they first
--                            marked it (Builds 4). A share is only ever
--                            marked paid, so the total is what is marked
--                            paid
--
-- Who reads what (Builds 6, Done when 3):
--   friends              read a chip-in and its shares while they see its
--                        plan (sees_birthday_plan, bday-1's one rule: an
--                        active member of its group, not its birthday
--                        person, from the plan's opening through its 7 days
--                        after, Decided 9), through the plans' own policy
--   the birthday person  never reads either, before or after the day
--   nobody               writes either table from the phone: only the
--                        functions below
-- Nothing here writes expenses or expense_shares, so a chip-in never shows
-- on the Money tab, in balances or in any cost (Builds 6, Done when 4).
--
-- New server functions:
--   plan_chip_in    a plan's chip-in as a friend sees it: the organiser's
--                   name and pay links, every share with its person's name,
--                   and the caller's own amount
--   start_chip_in   starts a plan's one chip-in; the caller organises it
--   chip_in         marks the caller's amount paid, or changes it
--   undo_chip_in    takes the caller's share back
--   change_chip_in  the organiser changes the gift, link and target
--   cancel_chip_in  the organiser cancels it, while nobody else has paid
--   and their helpers: chip_in_details (trims and checks the gift, link
--   and target), chip_in_seen (the chip-in a write is about, held, once
--   the caller sees its plan) and the trigger function
--   chip_ins_follow_profile.
--
-- Limits (Decided 3), from app_config: the gift is at most
-- event_title_max_length characters, the link pay_link_max_length, the
-- target and each amount above zero and at most expense_amount_max_cents.
--
-- New errors (the next free code was RD090; bday-2 took RD088 and RD089):
--   RD090  chip_in_not_found      no such chip-in, or the caller doesn't
--                                 see its plan
--   RD091  chip_in_started        the plan already has a chip-in
--   RD092  chip_in_not_organiser  only the organiser changes or cancels it
--   RD093  chip_in_paid_in        someone other than the organiser has
--                                 marked paid, so it can't be cancelled
-- and, as before: RD001 not_signed_in, RD086 birthday_plan_not_found (the
-- caller doesn't see the plan), 23514 chip_in_bad (a gift, link, target or
-- amount out of its limits).
-- The next free code after this is RD094.


-- Tables ----------------------------------------------------------------------------------

create table public.birthday_chip_ins (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.birthday_plans (id) on delete cascade,
  organiser_id uuid not null references public.profiles (id) on delete cascade,
  gift text not null,
  link text,
  target_cents integer not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint birthday_chip_ins_one_per_plan unique (plan_id),
  constraint birthday_chip_ins_gift_not_empty check (gift <> ''),
  constraint birthday_chip_ins_link_not_empty check (link is null or link <> ''),
  constraint birthday_chip_ins_target_above_zero check (target_cents > 0)
);

comment on table public.birthday_chip_ins is
  'A birthday plan''s gift chip-in (bday-3): one per plan, started by its organiser for one gift with a target. Read by whoever sees its plan (friends, through the plans'' rule), never by the birthday person. Rounds never moves the money: friends pay the organiser and mark it paid. Written only by start_chip_in, change_chip_in and cancel_chip_in. Goes with its plan, and when its organiser deletes their account. Never an expense: it doesn''t show on the Money tab, in balances or in any cost.';
comment on column public.birthday_chip_ins.organiser_id is
  'Whoever started it: friends pay them, and only they change or cancel it (Decided 6).';
comment on column public.birthday_chip_ins.gift is
  'The gift, trimmed, at most event_title_max_length characters.';
comment on column public.birthday_chip_ins.link is
  'Where the gift is, trimmed, at most pay_link_max_length characters, or null when there is none. A wish on the birthday person''s list with the same link reads as the chip-in''s gift (Decided 8).';
comment on column public.birthday_chip_ins.target_cents is
  'The target, in cents: above zero and at most expense_amount_max_cents. What is marked paid can go over it (Decided 5).';
comment on column public.birthday_chip_ins.updated_at is
  'When the organiser last changed the gift, link or target.';

create table public.birthday_chip_in_shares (
  id uuid primary key default gen_random_uuid(),
  chip_in_id uuid not null references public.birthday_chip_ins (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  amount_cents integer not null,
  paid_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint birthday_chip_in_shares_one_each unique (chip_in_id, user_id),
  constraint birthday_chip_in_shares_amount_above_zero check (amount_cents > 0)
);

comment on table public.birthday_chip_in_shares is
  'One person''s part of a birthday chip-in (bday-3): the amount they chose and marked paid. Only ever marked paid, so a chip-in''s total is what is marked paid (Builds 4). Read by whoever sees the chip-in''s plan. Written only by chip_in and undo_chip_in. Someone who leaves the group keeps their share; a deleted account''s goes with it.';
comment on column public.birthday_chip_in_shares.amount_cents is
  'What they marked paid, in cents: above zero and at most expense_amount_max_cents.';
comment on column public.birthday_chip_in_shares.paid_at is
  'When they first marked it paid: Who''s in lists shares by it. A changed amount keeps it.';
comment on column public.birthday_chip_in_shares.updated_at is
  'When the amount last changed.';

create index birthday_chip_ins_organiser_idx on public.birthday_chip_ins (organiser_id);
create index birthday_chip_in_shares_user_idx on public.birthday_chip_in_shares (user_id);


-- Access rules ------------------------------------------------------------------------------

alter table public.birthday_chip_ins enable row level security;
alter table public.birthday_chip_in_shares enable row level security;

revoke all on table public.birthday_chip_ins, public.birthday_chip_in_shares
  from public, anon, authenticated;
grant select on table public.birthday_chip_ins, public.birthday_chip_in_shares
  to authenticated;

-- The plan check reads birthday_plans as the caller, so its policy
-- (sees_birthday_plan) applies: a chip-in shows only on a plan the reader
-- sees, never to its birthday person.
create policy "Friends read the chip-in of a plan they see"
  on public.birthday_chip_ins
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.birthday_plans p
       where p.id = birthday_chip_ins.plan_id));

-- Likewise through the chip-ins' policy.
create policy "Friends read the shares of a chip-in they see"
  on public.birthday_chip_in_shares
  for select
  to authenticated
  using (
    exists (
      select 1
        from public.birthday_chip_ins c
       where c.id = birthday_chip_in_shares.chip_in_id));


-- Helpers ---------------------------------------------------------------------------------

-- The gift and link trimmed (an empty link is none), and all three checked
-- against their limits (Decided 3).
create function public.chip_in_details(
  gift text, link text, target_cents integer,
  out clean_gift text, out clean_link text)
language plpgsql
stable
set search_path = pg_catalog, pg_temp
as $$
-- Errors:
--   23514 chip_in_bad  an empty gift, a gift over event_title_max_length,
--                      a link over pay_link_max_length, or a target not
--                      above zero or over expense_amount_max_cents
declare
  gift_max integer;
  link_max integer;
  amount_max integer;
begin
  select (select (c.value #>> '{}')::integer from public.app_config c
           where c.key = 'event_title_max_length'),
         (select (c.value #>> '{}')::integer from public.app_config c
           where c.key = 'pay_link_max_length'),
         (select (c.value #>> '{}')::integer from public.app_config c
           where c.key = 'expense_amount_max_cents')
    into gift_max, link_max, amount_max;
  if gift_max is null or link_max is null or amount_max is null then
    raise exception 'app_config has no value for event_title_max_length, pay_link_max_length or expense_amount_max_cents';
  end if;

  clean_gift := pg_catalog.regexp_replace(
    coalesce(chip_in_details.gift, ''), '^[[:space:]]+|[[:space:]]+$', '', 'g');
  clean_link := nullif(pg_catalog.regexp_replace(
    coalesce(chip_in_details.link, ''), '^[[:space:]]+|[[:space:]]+$', '', 'g'), '');

  if clean_gift = ''
     or pg_catalog.char_length(clean_gift) > gift_max
     or pg_catalog.char_length(coalesce(clean_link, '')) > link_max
     or chip_in_details.target_cents is null
     or chip_in_details.target_cents <= 0
     or chip_in_details.target_cents > amount_max
  then
    raise exception using errcode = '23514', message = 'chip_in_bad';
  end if;
end;
$$;

comment on function public.chip_in_details(text, text, integer) is
  'A chip-in''s gift and link trimmed (an empty link is null), or 23514 chip_in_bad when the gift is empty or over event_title_max_length, the link over pay_link_max_length, or the target not above zero or over expense_amount_max_cents. Internal.';

revoke all on function public.chip_in_details(text, text, integer)
  from public, anon, authenticated, service_role;


-- The chip-in a write is about, held for the rest of the write so writes to
-- it take turns, once the caller is signed in and sees its plan.
create function public.chip_in_seen(target_chip_in_id uuid, caller uuid)
returns public.birthday_chip_ins
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- Errors, checked in this order:
--   RD001 not_signed_in      no caller
--   RD090 chip_in_not_found  no such chip-in, or the caller doesn't see its
--                            plan (sees_birthday_plan): the birthday
--                            person, not in its group, or the plan closed
declare
  chip public.birthday_chip_ins;
  plan public.birthday_plans;
begin
  if chip_in_seen.caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select * into chip
    from public.birthday_chip_ins c
   where c.id = chip_in_seen.target_chip_in_id
     for update;

  if found then
    select * into plan from public.birthday_plans p where p.id = chip.plan_id;
  end if;

  if chip.id is null
     or not public.sees_birthday_plan(plan.group_id, plan.person_id, plan.opens_at, plan.closes_at)
  then
    raise exception using errcode = 'RD090', message = 'chip_in_not_found';
  end if;

  return chip;
end;
$$;

comment on function public.chip_in_seen(uuid, uuid) is
  'The birthday chip-in a write is about, locked, once the caller is signed in (RD001 not_signed_in) and sees its plan (RD090 chip_in_not_found). Internal: the chip-in functions run it as the owner, and sees_birthday_plan reads auth.uid() itself.';

revoke all on function public.chip_in_seen(uuid, uuid)
  from public, anon, authenticated, service_role;


-- Reading -------------------------------------------------------------------------------------

create function public.plan_chip_in(target_plan_id uuid)
returns table (
  id uuid,
  plan_id uuid,
  organiser_id uuid,
  organiser_name text,
  gift text,
  link text,
  target_cents integer,
  venmo text,
  cashapp text,
  zelle text,
  you_organise boolean,
  your_cents integer,
  shares jsonb)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The chip-in of target_plan_id as a friend in the plan sees it: no row
-- while nobody has started one. With it:
--   organiser_name        the organiser's first name
--   venmo, cashapp, zelle the organiser's pay links, each null when not
--                         given (Decided 4)
--   you_organise          whether the caller is the organiser
--   your_cents            what the caller marked paid, or null
--   shares                everyone who marked paid, first marked first:
--                         [{person_id, name, amount_cents, paid_at}], a
--                         friend who left the group included
-- Runs as the owner only so it can name someone who has since left the
-- group, as seen_birthday_plans does; the plan is checked with
-- sees_birthday_plan first, as its policy would.
-- Errors:
--   RD001 not_signed_in            no signed-in caller
--   RD086 birthday_plan_not_found  no such plan, or the caller doesn't see
--                                  it: their own, not in its group, not
--                                  open yet, or closed
declare
  caller constant uuid := auth.uid();
  plan public.birthday_plans;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select * into plan
    from public.birthday_plans p
   where p.id = plan_chip_in.target_plan_id;

  if not found
     or not public.sees_birthday_plan(plan.group_id, plan.person_id, plan.opens_at, plan.closes_at)
  then
    raise exception using errcode = 'RD086', message = 'birthday_plan_not_found';
  end if;

  return query
  select c.id,
         c.plan_id,
         c.organiser_id,
         organiser.display_name,
         c.gift,
         c.link,
         c.target_cents,
         organiser.venmo,
         organiser.cashapp,
         organiser.zelle,
         c.organiser_id = caller,
         (select s.amount_cents
            from public.birthday_chip_in_shares s
           where s.chip_in_id = c.id
             and s.user_id = caller),
         coalesce(
           (select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
                     'person_id', s.user_id,
                     'name', person.display_name,
                     'amount_cents', s.amount_cents,
                     'paid_at', s.paid_at)
                   order by s.paid_at, s.id)
              from public.birthday_chip_in_shares s
              join public.profiles person on person.id = s.user_id
             where s.chip_in_id = c.id),
           '[]'::jsonb)
    from public.birthday_chip_ins c
    join public.profiles organiser on organiser.id = c.organiser_id
   where c.plan_id = plan.id;
end;
$$;

comment on function public.plan_chip_in(uuid) is
  'The chip-in of a birthday plan the caller sees as a friend (sees_birthday_plan), or no row while nobody has started one: id, plan_id, organiser_id, organiser_name, gift, link, target_cents, the organiser''s venmo, cashapp and zelle, you_organise, your_cents, and shares ([{person_id, name, amount_cents, paid_at}], first marked first). Errors: RD001 not_signed_in, RD086 birthday_plan_not_found (their own, not in its group, not open, closed, no such plan).';

revoke all on function public.plan_chip_in(uuid) from public, anon, authenticated;
grant execute on function public.plan_chip_in(uuid) to authenticated;


-- Starting, changing and cancelling: the organiser ---------------------------------------------

create function public.start_chip_in(
  target_plan_id uuid, gift text, link text, target_cents integer)
returns uuid
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Starts the one chip-in of target_plan_id, with the caller as its
-- organiser (Builds 1, 2), and returns its id. Any time the caller sees
-- the plan, its days after included.
-- Errors, checked in this order:
--   RD001 not_signed_in            no signed-in caller
--   RD086 birthday_plan_not_found  no such plan, or the caller doesn't see
--                                  it
--   RD091 chip_in_started          the plan already has one (Done when 1)
--   23514 chip_in_bad              the gift, link or target out of its
--                                  limits (chip_in_details)
declare
  caller constant uuid := auth.uid();
  plan public.birthday_plans;
  details record;
  started uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select * into plan
    from public.birthday_plans p
   where p.id = start_chip_in.target_plan_id
     for share;

  if not found
     or not public.sees_birthday_plan(plan.group_id, plan.person_id, plan.opens_at, plan.closes_at)
  then
    raise exception using errcode = 'RD086', message = 'birthday_plan_not_found';
  end if;

  if exists (select 1 from public.birthday_chip_ins c where c.plan_id = plan.id) then
    raise exception using errcode = 'RD091', message = 'chip_in_started';
  end if;

  select * into details
    from public.chip_in_details(start_chip_in.gift, start_chip_in.link, start_chip_in.target_cents);

  begin
    insert into public.birthday_chip_ins (plan_id, organiser_id, gift, link, target_cents)
    values (plan.id, caller, details.clean_gift, details.clean_link, start_chip_in.target_cents)
    returning birthday_chip_ins.id into started;
  exception when unique_violation then
    raise exception using errcode = 'RD091', message = 'chip_in_started';
  end;

  return started;
end;
$$;

comment on function public.start_chip_in(uuid, text, text, integer) is
  'The caller starts a birthday plan''s one gift chip-in and organises it: the gift and link trimmed (an empty link is none), the target in cents. Returns its id. Errors: RD001 not_signed_in, RD086 birthday_plan_not_found (their own, not in its group, not open, closed, no such plan), RD091 chip_in_started (the plan has one), 23514 chip_in_bad (chip_in_details).';

revoke all on function public.start_chip_in(uuid, text, text, integer) from public, anon, authenticated;
grant execute on function public.start_chip_in(uuid, text, text, integer) to authenticated;


create function public.change_chip_in(
  target_chip_in_id uuid, gift text, link text, target_cents integer)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The organiser changes the gift, link and target, any time they see the
-- plan (Decided 6). An empty link removes it.
-- Errors, checked in this order:
--   RD001 not_signed_in          no signed-in caller
--   RD090 chip_in_not_found      no such chip-in, or the caller doesn't
--                                see its plan
--   RD092 chip_in_not_organiser  the caller isn't its organiser
--   23514 chip_in_bad            the gift, link or target out of its
--                                limits (chip_in_details)
declare
  caller constant uuid := auth.uid();
  chip public.birthday_chip_ins;
  details record;
begin
  chip := public.chip_in_seen(change_chip_in.target_chip_in_id, caller);

  if chip.organiser_id <> caller then
    raise exception using errcode = 'RD092', message = 'chip_in_not_organiser';
  end if;

  select * into details
    from public.chip_in_details(change_chip_in.gift, change_chip_in.link, change_chip_in.target_cents);

  update public.birthday_chip_ins c
     set gift = details.clean_gift,
         link = details.clean_link,
         target_cents = change_chip_in.target_cents,
         updated_at = pg_catalog.now()
   where c.id = chip.id
     and (c.gift, c.link, c.target_cents)
         is distinct from (details.clean_gift, details.clean_link, change_chip_in.target_cents);
end;
$$;

comment on function public.change_chip_in(uuid, text, text, integer) is
  'The organiser changes a chip-in''s gift, link (empty removes it) and target. Errors: RD001 not_signed_in, RD090 chip_in_not_found (no such chip-in, or the caller doesn''t see its plan), RD092 chip_in_not_organiser, 23514 chip_in_bad (chip_in_details).';

revoke all on function public.change_chip_in(uuid, text, text, integer) from public, anon, authenticated;
grant execute on function public.change_chip_in(uuid, text, text, integer) to authenticated;


create function public.cancel_chip_in(target_chip_in_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The organiser cancels the chip-in, while nobody but them has marked
-- paid (Decided 6). It goes, with the organiser's own share, and the plan
-- reads "Start a chip-in" again.
-- Errors, checked in this order:
--   RD001 not_signed_in          no signed-in caller
--   RD090 chip_in_not_found      no such chip-in, or the caller doesn't
--                                see its plan
--   RD092 chip_in_not_organiser  the caller isn't its organiser
--   RD093 chip_in_paid_in        someone else has marked paid
declare
  caller constant uuid := auth.uid();
  chip public.birthday_chip_ins;
begin
  chip := public.chip_in_seen(cancel_chip_in.target_chip_in_id, caller);

  if chip.organiser_id <> caller then
    raise exception using errcode = 'RD092', message = 'chip_in_not_organiser';
  end if;

  if exists (
       select 1
         from public.birthday_chip_in_shares s
        where s.chip_in_id = chip.id
          and s.user_id <> chip.organiser_id)
  then
    raise exception using errcode = 'RD093', message = 'chip_in_paid_in';
  end if;

  delete from public.birthday_chip_ins c where c.id = chip.id;
end;
$$;

comment on function public.cancel_chip_in(uuid) is
  'The organiser cancels a chip-in while nobody else has marked paid; it goes with the organiser''s own share. Errors: RD001 not_signed_in, RD090 chip_in_not_found (no such chip-in, or the caller doesn''t see its plan), RD092 chip_in_not_organiser, RD093 chip_in_paid_in.';

revoke all on function public.cancel_chip_in(uuid) from public, anon, authenticated;
grant execute on function public.cancel_chip_in(uuid) to authenticated;


-- Chipping in: everyone in the plan, the organiser too -------------------------------------------

create function public.chip_in(target_chip_in_id uuid, amount_cents integer)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Marks amount_cents paid as the caller's part of the chip-in, or changes
-- the amount they marked, keeping when they first marked it (Builds 4, 5).
-- The organiser chips in the same way. Each person chooses their own
-- amount; going over the target is allowed (Decided 5).
-- Errors, checked in this order:
--   RD001 not_signed_in      no signed-in caller
--   RD090 chip_in_not_found  no such chip-in, or the caller doesn't see its
--                            plan
--   23514 chip_in_bad        the amount not above zero, or over
--                            expense_amount_max_cents
declare
  caller constant uuid := auth.uid();
  chip public.birthday_chip_ins;
  amount_max integer;
begin
  chip := public.chip_in_seen(chip_in.target_chip_in_id, caller);

  select (c.value #>> '{}')::integer into amount_max
    from public.app_config c
   where c.key = 'expense_amount_max_cents';
  if amount_max is null then
    raise exception 'app_config has no value for expense_amount_max_cents';
  end if;

  if chip_in.amount_cents is null
     or chip_in.amount_cents <= 0
     or chip_in.amount_cents > amount_max
  then
    raise exception using errcode = '23514', message = 'chip_in_bad';
  end if;

  insert into public.birthday_chip_in_shares (chip_in_id, user_id, amount_cents)
  values (chip.id, caller, chip_in.amount_cents)
  on conflict on constraint birthday_chip_in_shares_one_each do update
     set amount_cents = excluded.amount_cents,
         updated_at = pg_catalog.now()
   where birthday_chip_in_shares.amount_cents is distinct from excluded.amount_cents;
end;
$$;

comment on function public.chip_in(uuid, integer) is
  'The caller marks amount_cents paid as their part of a birthday chip-in, or changes the amount they marked. Errors: RD001 not_signed_in, RD090 chip_in_not_found (no such chip-in, or the caller doesn''t see its plan), 23514 chip_in_bad (not above zero, or over expense_amount_max_cents).';

revoke all on function public.chip_in(uuid, integer) from public, anon, authenticated;
grant execute on function public.chip_in(uuid, integer) to authenticated;


create function public.undo_chip_in(target_chip_in_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Takes back the caller's part of the chip-in. Nothing happens when they
-- had none.
-- Errors:
--   RD001 not_signed_in      no signed-in caller
--   RD090 chip_in_not_found  no such chip-in, or the caller doesn't see its
--                            plan
declare
  caller constant uuid := auth.uid();
  chip public.birthday_chip_ins;
begin
  chip := public.chip_in_seen(undo_chip_in.target_chip_in_id, caller);

  delete from public.birthday_chip_in_shares s
   where s.chip_in_id = chip.id
     and s.user_id = caller;
end;
$$;

comment on function public.undo_chip_in(uuid) is
  'The caller takes back their part of a birthday chip-in; nothing happens when they had none. Errors: RD001 not_signed_in, RD090 chip_in_not_found (no such chip-in, or the caller doesn''t see its plan).';

revoke all on function public.undo_chip_in(uuid) from public, anon, authenticated;
grant execute on function public.undo_chip_in(uuid) to authenticated;


-- Deleting an account ---------------------------------------------------------------------------

create function public.chip_ins_follow_profile()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- A deleted account: every chip-in they organise goes, with its shares,
-- and every share they marked. (A plan for their own birthday goes with
-- its chip-in through bday-1's birthday_plans_follow_profile.)
begin
  delete from public.birthday_chip_ins c where c.organiser_id = new.id;
  delete from public.birthday_chip_in_shares s where s.user_id = new.id;
  return null;
end;
$$;

comment on function public.chip_ins_follow_profile() is
  'Trigger: a deleted account takes every birthday chip-in it organises, with its shares, and every share it marked. Internal.';

revoke all on function public.chip_ins_follow_profile()
  from public, anon, authenticated, service_role;

create trigger profiles_birthday_chip_ins
  after update of deleted_at on public.profiles
  for each row
  when (old.deleted_at is null and new.deleted_at is not null)
  execute function public.chip_ins_follow_profile();
