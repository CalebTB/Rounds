-- Money piece 1 (money-1), Part A: the host's estimate per person, the
-- split offer and its close (migration 20261215010000_money_in_the_event).
-- Done when 7, and 8's server half; the server half of 1 to 4 and 6.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (1, owner), Jordan (2), Alex (3), Morgan (6).
--   Riley (4) is a claimed guest on Sam's Friendsgiving, in no group.
--   Casey (5) is on nothing.
-- Sam's events, all in UTC so their days end at a UTC midnight:
--   party     Friendsgiving, the group plus guests, about $15. Ended
--             yesterday. Jordan Going, Alex Maybe, Morgan no answer,
--             Riley (claimed guest) Going.
--   lonely    ended yesterday; Jordan answered Not going. Nobody else came.
--   stale     ended four days ago; Jordan Going. The offer has run out.
--   soon      tomorrow; Jordan Going. Not over yet.
--   costed    ended yesterday; Jordan Going. Alex adds a cost to it.
--   declined  ended yesterday; Jordan Going. Sam says Not this time.
--   moved     ended yesterday; Jordan Going. A cost is moved onto it.
-- Jordan's event:
--   jordans   ended yesterday; Sam Going.
begin;
create extension if not exists pgtap with schema extensions;
select plan(58);

create function pg_temp.p(n integer)
returns uuid
language sql
immutable
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

create function pg_temp.act_as(n integer)
returns void
language sql
as $$
  select set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.p(n)), true);
$$;

create function pg_temp.t(key text)
returns uuid
language sql
stable
as $$ select current_setting('test.' || key)::uuid $$;

create function pg_temp.s(key text)
returns text
language sql
stable
as $$ select current_setting('test.' || key) $$;

-- The day n days from today, in UTC (today is the transaction's).
create function pg_temp.day(n integer)
returns date
language sql
stable
as $$ select (now() at time zone 'UTC')::date + n $$;

-- The events in person n's open offers, by title.
create function pg_temp.offers(n integer)
returns text[]
language plpgsql
as $$
declare
  titles text[];
begin
  perform pg_temp.act_as(n);
  select coalesce(array_agg(o.title order by o.title), '{}')
    into titles
    from public.my_split_offers() o;
  return titles;
end;
$$;

grant execute on all functions in schema pg_temp to anon, authenticated, service_role;

-- Setup ------------------------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  (pg_temp.p(1), 'Sam', 3, 14),
  (pg_temp.p(2), 'Jordan', 7, 2),
  (pg_temp.p(3), 'Alex', 11, 30),
  (pg_temp.p(4), 'Riley', 1, 9),
  (pg_temp.p(5), 'Casey', 5, 5),
  (pg_temp.p(6), 'Morgan', 12, 25);

set local role authenticated;
do $$
declare
  n integer;
  key text;
begin
  perform pg_temp.act_as(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code', (select g.code from public.group_invite(pg_temp.t('usuals')) g), true);
  foreach n in array array[2, 3, 6] loop
    perform pg_temp.act_as(n);
    perform public.join_group(pg_temp.s('code'));
  end loop;
  perform pg_temp.act_as(1);
  perform set_config('test.party', public.create_event(pg_temp.t('usuals'), 'Friendsgiving',
    event_starts_on => '2030-11-28', event_time_zone => 'UTC', event_guests_on => true,
    event_cost_per_head_cents => 1500)::text, true);
  perform set_config('test.party_link', public.event_link(pg_temp.t('party')), true);
  foreach key in array array['lonely', 'stale', 'soon', 'costed', 'declined', 'moved'] loop
    perform set_config('test.' || key, public.create_event(pg_temp.t('usuals'), initcap(key),
      event_starts_on => '2030-11-28', event_time_zone => 'UTC')::text, true);
  end loop;
  perform pg_temp.act_as(2);
  perform set_config('test.jordans', public.create_event(pg_temp.t('usuals'), 'Jordans',
    event_starts_on => '2030-11-28', event_time_zone => 'UTC')::text, true);
end
$$;
reset role;
set local role service_role;
select set_config('test.riley_tok', public.guest_answer(pg_temp.s('party_link'), null,
  'Riley', 'going', 0, '192.0.2.4') ->> 'token', true);
reset role;
set local role authenticated;
select pg_temp.act_as(4);
select public.claim_guest(pg_temp.s('party_link'), pg_temp.s('riley_tok'));
reset role;

insert into public.rsvps (event_id, user_id, response) values
  (pg_temp.t('party'), pg_temp.p(2), 'going'),
  (pg_temp.t('party'), pg_temp.p(3), 'maybe'),
  (pg_temp.t('lonely'), pg_temp.p(2), 'no'),
  (pg_temp.t('stale'), pg_temp.p(2), 'going'),
  (pg_temp.t('soon'), pg_temp.p(2), 'going'),
  (pg_temp.t('costed'), pg_temp.p(2), 'going'),
  (pg_temp.t('declined'), pg_temp.p(2), 'going'),
  (pg_temp.t('moved'), pg_temp.p(2), 'going'),
  (pg_temp.t('jordans'), pg_temp.p(1), 'going');

-- Move the days, as the database's owner: every event ended yesterday, but
-- stale (four days ago) and soon (tomorrow).
update public.events e
   set starts_on = case e.id
                     when pg_temp.t('stale') then pg_temp.day(-4)
                     when pg_temp.t('soon') then pg_temp.day(1)
                     else pg_temp.day(-1)
                   end
 where e.group_id = pg_temp.t('usuals');


-- The columns and who may write them --------------------------------------------------------

select has_column('public', 'events', 'cost_per_head_cents', 'events has the estimate');
select col_type_is('public', 'events', 'cost_per_head_cents', 'integer', 'in whole cents');
select has_column('public', 'events', 'split_offer_closed_at', 'events has the offer''s close');
select col_type_is('public', 'events', 'split_offer_closed_at', 'timestamp with time zone',
  'a moment');
select column_privs_are('public', 'events', 'cost_per_head_cents', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'],
  'signed in: the estimate is read with the event; insert and update only for create_event and update_event, which run as the caller');
select column_privs_are('public', 'events', 'split_offer_closed_at', 'authenticated',
  array['SELECT'], 'signed in: the offer''s close is read, never written');
select column_privs_are('public', 'events', 'cost_per_head_cents', 'anon', array[]::text[],
  'signed out: nothing');
select is(
  (select value #>> '{}' from public.app_config where key = 'split_offer_days'), '3',
  'an offer lasts three days');


-- Done when 7: everyone who sees the event reads the estimate -------------------------------

set local role authenticated;
select pg_temp.act_as(6);
select results_eq(
  $$ select e.cost_per_head_cents from public.events e where e.id = pg_temp.t('party') $$,
  array[1500],
  'Morgan, who hasn''t answered, reads the estimate');
select pg_temp.act_as(4);
select results_eq(
  $$ select e.cost_per_head_cents from public.events e where e.id = pg_temp.t('party') $$,
  array[1500],
  'Riley, a claimed guest outside the group, reads it too');
select pg_temp.act_as(5);
select is_empty(
  $$ select e.cost_per_head_cents from public.events e where e.id = pg_temp.t('party') $$,
  'Casey, on nothing, reads nothing');
reset role;


-- Done when 7: only the host sets it, and only through the functions ------------------------

set local role authenticated;
select pg_temp.act_as(1);
select lives_ok(
  $$ select public.update_event(pg_temp.t('party'), 'Friendsgiving',
       event_starts_on => pg_temp.day(-1), event_time_zone => 'UTC',
       event_cost_per_head_cents => 2000) $$,
  'the host changes the estimate through update_event');
select results_eq(
  $$ select e.cost_per_head_cents from public.events e where e.id = pg_temp.t('party') $$,
  array[2000], 'and it reads $20');
select lives_ok(
  $$ select public.update_event(pg_temp.t('party'), 'Friendsgiving',
       event_starts_on => pg_temp.day(-1), event_time_zone => 'UTC') $$,
  'an edit that sends no estimate');
select results_eq(
  $$ select e.cost_per_head_cents from public.events e where e.id = pg_temp.t('party') $$,
  array[2000], 'keeps it');
select lives_ok(
  $$ select public.update_event(pg_temp.t('party'), 'Friendsgiving',
       event_starts_on => pg_temp.day(-1), event_time_zone => 'UTC',
       event_cost_per_head_cents => 0) $$,
  'an edit that sends 0');
select results_eq(
  $$ select e.cost_per_head_cents from public.events e where e.id = pg_temp.t('party') $$,
  array[null::integer], 'clears it');
select lives_ok(
  $$ select public.update_event(pg_temp.t('party'), 'Friendsgiving',
       event_starts_on => pg_temp.day(-1), event_time_zone => 'UTC',
       event_cost_per_head_cents => 1500) $$,
  'and the host sets it again');
select throws_ok(
  $$ select public.update_event(pg_temp.t('party'), 'Friendsgiving',
       event_starts_on => pg_temp.day(-1), event_time_zone => 'UTC',
       event_cost_per_head_cents => 1000001) $$,
  '23514', null, 'over expense_amount_max_cents is refused');
select throws_ok(
  $$ select public.update_event(pg_temp.t('party'), 'Friendsgiving',
       event_starts_on => pg_temp.day(-1), event_time_zone => 'UTC',
       event_cost_per_head_cents => -5) $$,
  '23514', null, 'and so is a negative estimate');
select throws_ok(
  $$ select public.create_event(pg_temp.t('usuals'), 'Too much',
       event_starts_on => '2030-12-01', event_cost_per_head_cents => 1000001) $$,
  '23514', null, 'create_event refuses one over the limit too');
select throws_ok(
  $$ update public.events set cost_per_head_cents = 900 where id = pg_temp.t('party') $$,
  '42501', null, 'the host can''t write the estimate on the table');
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, cost_per_head_cents)
     values (pg_temp.t('usuals'), pg_temp.p(1), 'Sneaky', '2030-12-01', 900) $$,
  '42501', null, 'nor insert an event with one');
select throws_ok(
  $$ update public.events set split_offer_closed_at = now() where id = pg_temp.t('party') $$,
  '42501', null, 'nor write the offer''s close');
select pg_temp.act_as(2);
select throws_ok(
  $$ select public.update_event(pg_temp.t('party'), 'Friendsgiving',
       event_starts_on => pg_temp.day(-1), event_time_zone => 'UTC',
       event_cost_per_head_cents => 100) $$,
  'RD007', 'event_not_found', 'Jordan, not the host, can''t set it');
reset role;
select results_eq(
  $$ select e.cost_per_head_cents from public.events e where e.id = pg_temp.t('party') $$,
  array[1500], 'it still reads $15');


-- Done when 8: a phone on 1.5 -----------------------------------------------------------------
-- It sends the fifteen and twelve arguments it always has, by name.

set local role authenticated;
select pg_temp.act_as(1);
select lives_ok(
  $$ select set_config('test.old_phone', public.create_event(
       event_group_id => pg_temp.t('usuals'), event_title => 'From 1.5',
       event_starts_at => null, event_starts_on => '2030-12-05', event_place_name => null,
       event_address => null, event_note => null, secret_santa_on => false,
       new_event_id => gen_random_uuid(), event_time_zone => 'America/Chicago',
       event_repeat_unit => null, event_repeat_every => null, bring_list_on => false,
       event_circle_id => null, event_guests_on => false)::text, true) $$,
  'a 1.5 phone still makes an event');
select results_eq(
  $$ select e.cost_per_head_cents from public.events e where e.id = pg_temp.t('old_phone') $$,
  array[null::integer], 'with no estimate');
select lives_ok(
  $$ select public.update_event(
       target_event_id => pg_temp.t('party'), event_title => 'Friendsgiving!',
       event_starts_at => null, event_starts_on => pg_temp.day(-1), event_place_name => null,
       event_address => null, event_note => null, secret_santa_on => false,
       event_time_zone => 'UTC', event_repeat_unit => null, event_repeat_every => null,
       bring_list_on => false) $$,
  'a 1.5 phone still edits an event');
select results_eq(
  $$ select e.title, e.cost_per_head_cents from public.events e where e.id = pg_temp.t('party') $$,
  $$ values ('Friendsgiving!'::text, 1500) $$,
  'and its edit keeps the estimate a newer phone set');
reset role;


-- Done when 2: the offer, to the host only, listing exactly who came ---------------------------

set local role authenticated;
select is(pg_temp.offers(1),
  array['Costed', 'Declined', 'Friendsgiving!', 'Moved'],
  'Sam''s Home offers the split for his events that ended yesterday with someone else Going; not lonely (nobody came), stale (more than three days ago) or soon (not over)');
select pg_temp.act_as(1);
select results_eq(
  $$ select x.user_id::uuid, x.display_name, x.is_host
       from public.my_split_offers() o,
            jsonb_to_recordset(o.came) as x(user_id text, display_name text, is_host boolean)
      where o.event_id = pg_temp.t('party') $$,
  $$ values (pg_temp.p(1), 'Sam'::text, true),
            (pg_temp.p(2), 'Jordan'::text, false),
            (pg_temp.p(4), 'Riley'::text, false) $$,
  'who came: Sam (the host), then Jordan and Riley, who were Going; not Alex (Maybe) or Morgan (no answer)');
select results_eq(
  $$ select o.group_id, o.cost_per_head_cents, o.total_cents
       from public.my_split_offers() o where o.event_id = pg_temp.t('party') $$,
  $$ values (pg_temp.t('usuals'), 1500, 0) $$,
  'with the group, the estimate, and nothing spent yet');
select is(pg_temp.offers(2), array['Jordans'],
  'Jordan''s Home offers only Jordan''s own event');
select is(pg_temp.offers(3), array[]::text[], 'Alex is offered nothing');
select is(pg_temp.offers(4), array[]::text[], 'nor is Riley, the claimed guest');
select is(pg_temp.offers(5), array[]::text[], 'nor is Casey');
reset role;
set local role anon;
select throws_ok(
  $$ select * from public.my_split_offers() $$,
  '42501', null, 'signed out: my_split_offers can''t be run');
reset role;


-- Done when 4: Not this time, a cost, or a split takes the offer away --------------------------

set local role authenticated;
select pg_temp.act_as(2);
select throws_ok(
  $$ select public.close_split_offer(pg_temp.t('declined')) $$,
  'RD007', 'event_not_found', 'Jordan can''t close Sam''s offer');
select pg_temp.act_as(5);
select throws_ok(
  $$ select public.close_split_offer(pg_temp.t('declined')) $$,
  'RD007', 'event_not_found', 'nor can Casey, who can''t see the event');
select pg_temp.act_as(1);
select lives_ok(
  $$ select public.close_split_offer(pg_temp.t('declined')) $$,
  'Sam says Not this time');
select lives_ok(
  $$ select public.close_split_offer(pg_temp.t('declined')) $$,
  'saying it again changes nothing');
select pg_temp.act_as(3);
select lives_ok(
  $$ select public.add_expense(gen_random_uuid(), pg_temp.t('costed'), 4000, 'Snacks',
       array[pg_temp.p(2), pg_temp.p(3)]) $$,
  'Alex adds a cost to costed');
select pg_temp.act_as(1);
select lives_ok(
  $$ select set_config('test.wings', (public.add_expense(gen_random_uuid(), pg_temp.t('soon'),
       3000, 'Wings', array[pg_temp.p(1), pg_temp.p(2)])).id::text, true) $$,
  'Sam adds a cost to soon');
select lives_ok(
  $$ select public.update_expense(pg_temp.t('wings'), pg_temp.t('moved'), 3000, 'Wings',
       array[pg_temp.p(1), pg_temp.p(2)]) $$,
  'and moves it onto moved');
select is(pg_temp.offers(1), array['Friendsgiving!'],
  'Not this time, a cost added by anyone and a cost moved onto the event each took their offer away');
reset role;
select is(
  (select count(*)::int from public.events e
    where e.id in (pg_temp.t('declined'), pg_temp.t('costed'), pg_temp.t('moved'))
      and e.split_offer_closed_at is not null),
  3, 'each closed on the server, so no phone shows it again');


-- Done when 3: the split adds up to the cent --------------------------------------------------
-- Split it is add_expense with the host as payer: $120.01 among Sam, Jordan and Riley.

set local role authenticated;
select pg_temp.act_as(1);
select lives_ok(
  $$ select set_config('test.split', (public.add_expense(gen_random_uuid(), pg_temp.t('party'),
       12001, 'Turkey and groceries', array[pg_temp.p(1), pg_temp.p(2), pg_temp.p(4)])).id::text, true) $$,
  'Sam splits $120.01 among who came');
reset role;
select results_eq(
  $$ select s.user_id, s.amount_cents, s.paid_at is not null
       from public.expense_shares s where s.expense_id = pg_temp.t('split')
      order by s.user_id $$,
  $$ values (pg_temp.p(1), 4001, true), (pg_temp.p(2), 4000, false), (pg_temp.p(4), 4000, false) $$,
  'each owes $40.00; Sam''s row is born paid and carries the leftover cent');
select is(
  (select sum(s.amount_cents)::int from public.expense_shares s
    where s.expense_id = pg_temp.t('split')),
  12001, 'the shares add up to the total');
set local role authenticated;
select is(pg_temp.offers(1), array[]::text[], 'and the split took the last offer away');
reset role;


-- A repeat's next event starts with no estimate ------------------------------------------------

set local role authenticated;
select pg_temp.act_as(1);
select set_config('test.weekly', public.create_event(pg_temp.t('usuals'), 'Weekly',
  event_starts_on => '2030-11-28', event_time_zone => 'UTC', event_repeat_unit => 'week',
  event_repeat_every => 1, event_cost_per_head_cents => 800)::text, true);
reset role;
update public.events set starts_on = pg_temp.day(-1) where id = pg_temp.t('weekly');
select is(public.make_next_repeats(), 1, 'the weekly event makes its next one');
select results_eq(
  $$ select e.cost_per_head_cents from public.events e
      where e.series_id = pg_temp.t('weekly') order by e.ends_at $$,
  array[800, null::integer],
  'which starts with no estimate: the host sets one on it if they want');


-- The functions' rules --------------------------------------------------------------------------

select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('my_split_offers', 'close_split_offer')
      and prosecdef
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  2, 'my_split_offers and close_split_offer run as their owner, with a fixed search path');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('events_estimate_by_functions', 'close_split_offer_on_cost')
      and not prosecdef
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  2, 'the two trigger functions run as their caller, with a fixed search path');
select ok(
  has_function_privilege('authenticated', 'public.my_split_offers()', 'execute')
  and has_function_privilege('authenticated', 'public.close_split_offer(uuid)', 'execute'),
  'signed in can run my_split_offers and close_split_offer');
select ok(
  not has_function_privilege('anon', 'public.close_split_offer(uuid)', 'execute')
  and not has_function_privilege('anon', 'public.my_split_offers()', 'execute'),
  'signed out can run neither');
select ok(
  not has_function_privilege('authenticated', 'public.events_estimate_by_functions()', 'execute')
  and not has_function_privilege('authenticated', 'public.close_split_offer_on_cost()', 'execute'),
  'nobody runs the trigger functions directly');

select * from finish();
rollback;
