-- Birthday piece 1, Part A: the job, queue_birthday_plans, and what moves
-- a plan (docs/sprints/bday-1-plan.md, Done when 1, 5 to 7 server side, 13
-- and 14).
--
-- The clock is the at argument; the session's zone is Kolkata, so nothing
-- leans on it. Every moment is in 2030 or 2031, years ahead of now(), so
-- this file only asks what the job writes; who reads what, which goes by
-- now(), is birthday_plans_access_test.sql. Notes are written straight to
-- the table here, for the same reason.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner, Jul 2, a 1.6.0 phone on Chicago), Jordan (no
--     phone, so UTC), Alex (Mar 20, a 1.7.0 phone on Tokyo: the birthday
--     person), Riley (a 1.5.1 phone on Chicago); Morgan (no phone) joins
--     on Mar 8, 2030, after Alex's plan opened.
--   Book Club:  Taylor (owner, May 17, no phone) and Casey (Feb 29, no
--     phone). Solo: Taylor alone.
-- 2030 has no Feb 29; Chicago moves to daylight time on Mar 10, 2030.
begin;
create extension if not exists pgtap with schema extensions;
select plan(58);

set local timezone to 'Asia/Kolkata';

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 7, 2),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 9, 1),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 3, 20),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 11, 30),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29),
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
  perform set_config('test.solo', public.start_group('Solo')::text, true);
  perform set_config('test.book_club_code',
    (select g.code from public.group_invite(current_setting('test.book_club')::uuid) g), true);
  perform pg_temp.act_as(5);
  perform public.join_group(current_setting('test.book_club_code'));

  perform pg_temp.act_as(1);
  perform public.register_device('sam-phone', 'ios', 'America/Chicago', '1.6.0');
  perform pg_temp.act_as(3);
  perform public.register_device('alex-phone', 'ios', 'Asia/Tokyo', '1.7.0');
  perform pg_temp.act_as(4);
  perform public.register_device('riley-phone', 'android', 'America/Chicago', '1.5.1');
end $$;
reset role;

-- Who got a kind of birthday push, about whom, as "told:about", sorted.
create function pg_temp.told(push_kind text)
returns text[]
language sql
as $$
  select coalesce(array_agg(t.display_name || ':' || coalesce(a.display_name, n.data ->> 'person_name')
                            order by t.display_name, a.display_name), '{}')
    from public.notifications n
    join public.profiles t on t.id = n.user_id
    left join public.profiles a on a.id = n.actor_id
   where n.kind = push_kind
$$;

create function pg_temp.plan_of(n integer)
returns uuid
language sql
as $$
  select p.id from public.birthday_plans p
   where p.person_id = pg_temp.person(n)
   order by p.birthday desc
   limit 1
$$;


-- Feb 2030: Casey's Feb 29 falls on Feb 28; nobody signs ---------------------------

select is(public.queue_birthday_plans('2030-02-13 23:59 UTC'), 0,
  'Feb 13, 23:59 UTC: Casey''s birthday is 15 days off, so nothing');
select is(public.queue_birthday_plans('2030-02-14 00:00 UTC'), 1,
  'midnight Feb 14 UTC, Casey''s zone with no phone: her plan opens');
select results_eq(
  $$ select p.group_id, p.birthday, p.time_zone, p.opens_at, p.sends_at, p.closes_at, p.sent_at
       from public.birthday_plans p where p.person_id = pg_temp.person(5) $$,
  $$ values (current_setting('test.book_club')::uuid, date '2030-02-28', 'UTC',
             timestamptz '2030-02-14 00:00 UTC', timestamptz '2030-02-28 00:00 UTC',
             timestamptz '2030-03-07 00:00 UTC', null::timestamptz) $$,
  'in Book Club, for Feb 28 (no Feb 29 in 2030): opens 14 days ahead, sends on the day, closes 7 days after, all at midnight UTC');
select is(public.queue_birthday_plans('2030-02-14 08:59 UTC'), 0,
  '08:59 in Taylor''s zone: no heads-up yet');
select is(public.queue_birthday_plans('2030-02-14 09:00 UTC'), 1,
  '09:00: Taylor gets the heads-up');
select results_eq(
  $$ select n.user_id, n.actor_id, n.group_id, n.event_id, n.data ->> 'plan_id',
            n.data ->> 'birthday', n.data ->> 'actor_name'
       from public.notifications n where n.kind = 'birthday_heads_up' $$,
  $$ values (pg_temp.person(7), pg_temp.person(5), current_setting('test.book_club')::uuid,
             null::uuid, pg_temp.plan_of(5)::text, '2030-02-28', 'Casey') $$,
  'the heads-up: to Taylor, about Casey, in Book Club, naming the plan and the day');
select is(public.queue_birthday_plans('2030-02-27 08:59 UTC'), 0,
  'the day before, 08:59: no last call yet');
select is(public.queue_birthday_plans('2030-02-27 09:00 UTC'), 1,
  'the day before, 09:00: Taylor, who hasn''t signed, gets the last call');
select results_eq(
  $$ select n.user_id, n.data ->> 'signed_count', n.data ->> 'group_size'
       from public.notifications n where n.kind = 'birthday_last_call' $$,
  $$ values (pg_temp.person(7), '0', '1') $$,
  'the last call says 0 of 1 have signed');
select is(public.queue_birthday_plans('2030-02-28 00:00 UTC'), 0,
  'midnight on the day with nobody signed: no card goes out');
select is((select p.sent_at from public.birthday_plans p where p.person_id = pg_temp.person(5)),
  null, 'and the plan stays unsent');
select is(public.queue_birthday_plans('2030-02-28 09:00 UTC'), 2,
  '09:00 on the day: the crew chat line and Taylor''s push for the day, and no card push');
select results_eq(
  $$ select n.user_id, n.data ->> 'sent', n.data ? 'note_count'
       from public.notifications n where n.kind = 'birthday_today' $$,
  $$ values (pg_temp.person(7), 'false', false) $$,
  'the day''s push says no card went out');
select is(pg_temp.told('birthday_card'), '{}'::text[], 'Casey gets no card push: nobody signed');
select is(public.queue_birthday_plans('2030-03-01 09:00 UTC'), 0, 'the day after: nothing more');


-- Mar 2030: Alex's plan, in Tokyo -----------------------------------------------------

select is(public.queue_birthday_plans('2030-03-05 14:59 UTC'), 0,
  '23:59 on Mar 5 in Tokyo: Alex''s birthday is 15 days off');
select is(public.queue_birthday_plans('2030-03-05 15:00 UTC'), 3,
  'midnight Mar 6 in Tokyo: the plan opens, and it is 09:00 in Chicago, so Sam and Riley get the heads-up at once');
select results_eq(
  $$ select p.group_id, p.birthday, p.time_zone, p.opens_at, p.sends_at, p.closes_at
       from public.birthday_plans p where p.person_id = pg_temp.person(3) $$,
  $$ values (current_setting('test.usuals')::uuid, date '2030-03-20', 'Asia/Tokyo',
             timestamptz '2030-03-05 15:00 UTC', timestamptz '2030-03-19 15:00 UTC',
             timestamptz '2030-03-26 15:00 UTC') $$,
  'Alex''s plan runs in his phone''s zone, Tokyo');
select is(pg_temp.told('birthday_heads_up'), array['Riley:Alex', 'Sam:Alex', 'Taylor:Casey'],
  'Riley (on an older phone, whose push send-push holds back) and Sam are told; Alex never');
select is(public.queue_birthday_plans('2030-03-05 15:00 UTC'), 0,
  'a second run at the same moment writes nothing again');
select is(public.queue_birthday_plans('2030-03-06 08:59 UTC'), 0, '08:59 UTC: not Jordan yet');
select is(public.queue_birthday_plans('2030-03-06 09:00 UTC'), 1,
  '09:00 UTC: Jordan, with no phone, gets the heads-up');

-- Morgan joins after the plan opened.
set local role authenticated;
do $$ begin
  perform pg_temp.act_as(6);
  perform public.join_group(current_setting('test.usuals_code'));
end $$;
reset role;
update public.memberships set joined_at = '2030-03-08 12:00 UTC'
 where user_id = pg_temp.person(6);

select is(public.queue_birthday_plans('2030-03-09 09:00 UTC'), 0,
  'Morgan, who joined in the two weeks, gets no heads-up');

-- The week-ahead push gives way (Builds 21).
select is(public.queue_birthday_pushes('2030-03-13 09:00 UTC'), 2,
  'a week ahead, 09:00 UTC: Jordan and Morgan, with no phone, still get the week-ahead push');
select is(public.queue_birthday_pushes('2030-03-13 14:00 UTC'), 1,
  '09:00 in Chicago: Riley, on 1.5.1, gets it; Sam, on 1.6.0, doesn''t');
select is(pg_temp.told('birthday'), array['Jordan:Alex', 'Morgan:Alex', 'Riley:Alex'],
  'nobody at or above birthday_plan_min_app_version is told a week ahead');

-- Sam and Jordan sign.
insert into public.birthday_card_notes (plan_id, user_id, body, created_at, updated_at) values
  (pg_temp.plan_of(3), pg_temp.person(1), 'Happy birthday, A.', '2030-03-07 10:00 UTC', '2030-03-07 10:00 UTC'),
  (pg_temp.plan_of(3), pg_temp.person(2), 'Cake''s on us.', '2030-03-08 10:00 UTC', '2030-03-08 10:00 UTC');

select is(public.queue_birthday_plans('2030-03-19 08:59 UTC'), 0, 'the day before, 08:59 UTC: no last call yet');
select is(public.queue_birthday_plans('2030-03-19 09:00 UTC'), 1,
  '09:00 UTC on the day before: Morgan, who hasn''t signed, gets the last call');
select is(public.queue_birthday_plans('2030-03-19 14:00 UTC'), 1,
  '09:00 in Chicago (daylight time now): Riley gets it');
select results_eq(
  $$ select t.display_name, n.data ->> 'signed_count', n.data ->> 'group_size'
       from public.notifications n join public.profiles t on t.id = n.user_id
      where n.kind = 'birthday_last_call' and n.actor_id = pg_temp.person(3)
      order by t.display_name $$,
  $$ values ('Morgan', '2', '4'), ('Riley', '2', '4') $$,
  'only those who haven''t signed get it: 2 of 4 have signed');

select is(public.queue_birthday_plans('2030-03-19 14:59 UTC'), 0, '23:59 in Tokyo: the card hasn''t gone');
select is(public.queue_birthday_plans('2030-03-19 15:00 UTC'), 1, 'midnight in Tokyo: the card goes out');
select results_eq(
  $$ select p.sent_at, p.group_name from public.birthday_plans p where p.id = pg_temp.plan_of(3) $$,
  $$ values (timestamptz '2030-03-19 15:00 UTC', 'The Usuals') $$,
  'sent at midnight, with the group''s name as it is');

set local role authenticated;
do $$ begin
  perform pg_temp.act_as(1);
  perform public.rename_group(current_setting('test.usuals')::uuid, 'The Regulars');
end $$;
reset role;
select is((select p.group_name from public.birthday_plans p where p.id = pg_temp.plan_of(3)),
  'The Usuals', 'renaming the group later doesn''t change the card''s name');

select is(public.queue_birthday_plans('2030-03-19 23:59 UTC'), 0, '08:59 in Tokyo: no card push yet');
select is(public.queue_birthday_plans('2030-03-20 00:00 UTC'), 2,
  '09:00 in Tokyo: the card push to Alex and the crew chat line');
select results_eq(
  $$ select n.user_id, n.actor_id, n.group_id, n.data ->> 'plan_id', n.data ->> 'person_name',
            n.data ->> 'group_name'
       from public.notifications n where n.kind = 'birthday_card' $$,
  $$ values (pg_temp.person(3), null::uuid, current_setting('test.usuals')::uuid,
             pg_temp.plan_of(3)::text, 'Alex', 'The Usuals') $$,
  'the card push: to Alex only, no actor, naming him and the group as it was');
select results_eq(
  $$ select m.user_id, m.kind, m.body, m.data
       from public.group_messages m
      where m.group_id = current_setting('test.usuals')::uuid
        and m.data ->> 'line' = 'birthday_today' $$,
  $$ values (null::uuid, 'system', '',
             jsonb_build_object('line', 'birthday_today', 'plan_id', pg_temp.plan_of(3)::text,
                                'person_id', pg_temp.person(3)::text, 'person_name', 'Alex')) $$,
  'the crew chat line: a grey line naming Alex, the only birthday item in the chat');
select is(public.queue_birthday_plans('2030-03-20 09:00 UTC'), 2,
  '09:00 UTC on the day: Jordan and Morgan get the day''s push');
select is(public.queue_birthday_plans('2030-03-20 14:00 UTC'), 2,
  '09:00 in Chicago: Sam and Riley get it');
select results_eq(
  $$ select t.display_name, n.data ->> 'sent', n.data ->> 'note_count'
       from public.notifications n join public.profiles t on t.id = n.user_id
      where n.kind = 'birthday_today' and n.actor_id = pg_temp.person(3)
      order by t.display_name $$,
  $$ values ('Jordan', 'true', '2'), ('Morgan', 'true', '2'), ('Riley', 'true', '2'), ('Sam', 'true', '2') $$,
  'the day''s push says the card went out with 2 messages');
select is(public.queue_birthday_plans('2030-03-20 14:00 UTC'), 0, 'run again: nothing twice');
select is(
  (select count(*)::int from public.group_messages m where m.data ->> 'line' = 'birthday_today'),
  2, 'one line per plan: Casey''s and Alex''s');

-- What the cards hold for Alex: a friend who left keeps their note; a
-- blocked author's is left off.
set local role authenticated;
do $$ begin
  perform pg_temp.act_as(2);
  perform public.leave_group(current_setting('test.usuals')::uuid);
end $$;
select pg_temp.act_as(3);
select results_eq(
  $$ select c.group_name, c.today, jsonb_path_query_array(c.notes, '$[*].author_name')
       from public.birthday_cards() c $$,
  $$ values ('The Usuals', false, '["Sam", "Jordan"]'::jsonb) $$,
  'Alex''s card: still The Usuals, oldest note first, and Jordan''s stays after he left');
reset role;
insert into public.blocks (blocker_id, blocked_id) values (pg_temp.person(3), pg_temp.person(1));
set local role authenticated;
select pg_temp.act_as(3);
select results_eq(
  $$ select jsonb_path_query_array(c.notes, '$[*].author_name') from public.birthday_cards() c $$,
  $$ values ('["Jordan"]'::jsonb) $$,
  'once Alex blocks Sam, Sam''s note is left off his card');
reset role;


-- Feb 29 in a leap year -----------------------------------------------------------------

select is(public.birthday_on(2032, 2::smallint, 29::smallint), date '2032-02-29', 'Feb 29 is Feb 29 in 2032');
select is(public.birthday_on(2031, 2::smallint, 29::smallint), date '2031-02-28', 'and Feb 28 in 2031');


-- May 2030: Taylor, in a group of one and a group of two ------------------------------------

select is(public.queue_birthday_plans('2030-05-03 00:00 UTC'), 1,
  'May 3: Taylor''s plan opens, once');
select results_eq(
  $$ select g.name from public.birthday_plans p join public.groups g on g.id = p.group_id
      where p.person_id = pg_temp.person(7) $$,
  $$ values ('Book Club') $$,
  'in Book Club only: Solo, a group of one, gets none');
update public.profiles set birthday_reminders = false where id = pg_temp.person(7);
select is(public.queue_birthday_plans('2030-05-03 09:00 UTC'), 0,
  'Taylor turned Birthday reminders off: Casey gets no heads-up');

update public.profiles set birth_day = 19 where id = pg_temp.person(7);
select results_eq(
  $$ select p.birthday, p.opens_at, p.sends_at, p.closes_at
       from public.birthday_plans p where p.person_id = pg_temp.person(7) $$,
  $$ values (date '2030-05-19', timestamptz '2030-05-05 00:00 UTC',
             timestamptz '2030-05-19 00:00 UTC', timestamptz '2030-05-26 00:00 UTC') $$,
  'Taylor''s birthday moves to May 19: the plan moves with it');


-- Leaving and deleting ---------------------------------------------------------------------------

select is(public.queue_birthday_plans('2031-02-14 00:00 UTC'), 1, 'Feb 14, 2031: Casey''s next plan opens');
set local role authenticated;
do $$ begin
  perform pg_temp.act_as(5);
  perform public.leave_group(current_setting('test.book_club')::uuid);
end $$;
reset role;
select is((select count(*)::int from public.birthday_plans p where p.person_id = pg_temp.person(5)), 0,
  'Casey leaves Book Club: her unsent plans there go');

set local role authenticated;
do $$ begin
  perform pg_temp.act_as(2);
  perform public.delete_account();
end $$;
reset role;
select is(
  (select count(*)::int from public.birthday_card_notes n where n.user_id = pg_temp.person(2)),
  0, 'Jordan deletes his account: his note goes with it');

set local role authenticated;
do $$ begin
  perform pg_temp.act_as(3);
  perform public.delete_account();
end $$;
reset role;
select is((select count(*)::int from public.birthday_plans p where p.person_id = pg_temp.person(3)), 0,
  'Alex deletes his account: his plan and sent card go');


-- Nobody but the database runs the job ----------------------------------------------------------

set local role authenticated;
select pg_temp.act_as(1);
select throws_ok($$ select public.queue_birthday_plans() $$, '42501', null,
  'signed in: cannot run queue_birthday_plans');
select throws_ok($$ select public.push_birthday_card(gen_random_uuid(), now()) $$, '42501', null,
  'signed in: cannot run push_birthday_card');
reset role;
select is((select count(*)::int from cron.job where jobname = 'queue_birthday_plans'), 1,
  'pg_cron runs queue_birthday_plans');

select * from finish();
rollback;
