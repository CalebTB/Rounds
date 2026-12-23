-- Birthday piece 1, Part A, fixed Dec 20, 2026: a plan that opens partway
-- through its two weeks, and a changed birthday moving a plan across New
-- Year (docs/sprints/bday-1-plan.md, Builds 1 and 4, Done when 1 and 13;
-- 20261220040000_birthday_plan_move_year.sql).
--
-- The clock is the job's at argument. Every moment is in 2030 or 2031,
-- years ahead of now(), so the trigger's "already passed" never applies.
-- Notes are written straight to the table, as birthday_plans_job_test.sql
-- does.
--
-- The people, set up inside this test's own transaction, no phones (UTC):
--   The Usuals: Sam (owner, Jan 1) and Jordan (Jun 10).
--   Book Club:  Taylor (owner, May 17), alone until Alex (Dec 26) joins
--     six days before his birthday.
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

set local timezone to 'Asia/Kolkata';

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 1, 1),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 6, 10),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 12, 26),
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

-- Who got a kind of birthday push, about whom, as "told:about", sorted.
create function pg_temp.told(push_kind text)
returns text[]
language sql
as $$
  select coalesce(array_agg(t.display_name || ':' || a.display_name
                            order by t.display_name, a.display_name), '{}')
    from public.notifications n
    join public.profiles t on t.id = n.user_id
    join public.profiles a on a.id = n.actor_id
   where n.kind = push_kind
$$;

set local role authenticated;
do $$
begin
  perform pg_temp.act_as(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.usuals_code',
    (select g.code from public.group_invite(current_setting('test.usuals')::uuid) g), true);
  perform pg_temp.act_as(2);
  perform public.join_group(current_setting('test.usuals_code'));

  perform pg_temp.act_as(7);
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select g.code from public.group_invite(current_setting('test.book_club')::uuid) g), true);
end $$;
reset role;


-- A plan that opens partway through its two weeks ---------------------------------------

do $$ begin perform public.queue_birthday_plans('2030-12-20 00:00 UTC'); end $$;
select results_eq(
  $$ select p.group_id, p.birthday, p.opens_at, p.sends_at, p.closes_at, p.created_at
       from public.birthday_plans p where p.person_id = pg_temp.person(1) $$,
  $$ values (current_setting('test.usuals')::uuid, date '2031-01-01',
             timestamptz '2030-12-18 00:00 UTC', timestamptz '2031-01-01 00:00 UTC',
             timestamptz '2031-01-08 00:00 UTC', timestamptz '2030-12-20 00:00 UTC') $$,
  'Dec 20, 2030: Sam''s Jan 1 is 12 days off, so his plan opens now, dated as if it had opened 14 days ahead');
select is((select count(*)::int from public.birthday_plans p where p.person_id = pg_temp.person(3)), 0,
  'Alex is in no group yet: no plan');

do $$ begin perform public.queue_birthday_plans('2030-12-20 09:00 UTC'); end $$;
select is(pg_temp.told('birthday_heads_up'), '{}',
  '09:00: no heads-up for a plan that opened late');

-- Alex joins Book Club six days before his birthday.
set local role authenticated;
do $$ begin
  perform pg_temp.act_as(3);
  perform public.join_group(current_setting('test.book_club_code'));
end $$;
reset role;

do $$ begin perform public.queue_birthday_plans('2030-12-20 09:15 UTC'); end $$;
select results_eq(
  $$ select p.group_id, p.birthday, p.opens_at, p.sends_at
       from public.birthday_plans p where p.person_id = pg_temp.person(3) $$,
  $$ values (current_setting('test.book_club')::uuid, date '2030-12-26',
             timestamptz '2030-12-12 00:00 UTC', timestamptz '2030-12-26 00:00 UTC') $$,
  'the next run after Alex joins: his plan opens in Book Club, six days out');
select is(pg_temp.told('birthday_heads_up'), '{}',
  'Taylor gets no heads-up for Alex''s late plan either');

do $$ begin perform public.queue_birthday_plans('2030-12-25 09:00 UTC'); end $$;
select is(pg_temp.told('birthday_last_call'), array['Taylor:Alex'],
  '09:00 the day before: Taylor, who hasn''t signed, gets the last call');


-- A changed birthday across New Year --------------------------------------------------

insert into public.birthday_card_notes (plan_id, user_id, body, created_at, updated_at)
select p.id, pg_temp.person(2), 'Happy birthday, Sam.', '2030-12-20 10:00 UTC', '2030-12-20 10:00 UTC'
  from public.birthday_plans p where p.person_id = pg_temp.person(1);

update public.profiles set birth_month = 12, birth_day = 22 where id = pg_temp.person(1);
select results_eq(
  $$ select p.birthday, p.opens_at, p.sends_at, p.closes_at
       from public.birthday_plans p where p.person_id = pg_temp.person(1) $$,
  $$ values (date '2030-12-22', timestamptz '2030-12-08 00:00 UTC',
             timestamptz '2030-12-22 00:00 UTC', timestamptz '2030-12-29 00:00 UTC') $$,
  'Sam moves Jan 1, 2031 to Dec 22: the plan moves back to Dec 22, 2030, not Dec 22, 2031');
select is((select count(*)::int from public.birthday_plans p where p.person_id = pg_temp.person(1)), 1,
  'still one plan for Sam');
select is(
  (select count(*)::int from public.birthday_card_notes n
     join public.birthday_plans p on p.id = n.plan_id
    where p.person_id = pg_temp.person(1)), 1,
  'Jordan''s note moves with it');

update public.profiles set birth_month = 1, birth_day = 3 where id = pg_temp.person(1);
select is((select p.birthday from public.birthday_plans p where p.person_id = pg_temp.person(1)),
  date '2031-01-03',
  'Sam moves Dec 22, 2030 to Jan 3: forward into 2031, not back to Jan 3, 2030');

update public.profiles set birth_month = 1, birth_day = 9 where id = pg_temp.person(1);
select is((select p.birthday from public.birthday_plans p where p.person_id = pg_temp.person(1)),
  date '2031-01-09',
  'within one year it moves as before: Jan 3 to Jan 9, 2031');

update public.profiles set birth_month = 7, birth_day = 4 where id = pg_temp.person(1);
select is((select p.birthday from public.birthday_plans p where p.person_id = pg_temp.person(1)),
  date '2031-07-04',
  'a far move keeps the plan''s year: Jan 9 to Jul 4, 2031');

update public.profiles set birth_month = null, birth_day = null where id = pg_temp.person(1);
select is((select count(*)::int from public.birthday_plans p where p.person_id = pg_temp.person(1)), 0,
  'no birthday now: the plan goes');

select is((select count(*)::int from public.birthday_card_notes n where n.user_id = pg_temp.person(2)), 0,
  'and its note with it');

select is((select count(*)::int from public.birthday_plans p where p.person_id = pg_temp.person(3)), 1,
  'Alex''s plan is untouched by Sam''s changes');

select * from finish();
rollback;
