-- The birthday push (Sprint 8): profiles.birthday_reminders,
-- birthday_reminders_on and queue_birthday_pushes.
--
-- Sprint 11 changed its meaning by decision (Caleb, decision 5): a person's
-- switch now says whether their group is told about THEIR birthday, and the
-- group is told seven days ahead, at 09:00 in each one's zone. So every
-- moment below is a week before the birthday, and Jordan's switch, off,
-- now keeps his own birthday quiet instead of keeping him from being told.
--
-- The clock is the at argument; the session's zone is Tokyo, so nothing
-- leans on it. The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner, Mar 14, no phone, so UTC), Jordan (a phone on
--     Chicago), Alex (an older phone on Auckland and a newer one on Tokyo),
--     Casey (Feb 29, no phone). Morgan (Mar 14) joined, then left.
--   Book Club:  Riley (owner, Mar 14, no phone) and Taylor (no phone).
-- Done when: "Birthday reminders as a push, for anyone who hasn't switched
-- them off", and "A birth year is never sent to another phone."
begin;
create extension if not exists pgtap with schema extensions;
select plan(50);

set local timezone to 'Asia/Tokyo';

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day, birth_year) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14, 1994),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2, 1995),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30, null),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 3, 14, 1993),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29, 1996),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 3, 14, 1992),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17, 1991);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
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
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.leave_group(current_setting('test.usuals')::uuid); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select i.code from public.group_invite(current_setting('test.book_club')::uuid) i), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.book_club_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.register_device('jordan-iphone', 'ios', 'America/Chicago'); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin
  perform public.register_device('alex-old-android', 'android', 'Pacific/Auckland');
  perform public.register_device('alex-new-iphone', 'ios', 'Asia/Tokyo');
end $$;
reset role;

-- Alex's Auckland phone was last opened yesterday; the Tokyo one is his now.
update public.device_tokens set updated_at = now() - interval '1 day'
 where token = 'alex-old-android';

-- Who has been told about whom, as "told:about:year".
create function pg_temp.told()
returns text[]
language sql
as $$
  select coalesce(array_agg(t.display_name || ':' || a.display_name || ':' || (n.data ->> 'year')
                            order by t.display_name, n.data ->> 'year', a.display_name), '{}')
    from public.notifications n
    join public.profiles t on t.id = n.user_id
    join public.profiles a on a.id = n.actor_id
   where n.kind = 'birthday'
$$;


-- Mar 7 2030: a week before Sam's birthday (and Riley's, and Morgan's) ------------------

select is(public.queue_birthday_pushes('2030-03-06 23:59 UTC'), 0,
  '08:59 in Tokyo: nobody yet, though it is past 09:00 on Alex''s older Auckland phone');
select is(public.queue_birthday_pushes('2030-03-07 00:00 UTC'), 1,
  '09:00 in Tokyo: Alex, on his newest phone''s zone, is told');
select is(pg_temp.told(), array['Alex:Sam:2030'],
  'Alex is told about Sam, and not about Morgan, who left, or Riley, in another group');
select is(public.queue_birthday_pushes('2030-03-07 00:00 UTC'), 0,
  'a second run at the same moment tells nobody again');
select is(public.queue_birthday_pushes('2030-03-07 08:59 UTC'), 0,
  '08:59 in UTC: nobody more');
select is(public.queue_birthday_pushes('2030-03-07 09:00 UTC'), 2,
  '09:00 in UTC: the two with no phone are told');
select is(pg_temp.told(), array['Alex:Sam:2030', 'Casey:Sam:2030', 'Taylor:Riley:2030'],
  'Casey about Sam, and Taylor about Riley; Sam is never told about his own birthday');
select is(public.queue_birthday_pushes('2030-03-07 14:59 UTC'), 0,
  '08:59 in Chicago (standard time until Mar 10): nobody more');
select is(public.queue_birthday_pushes('2030-03-07 15:00 UTC'), 1,
  '09:00 in Chicago: Jordan is told');
select is(public.queue_birthday_pushes('2030-03-07 22:00 UTC'), 0,
  'a run later the same day tells nobody twice');
select is(public.queue_birthday_pushes('2030-03-08 05:59 UTC'), 0,
  'the last minute of Mar 7 in Chicago: still nobody twice');
select is(pg_temp.told(),
  array['Alex:Sam:2030', 'Casey:Sam:2030', 'Jordan:Sam:2030', 'Taylor:Riley:2030'],
  'Mar 7 2030: everyone else in each group was told once about a Mar 14 birthday; Morgan and Riley were never told, nor told about');

-- What a birthday row holds.
select results_eq(
  $$ select kind, event_id, actor_id, data from public.notifications
      where kind = 'birthday' and user_id = '00000000-0000-4000-8000-000000000003' $$,
  $$ values ('birthday'::text, null::uuid, '00000000-0000-4000-8000-000000000001'::uuid,
             '{"actor_name": "Sam", "year": 2030, "days_before": 7}'::jsonb) $$,
  'a birthday row: no event, the birthday person as actor, their first name, the year it is for and a week ahead');
select is(
  (select array_agg(distinct k order by k) from public.notifications n,
          jsonb_object_keys(n.data) k where n.kind = 'birthday'),
  array['actor_name', 'days_before', 'year'],
  'birthday rows carry only actor_name, days_before and year');
select is(
  (select count(*)::int from public.notifications n
    where n.kind = 'birthday'
      and (n.data::text ~ '199[0-9]' or n.data::text ~ '"age"')),
  0, 'Done when: no birthday row carries a year of birth or an age');
select is(
  (select count(*)::int from public.notifications where pushed_at is not null),
  0, 'the rows wait for send-push, as every notification does');

-- The bell's list.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select kind, actor_id from public.notifications where kind = 'birthday' $$,
  $$ values ('birthday'::text, '00000000-0000-4000-8000-000000000001'::uuid) $$,
  'Alex reads his own birthday row, and nobody else''s');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is((select count(*)::int from public.notifications where kind = 'birthday'), 0,
  'Sam reads none of the rows about him');
reset role;


-- The switch ----------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(public.birthday_reminders_on(), true, 'switch: on by default');
select throws_ok($$ select birthday_reminders from public.profiles $$, '42501', null,
  'switch: nobody reads the column directly, their own included');
select lives_ok(
  $$ update public.profiles set birthday_reminders = false where id = auth.uid() $$,
  'switch: Jordan turns his off');
select is(public.birthday_reminders_on(), false, 'switch: and reads it back off');
select lives_ok(
  $$ update public.profiles set birthday_reminders = false
      where id = '00000000-0000-4000-8000-000000000001' $$,
  'switch: Jordan''s change to Sam''s switch raises nothing');
select throws_ok(
  $$ update public.profiles set display_name = 'J' where id = auth.uid() and birthday_reminders $$,
  '42501', null, 'switch: nor can anyone filter on it');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(public.birthday_reminders_on(), true, 'switch: and Sam''s is still on');
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.birthday_reminders_on() $$, 'RD001', 'not_signed_in',
  'switch: no user is refused');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select public.birthday_reminders_on() $$, '42501', null,
  'switch: signed out can''t run it');
select throws_ok($$ update public.profiles set birthday_reminders = false $$, '42501', null,
  'switch: signed out can''t change one');
reset role;

-- Mar 7 2031, with Jordan's switch off.
select is(public.queue_birthday_pushes('2031-03-07 14:30 UTC'), 3,
  'a year on, late on Mar 7 in Tokyo and mid-afternoon in UTC: three are told');
select is(public.queue_birthday_pushes('2031-03-07 15:30 UTC'), 1,
  '09:30 in Chicago: Jordan is told too');
select is(
  (select array_agg(t order by t) from unnest(pg_temp.told()) t where t like '%:2031'),
  array['Alex:Sam:2031', 'Casey:Sam:2031', 'Jordan:Sam:2031', 'Taylor:Riley:2031'],
  'once more each year; Jordan''s switch is about his own birthday, so he is still told about Sam''s');
select is(public.queue_birthday_pushes('2031-06-25 14:30 UTC'), 0,
  'Jun 25 2031, a week before Jordan''s Jul 2: his switch is off, so nobody is told, in Tokyo, UTC or Chicago');
select is(public.queue_birthday_pushes('2030-11-23 15:30 UTC'), 3,
  'Nov 23 2030, a week before Alex''s Nov 30, his switch on: Sam, Casey and Jordan are told, never Alex');


-- Feb 29 --------------------------------------------------------------------------------

select is(public.queue_birthday_pushes('2031-02-21 08:59 UTC'), 1,
  'Feb 21 2031, a week before Feb 28, since 2031 has no Feb 29: 17:59 in Tokyo, so Alex is told about Casey');
select is(public.queue_birthday_pushes('2031-02-21 09:00 UTC'), 1,
  '09:00 in UTC: Sam is told about Casey');
select is(public.queue_birthday_pushes('2031-02-21 15:00 UTC'), 1,
  '09:00 in Chicago: Jordan is told about Casey');
select is(public.queue_birthday_pushes('2031-02-22 15:00 UTC'), 0,
  'Feb 22 2031, a week before Mar 1: nobody is told again');
select is(public.queue_birthday_pushes('2032-02-21 15:00 UTC'), 0,
  'Feb 21 2032, a week before Feb 28 in a leap year: not Casey''s birthday');
select is(public.queue_birthday_pushes('2032-02-22 14:59 UTC'), 2,
  'Feb 22 2032, a week before Feb 29: Sam and Alex are told (08:59 in Chicago, so not Jordan yet)');
select is(
  (select array_agg(t order by t) from unnest(pg_temp.told()) t where t like '%:Casey:%'),
  array['Alex:Casey:2031', 'Alex:Casey:2032', 'Jordan:Casey:2031', 'Sam:Casey:2031', 'Sam:Casey:2032'],
  'Casey''s birthday is told once a year, a week before Feb 28 or Feb 29');

-- Over New Year: the year is the birthday's.
update public.profiles set birth_month = 1, birth_day = 3
 where id = '00000000-0000-4000-8000-000000000007';
select is(public.queue_birthday_pushes('2032-12-27 12:00 UTC'), 1,
  'Dec 27 2032, a week before Taylor''s Jan 3: Riley is told');
select ok('Riley:Taylor:2033' = any (pg_temp.told()),
  'and the row is for 2033, the year of the birthday');

-- A deleted profile is never told, nor told about. Riley's row is marked
-- deleted here while she is still in Book Club, which delete_account never
-- leaves behind, so the check itself is what is proved.
update public.profiles set deleted_at = now()
 where id = '00000000-0000-4000-8000-000000000004';
select is(public.queue_birthday_pushes('2033-03-07 12:00 UTC'), 2,
  'Mar 7 2033: Alex and Casey are told about Sam (07:00 in Chicago, so not Jordan yet)');
select ok(not ('Taylor:Riley:2033' = any (pg_temp.told())),
  'and Taylor is not told about Riley, whose profile is deleted');
select is(public.queue_birthday_pushes('2033-12-27 12:00 UTC'), 0,
  'Dec 27 2033: Riley, deleted, is not told about Taylor''s Jan 3');

-- One a year, whatever writes it.
select throws_ok(
  $$ insert into public.notifications (user_id, kind, actor_id, data)
     values ('00000000-0000-4000-8000-000000000003', 'birthday',
             '00000000-0000-4000-8000-000000000001', '{"year": 2030}') $$,
  '23505', null, 'a second birthday row for the same person, birthday and year is refused');


-- Who can run it ---------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok($$ select public.queue_birthday_pushes() $$, '42501', null,
  'signed in: can''t run queue_birthday_pushes');
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select public.queue_birthday_pushes() $$, '42501', null,
  'signed out: can''t run it');
reset role;
set local role service_role;
select throws_ok($$ select public.queue_birthday_pushes() $$, '42501', null,
  'the service role can''t run it');
reset role;

select is(
  (select concat_ws(' | ', j.schedule, j.command, j.username, j.active)
     from cron.job j where j.jobname = 'queue_birthday_pushes'),
  '*/15 * * * * | select public.queue_birthday_pushes() | postgres | t',
  'pg_cron runs queue_birthday_pushes every 15 minutes, as the database''s owner');

select * from finish();
rollback;
