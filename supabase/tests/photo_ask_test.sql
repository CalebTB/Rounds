-- Photos piece 2, Part A: the ask, the month and the last call
-- (docs/sprints/photos-plan.md, photos-2, Builds 1 and 2, and "the ask posts
-- once per event and only in Rounds+ groups; the chat clears on day 30 and
-- the photos remain" of its Done when).
--
-- The clock: the jobs are given their moment. Whether a group has Rounds+ is
-- asked as of now(), which stands still inside this transaction, so a pass
-- is written as so long before or after it.
--
--   The Usuals: Sam (owner), Jordan, Alex. Has Rounds+, later lapsed.
--   Book Club: Taylor (owner), Casey, Riley. Free throughout.
--   Morgan: no group; a guest nowhere.
begin;
create extension if not exists pgtap with schema extensions;
select plan(69);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 28),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17);

create function pg_temp.person(n integer)
returns uuid
language sql
as $$ select format('00000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid $$;

create function pg_temp.t(name text)
returns uuid
language sql
as $$ select current_setting('test.' || name)::uuid $$;

-- Runs query as test person n (0 is signed out); returns its first value.
create function pg_temp.run(n integer, query text)
returns text
language plpgsql
as $$
declare
  answer text;
begin
  if n = 0 then
    perform set_config('request.jwt.claims', '{"role": "anon"}', true);
    set local role anon;
  else
    perform set_config('request.jwt.claims', format(
      '{"sub": "%s", "role": "authenticated"}', pg_temp.person(n)), true);
    set local role authenticated;
  end if;
  execute query into answer;
  reset role;
  return answer;
end;
$$;

-- Gives a group its one test pass, ended (or ending) so long from now.
create function pg_temp.pass(name text, ends interval)
returns void
language sql
as $$
  delete from public.group_passes where group_id = pg_temp.t(name);
  insert into public.group_passes
    (group_id, buyer_id, environment, plan, expires_at, renews)
  values (pg_temp.t(name), pg_temp.person(1), 'test', 'yearly', now() + ends, false);
$$;

-- An event kept as test.<name>, with these people going and one text in its
-- chat. No start time is an all-day event's midnight.
create function pg_temp.event(
  name text, group_name text, starts timestamptz, zone text, going integer[],
  chat boolean default true)
returns void
language plpgsql
as $$
declare
  made uuid := gen_random_uuid();
begin
  insert into public.events (id, group_id, creator_id, title, starts_at, time_zone, guests_on)
  values (made,
          case when group_name is not null then pg_temp.t(group_name) end,
          pg_temp.person(case when group_name = 'book' then 7 else 1 end),
          name, starts, zone, group_name is null);
  delete from public.rsvps where event_id = made;
  insert into public.rsvps (event_id, user_id, response)
  select made, pg_temp.person(n), 'going' from unnest(going) n;
  if chat then
    insert into public.event_messages (event_id, user_id, kind, body)
    values (made, pg_temp.person(case when group_name = 'book' then 7 else 1 end), 'text', 'Hi');
  end if;
  perform set_config('test.' || name, made::text, true);
end;
$$;

-- The photo cards in an event's chat, oldest first.
create function pg_temp.cards(name text)
returns text
language sql
as $$
  select coalesce(string_agg(m.data ->> 'line', ', ' order by m.created_at), 'none')
    from public.event_messages m
   where m.event_id = pg_temp.t(name)
     and m.data ->> 'line' in ('photos_ask', 'photos_last_call');
$$;

-- Who was told to add photos, by name.
create function pg_temp.told(name text)
returns text
language sql
as $$
  select coalesce(string_agg(p.display_name, ', ' order by p.display_name), 'nobody')
    from public.notifications n
    join public.profiles p on p.id = n.user_id
   where n.event_id = pg_temp.t(name) and n.kind = 'photo_ask';
$$;

create function pg_temp.left_in(name text)
returns integer
language sql
as $$ select count(*)::int from public.event_messages where event_id = pg_temp.t(name) $$;

update public.app_config set value = 'true' where key = 'plus_test_switch';

do $$
begin
  perform set_config('test.usuals', pg_temp.run(1, 'select public.start_group(''The Usuals'')'), true);
  perform set_config('test.book', pg_temp.run(7, 'select public.start_group(''Book Club'')'), true);
  insert into public.memberships (group_id, user_id, role)
  values (pg_temp.t('usuals'), pg_temp.person(2), 'member'),
         (pg_temp.t('usuals'), pg_temp.person(3), 'member'),
         (pg_temp.t('book'), pg_temp.person(4), 'member'),
         (pg_temp.t('book'), pg_temp.person(5), 'member');
end;
$$;
select pg_temp.pass('usuals', interval '30 days');


-- The settings, and who may call what ---------------------------------------------------

select results_eq(
  $$ select key, value #>> '{}' from public.app_config
      where key in ('plus_chat_keep_days', 'photos_ask_hour', 'photos_ask_min_going',
                    'photos_last_call_days', 'photo_ask_min_app_version', 'chat_keep_days')
      order by key $$,
  $$ values ('chat_keep_days', '7'), ('photo_ask_min_app_version', '2.0.0'),
            ('photos_ask_hour', '10'), ('photos_ask_min_going', '2'),
            ('photos_last_call_days', '3'), ('plus_chat_keep_days', '30') $$,
  'the settings: a chat is kept 7 days, 30 with Rounds+; the ask is at 10 for two going');
select matches(obj_description('public.app_config'::regclass),
  'plus_chat_keep_days.*photos_ask_hour.*photos_ask_min_going.*photos_last_call_days.*photo_ask_min_app_version.* Readable without signing in\.$',
  'app_config''s comment lists them');
select matches(
  col_description('public.event_messages'::regclass,
    (select attnum from pg_attribute where attrelid = 'public.event_messages'::regclass and attname = 'data')),
  'photos_ask and night.*photos_last_call and clears_at', 'and event_messages.data''s the two lines');
select results_eq(
  $$ select schedule, command from cron.job where jobname = 'post_photo_asks' $$,
  $$ values ('*/15 * * * *'::text, 'select public.post_photo_asks()'::text) $$,
  'pg_cron looks for asks every 15 minutes');
select ok(
  not has_function_privilege(r, 'public.post_photo_asks(timestamptz)', 'execute')
  and not has_function_privilege(r, 'public.clear_old_chats(timestamptz)', 'execute'),
  r || ' runs neither job')
  from unnest(array['anon', 'authenticated', 'service_role']) r;
select ok(
  not has_function_privilege(r, 'public.event_chat_keep_days(uuid, timestamptz)', 'execute'),
  r || ' can''t ask how long a chat is kept')
  from unnest(array['anon', 'authenticated']) r;
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('post_photo_asks', 'clear_old_chats', 'event_chat_keep_days')
      and not prosecdef
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  3, 'all three run as their caller and pin search_path');


-- The ask, the morning after --------------------------------------------------------------

-- Bonfire: Friday Nov 8, 2030, 8 PM in Chicago. Saturday 10 AM is 16:00 UTC.
select pg_temp.event('bonfire', 'usuals', '2030-11-08 20:00 America/Chicago', 'America/Chicago', array[1, 2]);
-- The same evening in a free group.
select pg_temp.event('reading', 'book', '2030-11-08 20:00 America/Chicago', 'America/Chicago', array[4, 5, 7]);
-- A one-off, of nobody's group.
select pg_temp.event('oneoff', null, '2030-11-08 20:00 America/Chicago', 'America/Chicago', array[1]);
-- One going; two going and it's off; two who said maybe.
select pg_temp.event('alone', 'usuals', '2030-11-08 20:00 America/Chicago', 'America/Chicago', array[1]);
select pg_temp.event('off', 'usuals', '2030-11-08 20:00 America/Chicago', 'America/Chicago', array[1, 2]);
update public.events set status = 'cancelled', cancelled_at = now() where id = pg_temp.t('off');
select pg_temp.event('maybes', 'usuals', '2030-11-08 20:00 America/Chicago', 'America/Chicago', array[1]);
insert into public.rsvps (event_id, user_id, response)
values (pg_temp.t('maybes'), pg_temp.person(2), 'maybe'), (pg_temp.t('maybes'), pg_temp.person(3), 'no');
-- Lunch in the day, and one half an hour off the hour (India, 10 AM is 04:30 UTC).
select pg_temp.event('lunch', 'usuals', '2030-11-08 12:00 America/Chicago', 'America/Chicago', array[2, 3]);
select pg_temp.event('diwali', 'usuals', '2030-11-08 17:00 Asia/Kolkata', 'Asia/Kolkata', array[1, 2, 3]);

delete from public.notifications;

select is(public.post_photo_asks('2030-11-09 04:29:59 UTC'), 0, 'before anyone''s 10 AM: nothing');
select is(public.post_photo_asks('2030-11-09 04:30 UTC'), 1, '10 AM in India: its event asks');
select is(pg_temp.cards('diwali'), 'photos_ask', 'and it is the one from India');
select is(public.post_photo_asks('2030-11-09 15:59:59 UTC'), 0, 'a second before 10 AM in Chicago: nothing');
select is(public.post_photo_asks('2030-11-09 16:00 UTC'), 2, 'at 10 AM in Chicago: the bonfire and lunch');
select is(pg_temp.cards('bonfire'), 'photos_ask', 'the bonfire''s chat asks');
select results_eq(
  $$ select kind, user_id, body, data, created_at from public.event_messages
      where event_id = pg_temp.t('bonfire') and kind = 'system' $$,
  $$ values ('system'::text, null::uuid, ''::text, '{"line": "photos_ask", "night": true}'::jsonb,
             '2030-11-09 16:00 UTC'::timestamptz) $$,
  'a line of nobody''s, posted at 10, about a night');
select is(
  (select data -> 'night' from public.event_messages where event_id = pg_temp.t('lunch') and kind = 'system'),
  'false'::jsonb, 'lunch wasn''t a night');
select is(
  (select data -> 'night' from public.event_messages where event_id = pg_temp.t('diwali') and kind = 'system'),
  'true'::jsonb, 'from 5 PM it was');

select is(pg_temp.cards('reading'), 'none', 'Done when: only in Rounds+ groups. Book Club''s chat doesn''t ask');
select is(pg_temp.told('reading'), 'nobody', 'nor is anyone in it told');
select is(pg_temp.cards('oneoff'), 'none', 'a one-off has no group, so it doesn''t ask');
select is(pg_temp.cards('alone'), 'none', 'one person going: no ask');
select is(pg_temp.cards('maybes'), 'none', 'a maybe isn''t going');
select is(pg_temp.cards('off'), 'none', 'a cancelled event doesn''t ask');

select is(public.post_photo_asks('2030-11-09 16:00 UTC'), 0, 'Done when: once per event. The same run again adds nothing');
select is(public.post_photo_asks('2030-11-09 16:15 UTC'), 0, 'nor does the next');
select is(public.post_photo_asks('2030-11-10 16:00 UTC'), 0, 'nor the next day''s 10 AM');
select throws_ok(
  $$ insert into public.event_messages (event_id, user_id, kind, body, data)
     values (pg_temp.t('bonfire'), null, 'system', '', '{"line": "photos_ask", "night": true}') $$,
  '23505', null, 'the table itself holds one ask an event');
select throws_ok(
  format($$ insert into public.event_messages (event_id, user_id, kind, body, data)
     values (pg_temp.t('alone'), null, 'system', '', %L) $$, d),
  '23514', null, 'a card of the wrong shape is refused: ' || d)
  from unnest(array['{"line": "photos_ask"}', '{"line": "photos_ask", "night": "yes"}',
                    '{"line": "photos_ask", "night": true, "by": "Sam"}',
                    '{"line": "photos_last_call"}']) d;

-- Who is told
select is(pg_temp.told('bonfire'), 'Jordan, Sam', 'the two who were going are told, not Alex');
select results_eq(
  $$ select data -> 'night', data ->> 'title', actor_id, pushed_at from public.notifications
      where event_id = pg_temp.t('bonfire') and kind = 'photo_ask' and user_id = pg_temp.person(2) $$,
  $$ values ('true'::jsonb, 'bonfire'::text, null::uuid, null::timestamptz) $$,
  'by nobody in particular, with whether it was a night, waiting to be pushed');
select is(pg_temp.told('diwali'), 'Alex, Jordan, Sam', 'and all three who went to the other');

-- Taylor, in another group, is a guest on these two and going.
select pg_temp.event('mixed', 'usuals', '2030-11-10 20:00 America/Chicago', 'America/Chicago', array[1]);
select pg_temp.event('guests', 'usuals', '2030-11-10 20:00 America/Chicago', 'America/Chicago', array[]::integer[]);
insert into public.event_guests (event_id, name, user_id)
select pg_temp.t(name), 'Guest ' || n, pg_temp.person(n)
  from (values ('mixed', 7), ('guests', 7), ('guests', 5)) as g(name, n);
insert into public.rsvps (event_id, user_id, response)
select pg_temp.t(name), pg_temp.person(n), 'going'
  from (values ('mixed', 7), ('guests', 7), ('guests', 5)) as g(name, n);
select is(public.post_photo_asks('2030-11-11 16:00 UTC'), 2,
  'a guest with an account counts as going, so both ask');
select is(pg_temp.told('mixed'), 'Sam', 'but isn''t told: only the group adds and sees photos');
select is(pg_temp.told('guests'), 'nobody', 'and with only guests going nobody is');

-- What the group reads
select is(pg_temp.run(3, format(
  $$ select count(*) from public.event_messages where event_id = %L and data ->> 'line' = 'photos_ask' $$,
  pg_temp.t('bonfire'))), '1', 'Alex, who wasn''t going, reads the card too');
select is(pg_temp.run(4, format(
  'select count(*) from public.event_messages where event_id = %L', pg_temp.t('bonfire'))),
  '0', 'Riley, in another group, reads nothing of it');

-- Late, and muted
select pg_temp.event('late', 'usuals', '2030-11-12 20:00 America/Chicago', 'America/Chicago', array[1, 2]);
select pg_temp.event('missed', 'usuals', '2030-11-14 20:00 America/Chicago', 'America/Chicago', array[1, 2]);
insert into public.event_chat_state (event_id, user_id, muted)
values (pg_temp.t('late'), pg_temp.person(2), true)
on conflict (event_id, user_id) do update set muted = true;
select is(public.post_photo_asks('2030-11-13 17:59 UTC'), 1, 'a run almost two hours late still asks');
select is(pg_temp.told('late'), 'Jordan, Sam', 'someone who muted the chat still gets the bell''s row');
select results_eq(
  $$ select user_id, pushed_at is null from public.notifications
      where event_id = pg_temp.t('late') and kind = 'photo_ask' order by user_id $$,
  $$ values (pg_temp.person(1), true), (pg_temp.person(2), false) $$,
  'but no push');
select is(public.post_photo_asks('2030-11-15 18:00 UTC'), 0, 'two hours late is too late: nobody is asked at night');

-- Someone who left the group isn't told, and doesn't count
select pg_temp.event('left', 'usuals', '2030-11-16 20:00 America/Chicago', 'America/Chicago', array[1, 2]);
update public.memberships set left_at = now()
 where group_id = pg_temp.t('usuals') and user_id = pg_temp.person(2);
select is(public.post_photo_asks('2030-11-17 16:00 UTC'), 0, 'going, but gone from the group: one left, no ask');
update public.memberships set left_at = null
 where group_id = pg_temp.t('usuals') and user_id = pg_temp.person(2);


-- The month, and the last call ----------------------------------------------------------------

-- These are around now(), since the pass is asked as of now. Every zone here
-- is UTC: an event on a day ends at the next midnight.
select pg_temp.event('camp', 'usuals', date_trunc('day', now()) - interval '4 hours', 'UTC', array[1, 2]);
select pg_temp.event('club', 'book', date_trunc('day', now()) - interval '4 hours', 'UTC', array[4, 5]);
select pg_temp.event('solo', 'usuals', date_trunc('day', now()) - interval '4 hours', 'UTC', array[1]);
select set_config('test.end', (select ends_at::text from public.events where id = pg_temp.t('camp')), true);
create function pg_temp.after(days numeric, plus interval default '0')
returns timestamptz
language sql
as $$ select current_setting('test.end')::timestamptz + make_interval(hours => (days * 24)::int) + plus $$;

insert into public.event_photos (id, event_id, user_id, width, height, uploaded_at)
values (gen_random_uuid(), pg_temp.t('camp'), pg_temp.person(2), 100, 100, now());

select is(public.event_chat_keep_days(pg_temp.t('usuals'), pg_temp.after(0)), 30, 'with Rounds+ a chat is kept 30 days');
select is(public.event_chat_keep_days(pg_temp.t('book'), pg_temp.after(0)), 7, 'a free group''s 7');
select is(public.event_chat_keep_days(null, pg_temp.after(0)), 7, 'and a one-off''s 7');

delete from public.notifications;
-- The chat's last day is the 30th after the event, so the call is on the
-- 27th: 26 whole days and 10 hours after it ended.
select is(public.post_photo_asks(pg_temp.after(26, interval '9 hours 59 minutes')), 0, 'the last call waits for 10 AM');
select is(public.post_photo_asks(pg_temp.after(26, interval '10 hours')), 1, 'three days before the last day it is posted');
select is(pg_temp.cards('camp'), 'photos_last_call', 'in the camp''s chat');
select is(
  (select (data ->> 'clears_at')::timestamptz from public.event_messages
    where event_id = pg_temp.t('camp') and kind = 'system'),
  pg_temp.after(30), 'saying when the chat clears');
select is((select count(*)::int from public.notifications), 0, 'and nobody is pushed for it');
select is(public.post_photo_asks(pg_temp.after(26, interval '10 hours 15 minutes')), 0, 'once');
select is(pg_temp.cards('solo') || ', ' || pg_temp.cards('club'), 'none, none',
  'not for one person, nor in a free group');

-- The clear. Book Club's goes at 7 days, with the camp's still there.
select is(pg_temp.left_in('club'), 1, 'Book Club''s chat has its message');
select is(public.clear_old_chats(pg_temp.after(7, interval '-1 second')), 0, 'before 7 days nothing goes');
select is(public.clear_old_chats(pg_temp.after(7)), 1, 'at 7 days the free chat goes');
select is(pg_temp.left_in('camp'), 2, 'and the Rounds+ one stays');
select is(public.clear_old_chats(pg_temp.after(30, interval '-1 second')), 0, 'a second before 30 days it is there');
select is(public.clear_old_chats(pg_temp.after(30)), 3, 'Done when: the chat clears on day 30, cards and all, and the solo one with it');
select is(pg_temp.left_in('camp'), 0, 'it is empty');
select is((select count(*)::int from public.event_photos where event_id = pg_temp.t('camp')), 1,
  'and the photos remain');


-- When the pass ends ---------------------------------------------------------------------------

-- Two chats of The Usuals: one event was over before the pass ended, a day
-- ago, and one after.
select pg_temp.event('before', 'usuals', date_trunc('day', now()) - interval '9 days', 'UTC', array[1, 2]);
select pg_temp.event('after', 'usuals', date_trunc('day', now()) - interval '4 hours', 'UTC', array[1, 2]);
select pg_temp.pass('usuals', interval '-3 days');
select is(
  pg_temp.run(2, format('select public.group_limits(%L) -> ''event_chat''', pg_temp.t('usuals')))::jsonb,
  jsonb_build_object('keep_days', 7, 'month', jsonb_build_object(
    'keep_days', 30, 'warn_days', 3, 'ended_by', now() - interval '3 days')),
  'lapsed: group_limits says which events keep the month');
select is(public.clear_old_chats(), 0, 'a chat past 7 days isn''t cleared the day the pass ends');
select is(public.clear_old_chats(pg_temp.after(7)), 1, 'the later event''s goes at 7 days');
select is(pg_temp.left_in('before'), 1, 'the earlier one keeps its month');
select is(public.post_photo_asks((select ends_at + interval '10 hours' from public.events where id = pg_temp.t('after'))),
  0, 'and a lapsed group isn''t asked for photos');

select * from finish();
rollback;
