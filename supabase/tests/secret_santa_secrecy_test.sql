-- The rule that can't bend: each person reads only their own match, and a
-- wish list reads for its owner, and after the draw for their Santa too.
-- Nobody else, the host included.
--
-- All seven test people are in The Usuals and all say "I'm in" to Sam's
-- swap, with two pairs blocked: Sam and Jordan, Alex and Riley. Everyone
-- writes a wish list. Then, signed in as each of the seven in turn:
--   before the draw, each reads their own wish list and no other, and no
--   match;
--   Sam draws;
--   after it, each reads exactly one row of ss_assignments, their own, and
--   exactly two wish lists, their own and their match's.
-- Then the same reads signed out, and as Taylor once Taylor has left the
-- group (her pair stays, decision 5, but she no longer reads it).
-- Done when:
--   "Signed in as each test person in turn, the host included, a read of the
--   pairs returns that person's own row and nothing else."
--   "A wish list reads for its owner before the draw, and for its owner and
--   their Santa after it. Nobody else."
begin;
create extension if not exists pgtap with schema extensions;
select plan(38);

-- From Sprint 16.7 the draw shuffles with gen_random_uuid(), which no seed
-- reaches, so every check here reads the pairs the draw made rather than
-- expecting some. The seed is left for anything else that uses random().
select setseed(0.25);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 1, 11),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 2, 12),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 3, 13),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 4, 14),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 5, 15),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 6, 16),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 7, 17);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.swap', public.create_event(
    current_setting('test.usuals')::uuid, 'Holiday swap',
    event_starts_on => '2026-12-19', secret_santa_on => true)::text, true);
end $$;

-- Everyone else joins; then each of the seven says "I'm in" and writes a
-- wish list, as themselves.
do $$
declare
  i integer;
begin
  for i in 1 .. 7 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    if i > 1 then
      perform public.join_group(current_setting('test.code'));
    end if;
    insert into public.ss_participants (event_id, user_id, joined)
    values (current_setting('test.swap')::uuid, auth.uid(), true);
    insert into public.ss_wishes (event_id, user_id, note, links)
    values (current_setting('test.swap')::uuid, auth.uid(), 'Wish list ' || i,
            jsonb_build_array(jsonb_build_object('url', 'https://example.com/' || i)));
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.add_ss_exclusion(current_setting('test.swap')::uuid,
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002');
  perform public.add_ss_exclusion(current_setting('test.swap')::uuid,
    '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000004');
end $$;
reset role;

select results_eq(
  $$ select (select count(*)::int from public.ss_participants where joined),
            (select count(*)::int from public.ss_wishes),
            (select count(*)::int from public.ss_exclusions),
            (select count(*)::int from public.ss_assignments) $$,
  $$ values (7, 7, 2, 0) $$,
  'setup: seven are in, seven wish lists, two pairs, no match yet'
);

-- Before the draw: as each of the seven ------------------------------------------

set local role authenticated;

-- Sam (the host)
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select user_id from public.ss_wishes $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid) $$,
  'before the draw, Sam reads their own wish list and no other'
);
select is((select count(*)::int from public.ss_assignments), 0,
  'before the draw, Sam reads no match');

-- Jordan
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select user_id from public.ss_wishes $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid) $$,
  'before the draw, Jordan reads their own wish list and no other'
);
select is((select count(*)::int from public.ss_assignments), 0,
  'before the draw, Jordan reads no match');

-- Alex
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select user_id from public.ss_wishes $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid) $$,
  'before the draw, Alex reads their own wish list and no other'
);
select is((select count(*)::int from public.ss_assignments), 0,
  'before the draw, Alex reads no match');

-- Riley
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select results_eq(
  $$ select user_id from public.ss_wishes $$,
  $$ values ('00000000-0000-4000-8000-000000000004'::uuid) $$,
  'before the draw, Riley reads their own wish list and no other'
);
select is((select count(*)::int from public.ss_assignments), 0,
  'before the draw, Riley reads no match');

-- Casey
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select results_eq(
  $$ select user_id from public.ss_wishes $$,
  $$ values ('00000000-0000-4000-8000-000000000005'::uuid) $$,
  'before the draw, Casey reads their own wish list and no other'
);
select is((select count(*)::int from public.ss_assignments), 0,
  'before the draw, Casey reads no match');

-- Morgan
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select results_eq(
  $$ select user_id from public.ss_wishes $$,
  $$ values ('00000000-0000-4000-8000-000000000006'::uuid) $$,
  'before the draw, Morgan reads their own wish list and no other'
);
select is((select count(*)::int from public.ss_assignments), 0,
  'before the draw, Morgan reads no match');

-- Taylor
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select results_eq(
  $$ select user_id from public.ss_wishes $$,
  $$ values ('00000000-0000-4000-8000-000000000007'::uuid) $$,
  'before the draw, Taylor reads their own wish list and no other'
);
select is((select count(*)::int from public.ss_assignments), 0,
  'before the draw, Taylor reads no match');

-- The draw ----------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select public.draw_secret_santa(current_setting('test.swap')::uuid) $$,
  'Sam, the host, draws names'
);
reset role;

-- What was drawn, read here as the database owner, to compare each
-- person's reads with. Nobody signed in can read this.
do $$
declare
  pair record;
begin
  for pair in select a.giver, a.receiver from public.ss_assignments a loop
    perform set_config('test.receiver_of_' || right(pair.giver::text, 1), pair.receiver::text, true);
  end loop;
end $$;

select results_eq(
  $$ select count(*)::int, count(distinct receiver)::int,
            count(*) filter (where giver = receiver)::int
       from public.ss_assignments $$,
  $$ values (7, 7, 0) $$,
  'the draw gave each of the seven one match, each drawn once, nobody themselves'
);

-- After the draw: as each of the seven ---------------------------------------------

set local role authenticated;

-- Sam (the host)
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select giver, receiver from public.ss_assignments $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, current_setting('test.receiver_of_1')::uuid) $$,
  'Done when: Sam, the host, reads their own match and nothing else'
);
select results_eq(
  $$ select user_id from public.ss_wishes order by user_id $$,
  $$ select x from (values ('00000000-0000-4000-8000-000000000001'::uuid),
                           (current_setting('test.receiver_of_1')::uuid)) v (x)
      order by x $$,
  'Done when: after the draw, Sam, the host, reads their own wish list and their match''s, and no other'
);

-- Jordan
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select giver, receiver from public.ss_assignments $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, current_setting('test.receiver_of_2')::uuid) $$,
  'Done when: Jordan reads their own match and nothing else'
);
select results_eq(
  $$ select user_id from public.ss_wishes order by user_id $$,
  $$ select x from (values ('00000000-0000-4000-8000-000000000002'::uuid),
                           (current_setting('test.receiver_of_2')::uuid)) v (x)
      order by x $$,
  'Done when: after the draw, Jordan reads their own wish list and their match''s, and no other'
);

-- Alex
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select results_eq(
  $$ select giver, receiver from public.ss_assignments $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid, current_setting('test.receiver_of_3')::uuid) $$,
  'Done when: Alex reads their own match and nothing else'
);
select results_eq(
  $$ select user_id from public.ss_wishes order by user_id $$,
  $$ select x from (values ('00000000-0000-4000-8000-000000000003'::uuid),
                           (current_setting('test.receiver_of_3')::uuid)) v (x)
      order by x $$,
  'Done when: after the draw, Alex reads their own wish list and their match''s, and no other'
);

-- Riley
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select results_eq(
  $$ select giver, receiver from public.ss_assignments $$,
  $$ values ('00000000-0000-4000-8000-000000000004'::uuid, current_setting('test.receiver_of_4')::uuid) $$,
  'Done when: Riley reads their own match and nothing else'
);
select results_eq(
  $$ select user_id from public.ss_wishes order by user_id $$,
  $$ select x from (values ('00000000-0000-4000-8000-000000000004'::uuid),
                           (current_setting('test.receiver_of_4')::uuid)) v (x)
      order by x $$,
  'Done when: after the draw, Riley reads their own wish list and their match''s, and no other'
);

-- Casey
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select results_eq(
  $$ select giver, receiver from public.ss_assignments $$,
  $$ values ('00000000-0000-4000-8000-000000000005'::uuid, current_setting('test.receiver_of_5')::uuid) $$,
  'Done when: Casey reads their own match and nothing else'
);
select results_eq(
  $$ select user_id from public.ss_wishes order by user_id $$,
  $$ select x from (values ('00000000-0000-4000-8000-000000000005'::uuid),
                           (current_setting('test.receiver_of_5')::uuid)) v (x)
      order by x $$,
  'Done when: after the draw, Casey reads their own wish list and their match''s, and no other'
);

-- Morgan
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select results_eq(
  $$ select giver, receiver from public.ss_assignments $$,
  $$ values ('00000000-0000-4000-8000-000000000006'::uuid, current_setting('test.receiver_of_6')::uuid) $$,
  'Done when: Morgan reads their own match and nothing else'
);
select results_eq(
  $$ select user_id from public.ss_wishes order by user_id $$,
  $$ select x from (values ('00000000-0000-4000-8000-000000000006'::uuid),
                           (current_setting('test.receiver_of_6')::uuid)) v (x)
      order by x $$,
  'Done when: after the draw, Morgan reads their own wish list and their match''s, and no other'
);

-- Taylor
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select results_eq(
  $$ select giver, receiver from public.ss_assignments $$,
  $$ values ('00000000-0000-4000-8000-000000000007'::uuid, current_setting('test.receiver_of_7')::uuid) $$,
  'Done when: Taylor reads their own match and nothing else'
);
select results_eq(
  $$ select user_id from public.ss_wishes order by user_id $$,
  $$ select x from (values ('00000000-0000-4000-8000-000000000007'::uuid),
                           (current_setting('test.receiver_of_7')::uuid)) v (x)
      order by x $$,
  'Done when: after the draw, Taylor reads their own wish list and their match''s, and no other'
);

-- Every wish list, from its owner's side ------------------------------------------------
-- Each of the seven reads again and writes down whose lists they saw. Each
-- list must have been seen by exactly two people: its owner and the one
-- person who drew them.

reset role;
create temp table seen (reader uuid, owner uuid);
grant insert on seen to authenticated;
set local role authenticated;
do $$
declare
  i integer;
begin
  for i in 1 .. 7 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    insert into seen (reader, owner)
    select auth.uid(), w.user_id from public.ss_wishes w;
  end loop;
end $$;
reset role;

select results_eq(
  $$ select owner, array_agg(reader order by reader) from seen group by owner order by owner $$,
  $$ select a.receiver, array(select x from unnest(array[a.receiver, a.giver]) x order by x)
       from public.ss_assignments a order by a.receiver $$,
  'Done when: each wish list was read by its owner and their Santa, and by nobody else'
);

-- Signed out ------------------------------------------------------------------------

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select giver from public.ss_assignments $$, '42501', null,
  'signed out: cannot read any match');
select throws_ok($$ select user_id from public.ss_wishes $$, '42501', null,
  'signed out: cannot read any wish list');
reset role;

-- Taylor leaves the group after the draw -----------------------------------------------
-- Her pair stays as drawn (decision 5). She no longer reads it, or any wish
-- list, as someone who left reads nothing. Her Santa, still in the group,
-- still reads her wish list.

update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000007';

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select is((select count(*)::int from public.ss_assignments), 0,
  'after leaving, Taylor reads no match, her own included');
select is((select count(*)::int from public.ss_wishes), 0,
  'after leaving, Taylor reads no wish list, her own included');
reset role;

select results_eq(
  $$ select count(*)::int, count(*) filter (where giver = '00000000-0000-4000-8000-000000000007')::int
       from public.ss_assignments $$,
  $$ values (7, 1) $$,
  'Taylor''s pair is kept as drawn (decision 5)'
);

-- Taylor's Santa, whoever drew her.
do $$ begin
  perform set_config('test.taylors_santa',
    (select a.giver::text from public.ss_assignments a
      where a.receiver = '00000000-0000-4000-8000-000000000007'), true);
end $$;
set local role authenticated;
do $$ begin
  perform set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', current_setting('test.taylors_santa')), true);
end $$;
select is(
  (select count(*)::int from public.ss_wishes where user_id = '00000000-0000-4000-8000-000000000007'),
  1, 'after Taylor leaves, her Santa still reads her wish list');
reset role;

select * from finish();
rollback;
