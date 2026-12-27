-- Rounds+: the test pass's charge follows the new price (Caleb, Dec 27,
-- 2026: Rounds+ is $24.99 a year or $2.99 a month for a group, where it was
-- $39.99 and $4.99).
--
-- The server never sets a price. What a pass costs is what Apple charged,
-- signed in each transaction (record_plus_transaction), so the price itself
-- is changed on the products in App Store Connect and nowhere here
-- (supabase/functions/apple-notices/README.md).
--
-- The one amount written on the server is the test switch's. An active test
-- pass (set_test_plus, where app_config's plus_test_switch is true, never
-- on live) carries a test charge, so the split can be tried with no
-- purchase. It was 3999 cents, the old yearly price; it is 2499 now, so a
-- split tried on staging shows the amounts a real yearly pass will.
--
-- Changed: set_test_plus, that one number and its comment. Nothing else in
-- it, and its grants stay. No table, policy or setting changes. Test
-- charges already made keep the amount they were made with.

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
-- plus-3: an active test pass carries a test charge in USD, so the split
-- can be tried too: 2499 cents, the yearly price (it was 3999 until the
-- price changed on Dec 27, 2026). Setting active again, as the buyer of the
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
      held, set_test_plus.group_id, caller, 'test', 'yearly', 2499, 'USD',
      now(), ends_at);
  end if;

  return public.group_plus(set_test_plus.group_id);
end;
$$;

comment on function public.set_test_plus(uuid, text) is
  'Where app_config''s plus_test_switch is true (never on live): sets the caller''s group''s test pass to active, grace, lapsed or off, with the caller as its buyer, and returns group_plus. An active one carries a test charge of 2499 cents, the yearly price (plus-3); active again by its buyer is a renewal with a new charge. Errors: RD001 not_signed_in, RD096 plus_test_off, RD006 not_a_member, 23514 plus_bad.';
