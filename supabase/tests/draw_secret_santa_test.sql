-- draw_secret_santa: the host draws names on the server, and it writes every
-- pair or none.
--
-- All seven test people are in The Usuals; Sam made every event here, so
-- Sam is the host. The events, each with Secret Santa on unless it says:
--   Holiday swap  all seven are in; Sam and Jordan, and Alex and Riley, are
--                 blocked. Drawn 200 times.
--   Small swap    Sam and Jordan are in, Alex says "Not this year", then "I'm
--                 in"; Sam and Jordan are blocked, then unblocked.
--   Tight swap    Sam, Jordan, Alex and Riley are in. Sam can't draw Jordan or
--                 Alex, and Jordan can't draw Alex: Sam and Jordan could each
--                 only draw Riley.
--   Trio          Sam, Jordan and Alex, no pairs. Drawn 100 times.
--   Party         Sam, Jordan, Alex and Riley are in, Casey says "Not this
--                 year", Morgan doesn't answer, Taylor says "I'm in" and then
--                 leaves the group.
--   Jordan's swap Jordan's, with three in; Jordan then leaves the group.
--   Game night    Secret Santa off.
-- Done when:
--   "With the seven test people and two blocked pairs, 200 test draws each
--   give everyone exactly one match, never themselves and never a blocked
--   pair."
--   "A second draw, a late "I'm in" and a draw by someone who isn't the host
--   are each refused by the server." (The late "I'm in" is in
--   ss_participants_test.sql.)
--   "An impossible set of pairs gives the host the message and writes
--   nothing."
begin;
create extension if not exists pgtap with schema extensions;
select plan(33);

-- From Sprint 16.7 the draw shuffles with gen_random_uuid(), which no seed
-- reaches, so every check here reads the pairs the draw made rather than
-- expecting some. The seed is left for anything else that uses random().
select setseed(0.5);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 6, 1);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.swap', public.create_event(current_setting('test.usuals')::uuid,
    'Holiday swap', event_starts_on => '2026-12-19', secret_santa_on => true)::text, true);
  perform set_config('test.small', public.create_event(current_setting('test.usuals')::uuid,
    'Small swap', event_starts_on => '2026-12-20', secret_santa_on => true)::text, true);
  perform set_config('test.tight', public.create_event(current_setting('test.usuals')::uuid,
    'Tight swap', event_starts_on => '2026-12-21', secret_santa_on => true)::text, true);
  perform set_config('test.trio', public.create_event(current_setting('test.usuals')::uuid,
    'Trio', event_starts_on => '2026-12-22', secret_santa_on => true)::text, true);
  perform set_config('test.party', public.create_event(current_setting('test.usuals')::uuid,
    'Party', event_starts_on => '2026-12-23', secret_santa_on => true)::text, true);
  perform set_config('test.game_night', public.create_event(current_setting('test.usuals')::uuid,
    'Game night', event_starts_on => '2026-12-12')::text, true);
end $$;

-- Everyone joins, and answers as themselves:
--   Holiday swap: all seven in.
--   Small swap:   Sam and Jordan in, Alex "Not this year".
--   Tight swap:   Sam, Jordan, Alex and Riley in.
--   Trio:         Sam, Jordan and Alex in.
--   Party:        Sam, Jordan, Alex, Riley and Taylor in, Casey "Not this
--                 year", Morgan no answer.
do $$
declare
  i integer;
  me uuid;
begin
  for i in 1 .. 7 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    me := auth.uid();
    if i > 1 then
      perform public.join_group(current_setting('test.code'));
    end if;
    insert into public.ss_participants (event_id, user_id, joined)
    values (current_setting('test.swap')::uuid, me, true);
    if i <= 3 then
      insert into public.ss_participants (event_id, user_id, joined)
      values (current_setting('test.small')::uuid, me, i <= 2),
             (current_setting('test.trio')::uuid, me, true);
    end if;
    if i <= 4 then
      insert into public.ss_participants (event_id, user_id, joined)
      values (current_setting('test.tight')::uuid, me, true);
    end if;
    if i <> 6 then
      insert into public.ss_participants (event_id, user_id, joined)
      values (current_setting('test.party')::uuid, me, i <> 5);
    end if;
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.add_ss_exclusion(current_setting('test.swap')::uuid,
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002');
  perform public.add_ss_exclusion(current_setting('test.swap')::uuid,
    '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000004');
  perform public.add_ss_exclusion(current_setting('test.tight')::uuid,
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002');
  perform public.add_ss_exclusion(current_setting('test.tight')::uuid,
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003');
  perform public.add_ss_exclusion(current_setting('test.tight')::uuid,
    '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003');
end $$;
reset role;

-- 200 draws of the Holiday swap ---------------------------------------------------------
-- Each draw runs as Sam, signed in. Between draws its pairs and drawn_at are
-- cleared here, as the database owner, which nobody signed in can do.

create temp table draws (draw integer, giver uuid, receiver uuid);

do $$
declare
  n integer;
begin
  for n in 1 .. 200 loop
    set local role authenticated;
    perform set_config('request.jwt.claims',
      '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
    perform public.draw_secret_santa(current_setting('test.swap')::uuid);
    reset role;

    insert into draws (draw, giver, receiver)
    select n, a.giver, a.receiver
      from public.ss_assignments a
     where a.event_id = current_setting('test.swap')::uuid;

    delete from public.ss_assignments a where a.event_id = current_setting('test.swap')::uuid;
    update public.secret_santa s set drawn_at = null
     where s.event_id = current_setting('test.swap')::uuid;
  end loop;
end $$;

select is((select count(distinct draw)::int from draws), 200,
  '200 draws ran, each without an error');
select is(
  (select count(*)::int from (
     select draw from draws
      group by draw
     having array_agg(giver order by giver) = array(
              select ('00000000-0000-4000-8000-' || lpad(i::text, 12, '0'))::uuid
                from generate_series(1, 7) i)
        and count(distinct receiver) = 7
        and count(*) = 7) d),
  200,
  'Done when: in each of the 200 draws, each of the seven gives once and is drawn once'
);
select is((select count(*)::int from draws where giver = receiver), 0,
  'Done when: in 200 draws, nobody ever draws themselves');
select is(
  (select count(*)::int from draws
    where (least(giver, receiver), greatest(giver, receiver)) in (
      ('00000000-0000-4000-8000-000000000001'::uuid, '00000000-0000-4000-8000-000000000002'::uuid),
      ('00000000-0000-4000-8000-000000000003'::uuid, '00000000-0000-4000-8000-000000000004'::uuid))),
  0,
  'Done when: in 200 draws, nobody ever draws the other half of a blocked pair, either way'
);
-- 7 people can each draw 6 others; the two pairs take away 4 of those 42.
select is((select count(distinct (giver, receiver))::int from draws), 38,
  'the draw is random: over 200 draws, every one of the 38 allowed matches came up');
select is((select count(*)::int from public.ss_assignments), 0,
  'and the swap is back to undrawn');

-- A draw that only works by moving someone: Trio, 100 times --------------------------------
-- With three people and no pairs, placing givers one by one leaves the last
-- one only themselves a third of the time; the draw must move someone.

do $$
declare
  n integer;
begin
  for n in 1 .. 100 loop
    set local role authenticated;
    perform set_config('request.jwt.claims',
      '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
    perform public.draw_secret_santa(current_setting('test.trio')::uuid);
    reset role;

    insert into draws (draw, giver, receiver)
    select 1000 + n, a.giver, a.receiver
      from public.ss_assignments a
     where a.event_id = current_setting('test.trio')::uuid;

    delete from public.ss_assignments a where a.event_id = current_setting('test.trio')::uuid;
    update public.secret_santa s set drawn_at = null
     where s.event_id = current_setting('test.trio')::uuid;
  end loop;
end $$;

select is(
  (select count(*)::int from (
     select draw from draws where draw > 1000
      group by draw
     having count(*) = 3 and count(distinct receiver) = 3
        and count(*) filter (where giver = receiver) = 0) d),
  100,
  'three people with no pairs: 100 draws, every one complete'
);
select is((select count(distinct (giver, receiver))::int from draws where draw > 1000), 6,
  'three people: both ways round came up');

-- Refused: who may draw ----------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.swap')::uuid) $$,
  'RD007', 'event_not_found',
  'Done when: a draw by someone who isn''t the host (Jordan) is refused'
);

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.swap')::uuid) $$,
  'RD001', 'not_signed_in',
  'with no one signed in, a draw is refused'
);

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.swap')::uuid) $$,
  '42501', null,
  'signed out: cannot run draw_secret_santa'
);
reset role;

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.game_night')::uuid) $$,
  'RD012', 'secret_santa_off',
  'the host can''t draw an event with Secret Santa off'
);
select throws_ok(
  $$ select public.draw_secret_santa(gen_random_uuid()) $$,
  'RD007', 'event_not_found',
  'no event has that id'
);

-- Refused: too few, and impossible -----------------------------------------------------------

select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.small')::uuid) $$,
  'RD010', 'too_few_people',
  'two people in (Alex said "Not this year"): the draw needs at least 3'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
update public.ss_participants set joined = true
 where event_id = current_setting('test.small')::uuid
   and user_id = '00000000-0000-4000-8000-000000000003';

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.add_ss_exclusion(current_setting('test.small')::uuid,
       '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001') $$,
  'Sam blocks himself and Jordan in the Small swap, now three are in'
);
-- With three people, the only draws are the two rings, Sam to Jordan to
-- Alex and Sam to Alex to Jordan, and each has Sam and Jordan next to each
-- other. So no draw exists.
select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.small')::uuid) $$,
  'RD011', 'draw_impossible',
  'Done when: three people with one pair blocked: the host is told the draw is impossible'
);
select results_eq(
  $$ select (select count(*)::int from public.ss_assignments
              where event_id = current_setting('test.small')::uuid),
            (select drawn_at from public.secret_santa
              where event_id = current_setting('test.small')::uuid) $$,
  $$ values (0, null::timestamptz) $$,
  'Done when: the impossible draw wrote nothing, and names are still undrawn'
);

select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.tight')::uuid) $$,
  'RD011', 'draw_impossible',
  'four people where Sam and Jordan could each only draw Riley: impossible'
);
select results_eq(
  $$ select (select count(*)::int from public.ss_assignments
              where event_id = current_setting('test.tight')::uuid),
            (select drawn_at from public.secret_santa
              where event_id = current_setting('test.tight')::uuid) $$,
  $$ values (0, null::timestamptz) $$,
  'and wrote nothing either'
);

reset role;
select results_eq(
  $$ select count(*)::int from public.ss_assignments
      where event_id in (current_setting('test.small')::uuid, current_setting('test.tight')::uuid) $$,
  $$ values (0) $$,
  'read as the database owner too: no pair was written by either impossible draw'
);
set local role authenticated;

select lives_ok(
  $$ select public.remove_ss_exclusion(current_setting('test.small')::uuid,
       '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002') $$,
  'the host removes the pair, as the message asks'
);
select lives_ok(
  $$ select public.draw_secret_santa(current_setting('test.small')::uuid) $$,
  'and the Small swap draws'
);

-- Refused: a second draw ---------------------------------------------------------------------

reset role;
do $$ begin
  perform set_config('test.small_pairs',
    (select string_agg(a.giver || '>' || a.receiver, ',' order by a.giver)
       from public.ss_assignments a where a.event_id = current_setting('test.small')::uuid), true);
  perform set_config('test.small_drawn_at',
    (select s.drawn_at::text from public.secret_santa s
      where s.event_id = current_setting('test.small')::uuid), true);
end $$;
set local role authenticated;

select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.small')::uuid) $$,
  'RD009', 'already_drawn',
  'Done when: a second draw is refused'
);

reset role;
select results_eq(
  $$ select (select string_agg(a.giver || '>' || a.receiver, ',' order by a.giver)
               from public.ss_assignments a where a.event_id = current_setting('test.small')::uuid),
            (select s.drawn_at::text from public.secret_santa s
              where s.event_id = current_setting('test.small')::uuid) $$,
  $$ values (current_setting('test.small_pairs'), current_setting('test.small_drawn_at')) $$,
  'the refused second draw changed no pair and not drawn_at'
);
select ok(current_setting('test.small_drawn_at') <> '',
  'the first draw set drawn_at');
set local role authenticated;

-- Who is in the draw ------------------------------------------------------------------------

reset role;
-- Taylor said "I'm in" to the Party, then leaves the group.
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000007';
set local role authenticated;

select lives_ok(
  $$ select public.draw_secret_santa(current_setting('test.party')::uuid) $$,
  'the host draws the Party'
);
reset role;
select results_eq(
  $$ select giver from public.ss_assignments
      where event_id = current_setting('test.party')::uuid order by giver $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid), ('00000000-0000-4000-8000-000000000002'::uuid),
            ('00000000-0000-4000-8000-000000000003'::uuid), ('00000000-0000-4000-8000-000000000004'::uuid) $$,
  'the Party''s draw has exactly the four who are in and still in the group'
);
select is(
  (select count(*)::int from public.ss_assignments
    where event_id = current_setting('test.party')::uuid
      and '00000000-0000-4000-8000-000000000005' in (giver, receiver)),
  0, 'Casey, who said "Not this year", is left out');
select is(
  (select count(*)::int from public.ss_assignments
    where event_id = current_setting('test.party')::uuid
      and '00000000-0000-4000-8000-000000000006' in (giver, receiver)),
  0, 'Morgan, who never answered, is left out (decision 3)');
select is(
  (select count(*)::int from public.ss_assignments
    where event_id = current_setting('test.party')::uuid
      and '00000000-0000-4000-8000-000000000007' in (giver, receiver)),
  0, 'Taylor, who said "I''m in" and then left the group, is left out');
select results_eq(
  $$ select count(distinct receiver)::int, count(*) filter (where giver = receiver)::int
       from public.ss_assignments where event_id = current_setting('test.party')::uuid $$,
  $$ values (4, 0) $$,
  'and each of the four is drawn once, never by themselves'
);

-- A host who left (decision 4) -------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform set_config('test.jordans', public.create_event(current_setting('test.usuals')::uuid,
    'Jordan''s swap', event_starts_on => '2026-12-27', secret_santa_on => true)::text, true);
end $$;
do $$
declare
  i integer;
begin
  for i in 1 .. 3 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    insert into public.ss_participants (event_id, user_id, joined)
    values (current_setting('test.jordans')::uuid, auth.uid(), true);
  end loop;
end $$;
reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000002';
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.jordans')::uuid) $$,
  'RD007', 'event_not_found',
  'a host who left the group can''t draw names (decision 4)'
);
reset role;
select results_eq(
  $$ select (select count(*)::int from public.ss_assignments
              where event_id = current_setting('test.jordans')::uuid),
            (select drawn_at from public.secret_santa
              where event_id = current_setting('test.jordans')::uuid) $$,
  $$ values (0, null::timestamptz) $$,
  'and nothing was drawn'
);

select * from finish();
rollback;
