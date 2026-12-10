-- Who can read and write date_poll_options and date_poll_votes, as each of
-- the seven test people and signed out.
--
-- The Usuals: Sam (owner, host of the poll Game night), Jordan, Alex, Riley,
-- Casey and Morgan. Elsewhere: Taylor, alone, with her own poll.
-- Jordan votes Can on the first day and Can't on the second; Morgan votes Can
-- on the first, then leaves. Sam starts as Can on all three days.
-- So Game night has 3 options and 6 votes (Sam 3, Jordan 2, Morgan 1).
begin;
create extension if not exists pgtap with schema extensions;
select plan(49);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 6, 6);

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
  for i in 2 .. 6 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
do $$ begin
  perform public.start_group('Elsewhere');
  perform set_config('test.taylors', public.create_poll(
    '00000000-0000-4000-8000-0000000000a7', 'Taylor''s dinner',
    array['2030-02-01', '2030-02-02']::date[], null, 'Europe/London')::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.game', public.create_poll(
    '00000000-0000-4000-8000-0000000000a1', 'Game night',
    array['2030-01-15', '2030-01-16', '2030-01-18']::date[], '20:00', 'America/Chicago')::text, true);
end $$;

reset role;
do $$ begin
  perform set_config('test.day1', (select o.id::text from public.date_poll_options o
    where o.event_id = current_setting('test.game')::uuid order by o.starts_at limit 1), true);
  perform set_config('test.day2', (select o.id::text from public.date_poll_options o
    where o.event_id = current_setting('test.game')::uuid order by o.starts_at offset 1 limit 1), true);
  perform set_config('test.taylor_day', (select o.id::text from public.date_poll_options o
    where o.event_id = current_setting('test.taylors')::uuid order by o.starts_on limit 1), true);
  perform set_config('test.game_days', (select string_agg(o.id::text, ',') from public.date_poll_options o
    where o.event_id = current_setting('test.game')::uuid), true);
end $$;
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform public.vote_on_poll(current_setting('test.day1')::uuid, true);
  perform public.vote_on_poll(current_setting('test.day2')::uuid, false);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  perform public.vote_on_poll(current_setting('test.day1')::uuid, true);
end $$;
reset role;

update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';


-- The rules themselves -------------------------------------------------------------------

select ok(
  (select relrowsecurity from pg_class where oid = 'public.date_poll_options'::regclass),
  'date_poll_options: row-level security is on'
);
select ok(
  (select relrowsecurity from pg_class where oid = 'public.date_poll_votes'::regclass),
  'date_poll_votes: row-level security is on'
);
select is(
  (select string_agg(concat_ws(' ', tablename, cmd, array_to_string(roles, ',')), '; '
                     order by tablename)
     from pg_policies
    where schemaname = 'public' and tablename in ('date_poll_options', 'date_poll_votes')),
  'date_poll_options SELECT authenticated; date_poll_votes SELECT authenticated',
  'each table has one policy: reading, for signed-in people'
);
select ok(
  (select bool_and(qual ~ 'is_group_member|can_see_event|my_event_ids') from pg_policies
    where schemaname = 'public' and tablename in ('date_poll_options', 'date_poll_votes')),
  'both policies ask the one membership helper, or since Sprint 16.5 the one event access check built on it, or since Sprint 17 my_event_ids, its once-per-query form'
);
select table_privs_are('public', 'date_poll_options', 'anon', array[]::text[],
  'signed out: no privilege on date_poll_options');
select table_privs_are('public', 'date_poll_votes', 'anon', array[]::text[],
  'signed out: no privilege on date_poll_votes');
select table_privs_are('public', 'date_poll_options', 'authenticated', array['SELECT'],
  'signed in: date_poll_options is read only');
select table_privs_are('public', 'date_poll_votes', 'authenticated', array['SELECT'],
  'signed in: date_poll_votes is read only');

select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('create_poll', 'vote_on_poll', 'pick_poll_day')
      and has_function_privilege('anon', oid, 'execute')),
  0,
  'signed out: can''t run create_poll, vote_on_poll or pick_poll_day'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('create_poll', 'vote_on_poll', 'pick_poll_day')
      and has_function_privilege('authenticated', oid, 'execute')),
  4,
  'signed in: can run the three poll functions and Sprint 16''s create_poll(target_group_id, ...), which check the caller themselves'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('enforce_poll_max_days', 'refuse_change_while_polling',
                      'refuse_santa_while_polling')
      and (has_function_privilege('anon', oid, 'execute')
           or has_function_privilege('authenticated', oid, 'execute'))),
  0,
  'nobody signed in or out can run the three new trigger functions'
);


-- Reading, as each person -----------------------------------------------------------------

create temporary table seen (who text, options int, votes int) on commit drop;
grant all on seen to authenticated;

set local role authenticated;

do $$
declare
  person record;
begin
  for person in
    select * from (values (1, 'Sam'), (2, 'Jordan'), (3, 'Alex'), (4, 'Riley'), (5, 'Casey'),
                          (6, 'Morgan'), (7, 'Taylor')) as p(n, name)
  loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}',
      lpad(person.n::text, 12, '0')), true);
    insert into seen
    select person.name,
           (select count(*)::int from public.date_poll_options o
             where o.event_id = current_setting('test.game')::uuid),
           -- By the days' ids, so the votes' own policy is what decides.
           (select count(*)::int from public.date_poll_votes v
             where v.option_id = any (string_to_array(current_setting('test.game_days'), ',')::uuid[]));
  end loop;
end $$;

select results_eq(
  $$ select options, votes from seen where who = 'Sam' $$,
  $$ values (3, 6) $$,
  'the host reads all 3 days and all 6 answers, Morgan''s from before she left included'
);
select results_eq(
  $$ select options, votes from seen where who = 'Jordan' $$,
  $$ values (3, 6) $$,
  'Jordan, a member who voted, reads every day and every answer: everyone sees the grid'
);
select results_eq(
  $$ select options, votes from seen where who = 'Alex' $$,
  $$ values (3, 6) $$,
  'Alex, a member who hasn''t voted, reads every day and every answer'
);
select results_eq(
  $$ select options, votes from seen where who = 'Riley' $$,
  $$ values (3, 6) $$,
  'Riley, a member, reads every day and every answer'
);
select results_eq(
  $$ select options, votes from seen where who = 'Casey' $$,
  $$ values (3, 6) $$,
  'Casey, a member, reads every day and every answer'
);
select results_eq(
  $$ select options, votes from seen where who = 'Morgan' $$,
  $$ values (0, 0) $$,
  'Morgan, who left, reads nothing, not even her own answer'
);
select results_eq(
  $$ select options, votes from seen where who = 'Taylor' $$,
  $$ values (0, 0) $$,
  'Taylor, outside the group, reads nothing of Game night'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select results_eq(
  $$ select (select count(*)::int from public.date_poll_options),
            (select count(*)::int from public.date_poll_votes) $$,
  $$ values (2, 2) $$,
  'Taylor reads her own poll''s 2 days and her own 2 answers, and nothing else in either table'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select (select count(*)::int from public.date_poll_options
              where event_id = current_setting('test.taylors')::uuid),
            (select count(*)::int from public.date_poll_votes
              where user_id = '00000000-0000-4000-8000-000000000007') $$,
  $$ values (0, 0) $$,
  'Jordan reads nothing of Taylor''s poll in another group'
);

reset role;
set local role anon;
select throws_ok(
  $$ select count(*) from public.date_poll_options $$,
  '42501', null, 'signed out: can''t read date_poll_options'
);
select throws_ok(
  $$ select count(*) from public.date_poll_votes $$,
  '42501', null, 'signed out: can''t read date_poll_votes'
);
select throws_ok(
  $$ select public.vote_on_poll(current_setting('test.day1')::uuid, true) $$,
  '42501', null, 'signed out: can''t vote'
);
select throws_ok(
  $$ select public.create_poll(null, 'Sneaky', array['2030-01-15', '2030-01-16']::date[],
       '20:00', 'UTC') $$,
  '42501', null, 'signed out: can''t make a poll'
);
select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.game')::uuid,
       current_setting('test.day1')::uuid) $$,
  '42501', null, 'signed out: can''t pick a day'
);
reset role;

-- A signed-in role with no person: the functions say not signed in.
set local role authenticated;
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.vote_on_poll(current_setting('test.day1')::uuid, true) $$,
  'RD001', 'not_signed_in', 'no person: vote_on_poll says not signed in'
);
select throws_ok(
  $$ select public.create_poll(null, 'Sneaky', array['2030-01-15', '2030-01-16']::date[],
       '20:00', 'UTC') $$,
  'RD001', 'not_signed_in', 'no person: create_poll says not signed in'
);
select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.game')::uuid,
       current_setting('test.day1')::uuid) $$,
  'RD001', 'not_signed_in', 'no person: pick_poll_day says not signed in'
);
select results_eq(
  $$ select (select count(*)::int from public.date_poll_options),
            (select count(*)::int from public.date_poll_votes) $$,
  $$ values (0, 0) $$,
  'no person: reads nothing in either table'
);


-- Writing directly, as a member and as the host -----------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.date_poll_votes (option_id, user_id, available)
     values (current_setting('test.day1')::uuid, auth.uid(), true) $$,
  '42501', null, 'a member can''t add a vote directly, even their own'
);
select throws_ok(
  $$ update public.date_poll_votes set available = false
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'a member can''t change anyone''s vote directly'
);
select throws_ok(
  $$ delete from public.date_poll_votes $$,
  '42501', null, 'a member can''t delete votes'
);
select throws_ok(
  $$ insert into public.date_poll_options (event_id, starts_on)
     values (current_setting('test.game')::uuid, '2030-01-20') $$,
  '42501', null, 'a member can''t add a day'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ insert into public.date_poll_options (event_id, starts_on)
     values (current_setting('test.game')::uuid, '2030-01-20') $$,
  '42501', null, 'the host can''t add a day directly'
);
select throws_ok(
  $$ update public.date_poll_options set starts_at = starts_at + interval '1 day' $$,
  '42501', null, 'the host can''t move a day'
);
select throws_ok(
  $$ delete from public.date_poll_options $$,
  '42501', null, 'the host can''t remove a day'
);
select throws_ok(
  $$ update public.date_poll_votes set available = false
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'the host can''t change a friend''s vote'
);
select throws_ok(
  $$ delete from public.date_poll_votes $$,
  '42501', null, 'the host can''t delete votes'
);


-- Voting from outside -------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ select public.vote_on_poll(current_setting('test.day1')::uuid, true) $$,
  'RD007', 'event_not_found', 'Taylor, outside the group, can''t vote on Game night'
);
select throws_ok(
  $$ select public.pick_poll_day(current_setting('test.game')::uuid,
       current_setting('test.day1')::uuid) $$,
  'RD007', 'event_not_found', 'Taylor can''t pick Game night''s day'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select throws_ok(
  $$ select public.vote_on_poll(current_setting('test.day1')::uuid, false) $$,
  'RD007', 'event_not_found', 'Morgan, who left, can''t vote or change her vote'
);
select throws_ok(
  $$ select public.create_poll(null, 'Morgan''s', array['2030-01-15', '2030-01-16']::date[],
       '20:00', 'UTC') $$,
  'RD006', 'not_a_member', 'Morgan, in no group now, can''t make a poll'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.vote_on_poll(current_setting('test.taylor_day')::uuid, true) $$,
  'RD007', 'event_not_found', 'Jordan can''t vote on Taylor''s poll in another group'
);
select throws_ok(
  $$ select public.vote_on_poll('00000000-0000-4000-8000-0000000000ff', true) $$,
  'RD007', 'event_not_found', 'a day that doesn''t exist is the same error'
);

-- The events row of a poll reads like any other event's.
select results_eq(
  $$ select title, status from public.events where id = current_setting('test.game')::uuid $$,
  $$ values ('Game night'::text, 'polling'::text) $$,
  'a member reads the poll''s event row, status polling'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is_empty(
  $$ select 1 from public.events where id = current_setting('test.game')::uuid $$,
  'Morgan, who left, can''t read the poll''s event row'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is_empty(
  $$ select 1 from public.events where id = current_setting('test.game')::uuid $$,
  'Taylor can''t read the poll''s event row'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is_empty(
  $$ select 1 from public.notifications $$,
  'Morgan reads no notification of the poll'
);
reset role;

select results_eq(
  $$ select (select count(*)::int from public.date_poll_options
              where event_id = current_setting('test.game')::uuid),
            (select count(*)::int from public.date_poll_votes v
              join public.date_poll_options o on o.id = v.option_id
              where o.event_id = current_setting('test.game')::uuid),
            (select bool_and(v.available) from public.date_poll_votes v
              where v.user_id = '00000000-0000-4000-8000-000000000001') $$,
  $$ values (3, 6, true) $$,
  'nothing anyone tried changed a day or an answer'
);

select * from finish();
rollback;
