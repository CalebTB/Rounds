-- Host setup: the gift limit, the pairs who can't draw each other, and
-- switching Secret Santa off. Only the host, only while an active member,
-- and only before the draw.
--
-- The Usuals: Sam (owner), Jordan, Alex and Morgan. Book Club: Riley (owner).
-- Taylor has no profile. The events, Secret Santa on unless it says:
--   Holiday swap  Sam's. Set up, then drawn.
--   Cookie swap   Sam's. Switched off before the draw, twice.
--   Game night    Sam's, Secret Santa off.
--   Farewell      Morgan's. Morgan then leaves the group (decision 4).
-- Done when: "An impossible set of pairs gives the host the message and
-- writes nothing" is in draw_secret_santa_test.sql; this file covers the
-- pairs and the limit that lead up to it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(67);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.swap', public.create_event(current_setting('test.usuals')::uuid,
    'Holiday swap', event_starts_on => '2026-12-19', secret_santa_on => true)::text, true);
  perform set_config('test.cookies', public.create_event(current_setting('test.usuals')::uuid,
    'Cookie swap', event_starts_on => '2026-12-14', secret_santa_on => true)::text, true);
  perform set_config('test.game_night', public.create_event(current_setting('test.usuals')::uuid,
    'Game night', event_starts_on => '2026-12-12')::text, true);
end $$;
do $$
declare
  i integer;
begin
  foreach i in array array[2, 3, 6] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  perform set_config('test.farewell', public.create_event(current_setting('test.usuals')::uuid,
    'Farewell', event_starts_on => '2026-12-20', secret_santa_on => true)::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;
reset role;

select results_eq(
  $$ select key, value from public.app_config
      where key in ('secret_santa_min_people', 'secret_santa_budget_max_cents')
      order by key $$,
  $$ values ('secret_santa_budget_max_cents', '100000'::jsonb),
            ('secret_santa_min_people', '3'::jsonb) $$,
  'app_config: a draw needs 3 people, and the gift limit is at most $1,000'
);

-- The gift limit ------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select lives_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 3000) $$,
  'the host sets a $30 limit'
);
select is(
  (select budget_cents from public.secret_santa where event_id = current_setting('test.swap')::uuid),
  3000, 'it is stored in cents');
select lives_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, null) $$,
  'the host clears the limit (decision 2: it is optional)'
);
select is(
  (select budget_cents from public.secret_santa where event_id = current_setting('test.swap')::uuid),
  null::integer, 'no limit is stored as null');
select lives_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 0) $$,
  'a $0 limit is allowed'
);
select lives_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 100000) $$,
  'the largest limit, secret_santa_budget_max_cents, is allowed'
);
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 100100) $$,
  '23514', 'budget_cents is more than 100000',
  'a limit over secret_santa_budget_max_cents is refused'
);
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 2550) $$,
  '23514', 'new row for relation "secret_santa" violates check constraint "secret_santa_budget_whole_dollars"',
  'a limit that isn''t whole dollars is refused'
);
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, -100) $$,
  '23514', 'new row for relation "secret_santa" violates check constraint "secret_santa_budget_not_negative"',
  'a negative limit is refused'
);
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.game_night')::uuid, 3000) $$,
  'RD012', 'secret_santa_off',
  'an event with Secret Santa off has no limit to set'
);
select throws_ok(
  $$ update public.secret_santa set budget_cents = 2000
      where event_id = current_setting('test.swap')::uuid $$,
  '42501', null,
  'the host can''t write the limit directly; only set_secret_santa_budget does'
);
select lives_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 3000) $$,
  'the host sets $30 again'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 5000) $$,
  'RD007', 'event_not_found', 'a member who isn''t the host (Jordan) can''t set the limit'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 5000) $$,
  'RD007', 'event_not_found', 'someone in another group (Riley) can''t set it'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 5000) $$,
  'RD007', 'event_not_found', 'someone with no profile (Taylor) can''t set it'
);
set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 5000) $$,
  'RD001', 'not_signed_in', 'with no one signed in, it is refused'
);
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 5000) $$,
  '42501', null, 'signed out: cannot run set_secret_santa_budget'
);
reset role;
select is(
  (select budget_cents from public.secret_santa where event_id = current_setting('test.swap')::uuid),
  3000, 'nobody but the host changed the limit');

-- The pairs -----------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select lives_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000002') $$,
  'the host adds a pair: Alex and Jordan'
);
select results_eq(
  $$ select a, b from public.ss_exclusions where event_id = current_setting('test.swap')::uuid $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, '00000000-0000-4000-8000-000000000003'::uuid) $$,
  'the pair is stored once, the smaller id first'
);
select lives_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003') $$,
  'adding the same pair the other way round runs'
);
select lives_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000002') $$,
  'and adding it again the first way runs'
);
select is(
  (select count(*)::int from public.ss_exclusions where event_id = current_setting('test.swap')::uuid),
  1, 'and it is still one pair: no duplicates either way');
select lives_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000006') $$,
  'the host can be in a pair: Sam and Morgan'
);
select throws_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000002') $$,
  '23514', 'new row for relation "ss_exclusions" violates check constraint "ss_exclusions_different_people"',
  'a pair of one person with themselves is refused'
);
select throws_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000004') $$,
  'RD013', 'not_in_group', 'a pair with someone in another group (Riley) is refused'
);
select throws_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000007', '00000000-0000-4000-8000-000000000002') $$,
  'RD013', 'not_in_group', 'a pair with someone with no profile (Taylor) is refused'
);
select throws_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000002', null) $$,
  'RD013', 'not_in_group', 'a pair with nobody in it is refused'
);
select throws_ok(
  $$ select public.add_ss_exclusion(current_setting('test.game_night')::uuid,
       '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003') $$,
  'RD012', 'secret_santa_off', 'an event with Secret Santa off takes no pairs'
);
select throws_ok(
  $$ insert into public.ss_exclusions (event_id, a, b)
     values (current_setting('test.swap')::uuid,
             '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002') $$,
  '42501', null, 'the host can''t write a pair directly'
);
select throws_ok(
  $$ delete from public.ss_exclusions $$,
  '42501', null, 'or delete one directly'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003') $$,
  'RD007', 'event_not_found', 'a member who isn''t the host can''t add a pair'
);
select throws_ok(
  $$ select public.remove_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003') $$,
  'RD007', 'event_not_found', 'or remove one, even their own'
);
select is((select count(*)::int from public.ss_exclusions), 0,
  'a member who isn''t the host reads no pair, their own included');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003') $$,
  'RD007', 'event_not_found', 'someone in another group can''t add a pair'
);
select is((select count(*)::int from public.ss_exclusions), 0,
  'someone in another group reads no pair');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select a, b from public.ss_exclusions order by a, b $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, '00000000-0000-4000-8000-000000000006'::uuid),
            ('00000000-0000-4000-8000-000000000002'::uuid, '00000000-0000-4000-8000-000000000003'::uuid) $$,
  'the host reads the pairs'
);
select lives_ok(
  $$ select public.remove_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000006', '00000000-0000-4000-8000-000000000001') $$,
  'the host removes Sam and Morgan, named the other way round'
);
select lives_ok(
  $$ select public.remove_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003') $$,
  'removing a pair that isn''t there runs'
);
select results_eq(
  $$ select a, b from public.ss_exclusions $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, '00000000-0000-4000-8000-000000000003'::uuid) $$,
  'one pair is left'
);

-- The draw locks the setup ------------------------------------------------------------------

do $$
declare
  i integer;
begin
  for i in 1 .. 3 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    insert into public.ss_participants (event_id, user_id, joined)
    values (current_setting('test.swap')::uuid, auth.uid(), true);
  end loop;
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
-- Jordan and Alex are blocked, so with three people no draw exists: the
-- host removes the pair first.
select lives_ok(
  $$ select public.remove_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003') $$,
  'the host removes the last pair'
);
select lives_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000006') $$,
  'and adds one with Morgan, who isn''t in'
);
select lives_ok(
  $$ select public.draw_secret_santa(current_setting('test.swap')::uuid) $$,
  'Sam draws names'
);

select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.swap')::uuid, 4000) $$,
  'RD009', 'already_drawn', 'after the draw, the limit can''t change'
);
select throws_ok(
  $$ select public.add_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003') $$,
  'RD009', 'already_drawn', 'after the draw, no pair can be added'
);
select throws_ok(
  $$ select public.remove_ss_exclusion(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000006') $$,
  'RD009', 'already_drawn', 'or removed'
);
select throws_ok(
  $$ update public.secret_santa set drawn_at = null
      where event_id = current_setting('test.swap')::uuid $$,
  '42501', null, 'the host can''t undo the draw: nobody writes drawn_at from the phone'
);
select results_eq(
  $$ select s.budget_cents, (select count(*)::int from public.ss_exclusions x
                               where x.event_id = s.event_id)
       from public.secret_santa s where s.event_id = current_setting('test.swap')::uuid $$,
  $$ values (3000, 1) $$,
  'the limit and the pairs are as they were at the draw'
);

-- Switching Secret Santa off after the draw is refused (decision 1) --------------------------

select throws_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap, no Santa',
       event_starts_on => '2026-12-19', secret_santa_on => false) $$,
  'RD009', 'already_drawn',
  'after the draw, Edit''s switch can''t turn Secret Santa off'
);
select throws_ok(
  $$ delete from public.secret_santa where event_id = current_setting('test.swap')::uuid $$,
  'RD009', 'already_drawn',
  'and neither can the host''s direct delete'
);
select results_eq(
  $$ select e.title, s.drawn_at is not null
       from public.events e join public.secret_santa s on s.event_id = e.id
      where e.id = current_setting('test.swap')::uuid $$,
  $$ values ('Holiday swap', true) $$,
  'the refused update saved nothing: the title and the Secret Santa row are as they were'
);
select lives_ok(
  $$ select public.update_event(current_setting('test.swap')::uuid, 'Holiday swap!',
       event_starts_on => '2026-12-19', secret_santa_on => true) $$,
  'after the draw, the host can still edit the event with the switch left on'
);
reset role;
select results_eq(
  $$ select (select title from public.events where id = current_setting('test.swap')::uuid),
            (select count(*)::int from public.ss_assignments
              where event_id = current_setting('test.swap')::uuid),
            (select count(*)::int from public.ss_participants
              where event_id = current_setting('test.swap')::uuid) $$,
  $$ values ('Holiday swap!', 3, 3) $$,
  'and the draw and the answers are still there'
);

-- Switching Secret Santa off before the draw takes everything with it (decision 1) -----------

set local role authenticated;
do $$
declare
  i integer;
begin
  for i in 1 .. 3 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    insert into public.ss_participants (event_id, user_id, joined)
    values (current_setting('test.cookies')::uuid, auth.uid(), true);
    insert into public.ss_wishes (event_id, user_id, note)
    values (current_setting('test.cookies')::uuid, auth.uid(), 'Cookies');
  end loop;
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.add_ss_exclusion(current_setting('test.cookies')::uuid,
    '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003');
  perform public.set_secret_santa_budget(current_setting('test.cookies')::uuid, 1500);
end $$;

select lives_ok(
  $$ select public.update_event(current_setting('test.cookies')::uuid, 'Cookie swap',
       event_starts_on => '2026-12-14', secret_santa_on => false) $$,
  'before the draw, Edit''s switch turns Secret Santa off'
);
reset role;
select results_eq(
  $$ select (select count(*)::int from public.secret_santa where event_id = current_setting('test.cookies')::uuid),
            (select count(*)::int from public.ss_participants where event_id = current_setting('test.cookies')::uuid),
            (select count(*)::int from public.ss_exclusions where event_id = current_setting('test.cookies')::uuid),
            (select count(*)::int from public.ss_wishes where event_id = current_setting('test.cookies')::uuid) $$,
  $$ values (0, 0, 0, 0) $$,
  'and the answers, the pairs and the wish lists go with it'
);

set local role authenticated;
select lives_ok(
  $$ select public.update_event(current_setting('test.cookies')::uuid, 'Cookie swap',
       event_starts_on => '2026-12-14', secret_santa_on => true) $$,
  'the host turns it back on'
);
reset role;
select results_eq(
  $$ select budget_cents, drawn_at from public.secret_santa
      where event_id = current_setting('test.cookies')::uuid $$,
  $$ values (null::integer, null::timestamptz) $$,
  'and it starts over: no limit, not drawn'
);
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
insert into public.ss_participants (event_id, user_id, joined)
values (current_setting('test.cookies')::uuid, '00000000-0000-4000-8000-000000000002', true);
insert into public.ss_wishes (event_id, user_id, note)
values (current_setting('test.cookies')::uuid, '00000000-0000-4000-8000-000000000002', 'More cookies');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ delete from public.secret_santa where event_id = current_setting('test.cookies')::uuid $$,
  'before the draw, the host''s direct delete turns it off too'
);
reset role;
select results_eq(
  $$ select (select count(*)::int from public.secret_santa where event_id = current_setting('test.cookies')::uuid),
            (select count(*)::int from public.ss_participants where event_id = current_setting('test.cookies')::uuid),
            (select count(*)::int from public.ss_wishes where event_id = current_setting('test.cookies')::uuid) $$,
  $$ values (0, 0, 0) $$,
  'and takes the answers and wish lists with it'
);

-- A host who left (decision 4) --------------------------------------------------------------

update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';

select throws_ok(
  $$ select public.set_secret_santa_budget(current_setting('test.farewell')::uuid, 2000) $$,
  'RD007', 'event_not_found', 'a host who left can''t set the limit'
);
select throws_ok(
  $$ select public.add_ss_exclusion(current_setting('test.farewell')::uuid,
       '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002') $$,
  'RD007', 'event_not_found', 'or add a pair'
);
select throws_ok(
  $$ select public.remove_ss_exclusion(current_setting('test.farewell')::uuid,
       '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002') $$,
  'RD007', 'event_not_found', 'or remove one'
);
select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.farewell')::uuid) $$,
  'RD007', 'event_not_found', 'or draw names'
);
select throws_ok(
  $$ select public.update_event(current_setting('test.farewell')::uuid, 'Farewell',
       event_starts_on => '2026-12-20', secret_santa_on => false) $$,
  'RD007', 'event_not_found', 'or edit the event or turn its Secret Santa off (Sprint 2''s rule)'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select results_eq(
  $$ select e.title, s.budget_cents from public.events e
       join public.secret_santa s on s.event_id = e.id
      where e.id = current_setting('test.farewell')::uuid $$,
  $$ values ('Farewell', null::integer) $$,
  'the event and its Secret Santa stay readable to the group''s members'
);
select throws_ok(
  $$ select public.draw_secret_santa(current_setting('test.farewell')::uuid) $$,
  'RD007', 'event_not_found', 'and no member can take over the draw: it is frozen'
);
reset role;

select * from finish();
rollback;
