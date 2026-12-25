-- Sprint 17 follow-up: settling up on one event (a one-off, or a guest's
-- group event) through the money functions' target_event_id; profile photos
-- between people on the same guests event; and resolve_report on a line in
-- a one-off's chat.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner) and Alex.
--   Game night  Sam's one-off, Nov 20 2030. Jordan and Taylor answered on the
--               web and claimed their rows; neither shares a group with Sam
--   Usuals BBQ  The Usuals plus guests, Jul 4 2030. Riley is its claimed guest
--   Trivia      The Usuals only, Nov 25 2030
--   Morgan is on nothing.
begin;
create extension if not exists pgtap with schema extensions;
select plan(42);
-- Storage says which call it is making; the app opens a photo with a signed link.
set local "storage.operation" to 'storage.object.sign';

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

-- How many of person m's profile photos person n can read.
create function pg_temp.photos_seen(n integer, m integer)
returns integer
language plpgsql
as $$
declare
  c integer;
begin
  perform pg_temp.act_as(n);
  select count(*)::int into c
    from storage.objects o
   where o.bucket_id = 'profile-photos'
     and o.name = pg_temp.p(m)::text || '/face.jpg';
  return c;
end;
$$;

grant execute on all functions in schema pg_temp to anon, authenticated, service_role;

-- Setup ------------------------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  (pg_temp.p(1), 'Sam', 3, 14),
  (pg_temp.p(2), 'Jordan', 7, 2),
  (pg_temp.p(3), 'Alex', 11, 30),
  (pg_temp.p(4), 'Riley', 1, 9),
  (pg_temp.p(6), 'Morgan', 12, 25),
  (pg_temp.p(7), 'Taylor', 6, 1);

insert into storage.objects (bucket_id, name, owner)
select 'profile-photos', pg_temp.p(n)::text || '/face.jpg', pg_temp.p(n)
  from unnest(array[1, 2, 3, 4, 6, 7]) n;

set local role authenticated;
do $$
begin
  perform pg_temp.act_as(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code', (select g.code from public.group_invite(pg_temp.t('usuals')) g), true);
  perform pg_temp.act_as(3);
  perform public.join_group(pg_temp.s('code'));
  perform pg_temp.act_as(1);
  perform set_config('test.game', public.create_event(null, 'Game night',
    event_starts_at => '2030-11-20 19:00-06')::text, true);
  perform set_config('test.game_link', public.event_link(pg_temp.t('game')), true);
  perform set_config('test.bbq', public.create_event(pg_temp.t('usuals'), 'Usuals BBQ',
    event_starts_on => '2030-07-04', event_guests_on => true)::text, true);
  perform set_config('test.bbq_link', public.event_link(pg_temp.t('bbq')), true);
  perform set_config('test.trivia', public.create_event(pg_temp.t('usuals'), 'Trivia',
    event_starts_on => '2030-11-25')::text, true);
end
$$;
reset role;
set local role service_role;
do $$
begin
  perform set_config('test.jordan_tok', public.guest_answer(pg_temp.s('game_link'), null,
    'Jordan', 'going', 0, '192.0.2.2') ->> 'token', true);
  perform set_config('test.taylor_tok', public.guest_answer(pg_temp.s('game_link'), null,
    'Taylor', 'going', 0, '192.0.2.7') ->> 'token', true);
  perform set_config('test.riley_tok', public.guest_answer(pg_temp.s('bbq_link'), null,
    'Riley', 'going', 0, '192.0.2.4') ->> 'token', true);
end
$$;
reset role;
set local role authenticated;
do $$
begin
  perform pg_temp.act_as(2);
  perform public.claim_guest(pg_temp.s('game_link'), pg_temp.s('jordan_tok'));
  perform pg_temp.act_as(7);
  perform public.claim_guest(pg_temp.s('game_link'), pg_temp.s('taylor_tok'));
  perform pg_temp.act_as(4);
  perform public.claim_guest(pg_temp.s('bbq_link'), pg_temp.s('riley_tok'));
end
$$;

-- A cost on a one-off is split among the host and its claimed guests --------------------------

select pg_temp.act_as(1);
select lives_ok(
  $$ select public.add_expense(gen_random_uuid(), pg_temp.t('game'), 6000, 'Pizza',
       array[pg_temp.p(1), pg_temp.p(2), pg_temp.p(7)]) $$,
  'the host splits a cost on the one-off with the two claimed guests');
select throws_ok(
  $$ select public.add_expense(gen_random_uuid(), pg_temp.t('game'), 900, 'Cards',
       array[pg_temp.p(1), pg_temp.p(3)]) $$,
  'RD023', 'member_not_found', 'but not with Alex, a groupmate who isn''t on it');
select pg_temp.act_as(1);
select lives_ok(
  $$ select public.add_expense(gen_random_uuid(), pg_temp.t('bbq'), 3000, 'Burgers',
       array[pg_temp.p(1), pg_temp.p(3), pg_temp.p(4)]) $$,
  'on a group event with guests, a claimed guest is in the split with the members');

-- Balances on one event -------------------------------------------------------------------------

select pg_temp.act_as(2);
select results_eq(
  $$ select person_id, display_name, i_owe_cents, they_owe_cents
       from public.money_balances(target_group_id => null, target_event_id => pg_temp.t('game')) $$,
  $$ values (pg_temp.p(1), 'Sam'::text, 2000::bigint, 0::bigint) $$,
  'a claimed guest reads their balance on the one-off: what they owe the host'
);
select results_eq(
  $$ select share_cents, direction
       from public.balance_items(pg_temp.p(1), null, pg_temp.t('game')) $$,
  $$ values (2000, 'i_owe'::text) $$,
  'and the share behind it'
);
select is(
  (select count(*)::int from public.money_activity(null, pg_temp.t('game'))), 1,
  'and the cost in the event''s activity');
select pg_temp.act_as(1);
select results_eq(
  $$ select person_id, they_owe_cents
       from public.money_balances(null, pg_temp.t('game')) order by display_name $$,
  $$ values (pg_temp.p(2), 2000::bigint), (pg_temp.p(7), 2000::bigint) $$,
  'the host reads what each claimed guest owes them on the one-off'
);

-- A guest never sees a group balance ------------------------------------------------------------

select pg_temp.act_as(2);
select throws_ok($$ select * from public.money_balances(pg_temp.t('usuals')) $$,
  'RD006', 'not_a_member', 'a one-off''s guest reads no group''s balances');
select throws_ok($$ select * from public.money_balances(null, pg_temp.t('trivia')) $$,
  'RD007', 'event_not_found', 'nor an event they don''t reach');
select throws_ok($$ select * from public.money_balances(pg_temp.t('usuals'), pg_temp.t('game')) $$,
  '22023', null, 'a group and an event together is refused');
select is((select count(*)::int from public.money_balances()), 0,
  'and the one-off''s share is in no group balance of theirs');
select pg_temp.act_as(4);
select throws_ok($$ select * from public.money_balances(pg_temp.t('usuals')) $$,
  'RD006', 'not_a_member', 'a guest on a group event reads no balance of the group');
select throws_ok($$ select * from public.money_activity(pg_temp.t('usuals')) $$,
  'RD006', 'not_a_member', 'nor its activity');
select results_eq(
  $$ select person_id, i_owe_cents from public.money_balances(null, pg_temp.t('bbq')) $$,
  $$ values (pg_temp.p(1), 1000::bigint) $$,
  'but reads their own balance on that event'
);
select pg_temp.act_as(1);
select results_eq(
  $$ select person_id, they_owe_cents from public.money_balances(pg_temp.t('usuals'))
      order by display_name $$,
  $$ values (pg_temp.p(3), 1000::bigint), (pg_temp.p(4), 1000::bigint) $$,
  'a member''s group balances still count the guest''s share on the group''s event'
);

-- Settling on a one-off, as the claimed guest and as the host --------------------------------------

select pg_temp.act_as(1);
select lives_ok($$ select public.send_balance_nudge(pg_temp.p(7), null, pg_temp.t('game')) $$,
  'the host nudges a claimed guest about the one-off');
reset role;
select results_eq(
  $$ select n.kind, n.event_id, n.group_id from public.notifications n
      where n.user_id = pg_temp.p(7) and n.kind = 'balance_nudge' $$,
  $$ values ('balance_nudge'::text, pg_temp.t('game'), null::uuid) $$,
  'the nudge is about the event, with no group'
);
set local role authenticated;
select pg_temp.act_as(2);
select throws_ok($$ select public.send_balance_nudge(pg_temp.p(1), null, pg_temp.t('game')) $$,
  'RD017', 'nothing_to_nudge', 'a guest who owes can''t nudge the host for it');
select is(
  (public.mark_paid(pg_temp.p(1), 'i_owe', null, pg_temp.t('game')) ->> 'amount_cents')::int, 2000,
  'a claimed guest marks what they owed the host on the one-off paid');
reset role;
select results_eq(
  $$ select n.event_id, n.group_id, n.data ->> 'side' from public.notifications n
      where n.user_id = pg_temp.p(1) and n.kind = 'balance_paid' $$,
  $$ values (pg_temp.t('game'), null::uuid, 'debtor'::text) $$,
  'and the host is told, about the event, with no group'
);
set local role authenticated;
select pg_temp.act_as(2);
select is(
  public.undo_mark_paid(pg_temp.p(1), 'i_owe',
    (select s.paid_at from public.expense_shares s
       join public.expenses x on x.id = s.expense_id
      where x.event_id = pg_temp.t('game') and s.user_id = pg_temp.p(2)),
    null, pg_temp.t('game')),
  1, 'the guest puts it back');
reset role;
select is(
  (select count(*)::int from public.notifications where user_id = pg_temp.p(1) and kind = 'balance_paid'),
  0, 'and the host''s row goes with it');
set local role authenticated;
select pg_temp.act_as(1);
select is(
  (public.mark_paid(pg_temp.p(2), 'they_owe', null, pg_temp.t('game')) ->> 'share_count')::int, 1,
  'the host marks Jordan''s share paid');
select is(
  (public.mark_paid(pg_temp.p(7), 'they_owe', null, pg_temp.t('game')) ->> 'share_count')::int, 1,
  'and Taylor''s');
select is((select count(*)::int from public.money_balances(null, pg_temp.t('game'))), 0,
  'the one-off is settled: all paid back');
select throws_ok($$ select public.mark_paid(pg_temp.p(2), 'they_owe', null, pg_temp.t('game')) $$,
  'RD036', 'nothing_to_mark', 'nothing is left to mark');
select pg_temp.act_as(4);
select is(
  (public.mark_paid(pg_temp.p(1), 'i_owe', null, pg_temp.t('bbq')) ->> 'amount_cents')::int, 1000,
  'a guest on a group event settles their share on that event');
select pg_temp.act_as(1);
select results_eq(
  $$ select person_id, they_owe_cents from public.money_balances(pg_temp.t('usuals')) $$,
  $$ values (pg_temp.p(3), 1000::bigint) $$,
  'and the host''s group balance no longer counts it'
);
select pg_temp.act_as(6);
select throws_ok($$ select public.mark_paid(pg_temp.p(1), 'i_owe', null, pg_temp.t('game')) $$,
  'RD007', 'event_not_found', 'someone not on the event can''t settle on it');

-- Profile photos between people on the same guests event ---------------------------------------

select results_eq(
  $$ select pg_temp.photos_seen(2, 1), pg_temp.photos_seen(1, 2), pg_temp.photos_seen(7, 2) $$,
  $$ values (1, 1, 1) $$,
  'Jordan (a claimed guest) and Sam (the host) read each other''s photo, and so do two guests'
);
select results_eq(
  $$ select pg_temp.photos_seen(4, 1), pg_temp.photos_seen(3, 4), pg_temp.photos_seen(4, 3) $$,
  $$ values (1, 1, 0) $$,
  'a guest on a group event reads the host''s photo, a member reads the guest''s, but the guest doesn''t read a member who never answered'
);
select pg_temp.act_as(3);
insert into public.rsvps (event_id, user_id, response) values (pg_temp.t('bbq'), pg_temp.p(3), 'going');
select is(pg_temp.photos_seen(4, 3), 1, 'once Alex answers the event, its guest reads his photo');
select results_eq(
  $$ select pg_temp.photos_seen(2, 3), pg_temp.photos_seen(2, 4), pg_temp.photos_seen(4, 2),
            pg_temp.photos_seen(6, 1), pg_temp.photos_seen(6, 2), pg_temp.photos_seen(3, 2) $$,
  $$ values (0, 0, 0, 0, 0, 0) $$,
  'nobody reads the photo of someone they share no group or guests event with'
);
select pg_temp.act_as(2);
select public.leave_event(pg_temp.t('game'));
select results_eq(
  $$ select pg_temp.photos_seen(2, 1), pg_temp.photos_seen(1, 2) $$,
  $$ values (0, 0) $$,
  'once Jordan leaves the one-off, neither reads the other''s photo'
);
select results_eq(
  $$ select pg_temp.photos_seen(7, 1), pg_temp.photos_seen(1, 7) $$,
  $$ values (1, 1) $$,
  'Taylor, still on it, and Sam still do'
);
select ok(
  has_function_privilege('authenticated', 'public.shares_event_with(uuid)', 'execute')
  and not has_function_privilege('anon', 'public.shares_event_with(uuid)', 'execute'),
  'shares_event_with: signed in only'
);

-- resolve_report on a one-off's chat -------------------------------------------------------------

select pg_temp.act_as(7);
select set_config('test.taylor_line',
  (public.send_message(pg_temp.t('game'), gen_random_uuid(), 'Rude words')).id::text, true);
select pg_temp.act_as(1);
select set_config('test.sam_line',
  (public.send_message(pg_temp.t('game'), gen_random_uuid(), 'House rules')).id::text, true);
select set_config('test.report_taylor', public.report_message(pg_temp.t('taylor_line'))::text, true);
select pg_temp.act_as(7);
select set_config('test.report_sam', public.report_message(pg_temp.t('sam_line'))::text, true);
reset role;
select throws_ok(
  $$ select public.resolve_report(pg_temp.t('report_sam'), 'remove_member') $$,
  'RD022', 'owner_must_transfer', 'a one-off''s host can''t be taken off it');
select lives_ok(
  $$ select public.resolve_report(pg_temp.t('report_taylor'), 'remove_member') $$,
  'a reported guest in a one-off''s chat is taken off it');
select results_eq(
  $$ select (select count(*)::int from public.event_guests
              where event_id = pg_temp.t('game') and user_id = pg_temp.p(7)),
            (select resolution from public.reports where id = pg_temp.t('report_taylor')) $$,
  $$ values (0, 'member_removed'::text) $$,
  'their guest row is gone and the report reads member_removed'
);
set local role authenticated;
select is(pg_temp.photos_seen(7, 1), 0, 'and Taylor no longer reaches the one-off, nor the host''s photo');
reset role;
select ok(
  not has_function_privilege('authenticated', 'public.event_guest_reach(uuid[])', 'execute')
  and not has_function_privilege('anon', 'public.event_guest_reach(uuid[])', 'execute')
  and has_function_privilege('service_role', 'public.event_guest_reach(uuid[])', 'execute'),
  'event_guest_reach: the service role only (send-push)'
);
select results_eq(
  $$ select event_id, user_id from public.event_guest_reach(
       array[pg_temp.t('game'), pg_temp.t('bbq'), pg_temp.t('trivia')]) order by 1, 2 $$,
  $$ select * from (values (pg_temp.t('game'), pg_temp.p(1)), (pg_temp.t('bbq'), pg_temp.p(4))) v(e, u)
      order by 1, 2 $$,
  'event_guest_reach: the one-off''s host and the claimed guests still on, not members'
);

select * from finish();
rollback;
