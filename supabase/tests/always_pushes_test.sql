-- Notifications piece 1 (notify-1): what always gets through, the
-- database's half. send-push decides the always list itself (always.ts,
-- send_pending_always_test.ts); here notify_people must hand it the rows:
-- a one-off's mute no longer writes a mention, a change or a cancel
-- already pushed, and a mention that only breaks through a mute or switch
-- is held (written already pushed) for mention_breakthrough_minutes after
-- the same sender's last mention of the same person in the same chat.
--
-- The Usuals: Sam (owner), Jordan, Alex, Casey and Morgan.
--   Jordan has muted the group, and answered Going to Friendsgiving.
--   Casey has muted only Friendsgiving's chat.
--   Alex has Chat messages switched off in Settings.
--   Morgan has muted nothing, and blocked Alex.
-- Riley's one-off, Game night: Taylor is a guest who claimed her row and
--   answered Going. Both muted it. Riley is in no group with the others.
-- The clock: every mention is written at the test's now(); "later" is made
-- by moving a mention's created_at back, never by waiting.
-- Done when (notify-1): 1, 2, 3 and 4 (the rows send-push gets), 5 (the
-- one-off's change and cancel), 8 (a block still wins).
begin;
create extension if not exists pgtap with schema extensions;
select plan(27);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 5);

-- Test person n's id.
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

create function pg_temp.t(key text)
returns uuid
language sql
stable
as $$ select current_setting('test.' || key)::uuid $$;

set local role authenticated;
select pg_temp.act_as(1);
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.party', public.create_event(
    current_setting('test.usuals')::uuid, 'Friendsgiving',
    event_starts_at => '2030-11-28 16:00 America/Chicago', event_place_name => 'Sam''s',
    event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.brunch', public.create_event(
    current_setting('test.usuals')::uuid, 'Brunch',
    event_starts_at => '2030-12-07 10:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
end $$;
do $$
declare
  i integer;
begin
  foreach i in array array[2, 3, 5, 6] loop
    perform pg_temp.act_as(i);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;

select pg_temp.act_as(2);
do $$ begin perform public.set_group_muted(pg_temp.t('usuals'), true); end $$;
insert into public.rsvps (event_id, user_id, response) values (pg_temp.t('party'), auth.uid(), 'going');
select pg_temp.act_as(5);
do $$ begin perform public.set_chat_muted(pg_temp.t('party'), true); end $$;
select pg_temp.act_as(3);
do $$ begin perform public.set_notification_prefs(true, true, false, true, array['day']); end $$;
select pg_temp.act_as(6);
insert into public.blocks (blocker_id, blocked_id) values (auth.uid(), pg_temp.person(3));

select pg_temp.act_as(4);
do $$ begin
  perform set_config('test.game', public.create_event(null, 'Game night',
    event_starts_at => '2030-11-20 19:00 America/Chicago', event_place_name => 'Riley''s',
    event_time_zone => 'America/Chicago')::text, true);
end $$;
reset role;
insert into public.event_guests (event_id, name, user_id)
values (pg_temp.t('game'), 'Taylor', pg_temp.person(7));
insert into public.rsvps (event_id, user_id, response)
values (pg_temp.t('game'), pg_temp.person(7), 'going');
set local role authenticated;
select pg_temp.act_as(4);
do $$ begin perform public.set_event_muted(pg_temp.t('game'), true); end $$;
select pg_temp.act_as(7);
do $$ begin perform public.set_event_muted(pg_temp.t('game'), true); end $$;
reset role;

-- Posts as person n in an event's chat, mentioning [mentioned]; returns the message's id.
create function pg_temp.post(n integer, event_key text, words text, mentioned uuid[])
returns uuid
language plpgsql
as $$
declare
  id uuid;
begin
  perform pg_temp.act_as(n);
  set local role authenticated;
  id := (public.send_message(pg_temp.t(event_key), gen_random_uuid(), words, null, mentioned)).id;
  reset role;
  return id;
end;
$$;

-- Posts as person n in The Usuals' crew chat, mentioning [mentioned]; returns the message's id.
create function pg_temp.say(n integer, words text, mentioned uuid[])
returns uuid
language plpgsql
as $$
declare
  id uuid;
begin
  perform pg_temp.act_as(n);
  set local role authenticated;
  id := (public.send_group_message(pg_temp.t('usuals'), gen_random_uuid(), words, null, mentioned)).id;
  reset role;
  return id;
end;
$$;

-- Person n's chat_mention row for a message: 'push' when send-push gets it,
-- 'held' when it was written already pushed, null when none was written.
create function pg_temp.mention_of(n integer, message_id uuid)
returns text
language sql
as $$
  select case when n.pushed_at is null then 'push' else 'held' end
    from public.notifications n
   where n.user_id = pg_temp.person(mention_of.n)
     and n.kind = 'chat_mention'
     and n.data ->> 'message_id' = message_id::text
$$;

-- Moves person n's mentions from sender s back by [minutes], as if they were sent then.
create function pg_temp.age_mentions(n integer, s integer, minutes integer)
returns void
language sql
as $$
  update public.notifications
     set created_at = created_at - make_interval(mins => minutes)
   where user_id = pg_temp.person(n)
     and actor_id = pg_temp.person(s)
     and kind = 'chat_mention'
$$;

-- app_config ---------------------------------------------------------------------

select is(
  (select value from public.app_config where key = 'mention_breakthrough_minutes'),
  '10'::jsonb, 'the migration sets mention_breakthrough_minutes to 10');
set local role anon;
select is(
  (select count(*)::int from public.app_config where key = 'mention_breakthrough_minutes'),
  1, 'signed out: the limit is readable, as every app_config value is');
reset role;

-- Done when 1: a muted group ------------------------------------------------------

select is(pg_temp.mention_of(2, pg_temp.post(1, 'party', '@Jordan plates?', array[pg_temp.person(2)])),
  'push', 'Jordan muted the group: a mention in its event chat is still handed to send-push');
select is(pg_temp.mention_of(2, pg_temp.say(1, '@Jordan lake?', array[pg_temp.person(2)])),
  'push', 'and a mention in its crew chat');

-- Done when 4: the limit ------------------------------------------------------------

select is(pg_temp.mention_of(2, pg_temp.post(1, 'party', '@Jordan forks?', array[pg_temp.person(2)])),
  'held', 'Sam''s next mention of Jordan in the same chat inside 10 minutes is held');
select is(
  (select (data ->> 'message_count')::int from public.notifications
    where user_id = pg_temp.person(2) and kind = 'chat_message' and event_id = pg_temp.t('party')),
  2, 'the held message still counts in Jordan''s unread row for the chat');
select is(pg_temp.mention_of(2, pg_temp.say(1, '@Jordan towels?', array[pg_temp.person(2)])),
  'held', 'held in the crew chat too');
select is(pg_temp.mention_of(2, pg_temp.post(3, 'party', '@Jordan pie?', array[pg_temp.person(2)])),
  'push', 'per sender: Alex''s first mention of Jordan there is handed over');
select is(pg_temp.mention_of(2, pg_temp.post(1, 'brunch', '@Jordan eggs?', array[pg_temp.person(2)])),
  'push', 'per chat: Sam''s first mention of Jordan in Brunch''s chat is handed over');

select pg_temp.age_mentions(2, 1, 9);
select is(pg_temp.mention_of(2, pg_temp.post(1, 'party', '@Jordan chairs?', array[pg_temp.person(2)])),
  'held', 'nine minutes after Sam''s last mention, still held');
select pg_temp.age_mentions(2, 1, 9);
select is(pg_temp.mention_of(2, pg_temp.post(1, 'party', '@Jordan ice?', array[pg_temp.person(2)])),
  'held', 'counted from the last mention, held or not: steady pinging stays quiet');
select pg_temp.age_mentions(2, 1, 11);
select is(pg_temp.mention_of(2, pg_temp.post(1, 'party', '@Jordan napkins?', array[pg_temp.person(2)])),
  'push', 'more than 10 minutes after the last one, the next mention is handed over');

update public.app_config set value = '0' where key = 'mention_breakthrough_minutes';
select is(pg_temp.mention_of(2, pg_temp.post(1, 'party', '@Jordan cups?', array[pg_temp.person(2)])),
  'push', 'the limit is read from app_config: 0 minutes holds nothing');
update public.app_config set value = '10' where key = 'mention_breakthrough_minutes';

select is(pg_temp.mention_of(6, pg_temp.post(1, 'party', '@Morgan wine?', array[pg_temp.person(6)])),
  'push', 'Morgan muted nothing: a mention is handed over');
select is(pg_temp.mention_of(6, pg_temp.post(1, 'party', '@Morgan red?', array[pg_temp.person(6)])),
  'push', 'and so is the next one: someone who muted nothing gets every mention, as before');

-- Done when 3: a muted chat, Chat messages off ------------------------------------------

select is(pg_temp.mention_of(5, pg_temp.post(1, 'party', '@Casey salad?', array[pg_temp.person(5)])),
  'push', 'Casey muted only the chat: a mention reaches her');
select is(pg_temp.mention_of(5, pg_temp.post(1, 'party', '@Casey dressing?', array[pg_temp.person(5)])),
  'held', 'and the next one inside 10 minutes is held');
select is(pg_temp.mention_of(3, pg_temp.post(1, 'party', '@Alex rolls?', array[pg_temp.person(3)])),
  'push', 'Alex switched Chat messages off: a mention is handed to send-push');
select is(pg_temp.mention_of(3, pg_temp.post(1, 'party', '@Alex butter?', array[pg_temp.person(3)])),
  'held', 'and the next one inside 10 minutes is held');

-- Done when 8: a block still wins ---------------------------------------------------

select is(pg_temp.mention_of(6, pg_temp.post(3, 'party', '@Morgan hi', array[pg_temp.person(6)])),
  null, 'Morgan blocked Alex: Alex''s mention of her writes nothing');

-- Done when 2 and 5: a muted one-off -------------------------------------------------

select is(pg_temp.mention_of(7, pg_temp.post(4, 'game', '@Taylor dice?', array[pg_temp.person(7)])),
  'push', 'Taylor, a claimed guest, muted the one-off: a mention is no longer written already pushed');
select is(pg_temp.mention_of(4, pg_temp.post(7, 'game', '@Riley cards?', array[pg_temp.person(4)])),
  'push', 'Riley, its host, muted it: a mention of her is handed over too');
select is(pg_temp.mention_of(7, pg_temp.post(4, 'game', '@Taylor snacks?', array[pg_temp.person(7)])),
  'held', 'a one-off''s mute counts for the limit: the next mention inside 10 minutes is held');

select pg_temp.act_as(4);
set local role authenticated;
do $$ begin
  perform public.update_event(pg_temp.t('game'), 'Game night',
    event_starts_at => '2030-11-20 20:00 America/Chicago', event_place_name => 'Riley''s',
    event_time_zone => 'America/Chicago');
end $$;
reset role;
select results_eq(
  $$ select pushed_at is null from public.notifications
      where user_id = pg_temp.person(7) and kind = 'event_changed' and event_id = pg_temp.t('game') $$,
  $$ values (true) $$,
  'a new time on the muted one-off is handed to send-push, which reads Taylor''s answer');

select is(
  public.notify_people(array[pg_temp.person(7)], 'event_new', pg_temp.t('game'), pg_temp.person(4), '{}'::jsonb),
  1, 'any other kind about the one-off is still written');
select results_eq(
  $$ select pushed_at is not null from public.notifications
      where user_id = pg_temp.person(7) and kind = 'event_new' and event_id = pg_temp.t('game') $$,
  $$ values (true) $$,
  'Done when 7: and still written already pushed through her mute');

select pg_temp.act_as(4);
set local role authenticated;
do $$ begin perform public.cancel_event(pg_temp.t('game')); end $$;
reset role;
select results_eq(
  $$ select pushed_at is null from public.notifications
      where user_id = pg_temp.person(7) and kind = 'event_cancelled' and event_id = pg_temp.t('game') $$,
  $$ values (true) $$,
  'a cancel of the muted one-off is handed to send-push too');

select * from finish();
rollback;
