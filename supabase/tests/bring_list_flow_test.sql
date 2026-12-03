-- Bring list (Sprint 12): adding, claiming, Undo, removing, the slot_removed
-- push, the switch, cancelling, leaving, and the next repeat.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner, host of every event here), Jordan, Alex, Casey
--               and Morgan.
--   Book Club:  Riley (owner), outside The Usuals.
-- Sam's events: Friendsgiving (bring list on), Movie night (off), Game night
-- (on, for the limit), Picnic (on, then cancelled) and Potluck (on, weekly).
-- Done when:
--   "A second claim by the same person on the same event is refused by the
--   server."
--   "The person who added an unclaimed thing can remove it. Only the host can
--   remove a claimed one, and that friend gets the push."
-- Two phones claiming at the same moment can't run inside one transaction;
-- claim_slot's single conditional update is what decides it, and the loser
-- path (RD041 slot_taken) is tested here.
begin;
create extension if not exists pgtap with schema extensions;
select plan(50);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.party', public.create_event(
    current_setting('test.usuals')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 16:00 America/Chicago',
    event_time_zone => 'America/Chicago', bring_list_on => true)::text, true);
  perform set_config('test.movie', public.create_event(
    current_setting('test.usuals')::uuid, 'Movie night',
    event_starts_on => '2030-12-01', event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.games', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_on => '2030-12-10', event_time_zone => 'America/Chicago',
    bring_list_on => true)::text, true);
  perform set_config('test.picnic', public.create_event(
    current_setting('test.usuals')::uuid, 'Picnic',
    event_starts_on => '2030-12-12', event_time_zone => 'America/Chicago',
    bring_list_on => true)::text, true);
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
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform public.start_group('Book Club'); end $$;
reset role;


-- create_event and update_event set the switch -----------------------------------------

select is((select bring_list_on from public.events where id = current_setting('test.party')::uuid),
  true, 'create_event with bring_list_on => true turns the list on');
select is((select bring_list_on from public.events where id = current_setting('test.movie')::uuid),
  false, 'create_event without bring_list_on leaves it off');


-- Adding --------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  format($$ select public.add_slot(%L, 'Popcorn') $$, current_setting('test.movie')),
  'RD039', 'bring_list_off', 'adding to an event whose bring list is off is refused');
select throws_ok(
  format($$ select public.add_slot(%L, '   ') $$, current_setting('test.party')),
  '23514', null, 'a label that is empty once trimmed is refused');
select throws_ok(
  format($$ select public.add_slot(%L, %L) $$, current_setting('test.party'), repeat('a', 41)),
  '23514', 'label is longer than 40 characters', 'a 41-character label is refused');
select throws_ok(
  format($$ select public.add_slot(%L, 'Pie' || chr(10) || 'and cream') $$, current_setting('test.party')),
  '23514', null, 'a label on two lines is refused');
select is(
  (public.add_slot(current_setting('test.party')::uuid, repeat('b', 40))).label, repeat('b', 40),
  'a 40-character label is taken');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  format($$ select public.add_slot(%L, 'Wine') $$, current_setting('test.party')),
  'RD007', 'event_not_found', 'Riley, outside the group, can''t add');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.turkey',
    (public.add_slot(current_setting('test.party')::uuid, '  Turkey  ')).id::text, true);
end $$;
select is((select label from public.slots where id = current_setting('test.turkey')::uuid),
  'Turkey', 'the label is trimmed');
select is(
  (select added_by from public.slots where id = current_setting('test.turkey')::uuid),
  '00000000-0000-4000-8000-000000000001'::uuid, 'the adder is the caller');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform set_config('test.pie',
    (public.add_slot(current_setting('test.party')::uuid, 'Pie')).id::text, true);
  perform set_config('test.sides',
    (public.add_slot(current_setting('test.party')::uuid, 'Sides')).id::text, true);
  perform set_config('test.ice',
    (public.add_slot(current_setting('test.party')::uuid, 'Ice')).id::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin
  perform set_config('test.drinks',
    (public.add_slot(current_setting('test.party')::uuid, 'Drinks')).id::text, true);
end $$;


-- Claiming ----------------------------------------------------------------------------------

select is(
  (public.claim_slot(current_setting('test.turkey')::uuid)).claimed_by,
  '00000000-0000-4000-8000-000000000003'::uuid, 'Alex claims Turkey');
select isnt((select claimed_at from public.slots where id = current_setting('test.turkey')::uuid),
  null, 'the claim has its time');
select throws_ok(
  format($$ select public.claim_slot(%L) $$, current_setting('test.pie')),
  'RD042', 'already_claimed', 'a second claim by Alex on the same event is refused');
select is(
  (public.claim_slot(current_setting('test.turkey')::uuid)).claimed_by,
  '00000000-0000-4000-8000-000000000003'::uuid,
  'claiming Turkey again, a retried send, succeeds and changes nothing');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  format($$ select public.claim_slot(%L) $$, current_setting('test.turkey')),
  'RD041', 'slot_taken', 'Jordan claiming Turkey, which Alex holds, is told it''s taken');
select is((select claimed_by from public.slots where id = current_setting('test.turkey')::uuid),
  '00000000-0000-4000-8000-000000000003'::uuid, 'Turkey is still Alex''s');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  format($$ select public.claim_slot(%L) $$, current_setting('test.pie')),
  'RD040', 'slot_not_found', 'Riley, outside the group, can''t claim');

reset role;
select throws_ok(
  $$ update public.slots
        set claimed_by = '00000000-0000-4000-8000-000000000003', claimed_at = now()
      where id = current_setting('test.pie')::uuid $$,
  '23505', null, 'the unique index refuses a second claim even past the function');
select throws_ok(
  $$ update public.slots set claimed_at = null where id = current_setting('test.turkey')::uuid $$,
  '23514', null, 'a claim without its time breaks slots_claim_whole');
set local role authenticated;


-- Undo ---------------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  format($$ select public.unclaim_slot(%L) $$, current_setting('test.turkey')),
  'RD043', 'not_your_slot', 'Jordan can''t give back Alex''s claim');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  format($$ select public.unclaim_slot(%L) $$, current_setting('test.turkey')),
  'RD043', 'not_your_slot', 'not even the host can give back Alex''s claim');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  format($$ select public.unclaim_slot(%L) $$, current_setting('test.turkey')),
  'Alex gives Turkey back');
select results_eq(
  format($$ select claimed_by, claimed_at from public.slots where id = %L $$,
         current_setting('test.turkey')),
  $$ values (null::uuid, null::timestamptz) $$,
  'Turkey is open again, with no claim time');
select throws_ok(
  format($$ select public.unclaim_slot(%L) $$, current_setting('test.turkey')),
  'RD043', 'not_your_slot', 'giving back an open thing is refused');
select is(
  (public.claim_slot(current_setting('test.pie')::uuid)).claimed_by,
  '00000000-0000-4000-8000-000000000003'::uuid, 'after Undo, Alex can claim Pie: the swap');


-- Removing ---------------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select throws_ok(
  format($$ select public.remove_slot(%L) $$, current_setting('test.turkey')),
  'RD043', 'not_your_slot', 'Casey can''t remove a thing she didn''t add');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select lives_ok(
  format($$ select public.remove_slot(%L) $$, current_setting('test.sides')),
  'Jordan removes Sides, which he added and nobody claimed');
select is((select count(*)::int from public.slots where id = current_setting('test.sides')::uuid),
  0, 'Sides is gone');
select throws_ok(
  format($$ select public.remove_slot(%L) $$, current_setting('test.pie')),
  'RD043', 'not_your_slot', 'Jordan can''t remove Pie, which he added but Alex claimed');
do $$ begin perform public.claim_slot(current_setting('test.ice')::uuid); end $$;
select lives_ok(
  format($$ select public.remove_slot(%L) $$, current_setting('test.ice')),
  'Jordan removes Ice, which he added and claimed himself');

reset role;
select is((select count(*)::int from public.notifications where kind = 'slot_removed'), 0,
  'an adder removing their own things tells nobody');
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  format($$ select public.remove_slot(%L) $$, current_setting('test.pie')),
  'Sam (host) removes Pie, which Alex claimed');
select lives_ok(
  format($$ select public.remove_slot(%L) $$, current_setting('test.drinks')),
  'Sam (host) removes Drinks, which Alex added and nobody claimed');
do $$ begin perform public.claim_slot(current_setting('test.turkey')::uuid); end $$;
select lives_ok(
  format($$ select public.remove_slot(%L) $$, current_setting('test.turkey')),
  'Sam (host) removes Turkey, which he claimed himself');

reset role;
select results_eq(
  $$ select user_id, event_id, actor_id, data ->> 'label', data ->> 'title', data ->> 'actor_name'
       from public.notifications where kind = 'slot_removed' $$,
  format($$ values ('00000000-0000-4000-8000-000000000003'::uuid, %L::uuid,
                    '00000000-0000-4000-8000-000000000001'::uuid,
                    'Pie'::text, 'Friendsgiving'::text, 'Sam'::text) $$,
         current_setting('test.party')),
  'one slot_removed row, to Alex, about Friendsgiving, from Sam, carrying Pie; none for the open thing or the host''s own');
set local role authenticated;


-- The switch ------------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin
  perform set_config('test.napkins',
    (public.add_slot(current_setting('test.party')::uuid, 'Napkins')).id::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  format($$ select public.update_event(%L, 'Friendsgiving',
              event_starts_at => '2030-11-28 16:00 America/Chicago', bring_list_on => false) $$,
         current_setting('test.party')),
  'Sam switches Friendsgiving''s bring list off');

reset role;
select is((select bring_list_on from public.events where id = current_setting('test.party')::uuid),
  false, 'update_event turns the list off');
select is((select count(*)::int from public.slots where event_id = current_setting('test.party')::uuid),
  2, 'switched off, the list keeps its things');
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  format($$ select public.claim_slot(%L) $$, current_setting('test.napkins')),
  'RD039', 'bring_list_off', 'claiming on a list that is off is refused');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.update_event(current_setting('test.party')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 16:00 America/Chicago', bring_list_on => true);
end $$;
select results_eq(
  format($$ select e.bring_list_on, (select count(*)::int from public.slots s where s.event_id = e.id)
              from public.events e where e.id = %L $$, current_setting('test.party')),
  $$ values (true, 2) $$,
  'switched on again, the same things show');


-- Leaving --------------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform set_config('test.wine',
    (public.add_slot(current_setting('test.party')::uuid, 'Wine')).id::text, true);
  perform public.claim_slot(current_setting('test.napkins')::uuid);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.claim_slot(current_setting('test.wine')::uuid); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  perform set_config('test.chips',
    (public.add_slot(current_setting('test.party')::uuid, 'Chips')).id::text, true);
  perform public.claim_slot(current_setting('test.chips')::uuid);
  perform public.leave_group(current_setting('test.usuals')::uuid);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform public.remove_member(current_setting('test.usuals')::uuid,
    '00000000-0000-4000-8000-000000000005');
end $$;

reset role;
select results_eq(
  format($$ select added_by, claimed_by, claimed_at from public.slots where id = %L $$,
         current_setting('test.chips')),
  $$ values ('00000000-0000-4000-8000-000000000006'::uuid, null::uuid, null::timestamptz) $$,
  'Morgan left: his claim on Chips is given back, and Chips, which he added, stays');
select results_eq(
  format($$ select claimed_by from public.slots where id = %L $$, current_setting('test.wine')),
  $$ values (null::uuid) $$,
  'Casey was removed: her claim on Wine is given back');
select results_eq(
  format($$ select claimed_by from public.slots where id = %L $$, current_setting('test.napkins')),
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid) $$,
  'Jordan''s claim on Napkins, which Casey added before she was removed, stays');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin
  perform public.claim_slot(current_setting('test.chips')::uuid);
  perform public.delete_account();
end $$;
reset role;
select results_eq(
  format($$ select claimed_by from public.slots where id = %L $$, current_setting('test.chips')),
  $$ values (null::uuid) $$,
  'Alex deleted his account: his claim on Chips is given back');


-- The limit -----------------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$
declare
  i integer;
begin
  for i in 1..30 loop
    perform public.add_slot(current_setting('test.games')::uuid, 'Game ' || i);
  end loop;
end $$;
select throws_ok(
  format($$ select public.add_slot(%L, 'Game 31') $$, current_setting('test.games')),
  'RD044', 'too_many_slots', 'the 31st thing on one event is refused');
select is((select count(*)::int from public.slots where event_id = current_setting('test.games')::uuid),
  30, 'Game night holds 30 things');


-- Cancelling ------------------------------------------------------------------------------------

do $$ begin
  perform public.add_slot(current_setting('test.picnic')::uuid, 'Blanket');
  perform public.add_slot(current_setting('test.picnic')::uuid, 'Lemonade');
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin perform public.cancel_event(current_setting('test.picnic')::uuid); end $$;

reset role;
select is((select count(*)::int from public.slots where event_id = current_setting('test.picnic')::uuid),
  0, 'cancelling Picnic deletes its bring list');
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  format($$ select public.add_slot(%L, 'Plates') $$, current_setting('test.picnic')),
  'RD015', 'event_cancelled', 'adding to a cancelled event is refused');


-- The next repeat ------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.potluck', public.create_event(
    current_setting('test.usuals')::uuid, 'Potluck',
    event_starts_on => '2026-12-03', event_time_zone => 'America/Chicago',
    event_repeat_unit => 'week', event_repeat_every => 1, bring_list_on => true)::text, true);
  perform public.add_slot(current_setting('test.potluck')::uuid, 'Bread');
end $$;

reset role;
select is(public.make_next_repeats(at => '2026-12-04 06:00:00+00'), 1,
  'Potluck''s day has ended, so its next event is made');
select results_eq(
  format($$ select e.starts_on, e.bring_list_on,
                   (select count(*)::int from public.slots s where s.event_id = e.id)
              from public.events e
             where e.series_id = (select series_id from public.events where id = %L)
               and e.id <> %L $$,
         current_setting('test.potluck'), current_setting('test.potluck')),
  $$ values ('2026-12-10'::date, true, 0) $$,
  'the next Potluck copies the bring list switch and none of the things');

select * from finish();
rollback;
