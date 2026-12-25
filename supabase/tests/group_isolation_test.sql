-- Group isolation (Sprint 16): a person in one group reads nothing of
-- another, even when a friend is in both.
--
-- The people, set up inside this test's own transaction:
--   The Usuals (B): Sam (owner), Jordan, Riley and Casey. Sam's Game night has a
--                   bring list, a chat, a cost split with Jordan, RSVPs and
--                   a Secret Santa drawn between the four; Sam
--                   also sends a date poll Jordan votes in, and nudges
--                   Jordan about money.
--   Book Club (A):  Riley (owner) and Alex. Nothing in it but the two.
-- Riley is in both. Alex is in Book Club only. A stale bell row of Alex's in
-- The Usuals is written by hand, as if from a bug; he must not read it.
-- Each table is read as Jordan (a member of B, the control: every count is
-- above zero) and as Alex (every count of B's rows is zero). Signed-out and
-- no-profile callers are covered per table by the *_access_test.sql files.
begin;
create extension if not exists pgtap with schema extensions;
select plan(16);

-- From Sprint 16.7 the draw shuffles with gen_random_uuid(), which no seed
-- reaches, so every check here reads the pairs the draw made rather than
-- expecting some. The seed is left for anything else that uses random().
select setseed(0.75);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29);
update public.app_config set value = '3' where key = 'secret_santa_min_people';

set local role authenticated;

-- B: The Usuals -----------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.b', public.start_group('The Usuals')::text, true);
  perform set_config('test.b_code',
    (select i.code from public.group_invite(current_setting('test.b')::uuid) i), true);
  perform set_config('test.game', public.create_event(current_setting('test.b')::uuid,
    'Game night', event_starts_on => (current_date + 20), secret_santa_on => true,
    bring_list_on => true)::text, true);
end $$;

-- A: Book Club, and Riley joins B too.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.a', public.start_group('Book Club')::text, true);
  perform set_config('test.a_code',
    (select i.code from public.group_invite(current_setting('test.a')::uuid) i), true);
  perform public.join_group(current_setting('test.b_code'));
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.a_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.b_code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.b_code')); end $$;

-- Everyone in B says "I'm in", answers and writes a wish list.
do $$
declare
  person text;
begin
  foreach person in array array['1', '2', '4', '5'] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(person, 12, '0')), true);
    insert into public.rsvps (event_id, user_id, response)
    values (current_setting('test.game')::uuid, auth.uid(), 'going')
    on conflict (event_id, user_id) do update set response = excluded.response;
    insert into public.ss_participants (event_id, user_id, joined)
    values (current_setting('test.game')::uuid, auth.uid(), true);
    insert into public.ss_wishes (event_id, user_id, note)
    values (current_setting('test.game')::uuid, auth.uid(), 'Wishes ' || person);
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.add_ss_exclusion(current_setting('test.game')::uuid,
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000004');
  perform public.send_message(current_setting('test.game')::uuid, gen_random_uuid(), 'Bring snacks');
  perform set_config('test.slot',
    (public.add_slot(current_setting('test.game')::uuid, 'Chips')).id::text, true);
  perform public.add_expense(gen_random_uuid(), current_setting('test.game')::uuid, 3000, 'Pizza',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]);
  perform public.create_poll(current_setting('test.b')::uuid, null, 'Next one',
    array[current_date + 30, current_date + 31], null, 'UTC', null, null, null);
  perform public.send_balance_nudge('00000000-0000-4000-8000-000000000002',
    current_setting('test.b')::uuid);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.claim_slot(current_setting('test.slot')::uuid);
  perform public.set_chat_muted(current_setting('test.game')::uuid, false);
  perform public.vote_on_poll(
    (select o.id from public.date_poll_options o order by o.starts_on limit 1), true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin perform public.draw_secret_santa(current_setting('test.game')::uuid); end $$;

reset role;
insert into public.notifications (user_id, kind, group_id, actor_id, data)
values ('00000000-0000-4000-8000-000000000003', 'balance_nudge', current_setting('test.b')::uuid,
        '00000000-0000-4000-8000-000000000001', '{"amount_cents": 100}');

-- What group B holds, as each caller reads it: one count per table.
create function pg_temp.b_counts()
returns table (tbl text, n integer)
language sql
as $$
  select * from (values
    ('groups', (select count(*)::int from public.groups g where g.id = current_setting('test.b')::uuid)),
    ('memberships', (select count(*)::int from public.memberships m
                      where m.group_id = current_setting('test.b')::uuid)),
    ('group_invites', (select count(*)::int from public.group_invites i
                        where i.group_id = current_setting('test.b')::uuid)),
    ('profiles', (select count(*)::int from public.profiles p
                   where p.id in ('00000000-0000-4000-8000-000000000001',
                                  '00000000-0000-4000-8000-000000000002'))),
    ('events', (select count(*)::int from public.events)),
    ('rsvps', (select count(*)::int from public.rsvps)),
    ('date_poll_options', (select count(*)::int from public.date_poll_options)),
    ('date_poll_votes', (select count(*)::int from public.date_poll_votes)),
    ('event_messages', (select count(*)::int from public.event_messages)),
    ('event_chat_state', (select count(*)::int from public.event_chat_state)),
    ('expenses', (select count(*)::int from public.expenses)),
    ('expense_shares', (select count(*)::int from public.expense_shares)),
    ('slots', (select count(*)::int from public.slots)),
    ('secret_santa', (select count(*)::int from public.secret_santa)),
    ('ss_participants', (select count(*)::int from public.ss_participants)),
    ('ss_wishes', (select count(*)::int from public.ss_wishes)),
    ('ss_exclusions', (select count(*)::int from public.ss_exclusions)),
    ('ss_assignments', (select count(*)::int from public.ss_assignments)),
    ('notifications', (select count(*)::int from public.notifications n
                        where n.group_id = current_setting('test.b')::uuid)),
    ('reminders', (select count(*)::int from public.reminders)),
    ('nudges', (select count(*)::int from public.nudges))
  ) v(tbl, n);
$$;
grant execute on function pg_temp.b_counts() to authenticated;

-- The control: B's members read something of every table ---------------------------------
-- Jordan reads most; the exclusions and nudges are the host's and the
-- sender's, so Sam reads those.

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform set_config('test.jordan_zero',
    coalesce((select string_agg(tbl, ',') from pg_temp.b_counts() where n = 0), ''), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(
  (select string_agg(tbl, ', ' order by tbl) from pg_temp.b_counts()
    where n = 0 and tbl = any (string_to_array(current_setting('test.jordan_zero'), ','))),
  null,
  'Jordan and Sam, in The Usuals, between them read its rows in every group-scoped table'
);

-- Alex, in A only, reads nothing of B -------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is(
  (select string_agg(tbl || '=' || n, ', ' order by tbl) from pg_temp.b_counts() where n <> 0),
  null,
  'Alex, in Book Club only, reads not one row of The Usuals in any table: groups, memberships, invites, its people, events, RSVPs, polls, chat, costs and shares, the bring list, Secret Santa, notifications, reminders and nudges'
);
select results_eq(
  $$ select g.name from public.groups g order by g.name $$,
  $$ values ('Book Club'::text) $$,
  'Alex reads Book Club, and only Book Club'
);
select results_eq(
  $$ select m.user_id from public.memberships m order by m.user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid),
            ('00000000-0000-4000-8000-000000000004'::uuid) $$,
  'Alex reads Book Club''s two memberships, not Riley''s in The Usuals'
);
select is(
  (select count(*)::int from public.notifications), 0,
  'the stale bell row in The Usuals is not read by its owner, who isn''t in it'
);
select results_eq(
  $$ select group_id, name, role from public.my_groups() $$,
  $$ values (current_setting('test.a')::uuid, 'Book Club'::text, 'member'::text) $$,
  'my_groups lists Book Club alone'
);

-- B's server functions refuse Alex ------------------------------------------------------------

select throws_ok(
  $$ select * from public.money_balances(current_setting('test.b')::uuid) $$,
  'RD006', 'not_a_member', 'money_balances for The Usuals: not a member');
select throws_ok(
  $$ select * from public.money_activity(current_setting('test.b')::uuid) $$,
  'RD006', 'not_a_member', 'money_activity for The Usuals: not a member');
select throws_ok(
  $$ select * from public.balance_items('00000000-0000-4000-8000-000000000001',
                                        current_setting('test.b')::uuid) $$,
  'RD006', 'not_a_member', 'balance_items in The Usuals: not a member');
select throws_ok(
  $$ select public.mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe',
                             current_setting('test.b')::uuid) $$,
  'RD006', 'not_a_member', 'mark_paid in The Usuals: not a member');
select throws_ok(
  $$ select public.undo_mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe', now(),
                                  current_setting('test.b')::uuid) $$,
  'RD006', 'not_a_member', 'undo_mark_paid in The Usuals: not a member');
select throws_ok(
  $$ select public.send_balance_nudge('00000000-0000-4000-8000-000000000001',
                                      current_setting('test.b')::uuid) $$,
  'RD006', 'not_a_member', 'send_balance_nudge in The Usuals: not a member');
select throws_ok(
  $$ select public.create_poll(current_setting('test.b')::uuid, null, 'Sneaky',
       array[current_date + 30, current_date + 31], null, 'UTC', null, null, null) $$,
  'RD006', 'not_a_member', 'create_poll to The Usuals: not a member');
select throws_ok(
  $$ select public.set_group_muted(current_setting('test.b')::uuid, true) $$,
  'RD006', 'not_a_member', 'set_group_muted on The Usuals: not a member');
select is(
  (select count(*)::int from public.money_activity()), 0,
  'the v1 money_activity shows Alex nothing of The Usuals');

reset role;
select is(
  (select count(*)::int from public.memberships
    where group_id = current_setting('test.b')::uuid and muted),
  0,
  'and nobody''s membership of The Usuals was muted'
);

select * from finish();
rollback;
