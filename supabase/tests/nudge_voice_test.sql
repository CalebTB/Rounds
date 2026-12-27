-- Rounds+ piece 2 · Part A1: the nudge voice, as each of the seven test
-- people and signed out (docs/sprints/plus-plan.md, amendment 2: plus-2
-- Part A1, Decided 23 and 24).
--
--   The Usuals: Sam (owner), Jordan, Alex, Riley.  Book Club: Taylor
--   (owner), Casey, Alex.  Morgan: no group.
-- The Usuals' pass changes as the tests say; Book Club has Rounds+
-- throughout. now() stands still in this transaction, so a pass's dates are
-- written as so long before or after it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(71);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 7, 2),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 9, 1),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 11),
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

-- Something the setup made, by the name it was kept under.
create function pg_temp.id(name text)
returns uuid
language sql
as $$ select current_setting('test.' || name)::uuid $$;

create function pg_temp.keep(name text, value text)
returns void
language sql
as $$ select set_config('test.' || name, value, true) $$;

-- Gives a group its one pass, a test pass with person n as its buyer: ended
-- (or ending) at so long from now, with grace days and a refund if given.
-- Without ends, the group has no pass at all.
create function pg_temp.pass(
  grp text, n integer default null, ends interval default null,
  grace interval default null, refund interval default null)
returns void
language sql
as $$
  delete from public.group_passes where group_id = pg_temp.id(grp);
  insert into public.group_passes
    (group_id, buyer_id, environment, plan, expires_at, grace_until, renews, revoked_at)
  select pg_temp.id(grp), pg_temp.person(n), 'test', 'yearly',
         now() + ends, now() + grace, false, now() + refund
   where ends is not null;
$$;

-- What person n gets from one of the two functions: its answer (ok for a
-- pick), or the error's code and words.
create function pg_temp.voice(n integer, grp text)
returns text
language plpgsql
as $$
begin
  perform pg_temp.act_as(n);
  return public.nudge_voice(pg_temp.id(grp));
exception when others then
  return sqlstate || ' ' || sqlerrm;
end;
$$;

create function pg_temp.pick(n integer, grp text, voice text)
returns text
language plpgsql
as $$
begin
  perform pg_temp.act_as(n);
  perform public.set_nudge_voice(pg_temp.id(grp), pick.voice);
  return 'ok';
exception
  when check_violation or not_null_violation then
    return sqlstate;
  when others then
    return sqlstate || ' ' || sqlerrm;
end;
$$;

-- The same for each of the seven test people, in order.
create function pg_temp.voices(grp text)
returns text
language sql
as $$
  select string_agg(n || ' ' || pg_temp.voice(n, grp), ', ' order by n)
    from generate_series(1, 7) n
$$;

grant execute on all functions in schema pg_temp to anon, authenticated, service_role;

set local role authenticated;
do $$
declare
  i integer;
begin
  perform pg_temp.act_as(1);
  perform pg_temp.keep('usuals', public.start_group('The Usuals')::text);
  perform pg_temp.keep('usuals_code',
    (select g.code from public.group_invite(pg_temp.id('usuals')) g));
  foreach i in array array[2, 3, 4] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.usuals_code'));
  end loop;
  perform pg_temp.act_as(7);
  perform pg_temp.keep('book_club', public.start_group('Book Club')::text);
  perform pg_temp.keep('book_club_code',
    (select g.code from public.group_invite(pg_temp.id('book_club')) g));
  foreach i in array array[5, 3] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.book_club_code'));
  end loop;
  perform pg_temp.keep('nowhere', gen_random_uuid()::text);

  -- Sam's plans in The Usuals: one with Secret Santa and a cost Jordan
  -- hasn't paid, and a date poll. And a one-off with a cost.
  perform pg_temp.act_as(1);
  perform pg_temp.keep('game', public.create_event(pg_temp.id('usuals'), 'Game night',
    event_starts_at => '2030-01-15 20:00 America/Chicago', event_time_zone => 'America/Chicago',
    secret_santa_on => true)::text);
  perform public.add_expense(gen_random_uuid(), pg_temp.id('game'), 2500, 'Groceries',
    array[pg_temp.person(1), pg_temp.person(2)]);
  perform pg_temp.keep('lake', gen_random_uuid()::text);
  perform public.create_poll(pg_temp.id('usuals'), pg_temp.id('lake'), 'Lake day',
    array['2030-06-01', '2030-06-02']::date[], null, 'UTC', null, null, null);
  perform pg_temp.keep('one_off', public.create_event(null, 'Trivia',
    event_starts_at => '2030-11-20 19:00-06')::text);
  perform pg_temp.keep('one_off_link', public.event_link(pg_temp.id('one_off')));
  -- Taylor's plan in Book Club.
  perform pg_temp.act_as(7);
  perform pg_temp.keep('book_night', public.create_event(pg_temp.id('book_club'), 'Book night',
    event_starts_at => '2030-01-16 20:00 America/Chicago', event_time_zone => 'America/Chicago')::text);
end $$;
reset role;
set local role service_role;
select pg_temp.keep('morgan_token', public.guest_answer(current_setting('test.one_off_link'), null,
  'Morgan', 'going', 0, '192.0.2.6') ->> 'token');
reset role;
set local role authenticated;
do $$ begin
  perform pg_temp.act_as(6);
  perform public.claim_guest(current_setting('test.one_off_link'), current_setting('test.morgan_token'));
  perform pg_temp.act_as(1);
  perform public.add_expense(gen_random_uuid(), pg_temp.id('one_off'), 3000, 'Pizza',
    array[pg_temp.person(1), pg_temp.person(6)]);
end $$;
reset role;

-- The test switch is what lets a test pass count.
update public.app_config set value = 'true' where key = 'plus_test_switch';
select pg_temp.pass('usuals', 1, interval '30 days');
select pg_temp.pass('book_club', 7, interval '30 days');
delete from public.notifications;

-- Sends Jordan every nudge The Usuals can send, by hand and by Rounds, and
-- says what voice each row carries: "none" for a row with no voice at all.
create function pg_temp.every_nudge()
returns text
language plpgsql
security definer
as $$
declare
  answer text;
begin
  delete from public.notifications;
  delete from public.nudges;
  perform pg_temp.act_as(1);
  perform public.send_nudge(pg_temp.id('game'), pg_temp.person(2), 'rsvp');
  perform public.send_nudge(pg_temp.id('game'), pg_temp.person(2), 'santa');
  perform public.send_nudge(pg_temp.id('lake'), pg_temp.person(2), 'poll');
  perform public.send_balance_nudge(pg_temp.person(2), pg_temp.id('usuals'));
  -- Nudge all and an automatic one, as if a day later.
  delete from public.nudges;
  perform public.nudge_all(pg_temp.id('game'));
  delete from public.nudges;
  perform public.set_auto_nudges(pg_temp.id('game'), true, true, false, 1);
  perform public.send_auto_nudges('2030-01-14 09:00:00 America/Chicago');
  perform public.set_auto_nudges(pg_temp.id('game'), false, false, false, 1);
  select string_agg(
           n.kind || case when n.data ->> 'automatic' = 'true' then ' (auto)' else '' end
             || ' ' || coalesce(n.data ->> 'voice', case when n.data ? 'voice' then 'null' else 'none' end),
           ', ' order by n.kind, n.data ->> 'automatic')
    into answer
    from public.notifications n
   where n.user_id = pg_temp.person(2);
  return answer;
end;
$$;

-- What that comes to when every one of them is in one voice.
create function pg_temp.all_in(voice text)
returns text
language sql
as $$
  select format('balance_nudge %1$s, event_nudge %1$s, event_nudge (auto) %1$s, '
                'poll_nudge %1$s, rsvp_nudge %1$s, santa_nudge %1$s', voice)
$$;

-- What the migration made -----------------------------------------------------------

select columns_are('public', 'group_nudge_voices',
  array['group_id', 'voice', 'picked_by', 'picked_at'], 'the table holds the group, the voice, who and when');
select col_is_pk('public', 'group_nudge_voices', 'group_id', 'one pick per group');
select is(
  (select c.relrowsecurity from pg_class c where c.oid = 'public.group_nudge_voices'::regclass),
  true, 'row-level security is on');
select policies_are('public', 'group_nudge_voices', array['Members read their group''s nudge voice'],
  'one policy: members read');
select table_privs_are('public', 'group_nudge_voices', 'anon', array[]::text[],
  'signed out: nothing on the table');
select table_privs_are('public', 'group_nudge_voices', 'authenticated', array['SELECT'],
  'signed in: read only');
select is(
  (select count(*)::int from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'group_nudge_voices'),
  0, 'the pick is not heard live');
select function_privs_are('public', 'set_nudge_voice', array['uuid', 'text'], 'authenticated',
  array['EXECUTE'], 'signed in: can run set_nudge_voice');
select function_privs_are('public', 'nudge_voice', array['uuid'], 'authenticated',
  array['EXECUTE'], 'signed in: can run nudge_voice');
select function_privs_are('public', 'set_nudge_voice', array['uuid', 'text'], 'anon',
  array[]::text[], 'signed out: can''t run set_nudge_voice');
select function_privs_are('public', 'nudge_voice', array['uuid'], 'anon',
  array[]::text[], 'signed out: can''t run nudge_voice');
select function_privs_are('public', 'nudge_voice_now', array['uuid'], 'authenticated',
  array[]::text[], 'nudge_voice_now, which asks nobody who they are, is internal');
select function_privs_are('public', 'nudge_voice_now', array['uuid'], 'anon',
  array[]::text[], 'and not for the signed out either');
select function_privs_are('public', 'voice_nudge', array[]::text[], 'authenticated',
  array[]::text[], 'nor is the trigger''s function');
select is(
  (select count(*)::int from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.proname in ('set_nudge_voice', 'nudge_voice', 'nudge_voice_now', 'voice_nudge')
      and p.proconfig = array['search_path=pg_catalog, pg_temp']),
  4, 'all four pin search_path to pg_catalog, with pg_temp last');
select matches(
  col_description('public.notifications'::regclass,
    (select attnum from pg_attribute where attrelid = 'public.notifications'::regclass and attname = 'data')),
  '^Snapshots, .* also has voice, playful or dry, .*none is standard\.$',
  'the data column''s comment keeps what it said and adds the voice');

-- Before any pick ------------------------------------------------------------------

set local role authenticated;
select is(pg_temp.voices('usuals'),
  '1 standard, 2 standard, 3 standard, 4 standard, 5 RD006 not_a_member, 6 RD006 not_a_member, 7 RD006 not_a_member',
  'no pick: every member reads standard, and nobody else is answered');
select is(pg_temp.voice(1, 'nowhere'), 'RD006 not_a_member', 'a group that doesn''t exist reads as not a member');
reset role;
select is(pg_temp.every_nudge(), pg_temp.all_in('none'),
  'no pick: no nudge carries a voice, so its row is as it always was');

-- Who can pick ---------------------------------------------------------------------

set local role authenticated;
select is(
  (select string_agg(n || ' ' || pg_temp.pick(n, 'usuals', 'playful'), ', ' order by n)
     from generate_series(2, 7) n),
  '2 RD021 not_owner, 3 RD021 not_owner, 4 RD021 not_owner, 5 RD006 not_a_member, 6 RD006 not_a_member, 7 RD006 not_a_member',
  'only the owner picks: a member is refused, and so is the owner of another group');
select is(pg_temp.pick(1, 'nowhere', 'playful'), 'RD006 not_a_member', 'nor for a group that doesn''t exist');
reset role;
select is((select count(*)::int from public.group_nudge_voices), 0, 'a refused pick writes nothing');
set local role authenticated;
select is(pg_temp.pick(1, 'usuals', 'pirate'), '23514', 'a voice that isn''t one of the three is refused');
select is(pg_temp.pick(1, 'usuals', 'Playful'), '23514', 'however it is written');
select is(pg_temp.pick(1, 'usuals', null), '23502', 'and so is none');
select is(pg_temp.pick(1, 'usuals', 'playful'), 'ok', 'Sam, the owner, picks Playful');
select is(pg_temp.voices('usuals'),
  '1 playful, 2 playful, 3 playful, 4 playful, 5 RD006 not_a_member, 6 RD006 not_a_member, 7 RD006 not_a_member',
  'every member reads playful at once, and a member of another group still can''t');
select is(pg_temp.voice(3, 'book_club'), 'standard', 'Alex''s other group keeps its own voice');
reset role;
select results_eq(
  $$ select group_id, voice, picked_by, picked_at from public.group_nudge_voices $$,
  $$ values (pg_temp.id('usuals'), 'playful', pg_temp.person(1), now()) $$,
  'the pick says who made it and when');

-- The table itself, as the API sees it --------------------------------------------------

set local role authenticated;
select pg_temp.act_as(2);
select results_eq($$ select voice from public.group_nudge_voices $$, array['playful'],
  'Jordan, a member, reads the pick');
select pg_temp.act_as(5);
select is_empty($$ select 1 from public.group_nudge_voices $$, 'Casey, in another group, can''t');
select pg_temp.act_as(6);
select is_empty($$ select 1 from public.group_nudge_voices $$, 'nor can Morgan, in no group');
select pg_temp.act_as(1);
select throws_ok($$ insert into public.group_nudge_voices (group_id, voice) values (pg_temp.id('book_club'), 'dry') $$,
  '42501', null, 'nobody adds a pick directly');
select throws_ok($$ update public.group_nudge_voices set voice = 'dry' $$,
  '42501', null, 'nor changes one, the owner included');
select throws_ok($$ delete from public.group_nudge_voices $$,
  '42501', null, 'nor deletes one');
select throws_ok($$ select public.nudge_voice_now(pg_temp.id('usuals')) $$,
  '42501', null, 'nor asks the internal question');
reset role;
set local role anon;
select set_config('request.jwt.claims', '{"role": "anon"}', true);
select throws_ok($$ select 1 from public.group_nudge_voices $$, '42501', null, 'signed out: can''t read the table');
select throws_ok($$ select public.nudge_voice(pg_temp.id('usuals')) $$, '42501', null,
  'signed out: can''t ask the voice');
select throws_ok($$ select public.set_nudge_voice(pg_temp.id('usuals'), 'dry') $$, '42501', null,
  'signed out: can''t pick');
reset role;
set local role authenticated;
select throws_ok($$ select public.nudge_voice(pg_temp.id('usuals')) $$, 'RD001', 'not_signed_in',
  'no signed-in person: nudge_voice says so');
select throws_ok($$ select public.set_nudge_voice(pg_temp.id('usuals'), 'dry') $$, 'RD001', 'not_signed_in',
  'and so does set_nudge_voice');
reset role;

-- The voice on each nudge -----------------------------------------------------------------

select is(pg_temp.every_nudge(), pg_temp.all_in('playful'),
  'a Playful group: every nudge carries playful, by hand, Nudge all and automatic');
select results_eq(
  $$ select n.data - 'voice' from public.notifications n
      where n.user_id = pg_temp.person(2) and n.kind = 'balance_nudge' $$,
  $$ select jsonb_build_object('actor_name', 'Sam', 'amount_cents', 1250) $$,
  'the rest of the row is untouched: who, and how much');
select is(
  (select count(*)::int from public.notifications where data ? 'voice'
      and kind not in ('rsvp_nudge', 'event_nudge', 'poll_nudge', 'santa_nudge', 'balance_nudge')),
  0, 'nothing else carries one');

-- A nudge keeps the voice it was sent in.
set local role authenticated;
select is(pg_temp.pick(1, 'usuals', 'dry'), 'ok', 'Sam changes to Dry');
reset role;
select is(
  (select array_agg(distinct data ->> 'voice') from public.notifications where user_id = pg_temp.person(2)),
  array['playful'], 'the nudges already sent stay Playful');
select is(pg_temp.every_nudge(), pg_temp.all_in('dry'), 'the next ones are Dry');

-- Everything else the group writes has no voice.
delete from public.notifications;
set local role authenticated;
do $$ begin
  perform pg_temp.act_as(1);
  perform public.create_event(pg_temp.id('usuals'), 'Brunch', event_starts_on => '2030-02-01',
    event_time_zone => 'UTC');
  perform public.send_message(pg_temp.id('game'), gen_random_uuid(), 'Bring snacks');
  perform public.add_expense(gen_random_uuid(), pg_temp.id('game'), 900, 'Cards',
    array[pg_temp.person(1), pg_temp.person(3)]);
end $$;
reset role;
select ok(
  (select count(distinct kind) = 3 and not bool_or(data ? 'voice') from public.notifications
    where kind in ('event_new', 'chat_message', 'expense_new')),
  'a new plan, a message and a new cost carry none in a Dry group');

-- A one-off has no group, so its nudge is Standard, whoever its host is.
delete from public.notifications;
delete from public.nudges;
set local role authenticated;
select pg_temp.act_as(1);
select lives_ok($$ select public.send_balance_nudge(pg_temp.person(6), null, pg_temp.id('one_off')) $$,
  'Sam nudges Morgan about the one-off');
reset role;
select results_eq(
  $$ select n.kind, n.group_id, n.data ? 'voice' from public.notifications n where n.user_id = pg_temp.person(6) $$,
  $$ values ('balance_nudge'::text, null::uuid, false) $$,
  'a one-off''s nudge carries no voice, though its host''s group is Dry');

-- And another group's nudges have that group's voice.
set local role authenticated;
select pg_temp.act_as(7);
select lives_ok($$ select public.send_nudge(pg_temp.id('book_night'), pg_temp.person(3), 'rsvp') $$,
  'Taylor nudges Alex in Book Club');
reset role;
select is(
  (select n.data ? 'voice' from public.notifications n
    where n.user_id = pg_temp.person(3) and n.kind = 'rsvp_nudge'),
  false, 'Book Club made no pick, so Alex''s nudge there is Standard');

-- When Rounds+ ends, and when it is back ------------------------------------------------------

select pg_temp.pass('usuals', 1, interval '-1 day');
select is(pg_temp.every_nudge(), pg_temp.all_in('none'), 'Rounds+ has ended: nudges are Standard again');
set local role authenticated;
select is(pg_temp.voice(2, 'usuals'), 'standard', 'and a member reads standard');
select is(pg_temp.pick(1, 'usuals', 'playful'), 'RD105 plus_only', 'the owner can''t pick now');
select is(pg_temp.pick(1, 'usuals', 'standard'), 'RD105 plus_only', 'not even Standard');
select is(pg_temp.pick(2, 'usuals', 'playful'), 'RD021 not_owner', 'a member still hears it isn''t theirs to pick');
select is(pg_temp.pick(5, 'usuals', 'playful'), 'RD006 not_a_member',
  'and someone outside learns nothing about the pass');
reset role;
select is((select voice from public.group_nudge_voices where group_id = pg_temp.id('usuals')), 'dry',
  'the pick is kept');

select pg_temp.pass('usuals', 1, interval '30 days');
select is(pg_temp.every_nudge(), pg_temp.all_in('dry'), 'renewed: nudges are Dry again, with nothing to pick');

select pg_temp.pass('usuals', 1, interval '-1 day', interval '15 days');
select is(pg_temp.every_nudge(), pg_temp.all_in('dry'), 'in Apple''s days of grace the voice still counts');

select pg_temp.pass('usuals', 1, interval '30 days', null, interval '-1 hour');
select is(pg_temp.every_nudge(), pg_temp.all_in('none'), 'a refund ends it at once');

select pg_temp.pass('usuals');
set local role authenticated;
select is(pg_temp.pick(1, 'usuals', 'playful'), 'RD105 plus_only', 'a group with no pass can''t pick');
select is(pg_temp.pick(7, 'book_club', 'playful'), 'ok', 'while Book Club, with one, can');
reset role;

-- The same pick, back to Standard, and a new owner ------------------------------------------------

select pg_temp.pass('usuals', 1, interval '30 days');
update public.group_nudge_voices set picked_at = now() - interval '3 days'
 where group_id = pg_temp.id('usuals');
set local role authenticated;
select is(pg_temp.pick(1, 'usuals', 'dry'), 'ok', 'picking the same voice again is fine');
reset role;
select is((select picked_at from public.group_nudge_voices where group_id = pg_temp.id('usuals')),
  now() - interval '3 days', 'and changes nothing');
set local role authenticated;
select is(pg_temp.pick(1, 'usuals', 'standard'), 'ok', 'Sam goes back to Standard');
reset role;
select is(pg_temp.every_nudge(), pg_temp.all_in('none'), 'and nudges carry no voice');
set local role authenticated;
do $$ begin
  perform pg_temp.act_as(1);
  perform public.transfer_ownership(pg_temp.id('usuals'), pg_temp.person(2));
end $$;
select is(pg_temp.pick(1, 'usuals', 'dry') || ', ' || pg_temp.pick(2, 'usuals', 'playful'),
  'RD021 not_owner, ok', 'after a transfer the new owner picks and the old one can''t');
reset role;
select results_eq(
  $$ select voice, picked_by, picked_at from public.group_nudge_voices where group_id = pg_temp.id('usuals') $$,
  $$ values ('playful'::text, pg_temp.person(2), now()) $$, 'and it is the group''s one pick, now Jordan''s');

-- It goes with its group ----------------------------------------------------------------------------

delete from public.groups where id = pg_temp.id('book_club');
select is(
  (select array_agg(group_id) from public.group_nudge_voices), array[pg_temp.id('usuals')],
  'a deleted group takes its pick with it');

select * from finish();
rollback;
