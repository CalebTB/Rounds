-- Birthday piece 1, Part A: who reads and writes birthday plans, notes and
-- cards, as each of the seven test people and signed out
-- (docs/sprints/bday-1-plan.md, Done when 2, 4's limit and edits, 6's late
-- note, 7's card push hidden from the bell, 13).
--
-- Who reads what goes by now(), so every plan here is written straight to
-- the table around today, in UTC. The job's timing is
-- birthday_plans_job_test.sql.
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley.  Book Club: Taylor
--   (owner), Casey.  Morgan: no group.
-- The plans:
--   A  Alex's, in 5 days: open. Jordan has signed
--   B  Jordan's, today: sent. Sam and Alex signed
--   C  Riley's, 10 days ago: closed
--   D  Sam's, in 20 days: not open yet
--   E  Casey's, in 3 days: open, in Book Club
--   F  Riley's, today: nobody has signed, so not sent
--   H  Taylor's, 2 days ago: sent, still open in its days after
begin;
create extension if not exists pgtap with schema extensions;
select plan(60);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 7, 2),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 9, 1),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 11),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17);

create function pg_temp.person(n integer)
returns uuid
language sql
immutable
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

create function pg_temp.act_as(n integer)
returns void
language sql
as $$
  select set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.person(n)), true);
$$;

set local role authenticated;
do $$
declare
  i integer;
begin
  perform pg_temp.act_as(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.usuals_code',
    (select g.code from public.group_invite(current_setting('test.usuals')::uuid) g), true);
  foreach i in array array[2, 3, 4] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.usuals_code'));
  end loop;
  perform pg_temp.act_as(7);
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select g.code from public.group_invite(current_setting('test.book_club')::uuid) g), true);
  perform pg_temp.act_as(5);
  perform public.join_group(current_setting('test.book_club_code'));
end $$;
reset role;

-- A plan for person n in a group, its day `day` days from today in UTC.
create function pg_temp.plan(n integer, group_id uuid, day integer, sent boolean)
returns uuid
language sql
as $$
  insert into public.birthday_plans
    (group_id, person_id, birthday, time_zone, opens_at, sends_at, closes_at, sent_at, group_name)
  select plan.group_id, pg_temp.person(n), d, 'UTC',
         (d - 14)::timestamp at time zone 'UTC', d::timestamp at time zone 'UTC',
         (d + 7)::timestamp at time zone 'UTC',
         case when sent then d::timestamp at time zone 'UTC' end,
         case when sent then (select g.name from public.groups g where g.id = plan.group_id) end
    from (select (now() at time zone 'UTC')::date + day as d) x
  returning id
$$;

do $$ begin
  perform set_config('test.a', pg_temp.plan(3, current_setting('test.usuals')::uuid, 5, false)::text, true);
  perform set_config('test.b', pg_temp.plan(2, current_setting('test.usuals')::uuid, 0, true)::text, true);
  perform set_config('test.c', pg_temp.plan(4, current_setting('test.usuals')::uuid, -10, true)::text, true);
  perform set_config('test.d', pg_temp.plan(1, current_setting('test.usuals')::uuid, 20, false)::text, true);
  perform set_config('test.e', pg_temp.plan(5, current_setting('test.book_club')::uuid, 3, false)::text, true);
  perform set_config('test.f', pg_temp.plan(4, current_setting('test.usuals')::uuid, 0, false)::text, true);
  perform set_config('test.h', pg_temp.plan(7, current_setting('test.book_club')::uuid, -2, true)::text, true);
end $$;

insert into public.birthday_card_notes (plan_id, user_id, body, created_at) values
  (current_setting('test.b')::uuid, pg_temp.person(1), 'Happy birthday, J.', now() - interval '3 days'),
  (current_setting('test.b')::uuid, pg_temp.person(3), 'Cake''s on us.', now() - interval '2 days'),
  (current_setting('test.a')::uuid, pg_temp.person(2), 'Another lap!', now() - interval '1 day');

-- The birthday people of the plans the caller reads, by name.
create function pg_temp.plans_seen()
returns text[]
language sql
as $$
  select coalesce(array_agg(p.display_name order by p.display_name), '{}')
    from public.birthday_plans b
    join public.profiles p on p.id = b.person_id
$$;

create function pg_temp.id(plan text)
returns uuid
language sql
as $$ select current_setting('test.' || plan)::uuid $$;


-- Signed out -------------------------------------------------------------------

set local role anon;
select throws_ok($$ select 1 from public.birthday_plans $$, '42501', null,
  'signed out: cannot read birthday_plans');
select throws_ok($$ select 1 from public.birthday_card_notes $$, '42501', null,
  'signed out: cannot read birthday_card_notes');
select throws_ok($$ select * from public.seen_birthday_plans() $$, '42501', null,
  'signed out: cannot run seen_birthday_plans');
select throws_ok($$ select * from public.birthday_cards() $$, '42501', null,
  'signed out: cannot run birthday_cards');
select throws_ok($$ select public.sign_birthday_card(pg_temp.id('a'), 'Hi') $$, '42501', null,
  'signed out: cannot run sign_birthday_card');

set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.sign_birthday_card(pg_temp.id('a'), 'Hi') $$, 'RD001', 'not_signed_in',
  'no caller: sign_birthday_card says not_signed_in');
select throws_ok($$ select public.open_birthday_card(pg_temp.id('b')) $$, 'RD001', 'not_signed_in',
  'no caller: open_birthday_card says not_signed_in');
select is((select count(*)::int from public.seen_birthday_plans()), 0, 'no caller: no plans');


-- Each test person reads only friends' plans in their groups, open or just after ------

select pg_temp.act_as(1);
select is(pg_temp.plans_seen(), array['Alex', 'Jordan', 'Riley'],
  'Sam reads Alex''s, Jordan''s and Riley''s open plans in The Usuals: not his own, not Riley''s closed one');
select is((select count(*)::int from public.birthday_card_notes), 3,
  'Sam reads the notes on the plans he sees');
select results_eq(
  $$ select s.person_name, s.stage, s.signed_count, s.group_size, s.you_signed, s.your_note
       from public.seen_birthday_plans(current_setting('test.usuals')::uuid) s
      order by s.person_name $$,
  $$ values ('Alex', 'open', 1, 3, false, null::text),
            ('Jordan', 'today', 2, 3, true, 'Happy birthday, J.'),
            ('Riley', 'today', 0, 3, false, null::text) $$,
  'seen_birthday_plans: each plan''s stage, "n of 3 have signed" and Sam''s own note');
select results_eq(
  $$ select jsonb_path_query_array(s.notes, '$[*].author_name'), jsonb_path_query_array(s.notes, '$[*].words')
       from public.seen_birthday_plans(null, pg_temp.id('b')) s $$,
  $$ values ('["Sam", "Alex"]'::jsonb, '["Happy birthday, J.", "Cake''s on us."]'::jsonb) $$,
  'one plan''s notes, oldest first, with their authors');
select throws_ok($$ insert into public.birthday_plans (group_id, person_id, birthday, time_zone, opens_at, sends_at, closes_at)
                    values (current_setting('test.usuals')::uuid, pg_temp.person(2), current_date, 'UTC', now(), now() + interval '1 day', now() + interval '2 days') $$,
  '42501', null, 'Sam cannot open a plan himself');
select throws_ok($$ insert into public.birthday_card_notes (plan_id, user_id, body)
                    values (pg_temp.id('a'), pg_temp.person(1), 'Hi') $$,
  '42501', null, 'Sam cannot write a note but through sign_birthday_card');
select throws_ok($$ update public.birthday_card_notes set body = 'Changed' $$,
  '42501', null, 'Sam cannot change anyone''s note in the table');
select throws_ok($$ delete from public.birthday_plans $$,
  '42501', null, 'Sam cannot delete a plan');

select pg_temp.act_as(3);
select is(pg_temp.plans_seen(), array['Jordan', 'Riley'],
  'Alex reads Jordan''s and Riley''s plans, never his own');
select is((select count(*)::int from public.birthday_card_notes n where n.plan_id = pg_temp.id('a')), 0,
  'Alex cannot read the notes on his own plan');
select is((select count(*)::int from public.seen_birthday_plans(null, pg_temp.id('a'))), 0,
  'seen_birthday_plans never shows Alex his own plan');
select is((select count(*)::int from public.birthday_cards()), 0,
  'Alex has no card: his hasn''t gone out');
select throws_ok($$ select public.sign_birthday_card(pg_temp.id('a'), 'Hi me') $$,
  'RD086', 'birthday_plan_not_found', 'Alex cannot sign his own card');
select throws_ok($$ select public.open_birthday_card(pg_temp.id('a')) $$,
  'RD086', 'birthday_plan_not_found', 'nor open a card that hasn''t gone out');

select pg_temp.act_as(2);
select is(pg_temp.plans_seen(), array['Alex', 'Riley'], 'Jordan reads Alex''s and Riley''s plans, not his own');
select results_eq(
  $$ select c.plan_id, c.group_name, c.today, c.opened_at, jsonb_path_query_array(c.notes, '$[*].author_name')
       from public.birthday_cards() c $$,
  $$ values (pg_temp.id('b'), 'The Usuals', true, null::timestamptz, '["Sam", "Alex"]'::jsonb) $$,
  'Jordan''s card, sent today, with every note');
reset role;
insert into public.blocks (blocker_id, blocked_id) values (pg_temp.person(2), pg_temp.person(3));
set local role authenticated;
select pg_temp.act_as(2);
select is((select jsonb_path_query_array(c.notes, '$[*].author_name') from public.birthday_cards() c),
  '["Sam"]'::jsonb, 'a note by someone Jordan blocked is left off his card');
select lives_ok($$ select public.open_birthday_card(pg_temp.id('b')) $$, 'Jordan opens his card');
select is((select c.opened_at from public.birthday_cards() c), now(), 'and it is marked opened');
reset role;
update public.birthday_plans set opened_at = now() - interval '1 hour' where id = pg_temp.id('b');
set local role authenticated;
select pg_temp.act_as(2);
select lives_ok($$ select public.open_birthday_card(pg_temp.id('b')) $$, 'opening it again works');
select is((select c.opened_at from public.birthday_cards() c), now() - interval '1 hour',
  'and keeps the first time it was opened');

select pg_temp.act_as(4);
select is(pg_temp.plans_seen(), array['Alex', 'Jordan'], 'Riley reads Alex''s and Jordan''s plans, not his own two');
select throws_ok($$ select public.open_birthday_card(pg_temp.id('b')) $$,
  'RD086', 'birthday_plan_not_found', 'Riley cannot open Jordan''s card');

select pg_temp.act_as(7);
select is(pg_temp.plans_seen(), array['Casey'], 'Taylor reads only Casey''s plan, in Book Club');
select throws_ok($$ select public.sign_birthday_card(pg_temp.id('a'), 'Hi') $$,
  'RD086', 'birthday_plan_not_found', 'Taylor cannot sign a plan in a group he isn''t in');

select pg_temp.act_as(5);
select is(pg_temp.plans_seen(), array['Taylor'], 'Casey reads Taylor''s plan in its days after, not her own');
select throws_ok($$ select public.sign_birthday_card(pg_temp.id('h'), 'Late!') $$,
  'RD087', 'birthday_card_sent', 'nobody can sign once the day is over');

select pg_temp.act_as(6);
select is(pg_temp.plans_seen(), '{}'::text[], 'Morgan, in no group, reads no plan');
select is((select count(*)::int from public.birthday_card_notes), 0, 'and no note');


-- Signing ------------------------------------------------------------------------

select pg_temp.act_as(1);
select lives_ok($$ select public.sign_birthday_card(pg_temp.id('a'), '  Happy birthday!  ') $$,
  'Sam signs Alex''s card');
select is((select n.body from public.birthday_card_notes n
            where n.plan_id = pg_temp.id('a') and n.user_id = pg_temp.person(1)),
  'Happy birthday!', 'his note is kept trimmed');
select lives_ok($$ select public.sign_birthday_card(pg_temp.id('a'), repeat('a', 200)) $$,
  'Edit: 200 characters is the most');
select is((select count(*)::int from public.birthday_card_notes n
            where n.plan_id = pg_temp.id('a') and n.user_id = pg_temp.person(1)),
  1, 'still one note: the edit changed it');
select throws_ok($$ select public.sign_birthday_card(pg_temp.id('a'), repeat('a', 201)) $$,
  '23514', 'birthday_note_bad', '201 characters is refused');
select throws_ok($$ select public.sign_birthday_card(pg_temp.id('a'), '   ') $$,
  '23514', 'birthday_note_bad', 'an empty note is refused');
select throws_ok($$ select public.sign_birthday_card(pg_temp.id('d'), 'Hi') $$,
  'RD086', 'birthday_plan_not_found', 'a plan that hasn''t opened can''t be signed (and it is Sam''s own)');
select throws_ok($$ select public.sign_birthday_card(pg_temp.id('b'), 'Changed my mind') $$,
  'RD087', 'birthday_card_sent', 'once the card has gone out, Sam''s note can''t change');

select pg_temp.act_as(4);
select lives_ok($$ select public.sign_birthday_card(pg_temp.id('b'), 'Late but here!') $$,
  'Riley, who hadn''t signed, adds a late note on the day');
reset role;
select is((select count(*)::int from public.notifications n where n.kind = 'birthday_card'), 0,
  'a late note on a card already out sends no second push');

set local role authenticated;
select pg_temp.act_as(1);
select lives_ok($$ select public.sign_birthday_card(pg_temp.id('f'), 'First one in!') $$,
  'Sam adds the first note to Riley''s card on the day');
reset role;
select results_eq(
  $$ select p.sent_at, p.group_name from public.birthday_plans p where p.id = pg_temp.id('f') $$,
  $$ values (now(), 'The Usuals') $$,
  'a first late note sends the card then');
select is((select count(*)::int from public.notifications n
            where n.kind = 'birthday_card' and n.user_id = pg_temp.person(4)),
  case when now() >= ((now() at time zone 'UTC')::date + time '09:00') at time zone 'UTC' then 1 else 0 end,
  'and its push goes at once from 9 AM, or waits for the job at 9');

-- The card push is never a bell row.
select is(public.push_birthday_card(pg_temp.id('b'),
            ((now() at time zone 'UTC')::date + time '09:00') at time zone 'UTC'),
  1, 'the card push for Jordan''s card');
set local role authenticated;
select pg_temp.act_as(2);
select is((select count(*)::int from public.notifications n where n.kind = 'birthday_card'), 0,
  'Jordan cannot read it: the card push is a push only');
reset role;


-- Leaving, deleting, and a changed birthday -----------------------------------------------------

-- Alex's birthday moves a day within the plan's year: the plan moves, notes kept.
update public.profiles p
   set birth_month = date_part('month', x.d), birth_day = date_part('day', x.d)
  from (select case when date_part('year', b.birthday + 1) = date_part('year', b.birthday)
                    then b.birthday + 1 else b.birthday - 1 end as d
          from public.birthday_plans b where b.id = pg_temp.id('a')) x
 where p.id = pg_temp.person(3);
select results_eq(
  $$ select b.birthday = make_date(date_part('year', b.birthday)::int, pr.birth_month, pr.birth_day),
            b.sends_at = b.birthday::timestamp at time zone 'UTC',
            b.opens_at = (b.birthday - 14)::timestamp at time zone 'UTC',
            (select count(*)::int from public.birthday_card_notes n where n.plan_id = b.id)
       from public.birthday_plans b join public.profiles pr on pr.id = b.person_id
      where b.id = pg_temp.id('a') $$,
  $$ values (true, true, true, 2) $$,
  'a changed birthday moves Alex''s plan, with its two notes');

-- Then to 30 days ago: the nearest such day to the plan's has passed, so
-- the plan is dropped. (It was Jan 1 until the fix of Dec 20, 2026, which
-- moves a plan across New Year: in late December, Jan 1 is coming, not
-- passed. 20261220040000_birthday_plan_move_year.sql.)
update public.profiles
   set birth_month = date_part('month', (now() at time zone 'UTC')::date - 30),
       birth_day = date_part('day', (now() at time zone 'UTC')::date - 30)
 where id = pg_temp.person(3);
select is((select count(*)::int from public.birthday_plans b where b.person_id = pg_temp.person(3)), 0,
  'a birthday changed to a day already passed drops the plan');

set local role authenticated;
select pg_temp.act_as(5);
select lives_ok($$ select public.leave_group(current_setting('test.book_club')::uuid) $$,
  'Casey leaves Book Club');
reset role;
select results_eq(
  $$ select count(*) filter (where b.id = pg_temp.id('e'))::int,
            count(*) filter (where b.id = pg_temp.id('h'))::int
       from public.birthday_plans b $$,
  $$ values (0, 1) $$,
  'her own unsent plan there goes; Taylor''s stays');

set local role authenticated;
select pg_temp.act_as(4);
select lives_ok($$ select public.leave_group(current_setting('test.usuals')::uuid) $$,
  'Riley leaves The Usuals the day his card went out');
reset role;
select is((select count(*)::int from public.birthday_plans b where b.id = pg_temp.id('f')), 1,
  'his sent card stays');

set local role authenticated;
select pg_temp.act_as(2);
select lives_ok($$ select public.delete_account() $$, 'Jordan deletes his account');
reset role;
select results_eq(
  $$ select (select count(*)::int from public.birthday_plans b where b.person_id = pg_temp.person(2)),
            (select count(*)::int from public.birthday_card_notes n where n.user_id = pg_temp.person(2)) $$,
  $$ values (0, 0) $$,
  'his card and every note he wrote go with it');

select * from finish();
rollback;
