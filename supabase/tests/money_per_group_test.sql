-- Money, per group (Sprint 16): the target_group_id overloads of
-- money_balances, money_activity, balance_items, mark_paid, undo_mark_paid
-- and send_balance_nudge read and settle only that group's costs. The v1
-- ones still sum across every group.
--
-- The people, set up inside this test's own transaction:
--   Sam and Jordan are both in The Usuals (Sam's, joined first) and Work
--   Friends (Jordan's). Morgan is in Work Friends only.
--   The Usuals:   Sam pays 3000 for Trivia, split with Jordan: Jordan owes 1500.
--   Work Friends: Sam pays 2000 for Lunch, split with Jordan: Jordan owes 1000.
--                 Jordan pays 1000 for Coffee, split with Sam: Sam owes 500.
begin;
create extension if not exists pgtap with schema extensions;
select plan(28);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.usuals_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.trivia', public.create_event(current_setting('test.usuals')::uuid,
    'Trivia', event_starts_on => current_date + 3)::text, true);
end $$;
reset role;
update public.memberships set joined_at = now() - interval '30 days'
 where group_id = current_setting('test.usuals')::uuid;
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.join_group(current_setting('test.usuals_code'));
  perform set_config('test.work', public.start_group('Work Friends')::text, true);
  perform set_config('test.work_code',
    (select i.code from public.group_invite(current_setting('test.work')::uuid) i), true);
  perform set_config('test.lunch', public.create_event(current_setting('test.work')::uuid,
    'Lunch', event_starts_on => current_date + 4)::text, true);
end $$;
reset role;
update public.memberships set joined_at = now() - interval '29 days'
 where group_id = current_setting('test.usuals')::uuid
   and user_id = '00000000-0000-4000-8000-000000000002';
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.work_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.join_group(current_setting('test.work_code'));
  perform public.add_expense(gen_random_uuid(), current_setting('test.trivia')::uuid, 3000, 'Trivia fee',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]);
  perform public.add_expense(gen_random_uuid(), current_setting('test.lunch')::uuid, 2000, 'Tacos',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.add_expense(gen_random_uuid(), current_setting('test.lunch')::uuid, 1000, 'Coffee',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]);
end $$;

-- Reading, per group ----------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select person_id, display_name, i_owe_cents, they_owe_cents
       from public.money_balances(current_setting('test.usuals')::uuid) $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 'Jordan'::text, 0::bigint, 1500::bigint) $$,
  'The Usuals: Jordan owes Sam 1500, Sam owes him nothing'
);
select results_eq(
  $$ select person_id, i_owe_cents, they_owe_cents
       from public.money_balances(current_setting('test.work')::uuid) $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, 500::bigint, 1000::bigint) $$,
  'Work Friends: Sam owes Jordan 500, Jordan owes Sam 1000'
);
select results_eq(
  $$ select i_owe_cents, they_owe_cents from public.money_balances() $$,
  $$ values (500::bigint, 2500::bigint) $$,
  'the v1 money_balances still sums both groups'
);
select results_eq(
  $$ select note from public.money_activity(current_setting('test.usuals')::uuid) $$,
  $$ values ('Trivia fee'::text) $$,
  'money_activity for The Usuals: its one cost'
);
select set_eq(
  $$ select note from public.money_activity(current_setting('test.work')::uuid) $$,
  $$ values ('Tacos'::text), ('Coffee') $$,
  'money_activity for Work Friends: its two costs'
);
select is((select count(*)::int from public.money_activity()), 3,
  'the v1 money_activity still lists all three');
select set_eq(
  $$ select note, direction, share_cents
       from public.balance_items('00000000-0000-4000-8000-000000000002',
                                 current_setting('test.work')::uuid) $$,
  $$ values ('Tacos'::text, 'they_owe'::text, 1000), ('Coffee', 'i_owe', 500) $$,
  'balance_items with Jordan in Work Friends: Tacos and Coffee only'
);
select results_eq(
  $$ select note from public.balance_items('00000000-0000-4000-8000-000000000002',
                                           current_setting('test.usuals')::uuid) $$,
  $$ values ('Trivia fee'::text) $$,
  'balance_items with Jordan in The Usuals: Trivia only'
);

-- Settling one group ----------------------------------------------------------------------

select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000002', 'i_owe',
                             current_setting('test.usuals')::uuid) $$,
  'RD036', 'nothing_to_mark',
  'Sam owes Jordan nothing in The Usuals, though he does in Work Friends'
);
do $$ begin
  perform set_config('test.marked', public.mark_paid('00000000-0000-4000-8000-000000000002',
    'they_owe', current_setting('test.usuals')::uuid)::text, true);
end $$;
select is(
  (current_setting('test.marked')::jsonb - 'paid_at'),
  jsonb_build_object('person_id', '00000000-0000-4000-8000-000000000002', 'direction', 'they_owe',
                     'amount_cents', 1500, 'share_count', 1, 'event_titles', jsonb_build_array('Trivia')),
  'marking what Jordan owes in The Usuals marks Trivia''s share alone'
);
select results_eq(
  $$ select they_owe_cents from public.money_balances(current_setting('test.work')::uuid) $$,
  $$ values (1000::bigint) $$,
  'Work Friends'' 1000 is still owed'
);
select is((select count(*)::int from public.money_balances(current_setting('test.usuals')::uuid)), 0,
  'and The Usuals is settled');

reset role;
select results_eq(
  $$ select user_id, group_id, (data ->> 'amount_cents')::int from public.notifications
      where kind = 'balance_paid' $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, current_setting('test.usuals')::uuid, 1500) $$,
  'Jordan is told, in The Usuals'
);
set local role authenticated;

select throws_ok(
  format($$ select public.undo_mark_paid('00000000-0000-4000-8000-000000000002', 'they_owe',
                                          %L::timestamptz, %L::uuid) $$,
         current_setting('test.marked')::jsonb ->> 'paid_at', current_setting('test.work')),
  'RD037', 'nothing_to_undo',
  'Undo in the wrong group finds nothing'
);
select is(
  public.undo_mark_paid('00000000-0000-4000-8000-000000000002', 'they_owe',
                        (current_setting('test.marked')::jsonb ->> 'paid_at')::timestamptz,
                        current_setting('test.usuals')::uuid),
  1,
  'Undo in The Usuals puts Trivia''s share back'
);
reset role;
select is((select count(*)::int from public.notifications where kind = 'balance_paid'), 0,
  'and deletes its balance_paid row');
set local role authenticated;

-- Nudging, per group ------------------------------------------------------------------------

select lives_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000002',
                                      current_setting('test.work')::uuid) $$,
  'Sam nudges Jordan about Work Friends'
);
reset role;
select results_eq(
  $$ select user_id, group_id, (data ->> 'amount_cents')::int from public.notifications
      where kind = 'balance_nudge' $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, current_setting('test.work')::uuid, 1000) $$,
  'Jordan is told he owes 1000, in Work Friends, not the 2500 across both'
);
set local role authenticated;
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000002',
                                      current_setting('test.usuals')::uuid) $$,
  'RD016', 'nudge_too_soon',
  'a second nudge in another group within 24 hours is too soon, as one pair'
);
select ok(
  (select nudged_at is not null from public.money_balances(current_setting('test.usuals')::uuid)),
  'nudged_at shows in both groups'
);
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000006',
                                      current_setting('test.work')::uuid) $$,
  'RD017', 'nothing_to_nudge',
  'Morgan owes Sam nothing in Work Friends'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000001',
                                      current_setting('test.usuals')::uuid) $$,
  'RD017', 'nothing_to_nudge',
  'Sam owes Jordan nothing in The Usuals, so Jordan can''t nudge him there'
);

-- The v1 mark_paid, across both ---------------------------------------------------------------

select is(
  (public.mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe') ->> 'amount_cents')::int,
  2500,
  'the v1 mark_paid still marks both groups'' shares'
);
reset role;
select results_eq(
  $$ select user_id, group_id from public.notifications where kind = 'balance_paid' $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, current_setting('test.usuals')::uuid) $$,
  'its row goes to the oldest group Sam shares with Jordan, by Sam''s joined_at'
);

-- Morgan, in Work Friends only, and bad callers -------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is((select count(*)::int from public.money_activity(current_setting('test.work')::uuid)), 0,
  'Morgan, in no cost, sees no activity in Work Friends');
select throws_ok(
  $$ select * from public.money_balances(null) $$,
  'RD006', 'not_a_member', 'a null group is not one of yours');

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select * from public.money_balances(current_setting('test.work')::uuid) $$,
  'RD001', 'not_signed_in', 'no caller: refused');

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select * from public.money_activity(current_setting('test.work')::uuid) $$,
  '42501', null, 'signed out: cannot run the group overloads');

select * from finish();
rollback;
