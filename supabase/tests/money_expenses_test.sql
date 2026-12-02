-- Money (Sprint 10): adding, changing and deleting a cost, the even split,
-- the expense_new push, and the guard on deleting an event.
--
-- The Usuals: Sam (owner), Jordan, Alex, Casey and Morgan. Morgan leaves
-- partway. Book Club: Riley, alone, with Book swap. Taylor has no profile.
-- Sam's events: Friendsgiving (2030), Last weekend (a week ago), Called off
-- (cancelled), Brunch (gets a cost, then is cancelled) and Game night (a date
-- poll with no day).
-- now() is the transaction's start, so every row made here has the same
-- created_at and paid_at.
-- Done when:
--   "$10 split three ways adds up to exactly $10, with the extra cent on the
--   payer."
begin;
create extension if not exists pgtap with schema extensions;
select plan(80);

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
  perform set_config('test.gone', public.create_event(
    current_setting('test.usuals')::uuid, 'Last weekend',
    event_starts_on => current_date - 7, event_time_zone => 'UTC')::text, true);
  perform set_config('test.off', public.create_event(
    current_setting('test.usuals')::uuid, 'Called off',
    event_starts_on => '2030-03-01', event_time_zone => 'UTC')::text, true);
  perform public.cancel_event(current_setting('test.off')::uuid);
  perform set_config('test.brunch', public.create_event(
    current_setting('test.usuals')::uuid, 'Brunch',
    event_starts_on => '2030-04-01', event_time_zone => 'UTC')::text, true);
  perform set_config('test.poll', public.create_poll(null, 'Game night',
    array['2030-01-15', '2030-01-16']::date[], null, 'UTC')::text, true);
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
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_swap', public.create_event(
    current_setting('test.book_club')::uuid, 'Book swap',
    event_starts_on => '2030-12-05', event_time_zone => 'UTC')::text, true);
end $$;
reset role;
delete from public.notifications;

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';


-- The split ---------------------------------------------------------------------

select results_eq(
  $$ select x.id, x.payer_id, x.amount_cents, x.note
       from public.add_expense('e0000000-0000-4000-8000-000000000001',
         current_setting('test.party')::uuid, 1000, '  Groceries  ',
         array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
               '00000000-0000-4000-8000-000000000003']::uuid[]) x $$,
  $$ values ('e0000000-0000-4000-8000-000000000001'::uuid,
             '00000000-0000-4000-8000-000000000001'::uuid, 1000, 'Groceries'::text) $$,
  'Sam adds $10.00 of groceries for himself, Jordan and Alex: he is the payer, and the note is trimmed');
select results_eq(
  $$ select user_id, amount_cents, paid_at = now(), marked_by from public.expense_shares
      where expense_id = 'e0000000-0000-4000-8000-000000000001' order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 334, true,
             '00000000-0000-4000-8000-000000000001'::uuid),
            ('00000000-0000-4000-8000-000000000002'::uuid, 333, null::boolean, null::uuid),
            ('00000000-0000-4000-8000-000000000003'::uuid, 333, null::boolean, null::uuid) $$,
  'Done when: $10 three ways is 333 + 333 + 334, the extra cent on the payer, whose share is born paid');
select is(
  (select sum(amount_cents)::int from public.expense_shares
    where expense_id = 'e0000000-0000-4000-8000-000000000001'),
  1000, 'Done when: the shares add up to exactly $10');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.add_expense('e0000000-0000-4000-8000-000000000002',
       current_setting('test.party')::uuid, 1000, 'Wine',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003',
             '00000000-0000-4000-8000-000000000005']::uuid[]) $$,
  'Jordan adds $10.00 of wine for Sam, Alex and Casey, leaving himself out');
select results_eq(
  $$ select user_id, amount_cents, paid_at from public.expense_shares
      where expense_id = 'e0000000-0000-4000-8000-000000000002' order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 333, null::timestamptz),
            ('00000000-0000-4000-8000-000000000003'::uuid, 333, null::timestamptz),
            ('00000000-0000-4000-8000-000000000005'::uuid, 333, null::timestamptz) $$,
  'with the payer out, each owes 333 and Jordan has no share');
select is(
  (select sum(amount_cents)::int from public.expense_shares
    where expense_id = 'e0000000-0000-4000-8000-000000000002'),
  999, 'the leftover cent is charged to nobody when the payer is out');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ select public.add_expense('e0000000-0000-4000-8000-000000000003',
       current_setting('test.party')::uuid, 900, 'Ice',
       array['00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000001',
             '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'Alex adds $9.00 of ice, with Sam sent twice');
select results_eq(
  $$ select user_id, amount_cents, paid_at is not null from public.expense_shares
      where expense_id = 'e0000000-0000-4000-8000-000000000003' order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 300, false),
            ('00000000-0000-4000-8000-000000000002'::uuid, 300, false),
            ('00000000-0000-4000-8000-000000000003'::uuid, 300, true) $$,
  'each person counts once: three shares of 300, Alex''s paid');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.add_expense('e0000000-0000-4000-8000-000000000004',
       current_setting('test.party')::uuid, 1000000, 'Cabin',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
             '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000005',
             '00000000-0000-4000-8000-000000000006', '00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'the largest cost, $10,000.00, five ways');
select results_eq(
  $$ select sum(amount_cents)::int, max(amount_cents) filter (where user_id = auth.uid()),
            min(amount_cents), count(*)::int
       from public.expense_shares where expense_id = 'e0000000-0000-4000-8000-000000000004' $$,
  $$ values (1000000, 200000, 200000, 5) $$,
  'splits exactly when it divides: five shares of 200000');
select lives_ok(
  $$ select public.add_expense('e0000000-0000-4000-8000-000000000005',
       current_setting('test.party')::uuid, 7, 'Gum',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
             '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000005']::uuid[]) $$,
  'seven cents four ways');
select results_eq(
  $$ select user_id = auth.uid(), amount_cents from public.expense_shares
      where expense_id = 'e0000000-0000-4000-8000-000000000005' order by 1 desc, user_id $$,
  $$ values (true, 4), (false, 1), (false, 1), (false, 1) $$,
  'one cent each, the three leftover cents on the payer');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 2, 'Mint',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
             '00000000-0000-4000-8000-000000000003']::uuid[]) $$,
  '23514', 'each share must be at least 1 cent',
  'two cents can''t go three ways: a share would be nothing');


-- The expense_new push ----------------------------------------------------------------

reset role;
select results_eq(
  $$ select user_id, event_id, actor_id, data from public.notifications
      where kind = 'expense_new' and data ->> 'expense_id' = 'e0000000-0000-4000-8000-000000000001'
      order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, current_setting('test.party')::uuid,
             '00000000-0000-4000-8000-000000000001'::uuid,
             '{"title": "Friendsgiving", "starts_at": "2030-11-28T22:00:00Z",
               "time_zone": "America/Chicago", "actor_name": "Sam",
               "expense_id": "e0000000-0000-4000-8000-000000000001",
               "amount_cents": 1000, "share_cents": 333, "note": "Groceries"}'::jsonb),
            ('00000000-0000-4000-8000-000000000003'::uuid, current_setting('test.party')::uuid,
             '00000000-0000-4000-8000-000000000001'::uuid,
             '{"title": "Friendsgiving", "starts_at": "2030-11-28T22:00:00Z",
               "time_zone": "America/Chicago", "actor_name": "Sam",
               "expense_id": "e0000000-0000-4000-8000-000000000001",
               "amount_cents": 1000, "share_cents": 333, "note": "Groceries"}'::jsonb) $$,
  'Jordan and Alex are told right away: the cost, their share and what it was for, in cents');
select results_eq(
  $$ select user_id from public.notifications
      where kind = 'expense_new' and data ->> 'expense_id' = 'e0000000-0000-4000-8000-000000000002'
      order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid),
            ('00000000-0000-4000-8000-000000000003'::uuid),
            ('00000000-0000-4000-8000-000000000005'::uuid) $$,
  'everyone in Jordan''s wine is told, and Jordan is not');
select is(
  (select count(*)::int from public.notifications where user_id = actor_id), 0,
  'nobody is told about their own cost');
select is(
  (select count(*)::int from public.notifications
    where kind = 'expense_new' and data ->> 'expense_id' = 'e0000000-0000-4000-8000-000000000004'),
  4, 'a person sent twice is told once');
set local role authenticated;


-- A retry, and a taken id ----------------------------------------------------------------

select results_eq(
  $$ select x.amount_cents, x.note
       from public.add_expense('e0000000-0000-4000-8000-000000000001',
         current_setting('test.party')::uuid, 5000, 'Something else',
         array['00000000-0000-4000-8000-000000000005']::uuid[]) x $$,
  $$ values (1000, 'Groceries'::text) $$,
  'sending the same cost again returns the first, whatever the other fields say');
select is(
  (select count(*)::int from public.expense_shares
    where expense_id = 'e0000000-0000-4000-8000-000000000001'),
  3, 'and changes nothing');
reset role;
select is(
  (select count(*)::int from public.notifications
    where data ->> 'expense_id' = 'e0000000-0000-4000-8000-000000000001'),
  2, 'and tells nobody again');
set local role authenticated;
select throws_ok(
  $$ select public.add_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.gone')::uuid, 1000, 'Groceries',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD032', 'expense_id_taken', 'Sam''s own id on another event is taken');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.add_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.party')::uuid, 1000, 'Groceries',
       array['00000000-0000-4000-8000-000000000001']::uuid[]) $$,
  'RD032', 'expense_id_taken', 'Jordan can''t use the id of Sam''s cost');


-- Which events take a cost -----------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.add_expense('e0000000-0000-4000-8000-000000000006',
       current_setting('test.gone')::uuid, 4800, 'Pizza',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
             '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000005']::uuid[]) $$,
  'a cost can go on a past event');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.off')::uuid, 1000, 'Deposit',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD015', 'event_cancelled', 'not on a cancelled event');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.poll')::uuid, 1000, 'Deposit',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD018', 'event_polling', 'not on a date poll with no day');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.book_swap')::uuid, 1000, 'Books',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD007', 'event_not_found', 'not on another group''s event');
select throws_ok(
  $$ select public.add_expense(null, gen_random_uuid(), 1000, 'Books',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD007', 'event_not_found', 'not on an event that doesn''t exist');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, 'Books',
       array['00000000-0000-4000-8000-000000000001']::uuid[]) $$,
  'RD007', 'event_not_found', 'Riley, outside the group, can''t add to Friendsgiving');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, 'Books',
       array['00000000-0000-4000-8000-000000000001']::uuid[]) $$,
  'RD007', 'event_not_found', 'nor Taylor, with no profile');


-- Who can be in -----------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.leave_group(current_setting('test.usuals')::uuid); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, 'Ice',
       array[]::uuid[]) $$,
  'RD035', 'nobody_to_split_with', 'nobody in is refused');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, 'Ice', null) $$,
  'RD035', 'nobody_to_split_with', 'no list is refused');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, 'Ice',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001']::uuid[]) $$,
  'RD035', 'nobody_to_split_with', 'only the payer is refused: someone else must be in');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, 'Ice',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000004']::uuid[]) $$,
  'RD023', 'member_not_found', 'Riley isn''t in the group, so can''t be in');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, 'Ice',
       array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000006']::uuid[]) $$,
  'RD023', 'member_not_found', 'Morgan has left, so can''t be in');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, 'Ice',
       array['00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000007']::uuid[]) $$,
  'RD023', 'member_not_found', 'Taylor, with no profile, can''t be in');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, 'Ice',
       array['00000000-0000-4000-8000-000000000002', null]::uuid[]) $$,
  'RD023', 'member_not_found', 'a null person is unknown');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, 'Ice',
       array['00000000-0000-4000-8000-0000000000ff']::uuid[]) $$,
  'RD023', 'member_not_found', 'nobody with that id');


-- What it was for, and the amount ---------------------------------------------------------------

select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000001, 'Cabin',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  '23514', 'amount_cents is more than 1000000', 'a cent over $10,000 is refused (expense_amount_max_cents)');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 0, 'Cabin',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  '23514', null, 'nothing is refused');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, -500, 'Cabin',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  '23514', null, 'a negative amount is refused');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, null, 'Cabin',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  '23502', null, 'no amount is refused');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, '   ',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  '23514', null, 'what it was for can''t be blank');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, null,
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  '23514', null, 'nor missing');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, E'Pizza\nand wine',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  '23514', null, 'nor run over two lines');
select throws_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, repeat('a', 61),
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  '23514', 'note is longer than 60 characters', 'nor be longer than expense_note_max_length');
select lives_ok(
  $$ select public.add_expense(null, current_setting('test.party')::uuid, 1000, repeat('a', 60),
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  '60 characters is fine');
select results_eq(
  $$ select (value #>> '{}')::int from public.app_config
      where key in ('expense_amount_max_cents', 'expense_note_max_length') order by key $$,
  $$ values (1000000), (60) $$,
  'the limits the app shows live in app_config');


-- Changing a cost ----------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.party')::uuid, 1500, 'Groceries',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD033', 'not_payer', 'Jordan can''t change Sam''s cost');
select throws_ok(
  $$ select public.delete_expense('e0000000-0000-4000-8000-000000000001') $$,
  'RD033', 'not_payer', 'nor delete it');
-- Jordan has opened the bell, so his rows so far are read.
do $$ begin perform public.mark_inbox_seen(); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.party')::uuid, 1500, 'Groceries',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD031', 'expense_not_found', 'Riley, outside, can''t find it to change it');
select throws_ok(
  $$ select public.delete_expense('e0000000-0000-4000-8000-000000000001') $$,
  'RD031', 'expense_not_found', 'nor to delete it');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_expense(gen_random_uuid(), current_setting('test.party')::uuid, 1500,
       'Groceries', array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD031', 'expense_not_found', 'no cost with that id');
select results_eq(
  $$ select x.amount_cents, x.note
       from public.update_expense('e0000000-0000-4000-8000-000000000001',
         current_setting('test.party')::uuid, 1500, 'Groceries and pie',
         array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
               '00000000-0000-4000-8000-000000000005']::uuid[]) x $$,
  $$ values (1500, 'Groceries and pie'::text) $$,
  'Sam changes the amount, what it was for and who is in: Alex out, Casey in');
select results_eq(
  $$ select user_id, amount_cents, paid_at is not null from public.expense_shares
      where expense_id = 'e0000000-0000-4000-8000-000000000001' order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 500, true),
            ('00000000-0000-4000-8000-000000000002'::uuid, 500, false),
            ('00000000-0000-4000-8000-000000000005'::uuid, 500, false) $$,
  'the shares are worked out again');
reset role;
select results_eq(
  $$ select user_id from public.notifications
      where kind = 'expense_new' and data ->> 'expense_id' = 'e0000000-0000-4000-8000-000000000001' $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid) $$,
  'Alex''s unread row goes, as he no longer owes it; Casey isn''t told; Jordan''s stays');
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000002',
       current_setting('test.party')::uuid, 1000, 'Wine',
       array['00000000-0000-4000-8000-000000000005']::uuid[]) $$,
  'Jordan takes Sam and Alex out of his wine');
reset role;
select is(
  (select count(*)::int from public.notifications
    where kind = 'expense_new' and data ->> 'expense_id' = 'e0000000-0000-4000-8000-000000000002'
      and user_id = '00000000-0000-4000-8000-000000000005'),
  1, 'Casey, still in, keeps her row');
select is(
  (select count(*)::int from public.notifications
    where kind = 'expense_new' and data ->> 'expense_id' = 'e0000000-0000-4000-8000-000000000002'),
  1, 'the rows of the people taken out are gone');
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.off')::uuid, 1500, 'Groceries',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD015', 'event_cancelled', 'a cost can''t move to a cancelled event');
select throws_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.poll')::uuid, 1500, 'Groceries',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD018', 'event_polling', 'nor to a date poll');
select throws_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.book_swap')::uuid, 1500, 'Groceries',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD007', 'event_not_found', 'nor to another group''s event');
select throws_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.party')::uuid, 1000001, 'Groceries',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  '23514', null, 'a change over the limit is refused');
select throws_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.party')::uuid, 1500, 'Groceries',
       array['00000000-0000-4000-8000-000000000001']::uuid[]) $$,
  'RD035', 'nobody_to_split_with', 'a change needs someone but the payer in');
select throws_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.party')::uuid, 1500, 'Groceries',
       array['00000000-0000-4000-8000-000000000006']::uuid[]) $$,
  'RD023', 'member_not_found', 'and only active members');
select results_eq(
  $$ select x.event_id from public.update_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.gone')::uuid, 1500, 'Groceries and pie',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
             '00000000-0000-4000-8000-000000000005']::uuid[]) x $$,
  $$ values (current_setting('test.gone')::uuid) $$,
  'a cost can move to another event of the group, a past one included');

select lives_ok(
  $$ select public.add_expense('e0000000-0000-4000-8000-000000000007',
       current_setting('test.brunch')::uuid, 2000, 'Deposit',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'Sam puts a deposit on Brunch');
do $$ begin perform public.cancel_event(current_setting('test.brunch')::uuid); end $$;
select is(
  (select count(*)::int from public.expenses where id = 'e0000000-0000-4000-8000-000000000007'),
  1, 'cancelling Brunch keeps its cost on the books');
select lives_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000007',
       current_setting('test.brunch')::uuid, 1800, 'Deposit, less the refund',
       array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'and Sam can still change it there');


-- Deleting a cost -------------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.mark_inbox_seen(); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.delete_expense('e0000000-0000-4000-8000-000000000006') $$,
  'Sam deletes the pizza on Last weekend, which nobody has paid');
select is(
  (select count(*)::int from public.expense_shares
    where expense_id = 'e0000000-0000-4000-8000-000000000006'),
  0, 'its shares go with it');
reset role;
select results_eq(
  $$ select user_id from public.notifications
      where kind = 'expense_new' and data ->> 'expense_id' = 'e0000000-0000-4000-8000-000000000006'
      order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid), ('00000000-0000-4000-8000-000000000003'::uuid) $$,
  'Casey''s unread row about it goes; Jordan and Alex had opened the bell, so theirs stay in Earlier');
set local role authenticated;
select throws_ok(
  $$ select public.delete_expense('e0000000-0000-4000-8000-000000000006') $$,
  'RD031', 'expense_not_found', 'a second delete finds nothing');
select lives_ok(
  $$ select public.delete_expense('e0000000-0000-4000-8000-000000000007') $$,
  'the deposit on cancelled Brunch can be deleted');


-- Once someone pays ---------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.mark_paid('00000000-0000-4000-8000-000000000001', 'i_owe'); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.update_expense('e0000000-0000-4000-8000-000000000001',
       current_setting('test.gone')::uuid, 1200, 'Groceries',
       array['00000000-0000-4000-8000-000000000002']::uuid[]) $$,
  'RD034', 'share_paid', 'once Casey has paid her share, Sam can''t change the cost');
select throws_ok(
  $$ select public.delete_expense('e0000000-0000-4000-8000-000000000001') $$,
  'RD034', 'share_paid', 'nor delete it');


-- An event with unpaid shares can't be deleted ---------------------------------------------------------

reset role;
select throws_ok(
  $$ delete from public.events where id = current_setting('test.gone')::uuid $$,
  'RD038', 'unpaid_shares',
  'not even the database''s owner can delete Last weekend while Jordan owes for groceries');
update public.expense_shares set paid_at = now(), marked_by = user_id
 where expense_id = 'e0000000-0000-4000-8000-000000000001' and paid_at is null;
select lives_ok(
  $$ delete from public.events where id = current_setting('test.gone')::uuid $$,
  'once every share on it is paid, it can be');
select is(
  (select count(*)::int from public.expenses where id = 'e0000000-0000-4000-8000-000000000001'),
  0, 'and its costs go with it');
select lives_ok(
  $$ delete from public.events where id = current_setting('test.off')::uuid $$,
  'an event with no costs is untouched by the guard');
select throws_ok(
  $$ delete from public.events where id = current_setting('test.party')::uuid $$,
  'RD038', 'unpaid_shares', 'Friendsgiving still has unpaid shares');

select * from finish();
rollback;
