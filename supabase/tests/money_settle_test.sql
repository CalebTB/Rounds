-- Money (Sprint 10): balances, mark paid both ways and Undo, the
-- balance_paid push, the balance nudge and its 24 hours, and the read
-- functions behind the Money tab.
--
-- The Usuals: Sam (owner), Jordan, Alex, Casey and Morgan. Book Club:
-- Riley, alone. Taylor has no profile.
-- The costs:
--   e..11  Groceries, Friendsgiving: Sam paid $10.00 for Sam, Jordan, Alex
--          (Jordan and Alex owe Sam 333 each)
--   e..12  Pizza, Pizza night (two weeks ago): Sam paid $6.00 for Sam and
--          Jordan (Jordan owes Sam 300)
--   e..13  Slices, Pizza night: Jordan paid $9.00 for Jordan, Sam and Alex
--          (Sam and Alex owe Jordan 300 each)
--   e..14  Firewood, Bonfire: Sam paid $4.00 for Sam and Morgan (Morgan owes
--          Sam 200)
--   e..15  S'mores, Bonfire: Casey paid $8.00 for Casey and Sam (Sam owes
--          Casey 400)
-- Then Morgan leaves and Sam removes Casey, both with unpaid shares.
-- now() is the transaction's start, so every mark here has the same paid_at.
-- Done when:
--   "Either side marks it paid, the other gets the push, and Undo puts it
--   back."
--   "A second nudge on the same day is refused by the server."
--   "Paying the last thing you owe ends on All square."
begin;
create extension if not exists pgtap with schema extensions;
select plan(64);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.party', public.create_event(
    current_setting('test.usuals')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 16:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.pizza', public.create_event(
    current_setting('test.usuals')::uuid, 'Pizza night',
    event_starts_on => current_date - 14, event_time_zone => 'UTC')::text, true);
  perform set_config('test.bonfire', public.create_event(
    current_setting('test.usuals')::uuid, 'Bonfire',
    event_starts_on => '2030-10-17', event_time_zone => 'UTC')::text, true);
end $$;
do $$
declare
  i integer;
begin
  foreach i in array array[2, 3, 5, 6] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.add_expense('e0000000-0000-4000-8000-000000000011',
    current_setting('test.party')::uuid, 1000, 'Groceries',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
          '00000000-0000-4000-8000-000000000003']::uuid[]);
  perform public.add_expense('e0000000-0000-4000-8000-000000000012',
    current_setting('test.pizza')::uuid, 600, 'Pizza',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]);
  perform public.add_expense('e0000000-0000-4000-8000-000000000014',
    current_setting('test.bonfire')::uuid, 400, 'Firewood',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000006']::uuid[]);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.add_expense('e0000000-0000-4000-8000-000000000013',
    current_setting('test.pizza')::uuid, 900, 'Slices',
    array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001',
          '00000000-0000-4000-8000-000000000003']::uuid[]);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin
  perform public.add_expense('e0000000-0000-4000-8000-000000000015',
    current_setting('test.bonfire')::uuid, 800, 'S''mores',
    array['00000000-0000-4000-8000-000000000005', '00000000-0000-4000-8000-000000000001']::uuid[]);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select lives_ok(
  $$ select public.leave_group(current_setting('test.usuals')::uuid) $$,
  'Morgan can leave while she owes Sam');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.remove_member(current_setting('test.usuals')::uuid,
       '00000000-0000-4000-8000-000000000005') $$,
  'Sam can remove Casey while he owes her');
reset role;
delete from public.notifications;
set local role authenticated;


-- Balances, as they stand ----------------------------------------------------------

select results_eq(
  $$ select person_id, display_name, i_owe_cents, they_owe_cents, nudged_at
       from public.money_balances() $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid, 'Alex'::text, 0::bigint, 333::bigint,
             null::timestamptz),
            ('00000000-0000-4000-8000-000000000005'::uuid, 'Casey', 400::bigint, 0::bigint, null),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'Jordan', 300::bigint, 633::bigint, null),
            ('00000000-0000-4000-8000-000000000006'::uuid, 'Morgan', 0::bigint, 200::bigint, null) $$,
  'Sam''s balances by name, nothing netted: he owes Jordan 300 and Jordan owes him 633; Casey and Morgan still read by name');
select results_eq(
  $$ select expense_id, event_title, note, expense_cents, people_count, share_cents, direction
       from public.balance_items('00000000-0000-4000-8000-000000000002') order by expense_id $$,
  $$ values ('e0000000-0000-4000-8000-000000000011'::uuid, 'Friendsgiving'::text, 'Groceries'::text,
             1000, 3, 333, 'they_owe'::text),
            ('e0000000-0000-4000-8000-000000000012'::uuid, 'Pizza night', 'Pizza', 600, 2, 300, 'they_owe'),
            ('e0000000-0000-4000-8000-000000000013'::uuid, 'Pizza night', 'Slices', 900, 3, 300, 'i_owe') $$,
  'behind the balance with Jordan: two of his shares on Sam''s costs, and Sam''s on Jordan''s');
select is(
  (select count(*)::int from public.balance_items('00000000-0000-4000-8000-000000000001')), 0,
  'nothing stands between Sam and himself');
select results_eq(
  $$ select expense_id, payer_name, my_share_cents, my_paid_at is not null, owed_to_me_cents,
            unpaid_user_ids
       from public.money_activity() order by expense_id $$,
  $$ values ('e0000000-0000-4000-8000-000000000011'::uuid, 'Sam'::text, 334, true, 666::bigint,
             array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003']::uuid[]),
            ('e0000000-0000-4000-8000-000000000012'::uuid, 'Sam', 300, true, 300::bigint,
             array['00000000-0000-4000-8000-000000000002']::uuid[]),
            ('e0000000-0000-4000-8000-000000000013'::uuid, 'Jordan', 300, false, 0::bigint, '{}'::uuid[]),
            ('e0000000-0000-4000-8000-000000000014'::uuid, 'Sam', 200, true, 200::bigint,
             array['00000000-0000-4000-8000-000000000006']::uuid[]),
            ('e0000000-0000-4000-8000-000000000015'::uuid, 'Casey', 400, false, 0::bigint, '{}'::uuid[]) $$,
  'Sam''s activity: every cost he paid or is in, with what is still owed to him');
select results_eq(
  $$ select display_name, amount_cents, paid_at is not null
       from public.expense_people('e0000000-0000-4000-8000-000000000015') $$,
  $$ values ('Casey'::text, 400, true), ('Sam', 400, false) $$,
  'who is in the s''mores, Casey (removed) first as payer, by name');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select expense_id, payer_name, my_share_cents, my_paid_at from public.money_activity() $$,
  $$ values ('e0000000-0000-4000-8000-000000000013'::uuid, 'Jordan'::text, 300, null::timestamptz),
            ('e0000000-0000-4000-8000-000000000011'::uuid, 'Sam', 333, null) $$,
  'Alex''s activity: the two costs he is in, newest first, and not the ones he isn''t');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select display_name, amount_cents, paid_at is not null, marked_by
       from public.expense_people('e0000000-0000-4000-8000-000000000011') $$,
  $$ values ('Sam'::text, 334, true, '00000000-0000-4000-8000-000000000001'::uuid),
            ('Alex', 333, false, null), ('Jordan', 333, false, null) $$,
  'Jordan reads who is in the groceries: Sam paid for it, then by name');
select results_eq(
  $$ select display_name, i_owe_cents, they_owe_cents from public.money_balances() $$,
  $$ values ('Alex'::text, 0::bigint, 300::bigint), ('Sam', 633::bigint, 300::bigint) $$,
  'Jordan''s side of the same balances');


-- The debtor marks it paid ------------------------------------------------------------

do $$ begin
  perform set_config('test.mark1',
    public.mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe')::text, true);
end $$;
select results_eq(
  $$ select m - 'paid_at', (m ->> 'paid_at')::timestamptz = now()
       from (select current_setting('test.mark1')::jsonb as m) x $$,
  $$ values ('{"person_id": "00000000-0000-4000-8000-000000000001", "direction": "i_owe",
               "amount_cents": 633, "share_count": 2,
               "event_titles": ["Friendsgiving", "Pizza night"]}'::jsonb, true) $$,
  'Jordan marks paid what he owes Sam: both his shares, 633 in all, their two events, and the moment Undo needs');
select results_eq(
  $$ select expense_id, paid_at = now(), marked_by from public.expense_shares
      where user_id = '00000000-0000-4000-8000-000000000002'
        and expense_id in ('e0000000-0000-4000-8000-000000000011', 'e0000000-0000-4000-8000-000000000012')
      order by expense_id $$,
  $$ values ('e0000000-0000-4000-8000-000000000011'::uuid, true, '00000000-0000-4000-8000-000000000002'::uuid),
            ('e0000000-0000-4000-8000-000000000012'::uuid, true, '00000000-0000-4000-8000-000000000002'::uuid) $$,
  'across both events, marked by Jordan');
select is(
  (select paid_at from public.expense_shares
    where expense_id = 'e0000000-0000-4000-8000-000000000013'
      and user_id = '00000000-0000-4000-8000-000000000001'),
  null, 'Sam''s share on Jordan''s slices is untouched: nothing is netted');
reset role;
select results_eq(
  $$ select user_id, event_id, actor_id, data - 'paid_at', data ->> 'paid_at'
       from public.notifications $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, null::uuid,
             '00000000-0000-4000-8000-000000000002'::uuid,
             '{"actor_name": "Jordan", "side": "debtor",
               "debtor_id": "00000000-0000-4000-8000-000000000002",
               "creditor_id": "00000000-0000-4000-8000-000000000001",
               "amount_cents": 633, "share_count": 2}'::jsonb,
             current_setting('test.mark1')::jsonb ->> 'paid_at') $$,
  'Done when: Sam, the other side, is told, with no event, the sum in cents and no note, as it spans two costs');
select is((select kind from public.notifications), 'balance_paid', 'as a balance_paid');
set local role authenticated;

select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe') $$,
  'RD036', 'nothing_to_mark', 'a second mark finds nothing left to mark');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select i_owe_cents, they_owe_cents from public.money_balances()
      where person_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values (300::bigint, 0::bigint) $$,
  'Sam''s balance with Jordan now: only what Sam owes him');


-- Undo -----------------------------------------------------------------------------------

select throws_ok(
  format($$ select public.undo_mark_paid('00000000-0000-4000-8000-000000000002', 'they_owe', %L) $$,
         current_setting('test.mark1')::jsonb ->> 'paid_at'),
  'RD037', 'nothing_to_undo', 'Sam can''t undo Jordan''s mark: only the person who marked');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  format($$ select public.undo_mark_paid('00000000-0000-4000-8000-000000000001', 'they_owe', %L) $$,
         current_setting('test.mark1')::jsonb ->> 'paid_at'),
  'RD037', 'nothing_to_undo', 'Undo the other way round finds nothing');
select throws_ok(
  format($$ select public.undo_mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe',
                     %L::timestamptz + interval '1 microsecond') $$,
         current_setting('test.mark1')::jsonb ->> 'paid_at'),
  'RD037', 'nothing_to_undo', 'Undo at another moment finds nothing');
select throws_ok(
  $$ select public.undo_mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe', null) $$,
  'RD037', 'nothing_to_undo', 'Undo with no moment finds nothing');
select throws_ok(
  $$ select public.undo_mark_paid('00000000-0000-4000-8000-000000000001', 'sideways', now()) $$,
  '23514', null, 'Undo with a direction that isn''t one is refused');
select is(
  public.undo_mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe',
    (current_setting('test.mark1')::jsonb ->> 'paid_at')::timestamptz),
  2, 'Done when: Jordan''s Undo puts both shares back');
select results_eq(
  $$ select count(*)::int from public.expense_shares
      where user_id = '00000000-0000-4000-8000-000000000002'
        and paid_at is null and marked_by is null $$,
  $$ values (2) $$,
  'both unpaid again, with nobody marked');
reset role;
select is((select count(*)::int from public.notifications), 0,
  'Sam''s balance_paid row is gone, and nobody was told anything new');
set local role authenticated;
select throws_ok(
  format($$ select public.undo_mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe', %L) $$,
         current_setting('test.mark1')::jsonb ->> 'paid_at'),
  'RD037', 'nothing_to_undo', 'a second Undo finds nothing');


-- The creditor marks it paid ---------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select (m ->> 'amount_cents')::int, (m ->> 'share_count')::int, m ->> 'direction'
       from (select public.mark_paid('00000000-0000-4000-8000-000000000003', 'they_owe') as m) x $$,
  $$ values (333, 1, 'they_owe'::text) $$,
  'Sam marks paid what Alex owes him');
reset role;
select results_eq(
  $$ select user_id, actor_id, data - 'paid_at' from public.notifications $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid, '00000000-0000-4000-8000-000000000001'::uuid,
             '{"actor_name": "Sam", "side": "creditor",
               "debtor_id": "00000000-0000-4000-8000-000000000003",
               "creditor_id": "00000000-0000-4000-8000-000000000001",
               "amount_cents": 333, "share_count": 1,
               "expense_id": "e0000000-0000-4000-8000-000000000011",
               "note": "Groceries", "title": "Friendsgiving"}'::jsonb) $$,
  'Done when: Alex, the other side, is told, with what it was for and the event, as it is one cost');
delete from public.notifications;
set local role authenticated;
select throws_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000011',
       current_setting('test.party')::uuid, 1200, 'Groceries',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD034', 'share_paid', 'with Alex''s share paid, the groceries can''t be changed');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select display_name, i_owe_cents from public.money_balances() $$,
  $$ values ('Jordan'::text, 300::bigint) $$,
  'Alex has one thing left: 300 to Jordan');
select lives_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000002', 'i_owe') $$,
  'Alex pays Jordan and marks it');
select is((select count(*)::int from public.money_balances()), 0,
  'Done when: paying the last thing he owes leaves Alex all square');
reset role;
select results_eq(
  $$ select user_id, data ->> 'side', data ->> 'note', data ->> 'title' from public.notifications $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'debtor'::text, 'Slices'::text, 'Pizza night'::text) $$,
  'Jordan is told Alex paid him for the slices');
delete from public.notifications;
set local role authenticated;


-- People who left, and people who were never in ---------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe') $$,
  'RD036', 'nothing_to_mark', 'Morgan, who left, can''t mark her share paid any more');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000006') $$,
  'RD017', 'nothing_to_nudge', 'Sam can''t nudge Morgan, who left');
select lives_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000006', 'they_owe') $$,
  'but he can mark what she owes him paid: it stays on the books');
select lives_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000005', 'i_owe') $$,
  'and mark paid what he owes Casey, who was removed');
reset role;
select is((select count(*)::int from public.notifications), 0,
  'neither Morgan nor Casey is told: they are no longer in the group');
select is(
  (select count(*)::int from public.expense_shares
    where expense_id in ('e0000000-0000-4000-8000-000000000014', 'e0000000-0000-4000-8000-000000000015')
      and paid_at is null),
  0, 'both shares are paid');
set local role authenticated;

select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe') $$,
  'RD036', 'nothing_to_mark', 'Sam can''t mark anything with himself');
select throws_ok(
  $$ select public.mark_paid(null, 'i_owe') $$,
  'RD036', 'nothing_to_mark', 'nor with nobody');
select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000003', 'they_owe') $$,
  'RD036', 'nothing_to_mark', 'nor what Alex no longer owes');
select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000002', 'both') $$,
  '23514', 'direction must be i_owe or they_owe', 'a direction must be i_owe or they_owe');
select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000002', null) $$,
  '23514', 'direction must be i_owe or they_owe', 'and must be sent');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000002', 'they_owe') $$,
  'RD036', 'nothing_to_mark', 'Riley, outside, has nothing to mark with Jordan');
select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe') $$,
  'RD036', 'nothing_to_mark', 'nor with Sam');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000001', 'they_owe') $$,
  'RD036', 'nothing_to_mark', 'nor Taylor, with no profile');


-- The balance nudge ----------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000002') $$,
  'Sam nudges Jordan, who owes him 633');
select results_eq(
  $$ select from_user, to_user, kind, event_id from public.nudges $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, '00000000-0000-4000-8000-000000000002'::uuid,
             'balance'::text, null::uuid) $$,
  'a balance nudge with no event, which Sam reads back');
reset role;
select results_eq(
  $$ select user_id, kind, event_id, actor_id, data from public.notifications $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'balance_nudge'::text, null::uuid,
             '00000000-0000-4000-8000-000000000001'::uuid,
             '{"actor_name": "Sam", "amount_cents": 633}'::jsonb) $$,
  'Jordan is told, with what he owes Sam in cents');
set local role authenticated;
select results_eq(
  $$ select nudged_at = now() from public.money_balances()
      where person_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values (true) $$,
  'Sam''s balance with Jordan shows when he nudged');

select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000002') $$,
  'RD016', 'nudge_too_soon', 'Done when: a second nudge on the same day is refused by the server');
reset role;
update public.nudges set sent_at = now() - interval '23 hours 59 minutes';
set local role authenticated;
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000002') $$,
  'RD016', 'nudge_too_soon', 'still refused a minute short of 24 hours');
reset role;
update public.nudges set sent_at = now() - interval '24 hours 1 minute';
set local role authenticated;
select lives_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000002') $$,
  'allowed again once 24 hours have passed');
select is((select count(*)::int from public.nudges), 2, 'two nudges, a day apart');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000001') $$,
  'the 24 hours are per sender and person: Jordan can nudge Sam, who owes him 300');
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000003') $$,
  'RD017', 'nothing_to_nudge', 'Jordan can''t nudge Alex, who has paid him');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000003') $$,
  'RD017', 'nothing_to_nudge', 'Sam can''t nudge Alex, who owes him nothing now');
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000005') $$,
  'RD017', 'nothing_to_nudge', 'nor Casey, whom he owed, not the other way');
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000001') $$,
  'RD017', 'nothing_to_nudge', 'nor himself');
select throws_ok(
  $$ select public.send_balance_nudge(null) $$,
  'RD017', 'nothing_to_nudge', 'nor nobody');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000002') $$,
  'RD017', 'nothing_to_nudge', 'Riley, outside, can''t nudge Jordan');
reset role;
select results_eq(
  $$ select user_id, kind, actor_id from public.notifications order by created_at, user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'balance_nudge'::text,
             '00000000-0000-4000-8000-000000000002'::uuid),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'balance_nudge',
             '00000000-0000-4000-8000-000000000001'::uuid),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'balance_nudge',
             '00000000-0000-4000-8000-000000000001'::uuid) $$,
  'each nudge that went through told its person once, and none that was refused told anyone');
select is((select count(*)::int from public.notifications where user_id = actor_id), 0,
  'nobody is ever told about their own mark or nudge');

select * from finish();
rollback;
