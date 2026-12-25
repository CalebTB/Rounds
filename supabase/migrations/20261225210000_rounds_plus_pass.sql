-- Rounds+ piece 1 · Part A: the pass on the server (docs/sprints/plus-plan.md,
-- Builds 1, 2, 7 and 8). Caleb approved the plan on Dec 25, 2026.
--
-- One person buys Rounds+ for a group, and the server knows that group has
-- it. Every paid rule in the database asks one function, group_has_plus.
-- The phone never decides: a pass is written only from what Apple signed
-- (the apple-notices server function, as the service role), or by the test
-- switch where a database has it on.
--
-- New tables (names.json and the spec's data model):
--   group_passes  one row per Apple subscription and the group it was
--                 bought for: who bought it, yearly or monthly, until when,
--                 Apple's grace days, whether Apple will renew it, and a
--                 refund. A test pass is a row too, with no Apple id
--   pass_tokens   the id a phone hands Apple with a purchase, one per
--                 person and group, so Apple's notice names both
--
-- Who reads what:
--   members   read their group's passes (is_group_member), less Apple's
--             ids, and hear them change live (supabase_realtime)
--   nobody    reads pass_tokens, or writes either table, from the phone
--   nobody    signed out reads or runs anything here
--
-- New server functions:
--   group_has_plus       does this group have Rounds+ right now: the one
--                        question every paid rule asks (plan, Builds 1)
--   group_plus           a group's pass as a member sees it: none, active,
--                        in its grace days or lapsed, who bought it, until
--                        when and whether it renews
--   start_plus_purchase  before Apple's sheet: refuses a group that has
--                        Rounds+ (Decided 4), and gives the token and the
--                        two products to offer
--   record_plus_notice   what Apple signed, written to the pass. The
--                        service role only: called by apple-notices
--   set_test_plus        the test switch (Builds 8): turns a test pass on,
--                        into its grace days, lapsed or off. Refused unless
--                        app_config's plus_test_switch is true, which a
--                        migration never sets
--   plus_product_id      the App Store product id of a slot and a plan
--   pass_is_on           whether one pass counts right now: the one place
--                        that rule is written
--
-- Slots (Decided 1; Apple allows one active subscription per subscription
-- group, so each group a person buys for needs its own): app_config's
-- plus_slots, 3, is how many groups one person can hold a pass for at once.
-- Slot n's products are com.calebbyers.rounds.plus.<n>.yearly and
-- com.calebbyers.rounds.plus.<n>.monthly, each slot its own subscription
-- group in App Store Connect.
--
-- The rules a notice follows (Decided 3 and 4, Builds 7):
--   - the token on Apple's transaction names the group and the buyer. With
--     no token, a subscription it has seen before keeps its group. With a
--     token this database doesn't know (its group was deleted, or it was
--     bought against another database), a subscription it has seen is
--     only noted, and one it hasn't is left alone
--   - a subscription covers one group at a time: bought again for another
--     group, it ends for the one it had, whose row stays as its history
--   - a period Apple charged for counts for the group while its buyer is
--     still an active member. Once the buyer has left or deleted their
--     account, the pass runs to the end of the period already paid, and
--     later renewals are noted but don't extend it. The first period of a
--     purchase always counts
--   - Apple's grace days count as active, for a buyer who is still in the
--     group: they stop counting the moment the buyer leaves or deletes
--     their account
--   - a refund of the period the group has ends the pass at once, even
--     when a later renewal has been noted
--   - a test pass counts only while plus_test_switch is true
--   - an older notice never undoes a newer one: a notice is taken only when
--     its period ends later than the one held, or it is the same period
--     signed later
--
-- New errors (the next free code was RD094):
--   RD094  plus_already_on  start_plus_purchase: the group has Rounds+
--   RD095  plus_no_slot     start_plus_purchase: the caller already holds
--                           plus_slots passes with Apple
--   RD096  plus_test_off    set_test_plus: this database's test switch is
--                           off
-- and, as before: RD001 not_signed_in, RD006 not_a_member, 23514 for a
-- value out of its choices (plus_bad), 23502 for a missing one.
-- The next free code after this is RD097.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last,
-- and names every table and function with its schema.


-- app_config -----------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('plus_slots', '3'),
  ('plus_test_switch', 'false');

-- The table's comment lists every key; add these two before its last
-- sentence.
do $$
declare
  ending constant text := ' Readable without signing in.';
  words constant text := pg_catalog.obj_description('public.app_config'::pg_catalog.regclass);
begin
  if words is null or pg_catalog.right(words, pg_catalog.length(ending)) <> ending then
    raise exception 'app_config''s comment no longer ends with "%"', ending;
  end if;
  execute pg_catalog.format(
    'comment on table public.app_config is %L',
    pg_catalog.rtrim(pg_catalog.left(words, pg_catalog.length(words) - pg_catalog.length(ending)), '.')
      || '; plus_slots (how many groups one person can hold a Rounds+ pass for at once: one App Store subscription group per slot) and plus_test_switch (true only on a test database: lets set_test_plus turn a test pass on; false on live).'
      || ending);
end;
$$;


-- Tables ---------------------------------------------------------------------------------

create table public.pass_tokens (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups (id) on delete cascade,
  buyer_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint pass_tokens_one_each unique (group_id, buyer_id)
);

comment on table public.pass_tokens is
  'The id a phone hands Apple with a Rounds+ purchase (Apple''s appAccountToken), one per person and group, so Apple''s signed notice names the group and the buyer. Made by start_plus_purchase and read by record_plus_notice; nobody reads or writes it through the API. Kept for as long as the group and the person are, since every renewal carries it.';

create table public.group_passes (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups (id) on delete cascade,
  buyer_id uuid references public.profiles (id) on delete set null,
  environment text not null,
  original_transaction_id text,
  slot integer,
  plan text not null,
  expires_at timestamptz not null,
  grace_until timestamptz,
  renews boolean not null,
  revoked_at timestamptz,
  apple_expires_at timestamptz,
  apple_signed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint group_passes_environment_known
    check (environment in ('production', 'sandbox', 'test')),
  constraint group_passes_plan_known check (plan in ('yearly', 'monthly')),
  constraint group_passes_slot_in_range check (slot between 1 and 9),
  constraint group_passes_apple_or_test
    check ((environment = 'test')
           = (original_transaction_id is null and slot is null
              and apple_expires_at is null and apple_signed_at is null)),
  constraint group_passes_apple_whole
    check (environment = 'test'
           or (original_transaction_id <> '' and slot is not null
               and apple_expires_at is not null and apple_signed_at is not null)),
  constraint group_passes_one_per_subscription_and_group
    unique (environment, original_transaction_id, group_id)
);

comment on table public.group_passes is
  'A group''s Rounds+ pass (plus-1): one row per Apple subscription and the group it was bought for, or one test pass per group. The group has Rounds+ while a pass of its is not refunded and now is before expires_at or grace_until (group_has_plus). Members read their group''s passes, less Apple''s ids. Written only by record_plus_notice, from what Apple signed, and by set_test_plus where the test switch is on; never from the phone. Goes with its group. Nothing is deleted when a pass lapses.';
comment on column public.group_passes.buyer_id is
  'Who bought it. Any member can (Decided 2). They stay the buyer after leaving the group; null only once their profile is gone.';
comment on column public.group_passes.environment is
  'production or sandbox, as Apple signed it (sandbox is TestFlight, App Review and Apple''s test accounts), or test for a pass made by set_test_plus.';
comment on column public.group_passes.original_transaction_id is
  'Apple''s id for the subscription, the same through every renewal. Null for a test pass. No select grant.';
comment on column public.group_passes.slot is
  'Which of the buyer''s plus_slots subscriptions this is, from its product (plus_product_id). Null for a test pass. No select grant.';
comment on column public.group_passes.plan is
  'yearly or monthly, from its product.';
comment on column public.group_passes.expires_at is
  'The end of the last period that counts for the group: every period Apple charged for while the buyer was still an active member, and the first one always (Decided 3).';
comment on column public.group_passes.grace_until is
  'The end of Apple''s grace days while a renewal''s payment is being retried, or null. Counts as active (Builds 7).';
comment on column public.group_passes.renews is
  'Whether Apple will try to renew it, as last told. group_plus answers false once the buyer has left.';
comment on column public.group_passes.revoked_at is
  'When Apple refunded or took back the period the group has: the pass ends at once. Null again if Apple reverses the refund.';
comment on column public.group_passes.apple_expires_at is
  'The end of the newest period Apple has charged for, counted for the group or not: the buyer''s slot is taken until then. Null for a test pass. No select grant.';
comment on column public.group_passes.apple_signed_at is
  'When Apple signed the newest notice taken, so an older one can''t undo it. Null for a test pass. No select grant.';

create index group_passes_group_idx on public.group_passes (group_id);
create index group_passes_buyer_idx on public.group_passes (buyer_id);
create unique index group_passes_one_test_per_group
  on public.group_passes (group_id) where environment = 'test';
create index pass_tokens_buyer_idx on public.pass_tokens (buyer_id);


-- Access rules ---------------------------------------------------------------------------

alter table public.pass_tokens enable row level security;
alter table public.group_passes enable row level security;

revoke all on table public.pass_tokens, public.group_passes
  from public, anon, authenticated;

-- Apple's ids and Apple's own dates stay on the server. Realtime applies
-- the same grants, so a member hearing a pass change never hears them.
grant select (id, group_id, buyer_id, environment, plan, expires_at, grace_until, renews,
              revoked_at, created_at, updated_at)
  on public.group_passes to authenticated;

create policy "Members read their group's passes"
  on public.group_passes
  for select
  to authenticated
  using (public.is_group_member(group_id));

-- pass_tokens has no policy and no grant: only the functions below touch it.

-- Live: a purchase, a renewal, a refund and the test switch reach every
-- member's phone as they happen (Done when 1). A lapse is the clock passing
-- expires_at, which writes nothing: the phone asks group_plus again.
alter publication supabase_realtime add table public.group_passes;


-- Products -------------------------------------------------------------------------------

create function public.plus_product_id(slot integer, plan text)
returns text
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
  select 'com.calebbyers.rounds.plus.' || plus_product_id.slot::text || '.' || plus_product_id.plan;
$$;

comment on function public.plus_product_id(integer, text) is
  'The App Store product id of a Rounds+ slot (1 to 9) and plan (yearly or monthly): com.calebbyers.rounds.plus.<slot>.<plan>. The one place the ids are written. Internal.';

revoke all on function public.plus_product_id(integer, text) from public, anon, authenticated;


-- The one question -----------------------------------------------------------------------

create function public.pass_is_on(pass public.group_passes)
returns boolean
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  select pass.revoked_at is null
     -- A test pass counts only where the test switch is on.
     and (pass.environment <> 'test'
          or exists (
            select 1
              from public.app_config c
             where c.key = 'plus_test_switch'
               and c.value #>> '{}' = 'true'))
     and (now() < pass.expires_at
          -- Apple's grace days, for a buyer who is still in the group
          -- (Decided 3): they end the moment the buyer leaves.
          or (pass.grace_until is not null
              and now() < pass.grace_until
              and exists (
                select 1
                  from public.memberships m
                 where m.group_id = pass.group_id
                   and m.user_id = pass.buyer_id
                   and m.left_at is null)));
$$;

comment on function public.pass_is_on(public.group_passes) is
  'Whether one Rounds+ pass counts right now: not refunded, and before its expires_at, or before its grace_until while its buyer is still an active member of the group. A test pass counts only while app_config''s plus_test_switch is true. The one place this rule is written: group_has_plus and group_plus read it. Internal: called only inside those functions.';

revoke all on function public.pass_is_on(public.group_passes) from public, anon, authenticated;

create function public.group_has_plus(group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
  select exists (
    select 1
      from public.group_passes p
     where p.group_id = group_has_plus.group_id
       and public.pass_is_on(p)
  );
$$;

comment on function public.group_has_plus(uuid) is
  'Whether the group has Rounds+ right now: a pass of its that is on (pass_is_on): not refunded, before its expires_at or, in Apple''s grace days with its buyer still in the group, its grace_until. The one question every paid rule in the database asks (plus-1, Builds 1). Answers for any group, to anyone signed in, so a policy or a function can ask it; false for a group that doesn''t exist.';

revoke all on function public.group_has_plus(uuid) from public, anon, authenticated;
grant execute on function public.group_has_plus(uuid) to authenticated, service_role;


-- A group's pass, as a member sees it ------------------------------------------------------

create function public.group_plus(group_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The group's pass as the caller, an active member, sees it:
--   state           none (never had one), active, grace (Apple's grace
--                   days: still on) or lapsed (ended, refunded, or its
--                   buyer left during the grace days)
--   plan            yearly or monthly
--   buyer_id, buyer_name   who bought it, by first name
--   is_buyer        the caller bought it
--   buyer_in_group  the buyer is still an active member
--   until           active: the end of the paid period. grace: the end of
--                   the grace days. lapsed: when it ended
--   renews          Apple will renew it at `until` and the renewal will
--                   count: false once the buyer has left (Decided 3)
--   test            a pass made by the test switch
-- With several passes it reads the one that is on, the latest ending
-- first; with none on, the one that ended last.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   no such group, or the caller isn't an active
--                        member of it
declare
  caller constant uuid := auth.uid();
  pass public.group_passes;
  is_on boolean;
  ends_at timestamptz;
  state text;
  in_group boolean;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if not public.is_group_member(group_plus.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  select p.* into pass
    from public.group_passes p
   where p.group_id = group_plus.group_id
   order by public.pass_is_on(p) desc,
            greatest(p.expires_at, coalesce(p.grace_until, p.expires_at)) desc,
            p.created_at desc
   limit 1;

  if not found then
    return pg_catalog.jsonb_build_object(
      'state', 'none', 'plan', null, 'buyer_id', null, 'buyer_name', null,
      'is_buyer', false, 'buyer_in_group', false, 'until', null, 'renews', false,
      'test', false);
  end if;

  is_on := public.pass_is_on(pass);
  in_group := exists (
    select 1
      from public.memberships m
     where m.group_id = pass.group_id
       and m.user_id = pass.buyer_id
       and m.left_at is null);
  state := case
    when not is_on then 'lapsed'
    when now() < pass.expires_at then 'active'
    else 'grace'
  end;
  -- When a pass that is off ended: its grace days count only if the buyer
  -- saw them out in the group.
  ends_at := case
    when in_group then greatest(pass.expires_at, coalesce(pass.grace_until, pass.expires_at))
    else pass.expires_at
  end;

  return pg_catalog.jsonb_build_object(
    'state', state,
    'plan', pass.plan,
    'buyer_id', pass.buyer_id,
    'buyer_name', (select b.display_name from public.profiles b where b.id = pass.buyer_id),
    'is_buyer', coalesce(pass.buyer_id = caller, false),
    'buyer_in_group', in_group,
    'until', case
      when state = 'active' then pass.expires_at
      when state = 'grace' then pass.grace_until
      else least(ends_at, coalesce(pass.revoked_at, ends_at), now())
    end,
    'renews', state <> 'lapsed' and pass.renews and in_group,
    'test', pass.environment = 'test');
end;
$$;

comment on function public.group_plus(uuid) is
  'A group''s Rounds+ pass as the caller, an active member, sees it: {state (none, active, grace or lapsed), plan, buyer_id, buyer_name, is_buyer, buyer_in_group, until, renews, test}. Grace is Apple''s grace days and still on. Errors: RD001 not_signed_in, RD006 not_a_member (no such group, or not an active member).';

revoke all on function public.group_plus(uuid) from public, anon, authenticated;
grant execute on function public.group_plus(uuid) to authenticated;


-- Before Apple's sheet ---------------------------------------------------------------------

create function public.start_plus_purchase(group_id uuid)
returns jsonb
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- What the phone needs to open Apple's sheet for this group, as the caller:
--   token    the id to hand Apple with the purchase (appAccountToken). The
--            caller's own for this group, the same every time
--   slot     which of the caller's plus_slots subscriptions to use: the
--            lowest one Apple isn't still charging them for
--   yearly, monthly   that slot's two product ids
-- It buys nothing and turns nothing on: only Apple's signed notice does.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD006 not_a_member     no such group, or the caller isn't an active
--                          member of it
--   RD094 plus_already_on  the group has Rounds+ (Decided 4), whoever
--                          bought it
--   RD095 plus_no_slot     the caller holds plus_slots passes with Apple
--                          already
declare
  caller constant uuid := auth.uid();
  slots integer;
  free_slot integer;
  token uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if not public.is_group_member(start_plus_purchase.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;
  if public.group_has_plus(start_plus_purchase.group_id) then
    raise exception using errcode = 'RD094', message = 'plus_already_on';
  end if;

  select (c.value #>> '{}')::integer into slots
    from public.app_config c
   where c.key = 'plus_slots';
  if slots is null or slots not between 1 and 9 then
    raise exception 'app_config has no plus_slots between 1 and 9';
  end if;

  select min(s.n) into free_slot
    from pg_catalog.generate_series(1, slots) as s(n)
   where not exists (
           select 1
             from public.group_passes p
            where p.buyer_id = caller
              and p.slot = s.n
              and p.revoked_at is null
              and p.apple_expires_at > now());
  if free_slot is null then
    raise exception using errcode = 'RD095', message = 'plus_no_slot';
  end if;

  insert into public.pass_tokens (group_id, buyer_id)
  values (start_plus_purchase.group_id, caller)
  on conflict on constraint pass_tokens_one_each do nothing;
  select t.id into strict token
    from public.pass_tokens t
   where t.group_id = start_plus_purchase.group_id
     and t.buyer_id = caller;

  return pg_catalog.jsonb_build_object(
    'token', token,
    'slot', free_slot,
    'yearly', public.plus_product_id(free_slot, 'yearly'),
    'monthly', public.plus_product_id(free_slot, 'monthly'));
end;
$$;

comment on function public.start_plus_purchase(uuid) is
  'Before Apple''s sheet opens for a group: {token, slot, yearly, monthly}. token is the caller''s own id for this group, to hand Apple with the purchase; yearly and monthly are the product ids of the lowest slot Apple isn''t still charging the caller for. Buys nothing and turns nothing on. Errors: RD001 not_signed_in, RD006 not_a_member, RD094 plus_already_on (the group has Rounds+), RD095 plus_no_slot (the caller already holds plus_slots passes).';

revoke all on function public.start_plus_purchase(uuid) from public, anon, authenticated;
grant execute on function public.start_plus_purchase(uuid) to authenticated;


-- What Apple signed ------------------------------------------------------------------------

create function public.record_plus_notice(
  environment text,
  original_transaction_id text,
  product_id text,
  token uuid,
  expires_at timestamptz,
  revoked_at timestamptz,
  signed_at timestamptz,
  has_renewal boolean,
  renews boolean,
  grace_until timestamptz)
returns text
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Writes one of Apple's signed transactions to its pass. Called only by the
-- apple-notices server function, as the service role, after it has checked
-- Apple's signature: the phone can't run it.
--   environment, original_transaction_id   which subscription
--   product_id   its product: the slot and the plan
--   token        the appAccountToken on the transaction, or null
--   expires_at   the end of the period this transaction paid for
--   revoked_at   when Apple refunded or took that period back, or null
--   signed_at    when Apple signed it
--   has_renewal  the notice carried Apple's renewal information; with it,
--   renews       whether Apple will try to renew, and
--   grace_until  the end of its grace days, or null
-- Returns:
--   recorded         the group's pass now follows this transaction
--   noted            taken for Apple's side only: a renewal after the buyer
--                    left the group (Decided 3), or its refund
--   stale            older than what is held, for this group or for
--                    another the subscription has gone to since: nothing
--                    changes
--   unknown_token    a subscription not seen before, with no token this
--                    database knows: nothing is written
--   unknown_product  not a Rounds+ product: nothing is written
-- Errors: 23502 plus_bad for a missing value, 23514 plus_bad for an
-- environment other than production or sandbox.
-- One subscription's notices take turns on an advisory lock.
declare
  env constant text := pg_catalog.lower(record_plus_notice.environment);
  taken_slot integer;
  taken_plan text;
  token_group uuid;
  token_buyer uuid;
  pass public.group_passes;
  buyer_in boolean;
begin
  if record_plus_notice.environment is null
     or record_plus_notice.original_transaction_id is null
     or record_plus_notice.original_transaction_id = ''
     or record_plus_notice.product_id is null
     or record_plus_notice.expires_at is null
     or record_plus_notice.signed_at is null
     or record_plus_notice.has_renewal is null
     or (record_plus_notice.has_renewal and record_plus_notice.renews is null)
  then
    raise exception using errcode = '23502', message = 'plus_bad';
  end if;
  if env not in ('production', 'sandbox') then
    raise exception using errcode = '23514', message = 'plus_bad';
  end if;

  select s.n, p.name into taken_slot, taken_plan
    from pg_catalog.generate_series(1, 9) as s(n)
   cross join (values ('yearly'), ('monthly')) as p(name)
   where public.plus_product_id(s.n, p.name) = record_plus_notice.product_id;
  if not found then
    return 'unknown_product';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'group_pass:' || env || ':' || record_plus_notice.original_transaction_id, 0));

  if record_plus_notice.token is not null then
    select t.group_id, t.buyer_id into token_group, token_buyer
      from public.pass_tokens t
     where t.id = record_plus_notice.token;
  end if;

  -- The token names the group. Without one this database knows, the
  -- subscription's newest row stands in.
  if token_group is not null then
    select p.* into pass
      from public.group_passes p
     where p.environment = env
       and p.original_transaction_id = record_plus_notice.original_transaction_id
       and p.group_id = token_group
       for update;
  else
    select p.* into pass
      from public.group_passes p
     where p.environment = env
       and p.original_transaction_id = record_plus_notice.original_transaction_id
     order by p.apple_expires_at desc, p.created_at desc
     limit 1
       for update;
  end if;

  if not found then
    if token_group is null then
      return 'unknown_token';
    end if;
    -- An old transaction of a subscription that has since gone to another
    -- group is history, and changes nothing.
    if exists (
      select 1
        from public.group_passes p
       where p.environment = env
         and p.original_transaction_id = record_plus_notice.original_transaction_id
         and p.apple_expires_at >= record_plus_notice.expires_at)
    then
      return 'stale';
    end if;
    -- A subscription covers one group at a time: bought again for this
    -- group, it ends now for the group it had before, whose row stays as
    -- its history.
    update public.group_passes p
       set expires_at = least(p.expires_at, now()),
           grace_until = null,
           updated_at = now()
     where p.environment = env
       and p.original_transaction_id = record_plus_notice.original_transaction_id
       and greatest(p.expires_at, coalesce(p.grace_until, p.expires_at)) > now();
    -- A purchase's first period always counts, even if the buyer has left
    -- since the sheet opened: they paid for it.
    insert into public.group_passes (
      group_id, buyer_id, environment, original_transaction_id, slot, plan,
      expires_at, grace_until, renews, revoked_at, apple_expires_at, apple_signed_at)
    values (
      token_group, token_buyer, env, record_plus_notice.original_transaction_id,
      taken_slot, taken_plan,
      record_plus_notice.expires_at,
      case when record_plus_notice.has_renewal then record_plus_notice.grace_until end,
      case when record_plus_notice.has_renewal then record_plus_notice.renews else true end,
      record_plus_notice.revoked_at,
      record_plus_notice.expires_at,
      record_plus_notice.signed_at);
    return 'recorded';
  end if;

  -- A transaction from before the subscription went to another group is
  -- history too, however late it is sent: it can't bring this group's pass
  -- back beside the other's.
  if exists (
    select 1
      from public.group_passes p
     where p.environment = env
       and p.original_transaction_id = record_plus_notice.original_transaction_id
       and p.id <> pass.id
       and p.apple_expires_at >= record_plus_notice.expires_at)
  then
    return 'stale';
  end if;

  -- A refund of the very period the group has always lands, even when a
  -- later renewal was noted after the buyer left.
  if record_plus_notice.revoked_at is not null
     and record_plus_notice.expires_at = pass.expires_at
     and record_plus_notice.expires_at < pass.apple_expires_at
  then
    update public.group_passes p
       set revoked_at = coalesce(p.revoked_at, record_plus_notice.revoked_at),
           grace_until = null,
           updated_at = now()
     where p.id = pass.id;
    return 'recorded';
  end if;

  if record_plus_notice.expires_at < pass.apple_expires_at
     or (record_plus_notice.expires_at = pass.apple_expires_at
         and record_plus_notice.signed_at < pass.apple_signed_at)
  then
    return 'stale';
  end if;

  -- A subscription covers one group at a time: this transaction is its
  -- newest, so it ends now for any other group it had.
  update public.group_passes p
     set expires_at = least(p.expires_at, now()),
         grace_until = null,
         updated_at = now()
   where p.environment = env
     and p.original_transaction_id = record_plus_notice.original_transaction_id
     and p.id <> pass.id
     and greatest(p.expires_at, coalesce(p.grace_until, p.expires_at)) > now();

  -- A token this database no longer knows is one whose group or buyer is
  -- gone: nobody is left for the renewal to count for.
  buyer_in := (record_plus_notice.token is null or token_group is not null)
    and exists (
      select 1
        from public.memberships m
       where m.group_id = pass.group_id
         and m.user_id = coalesce(token_buyer, pass.buyer_id)
         and m.left_at is null);

  -- This period counts for the group when it is the period the group
  -- already has, or a renewal while the buyer is still an active member
  -- (Decided 3).
  if buyer_in or record_plus_notice.expires_at = pass.expires_at then
    update public.group_passes p
       set buyer_id = coalesce(token_buyer, p.buyer_id),
           slot = taken_slot,
           plan = taken_plan,
           expires_at = record_plus_notice.expires_at,
           -- Grace days are for a buyer who is still here.
           grace_until = case
             when not buyer_in then null
             when record_plus_notice.has_renewal then record_plus_notice.grace_until
             when record_plus_notice.expires_at > pass.expires_at then null
             else p.grace_until
           end,
           renews = case
             when record_plus_notice.has_renewal then record_plus_notice.renews
             else p.renews
           end,
           revoked_at = record_plus_notice.revoked_at,
           apple_expires_at = record_plus_notice.expires_at,
           apple_signed_at = record_plus_notice.signed_at,
           updated_at = now()
     where p.id = pass.id;
    return 'recorded';
  end if;

  -- A renewal after the buyer left: Apple's side only. Its refund is as if
  -- the renewal never happened, and takes nothing from the period the
  -- group was already given.
  update public.group_passes p
     set slot = taken_slot,
         plan = taken_plan,
         renews = case
           when record_plus_notice.has_renewal then record_plus_notice.renews
           else p.renews
         end,
         apple_expires_at = case
           when record_plus_notice.revoked_at is null then record_plus_notice.expires_at
           else p.expires_at
         end,
         apple_signed_at = record_plus_notice.signed_at,
         updated_at = now()
   where p.id = pass.id;
  return 'noted';
end;
$$;

comment on function public.record_plus_notice(
  text, text, text, uuid, timestamptz, timestamptz, timestamptz, boolean, boolean, timestamptz) is
  'Writes one transaction Apple signed to its Rounds+ pass: recorded (the group''s pass follows it), noted (a renewal after the buyer left, or its refund: Apple''s side only), stale (older than what is held), unknown_token (a new subscription with no token this database knows) or unknown_product. The service role only: called by the apple-notices server function once Apple''s signature is checked. Errors: 23502 or 23514 plus_bad.';

revoke all on function public.record_plus_notice(
  text, text, text, uuid, timestamptz, timestamptz, timestamptz, boolean, boolean, timestamptz)
  from public, anon, authenticated;
grant execute on function public.record_plus_notice(
  text, text, text, uuid, timestamptz, timestamptz, timestamptz, boolean, boolean, timestamptz)
  to service_role;


-- The test switch --------------------------------------------------------------------------

create function public.set_test_plus(group_id uuid, state text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Builds 8: sets the group's test pass, so everything paid can be built
-- and tried without a purchase. Only where this database's switch is on:
-- app_config's plus_test_switch, false from this migration and never true
-- on live. It touches only the group's test pass, never one Apple signed.
--   active  on, as a yearly pass with 30 days to run
--   grace   its period ended a day ago, in grace for 15 more days
--   lapsed  ended a day ago
--   off     no test pass at all
-- The caller is its buyer. Returns group_plus(group_id).
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD096 plus_test_off  the switch is off
--   RD006 not_a_member   no such group, or not an active member of it
--   23514 plus_bad       a state other than the four
declare
  caller constant uuid := auth.uid();
  switch_on boolean;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  select (c.value #>> '{}')::boolean into switch_on
    from public.app_config c
   where c.key = 'plus_test_switch';
  if switch_on is not true then
    raise exception using errcode = 'RD096', message = 'plus_test_off';
  end if;
  if not public.is_group_member(set_test_plus.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;
  if set_test_plus.state is null
     or set_test_plus.state not in ('active', 'grace', 'lapsed', 'off')
  then
    raise exception using errcode = '23514', message = 'plus_bad';
  end if;

  delete from public.group_passes p
   where p.group_id = set_test_plus.group_id
     and p.environment = 'test';

  if set_test_plus.state <> 'off' then
    insert into public.group_passes (
      group_id, buyer_id, environment, plan, expires_at, grace_until, renews)
    values (
      set_test_plus.group_id, caller, 'test', 'yearly',
      case when set_test_plus.state = 'active'
           then now() + interval '30 days' else now() - interval '1 day' end,
      case when set_test_plus.state = 'grace' then now() + interval '15 days' end,
      set_test_plus.state <> 'lapsed');
  end if;

  return public.group_plus(set_test_plus.group_id);
end;
$$;

comment on function public.set_test_plus(uuid, text) is
  'The Rounds+ test switch (plus-1, Builds 8): sets the group''s test pass to active, grace, lapsed or off, with the caller as its buyer, and returns group_plus. Works only where app_config''s plus_test_switch is true, which no migration sets and live never has. Never touches a pass Apple signed. Errors: RD001 not_signed_in, RD096 plus_test_off, RD006 not_a_member, 23514 plus_bad (another state).';

revoke all on function public.set_test_plus(uuid, text) from public, anon, authenticated;
grant execute on function public.set_test_plus(uuid, text) to authenticated;
