-- rsvps.plus_ones: "Bringing anyone?" under Going, 0 to 5 guests. Only a
-- going reply has guests: maybe or no is 0, and changing to either resets
-- them to 0 rather than refusing the change.
--
-- The Usuals: Sam (owner), Jordan and Alex. Event: Holiday swap, Sam's, so
-- Sam is Going from the start, with no guests.
-- Done when: "Going with 2 guests counts as 3." Showing on a second phone
-- without a pull down is Realtime's, checked on real phones; the
-- publication is checked in events_finish_access_test.sql.
begin;
create extension if not exists pgtap with schema extensions;
select plan(26);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.swap', public.create_event(
    current_setting('test.usuals')::uuid, 'Holiday swap',
    event_starts_on => '2026-12-19', event_time_zone => 'America/Chicago')::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;

-- Jordan: going, with guests -------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select lives_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002', 'going') $$,
  'going with no guests named'
);
select results_eq(
  $$ select plus_ones from public.rsvps where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values (0) $$,
  'no guests named is 0'
);
select lives_ok(
  $$ update public.rsvps set plus_ones = 2
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  '"Bringing anyone?": 2'
);
select is(
  (select sum(1 + plus_ones)::int from public.rsvps
    where event_id = current_setting('test.swap')::uuid and response = 'going'),
  4,
  'Done when: going with 2 guests counts as 3, so with Sam Going as host, 4 are coming'
);
select lives_ok(
  $$ update public.rsvps set plus_ones = 5
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'plus_ones_max (5) guests is allowed'
);
select throws_ok(
  $$ update public.rsvps set plus_ones = 6
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  '23514', 'plus_ones is more than 5',
  'more than plus_ones_max guests is refused'
);
select throws_ok(
  $$ update public.rsvps set plus_ones = -1
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  '23514', 'new row for relation "rsvps" violates check constraint "rsvps_plus_ones_not_negative"',
  'fewer than 0 guests is refused'
);
select throws_ok(
  $$ update public.rsvps set plus_ones = null
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  '23502', null,
  'guests can''t be blank'
);
select results_eq(
  $$ select response, plus_ones from public.rsvps where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('going'::text, 5) $$,
  'the refused changes left 5 guests'
);

-- Going to maybe or no resets the guests -------------------------------------------------------------

select lives_ok(
  $$ update public.rsvps set response = 'maybe'
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'going with 5 guests changes to maybe, without naming the guests'
);
select results_eq(
  $$ select response, plus_ones from public.rsvps where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('maybe'::text, 0) $$,
  'maybe has no guests: reset to 0, not refused'
);
select lives_ok(
  $$ update public.rsvps set plus_ones = 3
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'guests sent with a maybe still save the reply'
);
select results_eq(
  $$ select response, plus_ones from public.rsvps where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('maybe'::text, 0) $$,
  'but a maybe keeps 0 guests'
);
select lives_ok(
  $$ update public.rsvps set response = 'going', plus_ones = 1
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'back to going, with 1 guest'
);
select lives_ok(
  $$ update public.rsvps set response = 'no'
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'going to no'
);
select results_eq(
  $$ select response, plus_ones from public.rsvps where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('no'::text, 0) $$,
  'no has no guests: reset to 0'
);
select lives_ok(
  $$ update public.rsvps set response = 'going'
      where event_id = current_setting('test.swap')::uuid
        and user_id = '00000000-0000-4000-8000-000000000002' $$,
  'back to going, naming no guests'
);
select results_eq(
  $$ select response, plus_ones from public.rsvps where user_id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values ('going'::text, 0) $$,
  'the old guests don''t come back: 0 until they are set again'
);

-- Alex: the phone's upsert, guests and all ----------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select lives_ok(
  $$ insert into public.rsvps (event_id, user_id, response, plus_ones)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', 'maybe', 2) $$,
  'a first answer of maybe sent with guests is saved'
);
select results_eq(
  $$ select response, plus_ones from public.rsvps where user_id = '00000000-0000-4000-8000-000000000003' $$,
  $$ values ('maybe'::text, 0) $$,
  'with 0 guests'
);
select lives_ok(
  $$ insert into public.rsvps (event_id, user_id, response, plus_ones)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', 'going', 4)
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id,
           response = excluded.response, plus_ones = excluded.plus_ones $$,
  'an upsert, as the phone sends it, changes to going with 4 guests'
);
select results_eq(
  $$ select response, plus_ones from public.rsvps where user_id = '00000000-0000-4000-8000-000000000003' $$,
  $$ values ('going'::text, 4) $$,
  'going with 4 guests'
);
select throws_ok(
  $$ insert into public.rsvps (event_id, user_id, response, plus_ones)
     values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000003', 'going', 9)
     on conflict (event_id, user_id) do update
       set event_id = excluded.event_id, user_id = excluded.user_id,
           response = excluded.response, plus_ones = excluded.plus_ones $$,
  '23514', 'plus_ones is more than 5',
  'an upsert over the limit is refused'
);
select is(
  (select sum(1 + plus_ones)::int from public.rsvps
    where event_id = current_setting('test.swap')::uuid and response = 'going'),
  7,
  'Sam, Jordan and Alex going, Alex with 4 guests: 7 coming'
);

-- Even the owner can't store guests on a maybe ------------------------------------------------------

reset role;
alter table public.rsvps disable trigger rsvps_plus_ones_going_only;
select throws_ok(
  $$ update public.rsvps set response = 'maybe'
      where user_id = '00000000-0000-4000-8000-000000000003' $$,
  '23514', 'new row for relation "rsvps" violates check constraint "rsvps_plus_ones_only_going"',
  'with the reset off, the constraint still refuses guests on a maybe'
);
alter table public.rsvps enable trigger rsvps_plus_ones_going_only;

select results_eq(
  $$ select user_id, response, plus_ones from public.rsvps order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'going'::text, 0),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'going'::text, 0),
            ('00000000-0000-4000-8000-000000000003'::uuid, 'going'::text, 4) $$,
  'the replies are as the last saved change left them, Sam''s Going as host among them'
);

select * from finish();
rollback;
