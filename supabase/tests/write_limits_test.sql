-- The write limits of Dec 24: groups, invites and links, polls, event edits
-- and RSVPs per person; web guests and their pushes per event; emailed codes
-- per guest and altogether; the time zone check; and photos that open by
-- name but don't list.
--
-- Sam owns The Usuals and hosts the one-off Picnic. Jordan is in The Usuals.
-- Riley is in no group. Each limit is lowered in app_config, so a few writes
-- reach it. Inside one test every now() is the same moment.
begin;
create extension if not exists pgtap with schema extensions;
select plan(41);

create function pg_temp.p(n integer)
returns uuid
language sql
immutable
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

create function pg_temp.act_as(n integer)
returns void
language sql
as $$
  select set_config('request.jwt.claims', format(
    '{"sub": "%s", "role": "authenticated"}', pg_temp.p(n)), true);
$$;

create function pg_temp.s(key text)
returns text
language sql
stable
as $$ select current_setting('test.' || key) $$;

grant execute on all functions in schema pg_temp to anon, authenticated, service_role;

select results_eq(
  $$ select key, value from public.app_config
      where key in ('web_guests_per_event_max', 'guest_answer_pushes_max_count',
                    'email_codes_target_max_count', 'email_codes_all_max_count') order by key $$,
  $$ values ('email_codes_all_max_count', '30'::jsonb), ('email_codes_target_max_count', '5'::jsonb),
            ('guest_answer_pushes_max_count', '10'::jsonb), ('web_guests_per_event_max', '200'::jsonb) $$,
  'the web page''s new limits are in app_config');

insert into public.profiles (id, display_name, birth_month, birth_day) values
  (pg_temp.p(1), 'Sam', 3, 14), (pg_temp.p(2), 'Jordan', 7, 2), (pg_temp.p(4), 'Riley', 1, 9);

set local role authenticated;
do $$
begin
  perform pg_temp.act_as(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code', (select g.code from public.group_invite(pg_temp.s('usuals')::uuid) g), true);
  perform pg_temp.act_as(2);
  perform public.join_group(pg_temp.s('code'));
  perform pg_temp.act_as(1);
  perform set_config('test.party', public.create_event(pg_temp.s('usuals')::uuid, 'Party',
    '2030-06-01 20:00+00')::text, true);
  perform set_config('test.picnic', public.create_event(null, 'Picnic',
    '2030-06-06 17:00+00')::text, true);
end
$$;
reset role;

delete from public.rate_counts;
update public.app_config set value = '2'
 where key in ('rate_groups_max_count', 'rate_links_max_count', 'rate_events_max_count',
               'rate_event_edits_max_count', 'rate_answers_max_count');

-- Groups ------------------------------------------------------------------------------

set local role authenticated;
select pg_temp.act_as(4);
select lives_ok($$ select public.start_group('One') $$, 'groups: Riley starts a first');
select lives_ok($$ select public.start_group('Two') $$, 'groups: and a second, at the limit of 2');
select throws_ok($$ select public.start_group('Three') $$, 'RD047', 'too_many_writes',
  'groups: a third is refused');
select is((select count(*)::int from public.memberships m where m.user_id = pg_temp.p(4)), 2,
  'groups: and nothing of it is kept');

-- Invites and event links, counted together ----------------------------------------------

select pg_temp.act_as(1);
select lives_ok($$ select * from public.replace_group_invite(pg_temp.s('usuals')::uuid) $$,
  'links: Sam replaces the group''s invite');
select lives_ok($$ select public.replace_event_link(pg_temp.s('picnic')::uuid) $$,
  'links: and the one-off''s link, at the limit of 2');
select throws_ok($$ select * from public.replace_group_invite(pg_temp.s('usuals')::uuid) $$,
  'RD047', 'too_many_writes', 'links: a third, an invite, is refused');
select throws_ok($$ select public.replace_event_link(pg_temp.s('picnic')::uuid) $$,
  'RD047', 'too_many_writes', 'links: and so is an event link');
select ok(public.event_link(pg_temp.s('picnic')::uuid) is not null,
  'links: the last link still works, and asking for it isn''t counted');
select pg_temp.act_as(2);
select lives_ok($$ select * from public.replace_group_invite(pg_temp.s('usuals')::uuid) $$,
  'links: Jordan''s count is his own');

-- Polls count as events -------------------------------------------------------------------

select lives_ok(
  $$ select public.create_poll(pg_temp.s('usuals')::uuid, pg_temp.p(9001), 'Dinner',
       array['2030-07-01', '2030-07-02']::date[], null, 'America/Chicago', null, null, null) $$,
  'polls: Jordan makes one');
select lives_ok(
  $$ select public.create_event(pg_temp.s('usuals')::uuid, 'Lunch', '2030-06-02 17:00+00') $$,
  'polls: and an event, at the limit of 2');
select throws_ok(
  $$ select public.create_poll(pg_temp.s('usuals')::uuid, pg_temp.p(9002), 'Brunch',
       array['2030-07-01', '2030-07-02']::date[], null, 'America/Chicago', null, null, null) $$,
  'RD047', 'too_many_writes', 'polls: a third is refused');
select lives_ok(
  $$ select public.create_poll(pg_temp.s('usuals')::uuid, pg_temp.p(9001), 'Dinner',
       array['2030-07-01', '2030-07-02']::date[], null, 'America/Chicago', null, null, null) $$,
  'polls: a retry of the first is neither counted nor refused');
select throws_ok(
  $$ select public.create_poll(pg_temp.s('usuals')::uuid, null, 'Brunch',
       array['2030-07-01', '2030-07-02']::date[], null, 'Mars/Base', null, null, null) $$,
  '23514', 'time_zone is not a known time zone name', 'polls: an unknown zone is still refused');

-- Event edits ------------------------------------------------------------------------------

select pg_temp.act_as(1);
select lives_ok(
  $$ select public.update_event(pg_temp.s('party')::uuid, 'Party 2', '2030-06-01 21:00+00') $$,
  'edits: Sam changes the event');
select lives_ok(
  $$ update public.events set title = 'Party 3' where id = pg_temp.s('party')::uuid $$,
  'edits: a write straight to the table counts too');
select throws_ok(
  $$ select public.update_event(pg_temp.s('party')::uuid, 'Party 4', '2030-06-01 22:00+00') $$,
  'RD047', 'too_many_writes', 'edits: a third is refused');
select is((select title from public.events where id = pg_temp.s('party')::uuid), 'Party 3',
  'edits: and changes nothing');
select lives_ok($$ select public.cancel_event(pg_temp.s('party')::uuid) $$,
  'edits: cancelling, a server function''s own write, isn''t counted');

-- RSVPs count as answers ---------------------------------------------------------------------

select pg_temp.act_as(2);
do $$
begin
  perform set_config('test.lunch', (select id::text from public.events where title = 'Lunch'), true);
end
$$;
select pg_temp.act_as(1);
select lives_ok(
  $$ insert into public.rsvps (event_id, user_id, response)
     values (pg_temp.s('lunch')::uuid, pg_temp.p(1), 'going') $$, 'answers: Sam answers');
select lives_ok(
  $$ update public.rsvps set response = 'maybe'
      where event_id = pg_temp.s('lunch')::uuid and user_id = pg_temp.p(1) $$,
  'answers: and changes it, at the limit of 2');
select throws_ok(
  $$ update public.rsvps set response = 'no'
      where event_id = pg_temp.s('lunch')::uuid and user_id = pg_temp.p(1) $$,
  'RD047', 'too_many_writes', 'answers: a third change is refused');

-- Web guests on one event ---------------------------------------------------------------------

select set_config('test.link', public.event_link(pg_temp.s('picnic')::uuid), true);
reset role;
update public.app_config set value = '3' where key = 'web_guests_per_event_max';
update public.app_config set value = '2' where key = 'guest_answer_pushes_max_count';
set local role service_role;
select is(
  (select count(*)::int from (
     select public.guest_answer(pg_temp.s('link'), null, 'Guest ' || n, 'going', 0,
                                '203.0.113.' || n) ->> 'status' as st
       from generate_series(1, 2) n) x where st = 'saved'),
  2, 'guests: two answer, each from their own address');
select set_config('test.token',
  public.guest_answer(pg_temp.s('link'), null, 'Guest 3', 'going', 0, '203.0.113.3') ->> 'token', true);
select throws_ok(
  $$ select public.guest_answer(pg_temp.s('link'), null, 'Guest 4', 'going', 0, '203.0.113.4') $$,
  'RD080', 'too_many_guests', 'guests: past the event''s limit of 3 a new one is refused');
select is(
  public.guest_answer(pg_temp.s('link'), pg_temp.s('token'), 'Guest 3', 'maybe', 0, '203.0.113.5')
    ->> 'status', 'saved', 'guests: someone already on it can still change their answer');
reset role;
select results_eq(
  $$ select count(*)::int, count(*) filter (where pushed_at is null)::int
       from public.notifications
      where event_id = pg_temp.s('picnic')::uuid and kind = 'guest_answered' $$,
  $$ values (4, 2) $$,
  'guests: all four answers are in Sam''s bell, and only the first two push');

-- Emailed codes --------------------------------------------------------------------------------

update public.app_config set value = '2' where key = 'email_codes_target_max_count';
update public.app_config set value = '3' where key = 'email_codes_all_max_count';
set local role service_role;
select is(
  (select count(*)::int from (
     select public.guest_send_code(pg_temp.s('link'), pg_temp.s('token'), 'g' || n || '@example.test',
                                   '198.51.100.' || n) ->> 'status' as st
       from generate_series(1, 2) n) x where st = 'sent'),
  2, 'codes: one guest gets two, to two emails from two addresses');
select throws_ok(
  $$ select public.guest_send_code(pg_temp.s('link'), pg_temp.s('token'), 'g3@example.test', '198.51.100.3') $$,
  'RD047', 'too_many_writes', 'codes: a third for the same guest is refused, whatever the email and address');
select is(public.account_send_code(pg_temp.p(1), 'g4@example.test', '198.51.100.4') ->> 'status', 'sent',
  'codes: an account has its own count');
select throws_ok(
  $$ select public.account_send_code(pg_temp.p(2), 'g5@example.test', '198.51.100.5') $$,
  'RD047', 'too_many_writes', 'codes: past the limit for everyone, a first one is refused too');
reset role;

-- Time zones -------------------------------------------------------------------------------------

select ok(public.known_time_zone('America/Chicago') and public.known_time_zone('UTC'),
  'zones: a real name is known');
select ok(not public.known_time_zone('Mars/Base') and not public.known_time_zone('XYZ3')
          and not public.known_time_zone('america/chicago') and not public.known_time_zone(null),
  'zones: a made-up one, a zone rule, another spelling and none are not');
select ok(
  not has_function_privilege('anon', 'public.known_time_zone(text)', 'execute')
  and not has_function_privilege('authenticated', 'public.known_time_zone(text)', 'execute')
  and not has_function_privilege('service_role', 'public.known_time_zone(text)', 'execute'),
  'zones: nobody runs the check through the API');
set local role authenticated;
select pg_temp.act_as(1);
select throws_ok($$ select public.register_device('token-1', 'ios', 'Mars/Base') $$, '23514',
  'time_zone is not a known time zone name', 'zones: a phone with an unknown one is refused');
select lives_ok($$ select public.register_device('token-1', 'ios', 'America/Chicago') $$,
  'zones: and with a real one is saved');
reset role;

-- Photos --------------------------------------------------------------------------------------------

insert into storage.objects (bucket_id, name, owner) values
  ('profile-photos', pg_temp.p(1) || '/sam.jpg', pg_temp.p(1)),
  ('profile-photos', pg_temp.p(2) || '/jordan.jpg', pg_temp.p(2)),
  ('group-photos', pg_temp.s('usuals') || '/group.jpg', pg_temp.p(1));
create function pg_temp.photos(operation text)
returns integer
language sql
as $$
  select set_config('storage.operation', operation, true);
  select count(*)::int from storage.objects;
$$;
grant execute on function pg_temp.photos(text) to authenticated;
set local role authenticated;
select pg_temp.act_as(2);
select is(pg_temp.photos('storage.object.sign'), 3,
  'photos: Jordan can open his own, Sam''s and the group''s');
select is(pg_temp.photos('storage.object.list'), 1, 'photos: a list shows only his own');
select is(pg_temp.photos('storage.object.list_v2') + pg_temp.photos('storage.s3.object.list'), 2,
  'photos: and so do the other two ways to list');
select pg_temp.act_as(4);
select is(pg_temp.photos('storage.object.sign'), 0, 'photos: someone in neither group opens none of them');

select * from finish();
rollback;
