-- Delete group (Caleb, Dec 10): the owner deletes a group for everyone,
-- with members still in, but not while any cost in it is still owed on.
--
-- The people, set up inside this test's own transaction:
--   Lake House: Sam (owner), Jordan and Alex. Sam hosts Cabin weekend with
--     a bring list, Secret Santa and chat, and pays a $30 cost split three
--     ways. Jordan makes a circle, Climbers, with Alex only, and an event
--     for it, Bouldering, where Jordan pays a $20 cost split with Alex: Sam
--     can't see that cost, but it still counts as owed.
--   Book Club: Riley (owner) and Casey, with an event, a cost and a chat
--     line of its own. Nothing of it changes.
-- Done when:
--   - only the owner can delete the group, or ask whether it is owed on;
--   - while any share in it is unpaid, delete_group refuses with RD038
--     and changes nothing;
--   - once everything is paid, the group and everything in it go for every
--     member, and other groups and people's profiles stay.
begin;
create extension if not exists pgtap with schema extensions;
select plan(30);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 5, 21);

create function pg_temp.act_as(n int)
returns void
language sql
as $$
  select set_config('request.jwt.claims',
    format('{"sub": "00000000-0000-4000-8000-00000000000%s", "role": "authenticated"}', n), true)
$$;

create function pg_temp.p(n int)
returns uuid
language sql
as $$ select format('00000000-0000-4000-8000-00000000000%s', n)::uuid $$;

create function pg_temp.t(name text)
returns uuid
language sql
as $$ select current_setting('test.' || name)::uuid $$;

grant execute on all functions in schema pg_temp to authenticated, anon;


-- Lake House --------------------------------------------------------------------------

set local role authenticated;
do $$ begin
  perform pg_temp.act_as(1);
  perform set_config('test.lake', public.start_group('Lake House')::text, true);
  perform set_config('test.lake_code',
    (select i.code from public.group_invite(pg_temp.t('lake')) i), true);
  perform pg_temp.act_as(2);
  perform public.join_group(current_setting('test.lake_code'));
  perform pg_temp.act_as(3);
  perform public.join_group(current_setting('test.lake_code'));

  perform pg_temp.act_as(1);
  perform set_config('test.cabin', public.create_event(
    event_group_id => pg_temp.t('lake'),
    event_title => 'Cabin weekend',
    event_starts_at => now() + interval '10 days',
    secret_santa_on => true,
    bring_list_on => true)::text, true);
  perform public.add_slot(pg_temp.t('cabin'), 'Firewood');
  perform public.send_message(pg_temp.t('cabin'), gen_random_uuid(), 'Who brings the boat?');
  perform public.add_expense(gen_random_uuid(), pg_temp.t('cabin'), 3000, 'Groceries',
    array[pg_temp.p(1), pg_temp.p(2), pg_temp.p(3)]);
  insert into public.rsvps (event_id, user_id, response)
  values (pg_temp.t('cabin'), pg_temp.p(1), 'going')
  on conflict (event_id, user_id) do update set response = excluded.response;

  perform pg_temp.act_as(2);
  insert into public.rsvps (event_id, user_id, response)
  values (pg_temp.t('cabin'), pg_temp.p(2), 'going')
  on conflict (event_id, user_id) do update set response = excluded.response;
  perform set_config('test.climbers',
    public.create_circle(pg_temp.t('lake'), 'Climbers', array[pg_temp.p(3)])::text, true);
  perform set_config('test.bouldering', public.create_event(
    event_group_id => pg_temp.t('lake'),
    event_title => 'Bouldering',
    event_starts_at => now() + interval '4 days',
    event_circle_id => pg_temp.t('climbers'))::text, true);
  perform public.add_expense(gen_random_uuid(), pg_temp.t('bouldering'), 2000, 'Day passes',
    array[pg_temp.p(2), pg_temp.p(3)]);
end $$;


-- Book Club ---------------------------------------------------------------------------

do $$ begin
  perform pg_temp.act_as(4);
  perform set_config('test.book', public.start_group('Book Club')::text, true);
  perform set_config('test.book_code',
    (select i.code from public.group_invite(pg_temp.t('book')) i), true);
  perform pg_temp.act_as(5);
  perform public.join_group(current_setting('test.book_code'));
  perform pg_temp.act_as(4);
  perform set_config('test.chapter', public.create_event(
    event_group_id => pg_temp.t('book'),
    event_title => 'Chapter one',
    event_starts_at => now() + interval '5 days')::text, true);
  perform public.add_expense(gen_random_uuid(), pg_temp.t('chapter'), 2000, 'Books',
    array[pg_temp.p(4), pg_temp.p(5)]);
  perform public.send_message(pg_temp.t('chapter'), gen_random_uuid(), 'Halfway through');
end $$;
reset role;

-- Every row of Book Club and its event, to see nothing of it changes.
create temp table book_before as
select 'groups' as tbl, count(*) as n from public.groups where id = pg_temp.t('book')
union all select 'memberships', count(*) from public.memberships where group_id = pg_temp.t('book')
union all select 'events', count(*) from public.events where group_id = pg_temp.t('book')
union all select 'expenses', count(*) from public.expenses where event_id = pg_temp.t('chapter')
union all select 'messages', count(*) from public.event_messages where event_id = pg_temp.t('chapter')
union all select 'invites', count(*) from public.group_invites where group_id = pg_temp.t('book');
grant select on book_before to authenticated;


-- Who may ask -------------------------------------------------------------------------

set local role anon;
select throws_ok(
  format($$ select public.delete_group(%L) $$, pg_temp.t('lake')),
  '42501', null, 'signed out, delete_group can''t be called');
select throws_ok(
  format($$ select public.group_has_unpaid_shares(%L) $$, pg_temp.t('lake')),
  '42501', null, 'signed out, group_has_unpaid_shares can''t be called');

set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  format($$ select public.delete_group(%L) $$, pg_temp.t('lake')),
  'RD001', 'not_signed_in', 'no caller: delete_group says not signed in');

select pg_temp.act_as(4);
select throws_ok(
  format($$ select public.delete_group(%L) $$, pg_temp.t('lake')),
  'RD006', 'not_a_member', 'Riley, in another group, can''t delete Lake House');
select throws_ok(
  format($$ select public.group_has_unpaid_shares(%L) $$, pg_temp.t('lake')),
  'RD006', 'not_a_member', 'Riley can''t ask whether Lake House is owed on');
select throws_ok(
  format($$ select public.delete_group(%L) $$, gen_random_uuid()),
  'RD006', 'not_a_member', 'no such group reads as not a member');

select pg_temp.act_as(2);
select throws_ok(
  format($$ select public.delete_group(%L) $$, pg_temp.t('lake')),
  'RD021', 'not_owner', 'Jordan, a member, can''t delete Lake House');
select throws_ok(
  format($$ select public.group_has_unpaid_shares(%L) $$, pg_temp.t('lake')),
  'RD021', 'not_owner', 'Jordan, a member, can''t ask whether it is owed on');


-- Owed on: refused, nothing changes ---------------------------------------------------

select pg_temp.act_as(1);
select is(public.group_has_unpaid_shares(pg_temp.t('lake')), true,
  'Lake House is owed on while Jordan and Alex owe Sam');
select throws_ok(
  format($$ select public.delete_group(%L) $$, pg_temp.t('lake')),
  'RD038', 'unpaid_shares', 'Sam can''t delete Lake House while it is owed on');

-- Jordan and Alex pay Sam: only the circle's cost, which Sam can't see, is
-- still owed.
select pg_temp.act_as(1);
select lives_ok(
  format($$ select public.mark_paid(%L, 'they_owe', %L) $$, pg_temp.p(2), pg_temp.t('lake')),
  'Sam marks Jordan''s share paid');
select lives_ok(
  format($$ select public.mark_paid(%L, 'they_owe', %L) $$, pg_temp.p(3), pg_temp.t('lake')),
  'Sam marks Alex''s share paid');
select is(
  (select count(*)::int from public.expense_shares s
     join public.expenses x on x.id = s.expense_id
    where x.event_id = pg_temp.t('bouldering')),
  0, 'Sam can''t see the circle''s cost');
select is(public.group_has_unpaid_shares(pg_temp.t('lake')), true,
  'yet Lake House is still owed on: Alex owes Jordan for Bouldering');
select throws_ok(
  format($$ select public.delete_group(%L) $$, pg_temp.t('lake')),
  'RD038', 'unpaid_shares', 'so Sam still can''t delete it');

reset role;
select is((select count(*)::int from public.groups where id = pg_temp.t('lake')), 1,
  'after the refusals Lake House is still there');
select is((select count(*)::int from public.memberships
            where group_id = pg_temp.t('lake') and left_at is null), 3,
  'with its three members');

set local role authenticated;
select pg_temp.act_as(2);
select lives_ok(
  format($$ select public.mark_paid(%L, 'they_owe', %L) $$, pg_temp.p(3), pg_temp.t('lake')),
  'Jordan marks Alex''s share paid');

select pg_temp.act_as(1);
select is(public.group_has_unpaid_shares(pg_temp.t('lake')), false,
  'now nothing in Lake House is owed on');


-- Deleted -----------------------------------------------------------------------------

select lives_ok(
  format($$ select public.delete_group(%L) $$, pg_temp.t('lake')),
  'Sam deletes Lake House with Jordan and Alex still in it');

reset role;
select is((select count(*)::int from public.groups where id = pg_temp.t('lake')), 0,
  'the group is gone');
select is((select count(*)::int from public.memberships where group_id = pg_temp.t('lake')), 0,
  'every membership is gone');
select is((select count(*)::int from public.group_invites where group_id = pg_temp.t('lake')), 0,
  'its invite is gone');
select is((select count(*)::int from public.circles where group_id = pg_temp.t('lake')), 0,
  'its circle is gone');
select is((select count(*)::int from public.events
            where id in (pg_temp.t('cabin'), pg_temp.t('bouldering'))), 0,
  'its events are gone, the circle''s included');
select is((select count(*)::int from public.expenses
            where event_id in (pg_temp.t('cabin'), pg_temp.t('bouldering'))), 0,
  'their costs are gone');
select is(
  (select count(*)::int from public.rsvps where event_id = pg_temp.t('cabin'))
  + (select count(*)::int from public.slots where event_id = pg_temp.t('cabin'))
  + (select count(*)::int from public.event_messages where event_id = pg_temp.t('cabin')),
  0, 'the RSVPs, bring list and chat are gone');
select is((select count(*)::int from public.profiles
            where id in (pg_temp.p(1), pg_temp.p(2), pg_temp.p(3)) and deleted_at is null), 3,
  'Sam, Jordan and Alex keep their accounts');
select is(
  (select count(*)::int from public.groups where id = pg_temp.t('book'))
  + (select count(*)::int from public.memberships where group_id = pg_temp.t('book'))
  + (select count(*)::int from public.events where group_id = pg_temp.t('book'))
  + (select count(*)::int from public.expenses where event_id = pg_temp.t('chapter'))
  + (select count(*)::int from public.event_messages where event_id = pg_temp.t('chapter'))
  + (select count(*)::int from public.group_invites where group_id = pg_temp.t('book')),
  (select sum(n)::int from book_before),
  'nothing of Book Club changes');

set local role authenticated;
select pg_temp.act_as(2);
select throws_ok(
  format($$ select public.delete_group(%L) $$, pg_temp.t('lake')),
  'RD006', 'not_a_member', 'a second delete reads as not a member');

select * from finish();
rollback;
