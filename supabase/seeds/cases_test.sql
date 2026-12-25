-- The test people's cases (supabase/seeds/cases.sql, loaded by
-- scripts/seed_cases.sh): each person is in the case the Sprint 16 table
-- gives them. The file is run here inside this test's transaction, which
-- rolls back, so every other test still starts from the plain seed.
-- It sits beside cases.sql, not in supabase/tests/, because `supabase test
-- db` mounts only the files it is given: run it with
--   scripts/seed_cases.sh --check
-- (which is `supabase test db supabase/seeds/cases_test.sql`).
begin;
create extension if not exists pgtap with schema extensions;
select plan(40);

\ir cases.sql

create function pg_temp.groups_of(n integer)
returns text
language sql
as $$
  select coalesce(string_agg(g.name || ':' || m.role, ', ' order by g.name), '')
    from public.memberships m
    join public.groups g on g.id = m.group_id
   where m.user_id = format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid
     and m.left_at is null;
$$;

select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-4000-8000-000000000005'),
  0, 'Casey is brand new: no profile');
select is(pg_temp.groups_of(5), '', 'and no group');

select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-8000-000000000004'),
  'Riley', 'Riley has a profile');
select is(pg_temp.groups_of(4), '', 'and no group');

select is(pg_temp.groups_of(7), 'Book Club:owner', 'Taylor is alone in Book Club');
select is(
  (select count(*)::int from public.memberships
    where group_id = current_setting('cases.book_club')::uuid and left_at is null),
  1, 'with nobody else in it');

select is(pg_temp.groups_of(2), 'The Usuals:member', 'Jordan is in one group, The Usuals');
select ok(
  (select count(*) from public.events
    where group_id = current_setting('cases.usuals')::uuid
      and creator_id = '00000000-0000-4000-8000-000000000002') between 2 and 5,
  'where he has hosted a few events');

select is(pg_temp.groups_of(3), 'The Usuals:member, Work Friends:owner', 'Alex is in exactly two groups');

select is(pg_temp.groups_of(6), '', 'Morgan is in no group');
select ok(
  exists (select 1 from public.group_invites i
           where i.code = current_setting('cases.morgan_code')
             and i.group_id = current_setting('cases.usuals')::uuid
             and i.revoked_at is null and i.expires_at > now()),
  'and has a live, unrevoked invite to The Usuals');

select is(pg_temp.groups_of(1), 'Roommates:member, The Usuals:owner, Work Friends:member',
  'Sam is in three groups and owns one, The Usuals');
select is(
  (select count(*)::int from public.memberships
    where group_id = current_setting('cases.usuals')::uuid and left_at is null),
  8, 'The Usuals is a full crew of eight');
select results_eq(
  $$ select g.name, count(*)::int from public.memberships m join public.groups g on g.id = m.group_id
      where m.left_at is null and g.id in (current_setting('cases.work')::uuid,
                                           current_setting('cases.roommates')::uuid)
      group by g.name order by g.name $$,
  $$ values ('Roommates'::text, 3), ('Work Friends', 4) $$,
  'Sam''s other two groups have a few members each');
select ok(
  (select count(*) from public.events e
    where e.group_id = current_setting('cases.usuals')::uuid and e.ends_at < now()) >= 30
  and (select count(*) from public.rsvps r join public.events e on e.id = r.event_id
        where e.group_id = current_setting('cases.usuals')::uuid and e.ends_at < now()) >= 150,
  'The Usuals has a long history: thirty-odd past nights, answered by the crew of the day');
select ok(
  (select count(*) from public.expenses x join public.events e on e.id = x.event_id
    where e.group_id = current_setting('cases.usuals')::uuid) >= 3
  and exists (select 1 from public.expense_shares s join public.expenses x on x.id = s.expense_id
                join public.events e on e.id = x.event_id
               where e.group_id = current_setting('cases.usuals')::uuid
                 and s.paid_at is not null and s.user_id <> x.payer_id),
  'and costs, one of them settled');

-- Circles: Sam's Climbers, with Alex and Priya; Jordan in none.
select results_eq(
  $$ select c.name, c.creator_id, array_agg(cm.user_id order by cm.added_at)
       from public.circles c join public.circle_members cm on cm.circle_id = c.id
      where c.group_id = current_setting('cases.usuals')::uuid and c.deleted_at is null
      group by c.id $$,
  $$ values ('Climbers'::text, '00000000-0000-4000-8000-000000000001'::uuid,
             array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003',
                   '00000000-0000-4000-8000-000000000201']::uuid[]) $$,
  'Sam started one circle, Climbers, with Alex and Priya: three people');
select is(
  (select count(*)::int from public.circle_members where user_id = '00000000-0000-4000-8000-000000000002'),
  0, 'Jordan is in no circle');
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select is(
  (select count(*)::int from public.events
    where circle_id = current_setting('cases.climbers')::uuid and title = 'Climbing gym'
      and ends_at > now()),
  1, 'Alex sees Climbing gym, coming up for Climbers');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(
  (select count(*)::int from public.events where title = 'Climbing gym'), 0,
  'Jordan, in The Usuals, doesn''t');
select results_eq(
  $$ select title, is_host from public.my_one_offs() $$,
  $$ values ('Game night at mine'::text, false) $$,
  'Jordan is a claimed guest on Sam''s one-off, in his selector');
select results_eq(
  $$ select kind, display_name, answer, answered_by_link
       from public.event_people(current_setting('cases.game_night')::uuid) where not is_host $$,
  $$ values ('guest'::text, 'Jordan'::text, 'going'::text, false),
            ('guest', 'Kim', 'maybe', true), ('guest', 'Pat', 'going', true) $$,
  'Game night at mine has two web guests and Jordan, claimed');
reset role;

-- Birthday plans (bday-1): Priya's is open to her friends, Jordan's card is
-- waiting for him.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select person_name, stage, signed_count, group_size, you_signed
       from public.seen_birthday_plans(current_setting('cases.usuals')::uuid) $$,
  $$ values ('Priya'::text, 'open'::text, 3, 7, false) $$,
  'Jordan sees Priya''s plan open, three of seven signed, not by him');
select results_eq(
  $$ select group_name, today, jsonb_array_length(notes), opened_at is null from public.birthday_cards() $$,
  $$ values ('The Usuals'::text, true, 4, true) $$,
  'and his own card from The Usuals is today''s, four notes, not opened');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select person_name, you_signed from public.seen_birthday_plans() order by person_name $$,
  $$ values ('Jordan'::text, true), ('Priya', true) $$,
  'Sam has signed both, Jordan''s card and Priya''s');
select is((select count(*)::int from public.birthday_cards()), 0, 'Sam has no card of his own');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000201", "role": "authenticated"}';
select is((select count(*)::int from public.seen_birthday_plans() where person_name = 'Priya'), 0,
  'Priya never sees her own plan');

-- Gift chip-in (bday-3): Sam's stand mixer in Priya's plan, five in.
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select c.organiser_name, c.gift, c.target_cents, jsonb_array_length(c.shares),
            (select sum((s ->> 'amount_cents')::int)::int from jsonb_array_elements(c.shares) s),
            c.venmo is not null, c.your_cents
       from public.seen_birthday_plans(current_setting('cases.usuals')::uuid) p,
            public.plan_chip_in(p.id) c $$,
  $$ values ('Sam'::text, 'Stand mixer'::text, 22000, 5, 14000, true, null::integer) $$,
  'Jordan sees Sam''s chip-in for Priya: $140 of $220 from five, with pay links, not him yet');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000201", "role": "authenticated"}';
select is((select count(*)::int from public.birthday_chip_ins), 0,
  'Priya never sees the chip-in for her gift');
select is((select count(*)::int from public.birthday_chip_in_shares), 0,
  'or who is in');
reset role;

-- Wishlists (bday-2): Priya's on her plan, two taken; Sam keeps his own.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(
  (select string_agg(w.name || ':' || w.state, ', ')
     from public.plan_wishlist((select id from public.seen_birthday_plans()
                                 where person_name = 'Priya')) w),
  'Stand mixer:chip_in, Trail shoes:open, Cookbook:taken, Film camera:taken, Plant pot:open',
  'Jordan sees Priya''s five wishes on her plan, two taken and the Stand mixer as Sam''s chip-in (bday-3 Part C)');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(
  (select string_agg(w.name || ':' || w.state, ', ')
     from public.plan_wishlist((select id from public.seen_birthday_plans()
                                 where person_name = 'Priya')) w),
  'Stand mixer:chip_in, Trail shoes:open, Cookbook:taken, Film camera:yours, Plant pot:open',
  'Sam sees the Film camera as his');
select is((select string_agg(name, ', ' order by position) from public.wishlist_items),
  'Wool socks, Card game, Grill set', 'and reads his own three wishes');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000201", "role": "authenticated"}';
select is((select count(*)::int from public.wishlist_items), 5,
  'Priya reads her own five, and never who claimed what');
reset role;

-- The crew: five fillers, nobody can sign in as them.
select is(
  (select count(*)::int from auth.users u
    where u.id::text like '00000000-0000-4000-8000-0000000002__'
      and u.encrypted_password is null
      and not exists (select 1 from auth.identities i where i.user_id = u.id)
      and exists (select 1 from public.profiles p where p.id = u.id)),
  5, 'five crew people with profiles, no password and no sign-in identity');
select is(
  (select count(*)::int from auth.users
    where id::text like '00000000-0000-4000-8000-00000000000_'),
  7, 'and the seven test people are still the only accounts with those ids');

-- Rounds+ (plus-1): the switch is on, nobody starts with a pass, and a
-- test person can turn one on.
select is((select value #>> '{}' from public.app_config where key = 'plus_test_switch'), 'true',
  'the Rounds+ test switch is on');
select is((select count(*)::int from public.group_passes), 0, 'no group starts with a pass');
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true) is not null as sam;
select is(
  public.set_test_plus((select id from public.groups where name = 'The Usuals'), 'active') ->> 'state',
  'active', 'Sam can turn a test pass on for The Usuals');
select is(public.group_has_plus((select id from public.groups where name = 'The Usuals')), true,
  'and The Usuals then has Rounds+');
reset role;

select * from finish();
rollback;
