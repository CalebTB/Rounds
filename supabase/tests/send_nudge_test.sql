-- send_nudge: the host's Nudge on the guest list (rsvp) and on Secret
-- Santa's host setup (santa).
--
-- The Usuals: Sam (owner, host of Game night and the Holiday swap), Jordan,
-- Alex, Riley, Casey and Morgan. Morgan leaves. Elsewhere: Taylor, alone.
-- Jordan replies to Game night; nobody else does.
-- The 24-hour rule is tested by moving the first nudge's sent_at back, as
-- the database's owner, rather than waiting a day.
-- Done when:
--   "A second nudge to the same person inside 24 hours is refused by the
--   server."
--   "Someone who has left the group gets nothing." (nudges)
begin;
create extension if not exists pgtap with schema extensions;
select plan(38);

select setseed(0.5);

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
do $$ begin perform public.start_group('Elsewhere'); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.game', public.create_event(
    current_setting('test.usuals')::uuid, 'Game night',
    event_starts_at => '2030-01-15 20:00 America/Chicago',
    event_time_zone => 'America/Chicago')::text, true);
  perform set_config('test.swap', public.create_event(
    current_setting('test.usuals')::uuid, 'Holiday swap',
    event_starts_on => '2030-12-19', event_time_zone => 'America/Chicago',
    secret_santa_on => true)::text, true);
  perform set_config('test.gone', public.create_event(
    current_setting('test.usuals')::uuid, 'Last weekend',
    event_starts_on => current_date - 7, event_time_zone => 'UTC')::text, true);
  perform set_config('test.off', public.create_event(
    current_setting('test.usuals')::uuid, 'Called off',
    event_starts_on => '2030-03-01', event_time_zone => 'UTC')::text, true);
  perform public.cancel_event(current_setting('test.off')::uuid);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.rileys', public.create_event(
    current_setting('test.usuals')::uuid, 'Riley''s brunch',
    event_starts_on => '2030-04-01', event_time_zone => 'UTC')::text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
insert into public.rsvps (event_id, user_id, response)
values (current_setting('test.game')::uuid, auth.uid(), 'going');
reset role;

update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';
delete from public.notifications;

-- The guest list's Nudge ---------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select lives_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000003', 'rsvp') $$,
  'the host nudges Alex, who hasn''t replied'
);
select results_eq(
  $$ select from_user, to_user, kind, event_id from public.nudges $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, '00000000-0000-4000-8000-000000000003'::uuid,
             'rsvp'::text, current_setting('test.game')::uuid) $$,
  'the nudge is written, and the host reads it back for Nudged'
);
reset role;
select results_eq(
  $$ select user_id, kind, actor_id, data from public.notifications $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid, 'rsvp_nudge'::text,
             '00000000-0000-4000-8000-000000000001'::uuid,
             '{"title": "Game night", "starts_at": "2030-01-16T02:00:00Z",
               "time_zone": "America/Chicago", "actor_name": "Sam"}'::jsonb) $$,
  'Alex is told: an rsvp_nudge from Sam about Game night'
);
set local role authenticated;

select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000003', 'rsvp') $$,
  'RD016', 'nudge_too_soon',
  'Done when: a second nudge to the same person inside 24 hours is refused by the server'
);

reset role;
update public.nudges set sent_at = now() - interval '23 hours 59 minutes';
set local role authenticated;
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000003', 'rsvp') $$,
  'RD016', 'nudge_too_soon',
  'still refused a minute short of 24 hours'
);

reset role;
update public.nudges set sent_at = now() - interval '24 hours 1 minute';
set local role authenticated;
select lives_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000003', 'rsvp') $$,
  'allowed again once 24 hours have passed'
);
select is((select count(*)::int from public.nudges), 2,
  'two nudges, a day apart');

select lives_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000004', 'rsvp') $$,
  'the 24 hours are per person: Riley can be nudged about the same event'
);
select lives_ok(
  $$ select public.send_nudge(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000003', 'rsvp') $$,
  'and per event: Alex can be nudged about the swap'
);
select lives_ok(
  $$ select public.send_nudge(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000003', 'santa') $$,
  'and per kind: Alex can be nudged to answer Secret Santa too'
);
select throws_ok(
  $$ select public.send_nudge(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000003', 'santa') $$,
  'RD016', 'nudge_too_soon',
  'but not to answer Secret Santa twice in a day'
);
reset role;
select results_eq(
  $$ select kind, data ->> 'title' from public.notifications
      where user_id = '00000000-0000-4000-8000-000000000003' order by kind, data ->> 'title' $$,
  $$ values ('rsvp_nudge'::text, 'Game night'::text), ('rsvp_nudge', 'Game night'),
            ('rsvp_nudge', 'Holiday swap'), ('santa_nudge', 'Holiday swap') $$,
  'Alex was told once for each nudge that went through'
);
set local role authenticated;

-- Nothing to nudge ---------------------------------------------------------------------

select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000002', 'rsvp') $$,
  'RD017', 'nothing_to_nudge', 'Jordan has replied, so there is nothing to nudge');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000001', 'rsvp') $$,
  'RD017', 'nothing_to_nudge', 'the host can''t nudge themselves');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000006', 'rsvp') $$,
  'RD017', 'nothing_to_nudge', 'Morgan has left the group, so can''t be nudged');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000007', 'rsvp') $$,
  'RD017', 'nothing_to_nudge', 'Taylor isn''t in the group');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-0000000000ff', 'rsvp') $$,
  'RD017', 'nothing_to_nudge', 'nobody with that id');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid, null, 'rsvp') $$,
  'RD017', 'nothing_to_nudge', 'nobody at all');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.gone')::uuid,
       '00000000-0000-4000-8000-000000000005', 'rsvp') $$,
  'RD017', 'nothing_to_nudge', 'an event that has ended has nothing to nudge about');

-- Refused for the event --------------------------------------------------------------------

select throws_ok(
  $$ select public.send_nudge(current_setting('test.off')::uuid,
       '00000000-0000-4000-8000-000000000005', 'rsvp') $$,
  'RD015', 'event_cancelled', 'a cancelled event can''t be nudged about');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'santa') $$,
  'RD012', 'secret_santa_off', 'a Secret Santa nudge needs Secret Santa on');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'poll') $$,
  'RD017', 'nothing_to_nudge', 'a poll nudge (Sprint 7) needs a poll: Game night has its day');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'balance') $$,
  '23514', 'nudge_kind must be rsvp, santa or poll', 'balance nudges come with their sprint');
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', null) $$,
  '23514', 'nudge_kind must be rsvp, santa or poll', 'a nudge needs a kind');
select throws_ok(
  $$ select public.send_nudge('00000000-0000-4000-8000-0000000000ee',
       '00000000-0000-4000-8000-000000000005', 'rsvp') $$,
  'RD007', 'event_not_found', 'no such event');

-- Not the host -------------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'rsvp') $$,
  'RD007', 'event_not_found', 'a member who isn''t the host can''t nudge');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'rsvp') $$,
  'RD007', 'event_not_found', 'someone in another group can''t nudge, and learns nothing');

reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000004';
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.send_nudge(current_setting('test.rileys')::uuid,
       '00000000-0000-4000-8000-000000000005', 'rsvp') $$,
  'RD007', 'event_not_found', 'a host who has left the group can''t nudge');

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.send_nudge(current_setting('test.game')::uuid,
       '00000000-0000-4000-8000-000000000005', 'rsvp') $$,
  'RD001', 'not_signed_in', 'no signed-in caller');

-- Secret Santa's answers and the draw ---------------------------------------------------------

-- Sam, Jordan and Alex say "I'm in".
do $$
declare
  i integer;
begin
  foreach i in array array[1, 2, 3] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    insert into public.ss_participants (event_id, user_id, joined)
    values (current_setting('test.swap')::uuid, auth.uid(), true);
  end loop;
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.send_nudge(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000002', 'santa') $$,
  'RD017', 'nothing_to_nudge', 'Jordan has answered Secret Santa');
select lives_ok(
  $$ select public.send_nudge(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000002', 'rsvp') $$,
  'but hasn''t replied to the swap itself, so the rsvp nudge goes');
select lives_ok(
  $$ select public.send_nudge(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000005', 'santa') $$,
  'Casey hasn''t answered Secret Santa');

do $$ begin perform public.draw_secret_santa(current_setting('test.swap')::uuid); end $$;
reset role;
update public.nudges set sent_at = now() - interval '2 days';
set local role authenticated;

select throws_ok(
  $$ select public.send_nudge(current_setting('test.swap')::uuid,
       '00000000-0000-4000-8000-000000000005', 'santa') $$,
  'RD009', 'already_drawn', 'after the draw there is no Secret Santa to answer');
reset role;

-- What the refusals left ------------------------------------------------------------------------

select is((select count(*)::int from public.nudges), 7,
  'only the nudges that went through are written');
select is(
  (select count(*)::int from public.notifications
    where kind in ('rsvp_nudge', 'santa_nudge')),
  7,
  'and each told its person once'
);
select is(
  (select count(*)::int from public.notifications
    where user_id = '00000000-0000-4000-8000-000000000006'),
  0,
  'Done when: Morgan, who left, got nothing'
);
select is(
  (select count(*)::int from public.notifications
    where kind in ('rsvp_nudge', 'santa_nudge') and user_id = actor_id),
  0,
  'nobody is told of their own nudge'
);
select is(
  (select array_agg(distinct kind order by kind) from public.notifications
    where user_id = '00000000-0000-4000-8000-000000000005'),
  array['santa_nudge'],
  'Casey, nudged but never in, heard the santa nudge, and not that names were drawn'
);

select * from finish();
rollback;
