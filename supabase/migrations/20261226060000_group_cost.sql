-- Rounds+ piece 3 (plus-3), Part A: the cost of a pass, as a cost that
-- belongs to the group, and Money counting it (docs/sprints/plus-plan.md).
--
-- The person who bought Rounds+ for a group can share what it cost with the
-- group, the way a cost on an event is shared. Paying back is between
-- friends: nothing here reads a share to decide what a group has, and
-- group_has_plus never looks at a cost.
--
-- Until now every cost sat on one event (expenses.event_id). A pass's cost
-- sits on the group instead: the same two tables, expenses and
-- expense_shares, so a share of it is owed, paid back, marked paid, undone
-- and nudged exactly as an event's is, by the same functions.
--
-- New here:
--   pass_charges        what Apple charged for one period of a pass: the
--                       first purchase and each renewal, one row per
--                       transaction of Apple's. The amount a split shares
--                       out is this row's, never one the phone sends
--                       (Builds 5). Written by record_plus_transaction from
--                       what Apple signed, and by set_test_plus for a test
--                       pass.
--   expenses            event_id may now be null. group_id and
--                       pass_charge_id are new: a cost has an event, or it
--                       has a group and the charge it shares out. One split
--                       per charge.
--
--   record_plus_transaction   what the apple-notices function calls now: it
--                       runs record_plus_notice unchanged, then writes the
--                       charge. The service role only.
--   pass_cost           the buyer's newest charge in a group, and where its
--                       split stands: what the pass row in Group settings
--                       and the thank-you moment read.
--   pass_split_asks     the caller's charges nobody has answered yet,
--                       across their groups: the offer to split after
--                       buying, and the one ask after a renewal (Builds 4).
--   split_pass_cost     the buyer shares a charge out between people, each
--                       with their own amount (Builds 2).
--   unsplit_pass_cost   the buyer takes a split back while nobody else has
--                       paid, to change it.
--   close_pass_split_ask  the buyer said not now: the ask isn't made again.
--
-- Changed here, each keeping what it did for an event's costs:
--   money_balances, balance_items, money_activity, mark_paid,
--   undo_mark_paid, send_balance_nudge   the six a group's Money tab calls
--                       (the ones that take target_group_id) gain a last
--                       argument, with_group_costs, false when left out.
--                       With it true, and a group's scope, the group's own
--                       costs count beside its events'. balance_items and
--                       money_activity gain a column, kind: event or pass.
--                       mark_paid's answer gains pass_count, when asked
--                       with it true.
--   expense_people      also answers for a group's cost, to its members.
--   group_has_unpaid_shares, delete_group   count a group cost's unpaid
--                       shares too: "Settle up first" (Done when).
--   set_test_plus       an active test pass carries a test charge, so a
--                       split can be tried with no purchase; calling it
--                       active again is a renewal.
--   the two read policies   members also read their group's own costs and
--                       the shares of them.
--   mark_made_from_message   (chat-4) the grey "cost split" line is for a
--                       cost on the chat's event. With event_id able to be
--                       empty, its test of that is made to hold for a
--                       group's own cost too: made_not_found.
--
-- A phone that doesn't know group costs. Every phone before the one that
-- draws them reads a cost's event_id and event_title as text that is always
-- there, and would fail on a row without them. So nothing changes for a
-- phone that doesn't ask: without with_group_costs the six functions answer
-- exactly as before, a group cost is in no balance, no list and no mark,
-- and the group-less functions of version 1.5 never see one (they join a
-- cost to its event). A phone that sends true gets all of it.
--
-- The life of a pass's cost:
--   Apple charges       record_plus_transaction writes the charge: Apple's
--                       price for that period in the storefront's own
--                       currency, to the cent. A transaction with no price,
--                       or a free one, writes none: there is nothing to
--                       split.
--   the buyer splits    split_pass_cost, while the period Apple charged for
--                       is the one the group has and hasn't ended. The cost
--                       is the charge's whole amount with the buyer as
--                       payer; each person's share is what the buyer gave
--                       them; the buyer's own is born paid. A member who
--                       joins later isn't added (Decided 9).
--   friends pay back    mark_paid, undo_mark_paid and send_balance_nudge,
--                       as for any share (Builds 3).
--   the buyer changes it   unsplit_pass_cost, then split_pass_cost again,
--                       until someone else has paid.
--   Apple refunds       the charge is marked refunded and can't be split.
--                       A split of it loses every share still unpaid, and
--                       goes altogether when nobody but the buyer had paid:
--                       nobody is left owing for a pass that was refunded.
--   the pass renews     a new charge, and one new ask (Builds 4). Nothing
--                       is split unless the buyer says so.
-- Removing or leaving the group keeps a person's shares on the books, as
-- for an event's costs. The group's delete takes its costs with it, and is
-- refused while one has an unpaid share.
--
-- Nobody is told when a pass is split: no push and no bell row. What a
-- member sees when asked for their share has a board that isn't approved
-- yet, and the push's words come with it.
--
-- Who can do what:
--   Signed out (anon): nothing.
--   The buyer of a charge, while an active member of its group: reads it
--     (pass_cost, pass_split_asks), splits it, takes the split back, and
--     closes its ask.
--   Any other active member of the group: reads the cost and its shares
--     once it is split, like any cost of the group, and marks paid, undoes
--     and is nudged for their own share. They read nothing of a charge
--     before it is split: pass_cost answers null for them.
--   Someone outside the group, and someone who has left it: nothing.
--   pass_charges has no policy and no grant: only the functions here touch
--     it. expenses and expense_shares keep no write grant.
--   record_plus_transaction: the service role only, as record_plus_notice.
--
-- Errors the server functions raise. New here:
--   RD106  pass_cost_not_found   no such charge, or it isn't the caller's
--                                to split: someone else bought it, or the
--                                caller isn't an active member of its group
--   RD107  pass_cost_closed      the charge can't be split now: refunded,
--                                its period has ended, or it isn't the
--                                period the group has
--   RD108  pass_cost_split       split_pass_cost: it is already split
--   RD109  pass_cost_not_split   unsplit_pass_cost: it isn't split
-- Used again here: RD001 not_signed_in; RD006 not_a_member; RD023
-- member_not_found and RD035 nobody_to_split_with (split_pass_cost); RD034
-- share_paid (unsplit_pass_cost); RD038 unpaid_shares (delete_group); and
-- every code the six money functions already raise.
--   23514  check_violation   shares that aren't a list of {user_id,
--                            amount_cents} with each person once and each
--                            amount a whole number of cents above zero
--                            (pass_shares_shape), or that don't add up to
--                            the charge (pass_shares_total)
-- The next free code is RD110.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last, and
-- names every table and function with its schema.


-- Tables ---------------------------------------------------------------------------------

create table public.pass_charges (
  id uuid primary key default gen_random_uuid(),
  pass_id uuid not null references public.group_passes (id) on delete cascade,
  group_id uuid not null references public.groups (id) on delete cascade,
  buyer_id uuid references public.profiles (id) on delete set null,
  environment text not null,
  transaction_id text,
  plan text not null,
  amount_cents integer not null,
  currency text not null,
  charged_at timestamptz not null,
  period_ends_at timestamptz not null,
  refunded_at timestamptz,
  signed_at timestamptz,
  ask_closed_at timestamptz,
  created_at timestamptz not null default now(),
  constraint pass_charges_environment_known
    check (environment in ('production', 'sandbox', 'test')),
  constraint pass_charges_plan_known check (plan in ('yearly', 'monthly')),
  constraint pass_charges_amount_positive check (amount_cents > 0),
  constraint pass_charges_currency_code check (currency ~ '^[A-Z]{3}$'),
  constraint pass_charges_apple_or_test
    check ((environment = 'test') = (transaction_id is null and signed_at is null)),
  constraint pass_charges_apple_whole
    check (environment = 'test' or (transaction_id <> '' and signed_at is not null)),
  constraint pass_charges_one_per_transaction unique (environment, transaction_id)
);

comment on table public.pass_charges is
  'What Apple charged for one period of a Rounds+ pass (plus-3): the first purchase and each renewal, one row per transaction of Apple''s, or a test charge made by set_test_plus. A split shares out this amount and no other. Nobody reads or writes it through the API: record_plus_transaction and set_test_plus write it, and the buyer reads theirs through pass_cost and pass_split_asks. Goes with its pass and its group.';
comment on column public.pass_charges.pass_id is
  'The pass it paid for.';
comment on column public.pass_charges.group_id is
  'The pass''s group, kept beside it so a cost finds its group in one step.';
comment on column public.pass_charges.buyer_id is
  'Who was charged: the pass''s buyer at that moment. Only they split it. Null only once their profile is gone.';
comment on column public.pass_charges.environment is
  'production or sandbox, as Apple signed it, or test for a charge made by set_test_plus.';
comment on column public.pass_charges.transaction_id is
  'Apple''s id for this one transaction: a renewal has its own. Null for a test charge.';
comment on column public.pass_charges.plan is
  'yearly or monthly, from the transaction''s product.';
comment on column public.pass_charges.amount_cents is
  'Apple''s price for the period, to the cent, in currency. Never a float, never from the phone.';
comment on column public.pass_charges.currency is
  'The three-letter code of the currency Apple charged in. Money shows no currency, so a split reads in the buyer''s own.';
comment on column public.pass_charges.charged_at is
  'When Apple charged it (the transaction''s purchase date).';
comment on column public.pass_charges.period_ends_at is
  'The end of the period it paid for. It can be split while this is the period the group has and it hasn''t ended.';
comment on column public.pass_charges.refunded_at is
  'When Apple refunded it. A refunded charge can''t be split, and its split loses every unpaid share. Null again if Apple undoes the refund.';
comment on column public.pass_charges.signed_at is
  'When Apple signed the newest word taken about it, so an older one can''t undo a refund. Null for a test charge.';
comment on column public.pass_charges.ask_closed_at is
  'When the buyer answered whether to split it, by splitting or by saying not now. Null: still to ask, once (Builds 4).';

create index pass_charges_pass_idx on public.pass_charges (pass_id, period_ends_at);
create index pass_charges_group_idx on public.pass_charges (group_id);
create index pass_charges_buyer_idx on public.pass_charges (buyer_id);

alter table public.expenses
  alter column event_id drop not null,
  add column group_id uuid references public.groups (id) on delete cascade,
  add column pass_charge_id uuid references public.pass_charges (id) on delete cascade,
  -- A cost has an event, or it has a group.
  add constraint expenses_event_or_group check ((event_id is null) <> (group_id is null)),
  -- The one kind of group cost there is: a pass's charge, shared out.
  add constraint expenses_group_cost_is_a_charge
    check ((group_id is null) = (pass_charge_id is null));

create unique index expenses_one_split_per_charge
  on public.expenses (pass_charge_id) where pass_charge_id is not null;
create index expenses_group_id_idx
  on public.expenses (group_id) where group_id is not null;

comment on table public.expenses is
  'One cost, paid by whoever added it: on one event (event_id), or a group''s own (group_id), which is a Rounds+ pass''s charge shared out by its buyer (pass_charge_id, plus-3). Read by the people who reach the event, or by the active members of the group. Written only by add_expense, update_expense and delete_expense for an event''s, and split_pass_cost and unsplit_pass_cost for a group''s. In Realtime.';
comment on column public.expenses.event_id is
  'The event it is on. Null for a group''s own cost.';
comment on column public.expenses.group_id is
  'The group a group cost belongs to. Null for an event''s cost: its group is its event''s.';
comment on column public.expenses.pass_charge_id is
  'The pass charge a group cost shares out: its amount is the charge''s. At most one cost per charge. Null for an event''s cost.';
comment on column public.expenses.note is
  'What it was for, trimmed, one line, at most expense_note_max_length characters. A group cost holds a stand-in the phone never shows: it words a pass''s cost itself.';
comment on table public.expense_shares is
  'One row per person in a cost, the payer included when they are in. The payer''s row is born paid. An event''s cost is split evenly and the payer''s row carries the leftover cents; a group''s cost holds the amounts its buyer gave. Balances are the unpaid rows grouped by the other person; nothing is netted. Read by whoever reads the cost. Written only by the money server functions. In Realtime.';


-- Access rules ---------------------------------------------------------------------------

alter table public.pass_charges enable row level security;

-- No policy and no grant: only the functions below touch it.
revoke all on table public.pass_charges from public, anon, authenticated;

alter policy "Members read their group's costs" on public.expenses
  using (event_id = any ((select public.my_event_ids())::uuid[])
         or (group_id is not null and public.is_group_member(group_id)));

alter policy "Members read the shares of their group's costs" on public.expense_shares
  using (exists (
    select 1
      from public.expenses x
     where x.id = expense_shares.expense_id
       and (x.event_id = any ((select public.my_event_ids())::uuid[])
            or (x.group_id is not null and public.is_group_member(x.group_id)))));


-- Internal functions ---------------------------------------------------------------------

create function public.pass_charge_state(charge public.pass_charges)
returns text
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  select case
    when exists (
      select 1 from public.expenses x where x.pass_charge_id = charge.id)
      then 'split'
    when charge.refunded_at is null
     and now() < charge.period_ends_at
     and exists (
       select 1
         from public.group_passes p
        where p.id = charge.pass_id
          and p.expires_at = charge.period_ends_at
          and public.pass_is_on(p))
      then 'open'
    else 'closed'
  end;
$$;

comment on function public.pass_charge_state(public.pass_charges) is
  'Where one pass charge stands: split (a cost shares it out), open (it can be split: not refunded, its period is the one the group''s pass has and hasn''t ended) or closed. The one place this rule is written. Internal: called only inside the pass cost functions.';

revoke all on function public.pass_charge_state(public.pass_charges)
  from public, anon, authenticated;

create function public.drop_refunded_split(charge_id uuid)
returns void
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- A refund takes back what is still owed on the charge's split: every
-- unpaid share of someone other than the buyer goes, and when that leaves
-- nobody but the buyer in it, the cost goes too. A share already paid stays
-- as it is: that money is between the two of them.
-- Holds the cost's row for update first, as update_expense does, so a
-- mark_paid at the same moment either lands first and its share stays, or
-- waits and finds nothing to mark.
-- Runs as its caller, which can only be the database's owner.
declare
  cost record;
begin
  select x.id, x.payer_id
    into cost
    from public.expenses x
   where x.pass_charge_id = drop_refunded_split.charge_id
     for update;

  if not found then
    return;
  end if;

  delete from public.expense_shares s
   where s.expense_id = cost.id
     and s.user_id <> cost.payer_id
     and s.paid_at is null;

  if not exists (
    select 1 from public.expense_shares s
     where s.expense_id = cost.id
       and s.user_id <> cost.payer_id
  ) then
    delete from public.expenses x where x.id = cost.id;
  end if;
end;
$$;

comment on function public.drop_refunded_split(uuid) is
  'After a refund: deletes the unpaid shares of everyone but the buyer on the charge''s split, and the cost itself when nobody but the buyer is left in it. Internal: only the database''s owner runs it.';

revoke all on function public.drop_refunded_split(uuid)
  from public, anon, authenticated, service_role;


-- What Apple charged ---------------------------------------------------------------------

create function public.record_plus_transaction(
  environment text,
  original_transaction_id text,
  product_id text,
  token uuid,
  expires_at timestamptz,
  revoked_at timestamptz,
  signed_at timestamptz,
  has_renewal boolean,
  renews boolean,
  grace_until timestamptz,
  transaction_id text default null,
  purchased_at timestamptz default null,
  price_milli bigint default null,
  currency text default null
)
returns text
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- What the apple-notices server function calls with one of Apple's signed
-- transactions, after it has checked Apple's signature. The first ten
-- arguments are record_plus_notice's and go to it unchanged: it alone
-- decides what the transaction does to the pass, and its answer is this
-- function's (recorded, noted, stale, unknown_token, unknown_product).
-- Then the charge, from the last four:
--   transaction_id   Apple's id for this one transaction
--   purchased_at     when Apple charged it
--   price_milli      Apple's price for it, times 1000, as Apple signs it
--   currency         the three-letter code of the currency charged
-- A transaction seen for the first time writes a pass_charges row on the
-- pass it belongs to: the group its token names, or with no token this
-- database knows, the subscription's newest. One seen before only has its
-- refund kept up, and only by word signed no earlier than the last taken.
-- A refund drops what is still owed on its split (drop_refunded_split).
-- No charge is written without all four, for a price under half a cent or
-- over expense_amount_max_cents (no cost can be that big), or when
-- record_plus_notice wrote no pass (unknown_token, unknown_product).
-- A stale transaction's charge is still written: it is history, and only
-- the charge of the period the group has can be split.
-- Runs under the subscription's lock, which record_plus_notice takes for
-- the whole transaction. The service role only.
declare
  env constant text := pg_catalog.lower(record_plus_transaction.environment);
  outcome text;
  taken_plan text;
  token_group uuid;
  token_buyer uuid;
  pass public.group_passes;
  charge public.pass_charges;
  cents bigint;
  most bigint;
begin
  outcome := public.record_plus_notice(
    record_plus_transaction.environment,
    record_plus_transaction.original_transaction_id,
    record_plus_transaction.product_id,
    record_plus_transaction.token,
    record_plus_transaction.expires_at,
    record_plus_transaction.revoked_at,
    record_plus_transaction.signed_at,
    record_plus_transaction.has_renewal,
    record_plus_transaction.renews,
    record_plus_transaction.grace_until);

  if outcome in ('unknown_token', 'unknown_product')
     or record_plus_transaction.transaction_id is null
     or record_plus_transaction.transaction_id = ''
     or record_plus_transaction.purchased_at is null
  then
    return outcome;
  end if;

  select c.* into charge
    from public.pass_charges c
   where c.environment = env
     and c.transaction_id = record_plus_transaction.transaction_id
     for update;

  if found then
    if record_plus_transaction.signed_at >= charge.signed_at then
      update public.pass_charges c
         set refunded_at = record_plus_transaction.revoked_at,
             signed_at = record_plus_transaction.signed_at
       where c.id = charge.id;
      if record_plus_transaction.revoked_at is not null then
        perform public.drop_refunded_split(charge.id);
      end if;
    end if;
    return outcome;
  end if;

  -- Apple signs the price times 1000. To the cent, a half rounding up.
  cents := (record_plus_transaction.price_milli + 5) / 10;
  -- A cost is never over expense_amount_max_cents, so neither is a charge
  -- that could become one.
  select (c.value #>> '{}')::bigint into most
    from public.app_config c where c.key = 'expense_amount_max_cents';
  if most is null then
    raise exception 'app_config has no value for expense_amount_max_cents';
  end if;

  if cents is null
     or cents < 1
     or cents > most
     or record_plus_transaction.currency is null
     or record_plus_transaction.currency !~ '^[A-Za-z]{3}$'
  then
    return outcome;
  end if;

  select p.name into taken_plan
    from pg_catalog.generate_series(1, 9) as s(n)
   cross join (values ('yearly'), ('monthly')) as p(name)
   where public.plus_product_id(s.n, p.name) = record_plus_transaction.product_id;

  if record_plus_transaction.token is not null then
    select t.group_id, t.buyer_id into token_group, token_buyer
      from public.pass_tokens t
     where t.id = record_plus_transaction.token;
  end if;

  -- The pass the transaction belongs to, found as record_plus_notice finds
  -- it: the group the token names, or the subscription's newest row.
  select p.* into pass
    from public.group_passes p
   where p.environment = env
     and p.original_transaction_id = record_plus_transaction.original_transaction_id
     and (token_group is null or p.group_id = token_group)
   order by p.apple_expires_at desc, p.created_at desc
   limit 1;

  if not found then
    return outcome;
  end if;

  insert into public.pass_charges (
    pass_id, group_id, buyer_id, environment, transaction_id, plan,
    amount_cents, currency, charged_at, period_ends_at, refunded_at, signed_at)
  values (
    pass.id, pass.group_id, coalesce(token_buyer, pass.buyer_id), env,
    record_plus_transaction.transaction_id, taken_plan,
    cents::integer, pg_catalog.upper(record_plus_transaction.currency),
    record_plus_transaction.purchased_at, record_plus_transaction.expires_at,
    record_plus_transaction.revoked_at, record_plus_transaction.signed_at);

  return outcome;
end;
$$;

comment on function public.record_plus_transaction(text, text, text, uuid, timestamptz, timestamptz, timestamptz, boolean, boolean, timestamptz, text, timestamptz, bigint, text) is
  'What apple-notices calls with one of Apple''s signed transactions: runs record_plus_notice with the first ten arguments and returns its answer (recorded, noted, stale, unknown_token, unknown_product), then writes what Apple charged (transaction_id, purchased_at, price_milli, currency) to pass_charges, once per transaction, and keeps its refund up; a refund drops what is still owed on its split. The service role only.';

revoke all on function public.record_plus_transaction(text, text, text, uuid, timestamptz, timestamptz, timestamptz, boolean, boolean, timestamptz, text, timestamptz, bigint, text)
  from public, anon, authenticated;
grant execute on function public.record_plus_transaction(text, text, text, uuid, timestamptz, timestamptz, timestamptz, boolean, boolean, timestamptz, text, timestamptz, bigint, text)
  to service_role;


-- The test switch ------------------------------------------------------------------------

create or replace function public.set_test_plus(group_id uuid, state text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Builds 8 of plus-1: sets the group's test pass, so everything paid can be
-- built and tried without a purchase. Only where this database's switch is
-- on: app_config's plus_test_switch, false from its migration and never
-- true on live. It touches only the group's test pass, never one Apple
-- signed.
--   active  on, as a yearly pass with 30 days to run
--   grace   its period ended a day ago, in grace for 15 more days
--   lapsed  ended a day ago
--   off     no test pass at all
-- The caller is its buyer. Returns group_plus(group_id).
-- plus-3: an active test pass carries a test charge of 3999 cents in USD,
-- so the split can be tried too. Setting active again, as the buyer of the
-- test pass the group has, is a renewal: the same pass runs 30 days past
-- where it ended (or past now, if it had ended), with a new charge beside
-- the old. Any other change makes the test pass afresh, and its charges
-- and their splits go with the old one.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD096 plus_test_off  the switch is off
--   RD006 not_a_member   no such group, or not an active member of it
--   23514 plus_bad       a state other than the four
declare
  caller constant uuid := auth.uid();
  switch_on boolean;
  held uuid;
  ends_at timestamptz;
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

  if set_test_plus.state = 'active' then
    update public.group_passes p
       set expires_at = greatest(p.expires_at, now()) + interval '30 days',
           grace_until = null,
           renews = true,
           updated_at = now()
     where p.group_id = set_test_plus.group_id
       and p.environment = 'test'
       and p.buyer_id = caller
    returning p.id, p.expires_at into held, ends_at;
  end if;

  if held is null then
    delete from public.group_passes p
     where p.group_id = set_test_plus.group_id
       and p.environment = 'test';

    if set_test_plus.state <> 'off' then
      insert into public.group_passes as p (
        group_id, buyer_id, environment, plan, expires_at, grace_until, renews)
      values (
        set_test_plus.group_id, caller, 'test', 'yearly',
        case when set_test_plus.state = 'active'
             then now() + interval '30 days' else now() - interval '1 day' end,
        case when set_test_plus.state = 'grace' then now() + interval '15 days' end,
        set_test_plus.state <> 'lapsed')
      returning p.id, p.expires_at into held, ends_at;
    end if;
  end if;

  if set_test_plus.state = 'active' then
    insert into public.pass_charges (
      pass_id, group_id, buyer_id, environment, plan, amount_cents, currency,
      charged_at, period_ends_at)
    values (
      held, set_test_plus.group_id, caller, 'test', 'yearly', 3999, 'USD',
      now(), ends_at);
  end if;

  return public.group_plus(set_test_plus.group_id);
end;
$$;

comment on function public.set_test_plus(uuid, text) is
  'Where app_config''s plus_test_switch is true (never on live): sets the caller''s group''s test pass to active, grace, lapsed or off, with the caller as its buyer, and returns group_plus. An active one carries a test charge of 3999 cents (plus-3); active again by its buyer is a renewal with a new charge. Errors: RD001 not_signed_in, RD096 plus_test_off, RD006 not_a_member, 23514 plus_bad.';


-- The buyer's reads ----------------------------------------------------------------------

create function public.pass_cost(target_group_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The newest charge the caller paid for this group's pass, and where its
-- split stands, or null when they paid none: everyone but the buyer gets
-- null.
--   charge_id
--   plan             yearly or monthly
--   amount_cents, currency   what Apple charged
--   charged_at, period_ends_at
--   renewal          an earlier charge of the same pass exists
--   state            open (it can be split), split, or closed (refunded,
--                    its period ended, or not the period the group has)
--   ask_open         open, and the buyer hasn't answered whether to split
--   test             made by the test switch
-- and when it is split:
--   expense_id       the cost
--   people_count     how many are in it
--   unpaid_cents     what is still owed on it
--   can_unsplit      nobody but the buyer has paid: it can be taken back
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   no such group, or the caller isn't an active
--                        member of it
declare
  caller constant uuid := auth.uid();
  charge public.pass_charges;
  state text;
  answer jsonb;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if pass_cost.target_group_id is null
     or not public.is_group_member(pass_cost.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  select c.* into charge
    from public.pass_charges c
   where c.group_id = pass_cost.target_group_id
     and c.buyer_id = caller
   order by c.period_ends_at desc, c.created_at desc, c.id
   limit 1;

  if not found then
    return null;
  end if;

  state := public.pass_charge_state(charge);
  answer := pg_catalog.jsonb_build_object(
    'charge_id', charge.id,
    'plan', charge.plan,
    'amount_cents', charge.amount_cents,
    'currency', charge.currency,
    'charged_at', charge.charged_at,
    'period_ends_at', charge.period_ends_at,
    'renewal', exists (
      select 1 from public.pass_charges o
       where o.pass_id = charge.pass_id
         and o.period_ends_at < charge.period_ends_at),
    'state', state,
    'ask_open', state = 'open' and charge.ask_closed_at is null,
    'test', charge.environment = 'test');

  if state = 'split' then
    answer := answer || (
      select pg_catalog.jsonb_build_object(
               'expense_id', x.id,
               'people_count', (select pg_catalog.count(*)::integer
                                  from public.expense_shares s
                                 where s.expense_id = x.id),
               'unpaid_cents', coalesce((select pg_catalog.sum(s.amount_cents)
                                           from public.expense_shares s
                                          where s.expense_id = x.id
                                            and s.paid_at is null), 0),
               'can_unsplit', not exists (
                 select 1 from public.expense_shares s
                  where s.expense_id = x.id
                    and s.user_id <> x.payer_id
                    and s.paid_at is not null))
        from public.expenses x
       where x.pass_charge_id = charge.id);
  end if;

  return answer;
end;
$$;

comment on function public.pass_cost(uuid) is
  'The newest charge the caller paid for this group''s Rounds+ pass, and where its split stands: {charge_id, plan, amount_cents, currency, charged_at, period_ends_at, renewal, state (open, split or closed), ask_open, test}, and when split {expense_id, people_count, unpaid_cents, can_unsplit}. Null for anyone who paid none. Errors: RD001 not_signed_in, RD006 not_a_member.';

revoke all on function public.pass_cost(uuid) from public, anon, authenticated;
grant execute on function public.pass_cost(uuid) to authenticated;

create function public.pass_split_asks()
returns table (
  charge_id uuid,
  group_id uuid,
  group_name text,
  plan text,
  amount_cents integer,
  currency text,
  charged_at timestamptz,
  renewal boolean
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The caller's charges they haven't answered about yet: bought by them, in
-- a group they are still an active member of, open (pass_charge_state) and
-- with no ask_closed_at. The newest first, then by group name. renewal is false for a pass's
-- first charge, which the thank-you moment offers to split, and true for
-- each one after, which is asked about once (Builds 4). An ask ends by
-- splitting (split_pass_cost) or by saying not now (close_pass_split_ask).
-- Errors: RD001 not_signed_in.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  return query
  select c.id,
         c.group_id,
         g.name,
         c.plan,
         c.amount_cents,
         c.currency,
         c.charged_at,
         exists (
           select 1 from public.pass_charges o
            where o.pass_id = c.pass_id
              and o.period_ends_at < c.period_ends_at)
    from public.pass_charges c
    join public.groups g on g.id = c.group_id
   where c.buyer_id = caller
     and c.ask_closed_at is null
     and public.is_group_member(c.group_id)
     and public.pass_charge_state(c) = 'open'
   order by c.charged_at desc, g.name, c.id;
end;
$$;

comment on function public.pass_split_asks() is
  'The caller''s pass charges still to ask about, across their groups, newest first: charge_id, group_id, group_name, plan, amount_cents, currency, charged_at and renewal (false for a pass''s first charge). Only charges they paid, in groups they are in, that can be split now and haven''t been answered. Errors: RD001 not_signed_in.';

revoke all on function public.pass_split_asks() from public, anon, authenticated;
grant execute on function public.pass_split_asks() to authenticated;


-- The buyer's writes ---------------------------------------------------------------------

create function public.split_pass_cost(charge_id uuid, shares jsonb)
returns public.expenses
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The buyer shares one charge out. shares is who is in and what each owes:
--   [{"user_id": "<uuid>", "amount_cents": 1000}, ...]
-- each person once, each amount a whole number of cents above zero. The
-- buyer may be in or out, and someone else has to be in. The phone starts
-- from even shares, the buyer included, and the buyer may change them
-- (Builds 2); the server takes whatever adds up.
-- Adding up: the shares come to the charge's amount, or short of it by
-- fewer cents than there are people in, which is what an even split
-- leaves over when the buyer is out. Never more than Apple charged
-- (Builds 5).
-- Makes the cost: the charge's amount, the caller as payer, on the group,
-- with one share per person; the caller's own is born paid. Closes the
-- charge's ask. Tells nobody. Returns the expenses row.
-- Errors, checked in this order:
--   RD001 not_signed_in         no signed-in caller
--   RD106 pass_cost_not_found   no such charge, the caller didn't pay it,
--                               or isn't an active member of its group
--   RD108 pass_cost_split       it is already split
--   RD107 pass_cost_closed      refunded, its period ended, or not the
--                               period the group has
--   23514 pass_shares_shape     shares isn't such a list
--   RD035 nobody_to_split_with  nobody but the caller is in
--   RD023 member_not_found      someone in it isn't an active member of the
--                               group
--   23514 pass_shares_total     the shares don't add up to the charge
-- Holds the group's row against a delete, a leave and a removal, so
-- delete_group either sees this cost's unpaid shares or lands first and
-- this finds no charge, and nobody is given a share as they go; then the
-- charge's row, so two splits take turns and a refund waits. Runs as its
-- owner, because the phone has no grant on the three tables; it checks the
-- caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  charge public.pass_charges;
  made public.expenses;
  head_count integer;
  total bigint;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select c.* into charge
    from public.pass_charges c
   where c.id = split_pass_cost.charge_id;

  if not found
     or charge.buyer_id is distinct from caller
     or not public.is_group_member(charge.group_id)
  then
    raise exception using errcode = 'RD106', message = 'pass_cost_not_found';
  end if;

  perform 1 from public.groups g where g.id = charge.group_id for share;

  select c.* into charge
    from public.pass_charges c
   where c.id = split_pass_cost.charge_id
     for update;

  -- Read again under the locks: the buyer may have left, or been removed,
  -- while this call waited.
  if not found or not public.is_group_member(charge.group_id) then
    raise exception using errcode = 'RD106', message = 'pass_cost_not_found';
  end if;

  if exists (select 1 from public.expenses x where x.pass_charge_id = charge.id) then
    raise exception using errcode = 'RD108', message = 'pass_cost_split';
  end if;

  if public.pass_charge_state(charge) <> 'open' then
    raise exception using errcode = 'RD107', message = 'pass_cost_closed';
  end if;

  if split_pass_cost.shares is null
     or pg_catalog.jsonb_typeof(split_pass_cost.shares) <> 'array'
     or pg_catalog.jsonb_array_length(split_pass_cost.shares) = 0
     or exists (
       select 1
         from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value)
        where pg_catalog.jsonb_typeof(item.value) <> 'object'
           or pg_catalog.jsonb_typeof(item.value -> 'user_id') is distinct from 'string'
           or (item.value ->> 'user_id')
                !~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
           or pg_catalog.jsonb_typeof(item.value -> 'amount_cents') is distinct from 'number'
           or (item.value ->> 'amount_cents') !~ '^[1-9][0-9]{0,8}$')
     or (select pg_catalog.count(*) <> pg_catalog.count(distinct pg_catalog.lower(item.value ->> 'user_id'))
           from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value))
  then
    raise exception using
      errcode = 'check_violation',
      message = 'shares must list each person once with a whole amount above zero',
      constraint = 'pass_shares_shape';
  end if;

  if not exists (
    select 1
      from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value)
     where (item.value ->> 'user_id')::uuid <> caller
  ) then
    raise exception using errcode = 'RD035', message = 'nobody_to_split_with';
  end if;

  if exists (
    select 1
      from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value)
     where not exists (
       select 1 from public.memberships m
        where m.group_id = charge.group_id
          and m.user_id = (item.value ->> 'user_id')::uuid
          and m.left_at is null)
  ) then
    raise exception using errcode = 'RD023', message = 'member_not_found';
  end if;

  select pg_catalog.count(*)::integer,
         pg_catalog.sum((item.value ->> 'amount_cents')::bigint)
    into head_count, total
    from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value);

  if total > charge.amount_cents or total <= charge.amount_cents - head_count then
    raise exception using
      errcode = 'check_violation',
      message = 'the shares must add up to the charge',
      constraint = 'pass_shares_total';
  end if;

  insert into public.expenses as x (group_id, pass_charge_id, payer_id, amount_cents, note)
  values (charge.group_id, charge.id, caller, charge.amount_cents, 'Rounds+')
  returning x.* into made;

  insert into public.expense_shares (expense_id, user_id, amount_cents, paid_at, marked_by)
  select made.id,
         (item.value ->> 'user_id')::uuid,
         (item.value ->> 'amount_cents')::integer,
         case when (item.value ->> 'user_id')::uuid = caller then now() end,
         case when (item.value ->> 'user_id')::uuid = caller then caller end
    from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value);

  update public.pass_charges c
     set ask_closed_at = coalesce(c.ask_closed_at, now())
   where c.id = charge.id;

  return made;
end;
$$;

comment on function public.split_pass_cost(uuid, jsonb) is
  'The buyer shares one pass charge out: shares is [{user_id, amount_cents}], each person once, adding up to the charge (or short by fewer cents than people in). Makes the group''s cost with the caller as payer and their own share born paid, and closes the charge''s ask. Tells nobody. Returns the expenses row. Errors: RD001 not_signed_in, RD106 pass_cost_not_found, RD108 pass_cost_split, RD107 pass_cost_closed, 23514 pass_shares_shape, RD035 nobody_to_split_with, RD023 member_not_found, 23514 pass_shares_total.';

revoke all on function public.split_pass_cost(uuid, jsonb) from public, anon, authenticated;
grant execute on function public.split_pass_cost(uuid, jsonb) to authenticated;

create function public.unsplit_pass_cost(charge_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The buyer takes a charge's split back, with its shares, while nobody but
-- them has paid: the way to change who is in or what each owes. The charge
-- can be split again while it is open. Its ask stays closed. Nobody is
-- told.
-- Errors, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD106 pass_cost_not_found  no such charge, the caller didn't pay it, or
--                              isn't an active member of its group
--   RD109 pass_cost_not_split  it isn't split
--   RD034 share_paid           someone but the caller has paid their share
-- Locks the cost's row first, as delete_expense does, so a mark_paid at the
-- same moment either lands first (and this is refused) or waits for it.
declare
  caller constant uuid := auth.uid();
  charge public.pass_charges;
  cost_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select c.* into charge
    from public.pass_charges c
   where c.id = unsplit_pass_cost.charge_id;

  if not found
     or charge.buyer_id is distinct from caller
     or not public.is_group_member(charge.group_id)
  then
    raise exception using errcode = 'RD106', message = 'pass_cost_not_found';
  end if;

  select x.id into cost_id
    from public.expenses x
   where x.pass_charge_id = charge.id
     for update;

  if not found then
    raise exception using errcode = 'RD109', message = 'pass_cost_not_split';
  end if;

  if exists (
    select 1 from public.expense_shares s
     where s.expense_id = cost_id
       and s.user_id <> caller
       and s.paid_at is not null
  ) then
    raise exception using errcode = 'RD034', message = 'share_paid';
  end if;

  delete from public.expenses x where x.id = cost_id;
end;
$$;

comment on function public.unsplit_pass_cost(uuid) is
  'The buyer takes a pass charge''s split back, with its shares, while nobody but them has paid. It can be split again while the charge is open. Tells nobody. Errors: RD001 not_signed_in, RD106 pass_cost_not_found, RD109 pass_cost_not_split, RD034 share_paid.';

revoke all on function public.unsplit_pass_cost(uuid) from public, anon, authenticated;
grant execute on function public.unsplit_pass_cost(uuid) to authenticated;

create function public.close_pass_split_ask(charge_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The buyer said not now: the charge's ask is closed and isn't made again
-- (Builds 4). It can still be split from the pass in Group settings while
-- it is open. Closing a closed ask changes nothing.
-- Errors, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD106 pass_cost_not_found  no such charge, the caller didn't pay it, or
--                              isn't an active member of its group
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not exists (
    select 1
      from public.pass_charges c
     where c.id = close_pass_split_ask.charge_id
       and c.buyer_id = caller
       and public.is_group_member(c.group_id)
  ) then
    raise exception using errcode = 'RD106', message = 'pass_cost_not_found';
  end if;

  update public.pass_charges c
     set ask_closed_at = coalesce(c.ask_closed_at, now())
   where c.id = close_pass_split_ask.charge_id;
end;
$$;

comment on function public.close_pass_split_ask(uuid) is
  'The buyer answers not now to splitting a pass charge: its ask is closed and isn''t made again. It can still be split while it is open. Errors: RD001 not_signed_in, RD106 pass_cost_not_found.';

revoke all on function public.close_pass_split_ask(uuid) from public, anon, authenticated;
grant execute on function public.close_pass_split_ask(uuid) to authenticated;


-- Money counts it ------------------------------------------------------------------------
--
-- The six functions a group's Money tab calls gain with_group_costs. Each is
-- dropped and made again, because an argument can't be added in place and a
-- second function of the same name would leave a call without the argument
-- with two to choose from. A call that leaves it out lands on the new one
-- and gets false. Their bodies are the ones they had, with the cost's event
-- joined loosely and one more way for a cost to be in scope:
--   the event asked for; or, with a group asked for, an event of that
--   group; or, with a group asked for and with_group_costs true, that
--   group's own cost.

drop function public.money_balances(uuid, uuid);

create function public.money_balances(
  target_group_id uuid,
  target_event_id uuid default null,
  with_group_costs boolean default false
)
returns table (
  person_id uuid,
  display_name text,
  i_owe_cents bigint,
  they_owe_cents bigint,
  nudged_at timestamptz
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- with_group_costs (plus-3): true, with a group's scope, also counts the
-- group's own costs (a Rounds+ pass shared out). Left out or false, as
-- every phone before plus-3 calls it, they are not counted.
-- One row per other person with an unpaid share between them and the
-- caller, on this group's events: person_id, display_name (read even after
-- they left), i_owe_cents, they_owe_cents (never netted) and nudged_at (the
-- caller's last balance nudge to them, from any group). Ordered by name.
-- Errors: RD001 not_signed_in, RD006 not_a_member.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if money_balances.target_event_id is not null then
    if money_balances.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(money_balances.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif money_balances.target_group_id is null
     or not public.is_group_member(money_balances.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  with owing as (
    select case when s.user_id = caller then x.payer_id else s.user_id end as other,
           case when s.user_id = caller then s.amount_cents else 0 end as mine,
           case when x.payer_id = caller then s.amount_cents else 0 end as theirs
      from public.expense_shares s
      join public.expenses x on x.id = s.expense_id
      left join public.events e on e.id = x.event_id
     where s.paid_at is null
       and s.user_id <> x.payer_id
       and (s.user_id = caller or x.payer_id = caller)
       and (e.id = money_balances.target_event_id
          or (money_balances.target_event_id is null and e.group_id = money_balances.target_group_id)
          or (money_balances.with_group_costs
              and money_balances.target_event_id is null
              and x.group_id = money_balances.target_group_id))
  )
  select o.other,
         p.display_name,
         pg_catalog.sum(o.mine)::bigint,
         pg_catalog.sum(o.theirs)::bigint,
         (select pg_catalog.max(n.sent_at)
            from public.nudges n
           where n.from_user = caller
             and n.to_user = o.other
             and n.kind = 'balance')
    from owing o
    join public.profiles p on p.id = o.other
   group by o.other, p.display_name
   order by 2, 1;
end;
$$;

comment on function public.money_balances(uuid, uuid, boolean) is
  'Per other person, the caller''s unpaid balances with them on one group''s events: person_id, display_name, i_owe_cents, they_owe_cents (never netted) and nudged_at. Errors: RD001 not_signed_in, RD006 not_a_member. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006). With with_group_costs true (plus-3) and a group: the group''s own costs count too.';

revoke all on function public.money_balances(uuid, uuid, boolean) from public, anon, authenticated;
grant execute on function public.money_balances(uuid, uuid, boolean) to authenticated;

drop function public.balance_items(uuid, uuid, uuid);

create function public.balance_items(
  person_id uuid,
  target_group_id uuid,
  target_event_id uuid default null,
  with_group_costs boolean default false
)
returns table (
  expense_id uuid,
  event_id uuid,
  event_title text,
  note text,
  expense_cents integer,
  people_count integer,
  share_cents integer,
  direction text,
  created_at timestamptz,
  kind text
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- with_group_costs (plus-3): true, with a group's scope, also lists the
-- shares of the group's own costs. Such a row has no event_id and no
-- event_title, and its kind is pass: a Rounds+ pass shared out, which the
-- phone words itself. Left out or false, as every phone before plus-3 calls
-- it, there is no such row. kind is event on every other row.
-- Every unpaid share between the caller and person_id on this group's
-- events, oldest cost first, with the same columns as balance_items(uuid),
-- and kind.
-- Errors: RD001 not_signed_in, RD006 not_a_member.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if balance_items.target_event_id is not null then
    if balance_items.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(balance_items.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif balance_items.target_group_id is null
     or not public.is_group_member(balance_items.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  select x.id,
         x.event_id,
         e.title,
         x.note,
         x.amount_cents,
         (select pg_catalog.count(*)::integer
            from public.expense_shares c
           where c.expense_id = x.id),
         s.amount_cents,
         case when s.user_id = caller then 'i_owe' else 'they_owe' end,
         x.created_at,
         case when x.pass_charge_id is not null then 'pass' else 'event' end
    from public.expense_shares s
    join public.expenses x on x.id = s.expense_id
    left join public.events e on e.id = x.event_id
   where s.paid_at is null
     and balance_items.person_id is distinct from caller
     and ((s.user_id = caller and x.payer_id = balance_items.person_id)
          or (s.user_id = balance_items.person_id and x.payer_id = caller))
     and (e.id = balance_items.target_event_id
          or (balance_items.target_event_id is null and e.group_id = balance_items.target_group_id)
          or (balance_items.with_group_costs
              and balance_items.target_event_id is null
              and x.group_id = balance_items.target_group_id))
   order by x.created_at, x.id;
end;
$$;

comment on function public.balance_items(uuid, uuid, uuid, boolean) is
  'Every unpaid share between the caller and one person on one group''s events, each way: expense_id, event_id, event_title, note, expense_cents, people_count, share_cents, direction (i_owe or they_owe), created_at and kind (event), oldest first. Errors: RD001 not_signed_in, RD006 not_a_member. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006). With with_group_costs true (plus-3) and a group: the shares of the group''s own costs too, with no event_id or event_title and kind pass.';

revoke all on function public.balance_items(uuid, uuid, uuid, boolean) from public, anon, authenticated;
grant execute on function public.balance_items(uuid, uuid, uuid, boolean) to authenticated;

drop function public.money_activity(uuid, uuid);

create function public.money_activity(
  target_group_id uuid,
  target_event_id uuid default null,
  with_group_costs boolean default false
)
returns table (
  expense_id uuid,
  event_id uuid,
  event_title text,
  payer_id uuid,
  payer_name text,
  amount_cents integer,
  note text,
  created_at timestamptz,
  people_count integer,
  my_share_cents integer,
  my_paid_at timestamptz,
  owed_to_me_cents bigint,
  unpaid_user_ids uuid[],
  kind text
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- with_group_costs (plus-3): true, with a group's scope, also lists the
-- group's own costs the caller is in. Such a row has no event_id and no
-- event_title, and its kind is pass: a Rounds+ pass shared out, which the
-- phone words itself. Left out or false, as every phone before plus-3 calls
-- it, there is no such row. kind is event on every other row.
-- Every cost on this group's events the caller is in, as its payer or with
-- a share, newest first, settled ones included, with the same columns as
-- money_activity(), and kind.
-- Errors: RD001 not_signed_in, RD006 not_a_member.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if money_activity.target_event_id is not null then
    if money_activity.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(money_activity.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif money_activity.target_group_id is null
     or not public.is_group_member(money_activity.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  select x.id,
         x.event_id,
         e.title,
         x.payer_id,
         p.display_name,
         x.amount_cents,
         x.note,
         x.created_at,
         (select pg_catalog.count(*)::integer
            from public.expense_shares c
           where c.expense_id = x.id),
         mine.amount_cents,
         mine.paid_at,
         case when x.payer_id = caller then
           coalesce((select pg_catalog.sum(c.amount_cents)
                       from public.expense_shares c
                      where c.expense_id = x.id
                        and c.paid_at is null), 0)::bigint
         else 0::bigint end,
         case when x.payer_id = caller then
           coalesce((select pg_catalog.array_agg(c.user_id order by c.user_id)
                       from public.expense_shares c
                      where c.expense_id = x.id
                        and c.paid_at is null), '{}')
         else '{}'::uuid[] end,
         case when x.pass_charge_id is not null then 'pass' else 'event' end
    from public.expenses x
    left join public.events e on e.id = x.event_id
    join public.profiles p on p.id = x.payer_id
    left join public.expense_shares mine
      on mine.expense_id = x.id
     and mine.user_id = caller
   where (x.payer_id = caller or mine.user_id is not null)
     and (e.id = money_activity.target_event_id
          or (money_activity.target_event_id is null and e.group_id = money_activity.target_group_id)
          or (money_activity.with_group_costs
              and money_activity.target_event_id is null
              and x.group_id = money_activity.target_group_id))
   order by x.created_at desc, x.id desc;
end;
$$;

comment on function public.money_activity(uuid, uuid, boolean) is
  'Every cost on one group''s events the caller paid or has a share in, newest first, settled ones included: expense_id, event_id, event_title, payer_id, payer_name, amount_cents, note, created_at, people_count, my_share_cents, my_paid_at, owed_to_me_cents and unpaid_user_ids (both for the payer only), and kind (event). Errors: RD001 not_signed_in, RD006 not_a_member. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006). With with_group_costs true (plus-3) and a group: the group''s own costs too, with no event_id or event_title and kind pass.';

revoke all on function public.money_activity(uuid, uuid, boolean) from public, anon, authenticated;
grant execute on function public.money_activity(uuid, uuid, boolean) to authenticated;

drop function public.mark_paid(uuid, text, uuid, uuid);

create function public.mark_paid(
  person_id uuid,
  direction text,
  target_group_id uuid,
  target_event_id uuid default null,
  with_group_costs boolean default false
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- with_group_costs (plus-3): true, with a group's scope, also marks the
-- shares of the group's own costs (a Rounds+ pass shared out). Left out or
-- false, as every phone before plus-3 calls it, they are left as they are.
-- As mark_paid(uuid, text), but only shares on this group's events: marks
-- each paid now, by the caller, and tells person_id (balance_paid, in this
-- group) if still an active member of it. Returns the same object:
-- {person_id, direction, paid_at, amount_cents, share_count, event_titles}
-- and, only when with_group_costs is true, pass_count beside them.
-- event_titles are the events of the shares marked; pass_count is how many
-- of the costs marked are a group's own, which have no event.
-- balance_paid's data, when every share marked is on one cost, names it:
-- an event's with expense_id, note and title; a group's own with expense_id
-- and group_cost (pass) only.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   23514 check_violation  direction isn't i_owe or they_owe
--   RD006 not_a_member     the caller isn't an active member of the group
--   RD036 nothing_to_mark  person_id is null or the caller, or there is no
--                          unpaid share that way between the two here
-- Takes the pair's lock, as mark_paid(uuid, text) does, and holds each cost
-- in share mode while it marks. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  debtor uuid;
  creditor uuid;
  marked_count integer;
  marked_cents bigint;
  cost_count integer;
  one_cost uuid;
  marked_costs uuid[];
  titles jsonb;
  passes integer;
  paid_moment text;
  told jsonb;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if mark_paid.direction is null or mark_paid.direction not in ('i_owe', 'they_owe') then
    raise exception using
      errcode = 'check_violation',
      message = 'direction must be i_owe or they_owe',
      constraint = 'mark_paid_direction_known';
  end if;

  if mark_paid.target_event_id is not null then
    if mark_paid.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(mark_paid.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif mark_paid.target_group_id is null
     or not public.is_group_member(mark_paid.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if mark_paid.person_id is null or mark_paid.person_id = caller then
    raise exception using errcode = 'RD036', message = 'nothing_to_mark';
  end if;

  if mark_paid.direction = 'i_owe' then
    debtor := caller;
    creditor := mark_paid.person_id;
  else
    debtor := mark_paid.person_id;
    creditor := caller;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'money_pair:' || debtor::text || ':' || creditor::text, 0));

  perform 1
     from public.expenses x
     left join public.events e on e.id = x.event_id
    where x.payer_id = creditor
      and (e.id = mark_paid.target_event_id
          or (mark_paid.target_event_id is null and e.group_id = mark_paid.target_group_id)
          or (mark_paid.with_group_costs
              and mark_paid.target_event_id is null
              and x.group_id = mark_paid.target_group_id))
      and exists (
        select 1 from public.expense_shares s
         where s.expense_id = x.id
           and s.user_id = debtor
           and s.paid_at is null)
    order by x.id
      for share of x;

  with marked as (
    update public.expense_shares s
       set paid_at = pg_catalog.now(),
           marked_by = caller
      from public.expenses x
      left join public.events e on e.id = x.event_id
     where s.expense_id = x.id
       and x.payer_id = creditor
       and s.user_id = debtor
       and s.paid_at is null
       and (e.id = mark_paid.target_event_id
          or (mark_paid.target_event_id is null and e.group_id = mark_paid.target_group_id)
          or (mark_paid.with_group_costs
              and mark_paid.target_event_id is null
              and x.group_id = mark_paid.target_group_id))
    returning s.expense_id, s.amount_cents
  )
  select pg_catalog.count(*)::integer,
         pg_catalog.sum(m.amount_cents),
         pg_catalog.count(distinct m.expense_id)::integer,
         (pg_catalog.array_agg(m.expense_id))[1],
         pg_catalog.array_agg(m.expense_id)
    into marked_count, marked_cents, cost_count, one_cost, marked_costs
    from marked m;

  if marked_count = 0 then
    raise exception using errcode = 'RD036', message = 'nothing_to_mark';
  end if;

  paid_moment := pg_catalog.to_char(pg_catalog.now() at time zone 'UTC',
                                    'YYYY-MM-DD"T"HH24:MI:SS.US"Z"');

  select pg_catalog.jsonb_agg(t.title order by t.newest desc, t.title, t.event_id)
    into titles
    from (select e.id as event_id, e.title, pg_catalog.max(x.created_at) as newest
            from public.expenses x
            join public.events e on e.id = x.event_id
           where x.id = any (marked_costs)
           group by e.id, e.title) t;

  select pg_catalog.count(*)::integer
    into passes
    from public.expenses x
   where x.id = any (marked_costs)
     and x.group_id is not null;

  told := pg_catalog.jsonb_build_object(
    'side', case mark_paid.direction when 'i_owe' then 'debtor' else 'creditor' end,
    'debtor_id', debtor,
    'creditor_id', creditor,
    'amount_cents', marked_cents,
    'share_count', marked_count,
    'paid_at', paid_moment);

  if cost_count = 1 then
    told := told || (
      select case when x.group_id is null
                  then pg_catalog.jsonb_build_object(
                         'expense_id', x.id, 'note', x.note, 'title', e.title)
                  else pg_catalog.jsonb_build_object(
                         'expense_id', x.id, 'group_cost', 'pass')
             end
        from public.expenses x
        left join public.events e on e.id = x.event_id
       where x.id = one_cost);
  end if;

  perform public.notify_people(
    array[mark_paid.person_id], 'balance_paid', mark_paid.target_event_id, caller, told,
    mark_paid.target_group_id);

  return pg_catalog.jsonb_build_object(
    'person_id', mark_paid.person_id,
    'direction', mark_paid.direction,
    'paid_at', paid_moment,
    'amount_cents', marked_cents,
    'share_count', marked_count,
    'event_titles', coalesce(titles, '[]'::jsonb))
    || case when mark_paid.with_group_costs
            then pg_catalog.jsonb_build_object('pass_count', passes)
            else '{}'::jsonb
       end;
end;
$$;

comment on function public.mark_paid(uuid, text, uuid, uuid, boolean) is
  'Marks paid every unpaid share between the caller and person_id one way, on one group''s events only, and tells person_id (balance_paid, in that group). Returns {person_id, direction, paid_at, amount_cents, share_count, event_titles}; Undo sends person_id, direction, paid_at and the group back. Errors: RD001 not_signed_in, 23514 a bad direction, RD006 not_a_member, RD036 nothing_to_mark. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006). With with_group_costs true (plus-3) and a group: the shares of the group''s own costs too, and the answer gains pass_count, how many of the costs marked are the group''s own.';

revoke all on function public.mark_paid(uuid, text, uuid, uuid, boolean) from public, anon, authenticated;
grant execute on function public.mark_paid(uuid, text, uuid, uuid, boolean) to authenticated;

drop function public.undo_mark_paid(uuid, text, timestamptz, uuid, uuid);

create function public.undo_mark_paid(
  person_id uuid,
  direction text,
  paid_at timestamptz,
  target_group_id uuid,
  target_event_id uuid default null,
  with_group_costs boolean default false
)
returns integer
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- with_group_costs (plus-3): as the mark it undoes was called. True, with
-- a group's scope, also puts back the shares of the group's own costs.
-- As undo_mark_paid(uuid, text, timestamptz), but only shares on this
-- group's events, and only this group's balance_paid row is deleted.
-- Returns how many shares it put back. Tells nobody.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   23514 check_violation  direction isn't i_owe or they_owe
--   RD006 not_a_member     the caller isn't an active member of the group
--   RD037 nothing_to_undo  person_id or paid_at is null, person_id is the
--                          caller, or no such share is still paid here
-- Takes the pair's lock, as mark_paid does. All the writes happen, or none.
declare
  caller constant uuid := auth.uid();
  debtor uuid;
  creditor uuid;
  undone integer;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if undo_mark_paid.direction is null or undo_mark_paid.direction not in ('i_owe', 'they_owe') then
    raise exception using
      errcode = 'check_violation',
      message = 'direction must be i_owe or they_owe',
      constraint = 'mark_paid_direction_known';
  end if;

  if undo_mark_paid.target_event_id is not null then
    if undo_mark_paid.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(undo_mark_paid.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif undo_mark_paid.target_group_id is null
     or not public.is_group_member(undo_mark_paid.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if undo_mark_paid.person_id is null
     or undo_mark_paid.person_id = caller
     or undo_mark_paid.paid_at is null
  then
    raise exception using errcode = 'RD037', message = 'nothing_to_undo';
  end if;

  if undo_mark_paid.direction = 'i_owe' then
    debtor := caller;
    creditor := undo_mark_paid.person_id;
  else
    debtor := undo_mark_paid.person_id;
    creditor := caller;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'money_pair:' || debtor::text || ':' || creditor::text, 0));

  if undo_mark_paid.with_group_costs and undo_mark_paid.target_event_id is null then
    -- Take turns with a refund (drop_refunded_split holds the cost's row),
    -- so a share is never put back as owed on a charge Apple refunded.
    perform 1
      from public.expenses x
     where x.group_id = undo_mark_paid.target_group_id
       and x.payer_id = creditor
       for share;
  end if;

  update public.expense_shares s
     set paid_at = null,
         marked_by = null
    from public.expenses x
    left join public.events e on e.id = x.event_id
   where s.expense_id = x.id
     and x.payer_id = creditor
     and s.user_id = debtor
     and s.user_id <> x.payer_id
     and s.marked_by = caller
     and s.paid_at = undo_mark_paid.paid_at
     and (e.id = undo_mark_paid.target_event_id
          or (undo_mark_paid.target_event_id is null and e.group_id = undo_mark_paid.target_group_id)
          or (undo_mark_paid.with_group_costs
              and undo_mark_paid.target_event_id is null
              and x.group_id = undo_mark_paid.target_group_id
              and not exists (
                    select 1
                      from public.pass_charges c
                     where c.id = x.pass_charge_id
                       and c.refunded_at is not null)));

  get diagnostics undone = row_count;

  if undone = 0 then
    raise exception using errcode = 'RD037', message = 'nothing_to_undo';
  end if;

  delete from public.notifications n
   where n.user_id = undo_mark_paid.person_id
     and n.kind = 'balance_paid'
     and n.actor_id = caller
     and ((undo_mark_paid.target_event_id is not null
           and n.event_id = undo_mark_paid.target_event_id)
          or (undo_mark_paid.target_event_id is null
              and n.group_id = undo_mark_paid.target_group_id))
     and (n.data ->> 'debtor_id') = debtor::text
     and (n.data ->> 'creditor_id') = creditor::text
     and (n.data ->> 'paid_at')::timestamptz = undo_mark_paid.paid_at;

  return undone;
end;
$$;

comment on function public.undo_mark_paid(uuid, text, timestamptz, uuid, uuid, boolean) is
  'The person who marked puts back to unpaid exactly the shares one mark_paid(person_id, direction, target_group_id) made in that group, and deletes its balance_paid row. Tells nobody. Returns how many shares. Errors: RD001 not_signed_in, 23514 a bad direction, RD006 not_a_member, RD037 nothing_to_undo. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006). With with_group_costs true (plus-3) and a group, as the mark was called: the shares of the group''s own costs too.';

revoke all on function public.undo_mark_paid(uuid, text, timestamptz, uuid, uuid, boolean) from public, anon, authenticated;
grant execute on function public.undo_mark_paid(uuid, text, timestamptz, uuid, uuid, boolean) to authenticated;

drop function public.send_balance_nudge(uuid, uuid, uuid);

create function public.send_balance_nudge(
  person_id uuid,
  target_group_id uuid,
  target_event_id uuid default null,
  with_group_costs boolean default false
)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- target_event_id (Sprint 17): with it, and target_group_id null, the
-- same for that one event only, for anyone who reaches it
-- (can_see_event): a one-off's host and claimed guests, and a guest on
-- a group event. Then RD007 event_not_found in place of RD006, and both
-- set is 22023 invalid_parameter_value. A group's scope is unchanged and
-- stays group-only.
-- with_group_costs (plus-3): true, with a group's scope, also counts what
-- person_id owes the caller on the group's own costs (a Rounds+ pass shared
-- out), in whether there is anything to nudge about and in the sum told.
-- As send_balance_nudge(uuid), but about what person_id owes the caller on
-- this group's events, while both are active members of it: a nudges row
-- of kind balance with no event, and a balance_nudge to them in this group
-- with that sum. Once in 24 hours per sender and person, whatever group.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD006 not_a_member      the caller isn't an active member of the group
--   RD017 nothing_to_nudge  person_id is null or the caller, or owes the
--                           caller nothing unpaid here, or isn't an active
--                           member of the group
--   RD016 nudge_too_soon    the caller nudged person_id about money in the
--                           last 24 hours
-- Two nudges of the same pair at once take turns on a lock. All the writes
-- happen, or none do.
declare
  caller constant uuid := auth.uid();
  owed bigint;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if send_balance_nudge.target_event_id is not null then
    if send_balance_nudge.target_group_id is not null then
      raise exception using
        errcode = 'invalid_parameter_value',
        message = 'target_group_id or target_event_id, not both';
    end if;
    if not public.can_see_event(send_balance_nudge.target_event_id) then
      raise exception using errcode = 'RD007', message = 'event_not_found';
    end if;
  elsif send_balance_nudge.target_group_id is null
     or not public.is_group_member(send_balance_nudge.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if send_balance_nudge.person_id is null or send_balance_nudge.person_id = caller then
    raise exception using errcode = 'RD017', message = 'nothing_to_nudge';
  end if;

  select pg_catalog.sum(s.amount_cents)
    into owed
    from public.expense_shares s
    join public.expenses x on x.id = s.expense_id
    left join public.events e on e.id = x.event_id
   where s.user_id = send_balance_nudge.person_id
     and x.payer_id = caller
     and s.paid_at is null
     and (e.id = send_balance_nudge.target_event_id
          or (send_balance_nudge.target_event_id is null and e.group_id = send_balance_nudge.target_group_id)
          or (send_balance_nudge.with_group_costs
              and send_balance_nudge.target_event_id is null
              and x.group_id = send_balance_nudge.target_group_id))
     and (case when send_balance_nudge.target_event_id is null
               then exists (
                 select 1 from public.memberships m
                  where m.group_id = coalesce(e.group_id, x.group_id)
                    and m.user_id = send_balance_nudge.person_id
                    and m.left_at is null)
               else send_balance_nudge.person_id in (
                 select a.person
                   from public.event_audience(send_balance_nudge.target_event_id) as a(person))
          end);

  if owed is null then
    raise exception using errcode = 'RD017', message = 'nothing_to_nudge';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
    'nudge:balance:' || caller::text || ':' || send_balance_nudge.person_id::text, 0));

  if exists (
    select 1 from public.nudges n
     where n.from_user = caller
       and n.to_user = send_balance_nudge.person_id
       and n.kind = 'balance'
       and n.event_id is null
       and n.sent_at > pg_catalog.now() - interval '24 hours'
  ) then
    raise exception using errcode = 'RD016', message = 'nudge_too_soon';
  end if;

  insert into public.nudges (from_user, to_user, kind, event_id)
  values (caller, send_balance_nudge.person_id, 'balance', null);

  perform public.notify_people(
    array[send_balance_nudge.person_id], 'balance_nudge', send_balance_nudge.target_event_id, caller,
    pg_catalog.jsonb_build_object('amount_cents', owed),
    send_balance_nudge.target_group_id);
end;
$$;

comment on function public.send_balance_nudge(uuid, uuid, uuid, boolean) is
  'Nudges someone who owes the caller something unpaid on one group''s events (balance_nudge in that group, with that sum). Once in 24 hours per sender and person, whatever the group. Errors: RD001 not_signed_in, RD006 not_a_member, RD017 nothing_to_nudge, RD016 nudge_too_soon. With target_event_id (Sprint 17) and no group: the same for that one event, for anyone who reaches it (RD007 event_not_found in place of RD006). With with_group_costs true (plus-3) and a group: what they owe on the group''s own costs counts too.';

revoke all on function public.send_balance_nudge(uuid, uuid, uuid, boolean) from public, anon, authenticated;
grant execute on function public.send_balance_nudge(uuid, uuid, uuid, boolean) to authenticated;


-- Who is in a cost -----------------------------------------------------------------------

create or replace function public.expense_people(expense_id uuid)
returns table (
  user_id uuid,
  display_name text,
  amount_cents integer,
  paid_at timestamptz,
  marked_by uuid
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- One row per share of the cost: the person, their first name (read even
-- after they left), their share, and when and by whom it was marked paid.
-- The payer first when in, then by name.
-- Errors:
--   RD001 not_signed_in      no signed-in caller
--   RD031 expense_not_found  no such cost, or the caller doesn't reach its
--                            event; for a group's own cost (plus-3), isn't
--                            an active member of its group
-- Runs as its owner, so a person who left still has a name.
declare
  caller constant uuid := auth.uid();
  target record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select x.payer_id, x.event_id, x.group_id
    into target
    from public.expenses x
   where x.id = expense_people.expense_id;

  if not found
     or (target.event_id is not null and not public.can_see_event(target.event_id))
     or (target.event_id is null and not public.is_group_member(target.group_id))
  then
    raise exception using errcode = 'RD031', message = 'expense_not_found';
  end if;

  return query
  select s.user_id, p.display_name, s.amount_cents, s.paid_at, s.marked_by
    from public.expense_shares s
    join public.profiles p on p.id = s.user_id
   where s.expense_id = expense_people.expense_id
   order by (s.user_id = target.payer_id) desc, p.display_name, s.user_id;
end;
$$;

comment on function public.expense_people(uuid) is
  'Who is in one cost, an event''s or a group''s own: user_id, display_name, amount_cents, paid_at and marked_by, the payer first. Errors: RD001 not_signed_in, RD031 expense_not_found.';


-- Settle up first ------------------------------------------------------------------------

create or replace function public.group_has_unpaid_shares(group_id uuid)
returns boolean
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- True while any share of any cost on any of the group's events, circle
-- events included, or of any cost of the group's own (plus-3: a Rounds+
-- pass shared out), is unpaid, whoever owes it, people who have left or
-- deleted their account included. Only the owner may ask: it is what
-- Group settings needs to turn Delete group off, and the owner may not be
-- in every circle, so it reads past the shares' own access rules.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   the caller isn't an active member of the group,
--                        or there is no such group
--   RD021 not_owner      the caller isn't the group's owner
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(group_has_unpaid_shares.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if not exists (
    select 1 from public.groups g
     where g.id = group_has_unpaid_shares.group_id
       and g.owner_id = caller
  ) then
    raise exception using errcode = 'RD021', message = 'not_owner';
  end if;

  return exists (
    select 1
      from public.expense_shares s
      join public.expenses x on x.id = s.expense_id
      left join public.events e on e.id = x.event_id
     where (e.group_id = group_has_unpaid_shares.group_id
            or x.group_id = group_has_unpaid_shares.group_id)
       and s.paid_at is null
  );
end;
$$;

comment on function public.group_has_unpaid_shares(uuid) is
  'Whether any cost on the group''s events, or of the group''s own, still has an unpaid share. Owner only: Group settings turns Delete group off while it is true. Errors: RD001 not_signed_in, RD006 not_a_member, RD021 not_owner.';

create or replace function public.delete_group(group_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Deletes the group row, which takes everything in it by cascade (see the
-- header of 20261210005000_delete_group.sql). Every member loses it at
-- once; nobody is told by a push.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   the caller isn't an active member of the group,
--                        or there is no such group
--   RD021 not_owner      the caller isn't the group's owner, which is also
--                        what a delete gets after a transfer that landed
--                        first
--   RD038 unpaid_shares  a cost in the group has an unpaid share: on one of
--                        its events, or one of the group's own (plus-3: a
--                        Rounds+ pass shared out)
-- Holds the group's row for update, so a transfer, a removal, a leave and
-- a join take turns with it: a join either commits first and goes with
-- the group, or waits and then finds no group. A cost added to an event
-- meanwhile is still caught: the events' own guard
-- (refuse_delete_while_owed) refuses the cascade with RD038 too. A pass
-- split meanwhile takes turns on the group's row (split_pass_cost): it
-- lands first and is counted here, or waits and finds no charge. All of it
-- happens, or none does.
declare
  caller constant uuid := auth.uid();
  current_owner uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(delete_group.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  select g.owner_id into current_owner
    from public.groups g
   where g.id = delete_group.group_id
     for update;

  if current_owner is distinct from caller then
    raise exception using errcode = 'RD021', message = 'not_owner';
  end if;

  if exists (
    select 1
      from public.expense_shares s
      join public.expenses x on x.id = s.expense_id
      left join public.events e on e.id = x.event_id
     where (e.group_id = delete_group.group_id
            or x.group_id = delete_group.group_id)
       and s.paid_at is null
  ) then
    raise exception using errcode = 'RD038', message = 'unpaid_shares';
  end if;

  delete from public.groups g where g.id = delete_group.group_id;
end;
$$;


-- The chat's "cost split" line -----------------------------------------------------------

-- Chat piece 4's mark_made_from_message, word for word but for one test.
-- It compared the cost's event with the chat's using <>, which says
-- nothing when the cost has no event, so the buyer of a pass could have
-- put a "cost split" line for the pass's cost into an event's chat, where
-- a guest from outside the group would see a line about a cost they can't
-- read. Its comment and grants stand.
create or replace function public.mark_made_from_message(message_id uuid, made_kind text, made_id uuid)
 returns uuid
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'pg_temp'
as $function$
-- Writes the grey line under the message for something the caller has just
-- made from it, and returns the line's id. made_kind and made_id:
--   event  an event made with create_event (no date poll days), in the
--          chat's group (a one-off for a one-off's chat): event_made
--   poll   a date poll made with create_poll (an event with date poll
--          days, picked since or not), in the chat's group: poll_started
--   cost   a cost added with add_expense, the caller paying, on the chat's
--          event, from the caller's own message: cost_split
-- In each case the caller made it (creator_id, or payer_id for a cost) no
-- more than made_line_window_minutes ago, and it has no line yet. The line
-- goes in the message's chat. The thing was checked by its own function as
-- it was made; nothing about it is changed here. Sends no push.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   22023 invalid_parameter_value  made_kind isn't event, poll or cost
--   RD072 message_not_found no such message, the caller can't read its
--                           chat, or a block either way with its writer
--   RD073 not_a_message     a grey line or a card
--   RD015 event_cancelled   the message's event is cancelled
--   RD074 no_event_here     a cost from a crew chat message
--   RD075 not_your_message  a cost from someone else's message
--   RD076 made_not_found    nothing of that kind with that id made by the
--                           caller in the window, or a cost on another event
--                           or on no event (a group's own cost, plus-3)
--   RD074 no_event_here     an event or a poll in another group than the
--                           chat's
--   RD077 already_marked    it has its line already. A retry from the
--                           phone's outbox after a lost answer gets this,
--                           and takes it as done
-- Holds a lock on the thing made, so two calls for it take turns and the
-- second finds the first's line. For an event chat it also holds the
-- event's row, as bring_from_message, so a line and a cancel take turns.
declare
  caller constant uuid := auth.uid();
  source record;
  window_minutes integer;
  made_group uuid;
  made_event uuid;
  line_kind text;
  line_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if mark_made_from_message.made_kind is null
     or mark_made_from_message.made_kind not in ('event', 'poll', 'cost') then
    raise exception using
      errcode = 'invalid_parameter_value',
      message = 'made_kind is not event, poll or cost';
  end if;

  select * into source from public.chat_made_source(mark_made_from_message.message_id);

  if source.event_id is not null then
    perform 1
      from public.events e
     where e.id = source.event_id
       and e.status = 'cancelled';

    if found then
      raise exception using errcode = 'RD015', message = 'event_cancelled';
    end if;
  end if;

  if mark_made_from_message.made_kind = 'cost' then
    if source.event_id is null then
      raise exception using errcode = 'RD074', message = 'no_event_here';
    end if;

    if source.user_id is distinct from caller then
      raise exception using errcode = 'RD075', message = 'not_your_message';
    end if;
  end if;

  if mark_made_from_message.made_id is null then
    raise exception using errcode = 'RD076', message = 'made_not_found';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('made_line:' || mark_made_from_message.made_id::text, 0));

  select (c.value #>> '{}')::integer into window_minutes
    from public.app_config c where c.key = 'made_line_window_minutes';
  if window_minutes is null then
    raise exception 'app_config has no value for made_line_window_minutes';
  end if;

  if mark_made_from_message.made_kind = 'cost' then
    select x.event_id
      into made_event
      from public.expenses x
     where x.id = mark_made_from_message.made_id
       and x.payer_id = caller
       and x.created_at >= pg_catalog.now() - pg_catalog.make_interval(mins => window_minutes);

    -- A group's own cost (plus-3) has no event, and is never a chat's.
    if not found or made_event is distinct from source.event_id then
      raise exception using errcode = 'RD076', message = 'made_not_found';
    end if;

    line_kind := 'cost_split';
  else
    select e.group_id
      into made_group
      from public.events e
     where e.id = mark_made_from_message.made_id
       and e.creator_id = caller
       and e.created_at >= pg_catalog.now() - pg_catalog.make_interval(mins => window_minutes)
       and exists (
             select 1
               from public.date_poll_options o
              where o.event_id = e.id) = (mark_made_from_message.made_kind = 'poll');

    if not found then
      raise exception using errcode = 'RD076', message = 'made_not_found';
    end if;

    if made_group is distinct from source.group_id then
      raise exception using errcode = 'RD074', message = 'no_event_here';
    end if;

    line_kind := case mark_made_from_message.made_kind
                   when 'event' then 'event_made'
                   else 'poll_started'
                 end;
  end if;

  if exists (
       select 1
         from public.event_messages m
        where m.kind = 'system'
          and m.data ? 'made_id'
          and m.data ->> 'made_id' = mark_made_from_message.made_id::text)
     or exists (
       select 1
         from public.group_messages m
        where m.kind = 'system'
          and m.data ? 'made_id'
          and m.data ->> 'made_id' = mark_made_from_message.made_id::text)
  then
    raise exception using errcode = 'RD077', message = 'already_marked';
  end if;

  if source.event_id is not null then
    -- Take turns with a cancel, which deletes the chat.
    perform 1
      from public.events e
     where e.id = source.event_id
       for no key update;

    perform 1
      from public.events e
     where e.id = source.event_id
       and e.status = 'cancelled';

    if found then
      raise exception using errcode = 'RD015', message = 'event_cancelled';
    end if;

    insert into public.event_messages (event_id, user_id, kind, data, created_at)
    values (
      source.event_id,
      null,
      'system',
      public.chat_made_line_data(line_kind, mark_made_from_message.message_id, mark_made_from_message.made_id),
      pg_catalog.clock_timestamp())
    returning id into line_id;
  else
    insert into public.group_messages (group_id, user_id, kind, data, created_at)
    values (
      source.group_id,
      null,
      'system',
      public.chat_made_line_data(line_kind, mark_made_from_message.message_id, mark_made_from_message.made_id),
      pg_catalog.clock_timestamp())
    returning id into line_id;
  end if;

  return line_id;
end;
$function$;
