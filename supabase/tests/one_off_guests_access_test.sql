-- One-off events and guests (Sprint 17): who reaches a one-off and a group
-- event with guests, read as each of the seven test people and signed out; a
-- claimed guest reads that event and nothing else of the group; the guest
-- token is never readable; the link is the host's; Secret Santa on a one-off
-- stays secret from everyone but each giver; mute, leave, removal, claim and
-- Make it a round; and the policies' once-per-query form (review P-04).
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner), Jordan, Alex.   Book Club: Riley (owner), Taylor.
--   Casey and Morgan are in no group.
-- Events:
--   Game night    Sam's one-off, Nov 20 2030, bring list and Secret Santa on.
--                 Web guests Taylor, Riley and Pat answer; Taylor and Riley
--                 claim their rows from the app
--   Usuals BBQ    The Usuals plus guests, Jul 4 2030. Riley answers on the web
--                 and claims
--   Trivia        The Usuals only, Nov 25 2030, with a cost Sam and Jordan share
--   Past party    Sam's one-off, Jun 1 2020. Taylor (claimed) and Lee (web)
--   Old dinner    Sam's one-off, May 1 2020, nobody else
begin;
create extension if not exists pgtap with schema extensions;
select plan(91);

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

create function pg_temp.t(key text)
returns uuid
language sql
stable
as $$ select current_setting('test.' || key)::uuid $$;

create function pg_temp.s(key text)
returns text
language sql
stable
as $$ select current_setting('test.' || key) $$;

-- How many rows of a table about one event person n reads.
create function pg_temp.seen(n integer, tbl text, col text, ev uuid)
returns integer
language plpgsql
as $$
declare
  c integer;
begin
  perform pg_temp.act_as(n);
  execute format('select count(*)::int from public.%I where %I = $1', tbl, col) into c using ev;
  return c;
end;
$$;

-- The same, signed out: -1 when the table is closed to anon altogether.
create function pg_temp.anon_seen(tbl text, col text, ev uuid)
returns integer
language plpgsql
as $$
declare
  c integer;
begin
  perform set_config('request.jwt.claims', '{"role": "anon"}', true);
  execute format('select count(*)::int from public.%I where %I = $1', tbl, col) into c using ev;
  return c;
exception when insufficient_privilege then
  return -1;
end;
$$;

-- Each person's view of Game night's draw: rows that aren't their own as
-- giver, and rows that are.
create function pg_temp.assignments_seen(n integer, out others integer, out own integer)
language plpgsql
as $$
begin
  perform pg_temp.act_as(n);
  select count(*) filter (where a.giver <> pg_temp.p(n)),
         count(*) filter (where a.giver = pg_temp.p(n))
    into others, own
    from public.ss_assignments a
   where a.event_id = pg_temp.t('game');
end;
$$;

grant execute on all functions in schema pg_temp to anon, authenticated, service_role;

-- Setup ------------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  (pg_temp.p(1), 'Sam', 3, 14),
  (pg_temp.p(2), 'Jordan', 7, 2),
  (pg_temp.p(3), 'Alex', 11, 30),
  (pg_temp.p(4), 'Riley', 1, 9),
  (pg_temp.p(5), 'Casey', 2, 28),
  (pg_temp.p(6), 'Morgan', 12, 25),
  (pg_temp.p(7), 'Taylor', 6, 1);

set local role authenticated;

do $$
begin
  perform pg_temp.act_as(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code', (select g.code from public.group_invite(pg_temp.t('usuals')) g), true);
  perform pg_temp.act_as(2);
  perform public.join_group(pg_temp.s('code'));
  perform pg_temp.act_as(3);
  perform public.join_group(pg_temp.s('code'));

  perform pg_temp.act_as(4);
  perform set_config('test.book', public.start_group('Book Club')::text, true);
  perform set_config('test.code', (select g.code from public.group_invite(pg_temp.t('book')) g), true);
  perform pg_temp.act_as(7);
  perform public.join_group(pg_temp.s('code'));

  perform pg_temp.act_as(1);
  perform set_config('test.game', public.create_event(null, 'Game night',
    event_starts_at => '2030-11-20 19:00-06', bring_list_on => true,
    secret_santa_on => true)::text, true);
  perform set_config('test.game_link', public.event_link(pg_temp.t('game')), true);
  perform set_config('test.bbq', public.create_event(pg_temp.t('usuals'), 'Usuals BBQ',
    event_starts_on => '2030-07-04', event_guests_on => true)::text, true);
  perform set_config('test.bbq_link', public.event_link(pg_temp.t('bbq')), true);
  perform set_config('test.trivia', public.create_event(pg_temp.t('usuals'), 'Trivia',
    event_starts_on => '2030-11-25')::text, true);
  perform set_config('test.past', public.create_event(null, 'Past party',
    event_starts_on => '2020-06-01')::text, true);
  perform set_config('test.past_link', public.event_link(pg_temp.t('past')), true);
  perform set_config('test.old', public.create_event(null, 'Old dinner',
    event_starts_on => '2020-05-01')::text, true);
  perform set_config('test.chips', (public.add_slot(pg_temp.t('game'), 'Chips')).id::text, true);
end
$$;

reset role;
set local role service_role;

do $$
begin
  perform set_config('test.taylor_tok', public.guest_answer(pg_temp.s('game_link'), null,
    'Taylor', 'going', 1, '198.51.100.7') ->> 'token', true);
  perform set_config('test.riley_tok', public.guest_answer(pg_temp.s('game_link'), null,
    'Riley', 'maybe', 0, '198.51.100.8') ->> 'token', true);
  perform set_config('test.pat', public.guest_answer(pg_temp.s('game_link'), null,
    'Pat', 'going', 2, '198.51.100.9') ->> 'guest_id', true);
  perform set_config('test.riley_bbq_tok', public.guest_answer(pg_temp.s('bbq_link'), null,
    'Riley', 'going', 0, '198.51.100.8') ->> 'token', true);
end
$$;

reset role;
-- Past party is over, so the web refuses new answers on it (tested below).
-- Its guests are written as they would have been before it ended: Taylor
-- and Lee answered on May 30 2020. Morgan's row says now, an answer given
-- after the end (as the web did before the audit's fix), to prove
-- make_round leaves it out.
insert into public.event_guests (event_id, name, answer, plus_ones, token_hash, link_id,
                                 created_at, updated_at)
select pg_temp.t('past'), v.name, 'going', 0, sha256(convert_to(v.tok, 'UTF8')), l.id, v.at, v.at
  from (values ('Taylor', 'taylor-past-token', timestamptz '2020-05-30 12:00Z'),
               ('Lee', 'lee-past-token', timestamptz '2020-05-30 12:00Z'),
               ('Morgan', 'morgan-past-token', now())) v(name, tok, at)
  join public.event_links l on l.event_id = pg_temp.t('past') and l.ended_at is null;
update public.profiles set venmo = 'sam-venmo' where id = pg_temp.p(1);
set local role authenticated;

do $$
begin
  perform pg_temp.act_as(7);
  perform set_config('test.claimed',
    public.claim_guest(pg_temp.s('game_link'), pg_temp.s('taylor_tok'))::text, true);
  perform public.claim_guest(pg_temp.s('past_link'), 'taylor-past-token');
  perform pg_temp.act_as(6);
  perform public.claim_guest(pg_temp.s('past_link'), 'morgan-past-token');
  perform pg_temp.act_as(4);
  perform public.claim_guest(pg_temp.s('game_link'), pg_temp.s('riley_tok'));
  perform public.claim_guest(pg_temp.s('bbq_link'), pg_temp.s('riley_bbq_tok'));

  perform pg_temp.act_as(7);
  perform public.claim_slot(pg_temp.t('chips'));

  perform pg_temp.act_as(1);
  perform public.add_expense(gen_random_uuid(), pg_temp.t('trivia'), 3000, 'Pizza',
    array[pg_temp.p(1), pg_temp.p(2)]);
  perform public.add_expense(gen_random_uuid(), pg_temp.t('game'), 4000, 'Snacks',
    array[pg_temp.p(1), pg_temp.p(7)]);
  perform public.send_message(pg_temp.t('game'), gen_random_uuid(), 'Bring dice');
end
$$;

-- Claim moves the answer -----------------------------------------------------------------

select is(pg_temp.s('claimed')::uuid, pg_temp.t('game'), 'claim_guest returns the event''s id');

reset role;
select results_eq(
  $$ select g.user_id, g.answer, g.plus_ones, g.token_hash is null
       from public.event_guests g
      where g.event_id = pg_temp.t('game') and g.name = 'Taylor' $$,
  $$ values (pg_temp.p(7), null::text, 0, true) $$,
  'a claimed row keeps the account, and loses its answer and its token'
);
select results_eq(
  $$ select r.response, r.plus_ones from public.rsvps r
      where r.event_id = pg_temp.t('game') and r.user_id = pg_temp.p(7) $$,
  $$ values ('going'::text, 1) $$,
  'the web answer and plus-ones moved into rsvps'
);
set local role authenticated;
select pg_temp.act_as(7);
select is(public.claim_guest(pg_temp.s('game_link'), pg_temp.s('taylor_tok')), pg_temp.t('game'),
  'sending the claim again returns the event and changes nothing');
select throws_ok(
  $$ select public.claim_guest(pg_temp.s('bbq_link'), pg_temp.s('taylor_tok')) $$,
  'RD055', 'guest_not_found', 'a token claims nothing on another event''s link');
select throws_ok(
  $$ select public.claim_guest('ZZZZZZZZ', pg_temp.s('taylor_tok')) $$,
  'RD055', 'guest_not_found', 'an unknown code: the same guest_not_found as a wrong token');
reset role;
select results_eq(
  $$ select r.response, r.updated_at from public.rsvps r
      where r.event_id = pg_temp.t('past') and r.user_id = pg_temp.p(7) $$,
  $$ values ('going'::text, timestamptz '2020-05-30 12:00Z') $$,
  'a claimed answer keeps the time the guest gave it, not the time of the claim'
);
set local role service_role;
select is(public.guest_answer(pg_temp.s('past_link'), null, 'Kai', 'going', 0, '198.51.100.12'),
  '{"status": "over"}'::jsonb, 'nobody answers on the web once the event has ended: status over');
reset role;
set local role authenticated;
select pg_temp.act_as(7);

-- Who reaches each event, as all seven and signed out ---------------------------------------

select results_eq(
  $$ select n, pg_temp.seen(n, 'events', 'id', pg_temp.t('game')) from generate_series(1, 7) n $$,
  $$ values (1, 1), (2, 0), (3, 0), (4, 1), (5, 0), (6, 0), (7, 1) $$,
  'Game night (a one-off): only Sam, its host, and Riley and Taylor, who claimed their rows'
);
select results_eq(
  $$ select n, pg_temp.seen(n, 'events', 'id', pg_temp.t('bbq')) from generate_series(1, 7) n $$,
  $$ values (1, 1), (2, 1), (3, 1), (4, 1), (5, 0), (6, 0), (7, 0) $$,
  'Usuals BBQ (the group plus guests): The Usuals and Riley, its claimed guest'
);
select results_eq(
  $$ select n, pg_temp.seen(n, 'events', 'id', pg_temp.t('trivia')) from generate_series(1, 7) n $$,
  $$ values (1, 1), (2, 1), (3, 1), (4, 0), (5, 0), (6, 0), (7, 0) $$,
  'Trivia (the group only): The Usuals, and no guest'
);
select results_eq(
  $$ select n, pg_temp.seen(n, 'rsvps', 'event_id', pg_temp.t('game')),
            pg_temp.seen(n, 'slots', 'event_id', pg_temp.t('game')),
            pg_temp.seen(n, 'event_guests', 'event_id', pg_temp.t('game')),
            pg_temp.seen(n, 'event_messages', 'event_id', pg_temp.t('game')),
            pg_temp.seen(n, 'expenses', 'event_id', pg_temp.t('game')),
            pg_temp.seen(n, 'secret_santa', 'event_id', pg_temp.t('game'))
       from generate_series(1, 7) n $$,
  $$ values (1, 3, 1, 3, 1, 1, 1), (2, 0, 0, 0, 0, 0, 0), (3, 0, 0, 0, 0, 0, 0),
            (4, 3, 1, 3, 1, 1, 1), (5, 0, 0, 0, 0, 0, 0), (6, 0, 0, 0, 0, 0, 0),
            (7, 3, 1, 3, 1, 1, 1) $$,
  'Game night''s replies (Sam''s Going as host, Taylor''s and Riley''s), bring list, guests, chat, costs and Secret Santa: the same three only'
);
select results_eq(
  $$ select n, pg_temp.seen(n, 'event_links', 'event_id', pg_temp.t('game')),
            pg_temp.seen(n, 'event_links', 'event_id', pg_temp.t('bbq'))
       from generate_series(1, 7) n $$,
  $$ values (1, 1, 1), (2, 0, 0), (3, 0, 0), (4, 0, 0), (5, 0, 0), (6, 0, 0), (7, 0, 0) $$,
  'event_links: the host reads the link; no member or guest does'
);
select ok(
  pg_temp.anon_seen('events', 'id', pg_temp.t('game')) <= 0
  and pg_temp.anon_seen('event_guests', 'event_id', pg_temp.t('game')) <= 0
  and pg_temp.anon_seen('event_links', 'event_id', pg_temp.t('game')) <= 0
  and pg_temp.anon_seen('rsvps', 'event_id', pg_temp.t('game')) <= 0
  and pg_temp.anon_seen('slots', 'event_id', pg_temp.t('game')) <= 0,
  'signed out: nothing of Game night, its guests, link, replies or bring list'
);

-- can_see_event and my_event_ids agree for everyone ----------------------------------------

reset role;
do $$
declare
  n integer;
begin
  for n in 1 .. 7 loop
    perform pg_temp.act_as(n);
    if (select coalesce(array_agg(e.id order by e.id), '{}') from public.events e
         where public.can_see_event(e.id))
       is distinct from
       (select coalesce(array_agg(x order by x), '{}') from unnest(public.my_event_ids()) x)
    then
      raise exception 'my_event_ids and can_see_event differ for person %', n;
    end if;
  end loop;
end
$$;
select pass('my_event_ids and can_see_event agree, person by person');
select is(
  (select cardinality(public.my_event_ids())
     from (select set_config('request.jwt.claims', '{"role": "anon"}', true)) x),
  0,
  'signed out: my_event_ids is empty'
);

-- A guest reads that event and nothing else of the group -----------------------------------------

set local role authenticated;
select pg_temp.act_as(4);
select is(
  (select count(*)::int from public.events e where e.group_id = pg_temp.t('usuals')),
  1,
  'Riley, a guest on Usuals BBQ, reads that one of The Usuals'' events and no other'
);
select is(
  (select count(*)::int from public.memberships m where m.group_id = pg_temp.t('usuals')),
  0, 'Riley reads no member list of The Usuals');
select is(
  (select count(*)::int from public.groups g where g.id = pg_temp.t('usuals')),
  0, 'Riley reads no row of The Usuals itself');
select is(
  (select count(*)::int from public.profiles p where p.id in (pg_temp.p(1), pg_temp.p(2), pg_temp.p(3))),
  0, 'Riley reads no Usual''s profile, so no birthday');
select throws_ok(
  $$ select * from public.money_balances(pg_temp.t('usuals')) $$,
  'RD006', 'not_a_member', 'Riley reads no balance of The Usuals');
select is(
  (select count(*)::int from public.expenses x where x.event_id = pg_temp.t('trivia')),
  0, 'Riley reads no cost on another Usuals event');

select pg_temp.act_as(7);
select is(
  (select count(*)::int from public.events e where e.group_id = pg_temp.t('usuals')),
  0, 'Taylor, a guest on Sam''s one-off, reads none of The Usuals'' events');
select is(
  (select count(*)::int from public.profiles p where p.id = pg_temp.p(1)),
  0, 'Taylor reads no profile of Sam''s, the host, so no birthday');
select throws_ok(
  $$ select * from public.balance_items(pg_temp.p(1), pg_temp.t('usuals')) $$,
  'RD006', 'not_a_member', 'Taylor reads no balance item of The Usuals');
select is(
  (select count(*)::int from public.money_balances()),
  0, 'Taylor''s share on the one-off is in no group balance');
select is(
  (select count(*)::int from public.expense_shares s
     join public.expenses x on x.id = s.expense_id
    where x.event_id = pg_temp.t('game')),
  2, 'Taylor reads the shares of the one-off''s cost');
select results_eq(
  $$ select kind, display_name, answer, plus_ones, answered_by_link, is_host
       from public.event_people(pg_temp.t('game')) $$,
  $$ values ('member'::text, 'Sam'::text, 'going'::text, 0, false, true),
            ('guest', 'Pat', 'going', 2, true, false),
            ('guest', 'Riley', 'maybe', 0, false, false),
            ('guest', 'Taylor', 'going', 1, false, false) $$,
  'event_people: the host, Going on his own one-off, then the guests, web and claimed, with their answers'
);
select is(
  (select venmo from public.event_people(pg_temp.t('game')) where is_host),
  'sam-venmo', 'on a one-off, a claimed guest reads the host''s pay link');
select pg_temp.act_as(4);
select results_eq(
  $$ select count(*)::int, count(venmo)::int from public.event_people(pg_temp.t('bbq')) $$,
  $$ values (2, 0) $$,
  'on a group event, a guest reads its people but no member''s pay link'
);
select pg_temp.act_as(2);
select is(
  (select venmo from public.event_people(pg_temp.t('bbq')) where is_host),
  'sam-venmo', 'a member of the group still reads them');
select pg_temp.act_as(7);
select is(
  (select count(*)::int from unnest((select proargnames from pg_proc
      where oid = 'public.event_people(uuid)'::regprocedure)) a where a like '%birth%'),
  0, 'event_people returns no birthday');
select throws_ok(
  $$ select * from public.event_people(pg_temp.t('trivia')) $$,
  'RD007', 'event_not_found', 'event_people of an event Taylor doesn''t reach: event_not_found');
select results_eq(
  $$ select title, is_host from public.my_one_offs() $$,
  $$ values ('Game night'::text, false), ('Past party', false) $$,
  'Taylor''s selector: the two one-offs they claimed a row on'
);
select pg_temp.act_as(4);
select results_eq(
  $$ select title, is_host from public.my_one_offs() $$,
  $$ values ('Game night'::text, false), ('Usuals BBQ', false) $$,
  'Riley''s selector: the one-off, and the group event they are a guest on'
);
select pg_temp.act_as(1);
select results_eq(
  $$ select title, is_host from public.my_one_offs() $$,
  $$ values ('Game night'::text, true), ('Old dinner', true), ('Past party', true) $$,
  'Sam''s selector: the one-offs they host'
);
select pg_temp.act_as(2);
select is((select count(*)::int from public.my_one_offs()), 0, 'Jordan has no one-offs');

-- host_name and invited_at (20261209161226_one_off_reads) ------------------------------------
select pg_temp.act_as(7);
select results_eq(
  $$ select title, is_host, host_name from public.my_one_offs() $$,
  $$ values ('Game night'::text, false, 'Sam'::text), ('Past party', false, 'Sam') $$,
  'my_one_offs as a guest: host_name is the host''s display name'
);
select set_eq(
  $$ select guest_id, invited_at from public.event_people(pg_temp.t('game')) where kind = 'guest' $$,
  $$ select g.id, g.created_at from public.event_guests g
      where g.event_id = pg_temp.t('game') and g.left_at is null $$,
  'event_people: each guest''s invited_at is their guest row''s created_at'
);
select is(
  (select count(*)::int from public.event_people(pg_temp.t('game'))
    where is_host and invited_at is null),
  1, 'event_people: the host has no invited_at');
select pg_temp.act_as(1);
select results_eq(
  $$ select title, is_host, host_name from public.my_one_offs() $$,
  $$ values ('Game night'::text, true, 'Sam'::text), ('Old dinner', true, 'Sam'),
            ('Past party', true, 'Sam') $$,
  'my_one_offs as the host: host_name is their own display name'
);
select pg_temp.act_as(2);
insert into public.rsvps (event_id, user_id, response) values (pg_temp.t('trivia'), pg_temp.p(2), 'going');
select results_eq(
  $$ select kind, display_name, is_host, invited_at from public.event_people(pg_temp.t('trivia')) $$,
  $$ values ('member'::text, 'Sam'::text, true, null::timestamptz),
            ('member', 'Jordan', false, null) $$,
  'event_people: a member who answered, like the host, has no invited_at'
);

-- The guest token is never readable ---------------------------------------------------------

select ok(
  not has_column_privilege('authenticated', 'public.event_guests', 'token_hash', 'select')
  and not has_column_privilege('anon', 'public.event_guests', 'token_hash', 'select')
  and not has_column_privilege('service_role', 'public.event_guests', 'token_hash', 'select'),
  'token_hash is granted to nobody: not signed in, not signed out, not the service role'
);
select pg_temp.act_as(1);
select throws_ok(
  $$ select token_hash from public.event_guests $$,
  '42501', null, 'the host can''t read a guest''s token either');
select ok(
  not has_table_privilege('authenticated', 'public.event_guests', 'insert')
  and not has_table_privilege('authenticated', 'public.event_guests', 'update')
  and not has_table_privilege('authenticated', 'public.event_guests', 'delete')
  and not has_table_privilege('authenticated', 'public.event_links', 'insert')
  and not has_table_privilege('authenticated', 'public.event_links', 'update')
  and not has_table_privilege('authenticated', 'public.event_links', 'delete'),
  'guests and links are written only by server functions'
);
select ok(
  (select relrowsecurity from pg_class where oid = 'public.event_guests'::regclass)
  and (select relrowsecurity from pg_class where oid = 'public.event_links'::regclass),
  'row-level security is on for event_guests and event_links'
);

-- Secret Santa on a one-off: nobody but the giver, as all seven ----------------------------------

select pg_temp.act_as(1);
insert into public.ss_participants (event_id, user_id, joined) values (pg_temp.t('game'), pg_temp.p(1), true);
select pg_temp.act_as(4);
insert into public.ss_participants (event_id, user_id, joined) values (pg_temp.t('game'), pg_temp.p(4), true);
select pg_temp.act_as(7);
insert into public.ss_participants (event_id, user_id, joined) values (pg_temp.t('game'), pg_temp.p(7), true);
select pg_temp.act_as(2);
select throws_ok(
  $$ insert into public.ss_participants (event_id, user_id, joined)
     values (pg_temp.t('game'), pg_temp.p(2), true) $$,
  '42501', null, 'Jordan, who doesn''t reach the one-off, can''t join its Secret Santa');
select pg_temp.act_as(1);
select lives_ok($$ select public.draw_secret_santa(pg_temp.t('game')) $$,
  'the host draws names among the host and the claimed guests');
select results_eq(
  $$ select n, (pg_temp.assignments_seen(n)).others, (pg_temp.assignments_seen(n)).own
       from generate_series(1, 7) n $$,
  $$ values (1, 0, 1), (2, 0, 0), (3, 0, 0), (4, 0, 1), (5, 0, 0), (6, 0, 0), (7, 0, 1) $$,
  'each giver reads only their own match; the host reads no one else''s; nobody else reads any'
);
reset role;
select is((select count(*)::int from public.ss_assignments where event_id = pg_temp.t('game')), 3,
  'three matches were drawn');
set local role authenticated;

-- Costs on a one-off ----------------------------------------------------------------------

select pg_temp.act_as(1);
select throws_ok(
  $$ select public.add_expense(gen_random_uuid(), pg_temp.t('game'), 900, 'Cards',
       array[pg_temp.p(1), pg_temp.p(2)]) $$,
  'RD023', 'member_not_found', 'a cost on a one-off is split only with people on it');

-- Mute ---------------------------------------------------------------------------------------

reset role;
select results_eq(
  $$ select n.group_id, n.pushed_at is null, n.data ->> 'actor_name'
       from public.notifications n
      where n.user_id = pg_temp.p(1) and n.kind = 'guest_answered'
        and n.event_id = pg_temp.t('game')
      order by n.created_at, n.data ->> 'actor_name' $$,
  $$ values (null::uuid, true, 'Pat'::text), (null, true, 'Riley'), (null, true, 'Taylor') $$,
  'each guest''s answer told Sam, in a row with no group'
);
select results_eq(
  $$ select n.user_id, jsonb_array_length(n.data -> 'pending'), n.group_id
       from public.notifications n
      where n.kind = 'chat_message' and n.event_id = pg_temp.t('game')
      order by n.user_id $$,
  $$ values (pg_temp.p(4), 1, null::uuid), (pg_temp.p(7), 1, null) $$,
  'a chat line on the one-off reaches its claimed guests, with no group'
);
set local role authenticated;
select pg_temp.act_as(1);
select lives_ok($$ select public.set_event_muted(pg_temp.t('game'), true) $$, 'the host mutes the one-off');
select pg_temp.act_as(7);
select lives_ok($$ select public.set_event_muted(pg_temp.t('game'), true) $$, 'a claimed guest mutes it');
select pg_temp.act_as(2);
select throws_ok($$ select public.set_event_muted(pg_temp.t('bbq'), true) $$,
  'RD058', 'not_a_guest', 'a member mutes a group event through its group, not here');
select throws_ok($$ select public.set_event_muted(pg_temp.t('game'), true) $$,
  'RD007', 'event_not_found', 'Jordan can''t mute an event they don''t reach');
reset role;
select results_eq(
  $$ select (select host_muted from public.events where id = pg_temp.t('game')),
            (select muted from public.event_guests where event_id = pg_temp.t('game') and user_id = pg_temp.p(7)) $$,
  $$ values (true, true) $$,
  'host_muted and the guest row''s muted are set'
);
set local role service_role;
select is(public.guest_answer(pg_temp.s('game_link'), null, 'Kim', 'maybe', 0, '198.51.100.11') ->> 'status',
  'saved', 'a new web guest answers while the host has it muted');
reset role;
select results_eq(
  $$ select n.pushed_at is not null from public.notifications n
      where n.user_id = pg_temp.p(1) and n.kind = 'guest_answered' and n.data ->> 'actor_name' = 'Kim' $$,
  $$ values (true) $$,
  'muted: the bell row is kept, born pushed, so no push is sent'
);
set local role authenticated;
select pg_temp.act_as(1);
select public.send_message(pg_temp.t('game'), gen_random_uuid(), 'See you at 7');
reset role;
select results_eq(
  $$ select n.user_id, jsonb_array_length(n.data -> 'pending')
       from public.notifications n
      where n.kind = 'chat_message' and n.event_id = pg_temp.t('game')
      order by n.user_id $$,
  $$ values (pg_temp.p(4), 2), (pg_temp.p(7), 1) $$,
  'a guest who muted gathers no pending chat lines; one who didn''t does'
);
set local role authenticated;
select pg_temp.act_as(1);
select is(
  (select count(*)::int from public.notifications n
    where n.kind = 'guest_answered' and n.event_id = pg_temp.t('game')),
  4, 'the host reads their guest_answered rows, which have no group');
select pg_temp.act_as(7);
select is(
  (select count(*)::int from public.notifications n
    where n.event_id = pg_temp.t('game') and n.kind = 'chat_message'),
  1, 'Taylor reads their own chat row about the one-off');

-- Leave --------------------------------------------------------------------------------------

select pg_temp.act_as(1);
select throws_ok($$ select public.leave_event(pg_temp.t('game')) $$,
  'RD059', 'event_not_over', 'the host can''t leave a one-off that isn''t over');
select pg_temp.act_as(2);
select throws_ok($$ select public.leave_event(pg_temp.t('bbq')) $$,
  'RD058', 'not_a_guest', 'a member leaves a group event only by leaving the group');
select pg_temp.act_as(4);
select lives_ok($$ select public.leave_event(pg_temp.t('bbq')) $$, 'Riley leaves Usuals BBQ');
select is(pg_temp.seen(4, 'events', 'id', pg_temp.t('bbq')), 0, 'and no longer reads it');
select pg_temp.act_as(4);
select results_eq($$ select title from public.my_one_offs() $$, $$ values ('Game night'::text) $$,
  'and it leaves their selector');
reset role;
select is(
  (select count(*)::int from public.rsvps r where r.event_id = pg_temp.t('bbq') and r.user_id = pg_temp.p(4)),
  0, 'their reply to the event still to come goes with them');
set local role authenticated;
select pg_temp.act_as(1);
select lives_ok($$ select public.leave_event(pg_temp.t('old')) $$, 'the host leaves a one-off that is over');
select is(pg_temp.seen(1, 'events', 'id', pg_temp.t('old')), 0, 'and no longer reads it');
select pg_temp.act_as(1);
select results_eq($$ select title from public.my_one_offs() $$,
  $$ values ('Game night'::text), ('Past party') $$, 'and it leaves the host''s selector');

-- Removing a guest ---------------------------------------------------------------------------

select pg_temp.act_as(7);
select throws_ok($$ select public.remove_guest(pg_temp.s('pat')::uuid) $$,
  'RD056', 'not_host', 'a guest can''t remove another guest');
select pg_temp.act_as(2);
select throws_ok($$ select public.remove_guest(pg_temp.s('pat')::uuid) $$,
  'RD055', 'guest_not_found', 'someone who doesn''t reach the event finds no guest');
select pg_temp.act_as(1);
select lives_ok(
  $$ select public.remove_guest(
       (select g.id from public.event_guests g
         where g.event_id = pg_temp.t('game') and g.user_id = pg_temp.p(7))) $$,
  'the host removes Taylor, a claimed guest');
select is(pg_temp.seen(7, 'events', 'id', pg_temp.t('game')), 0, 'Taylor no longer reads Game night');
select is(pg_temp.seen(7, 'rsvps', 'event_id', pg_temp.t('game')), 0, 'nor its replies');
reset role;
select results_eq(
  $$ select (select count(*)::int from public.rsvps
              where event_id = pg_temp.t('game') and user_id = pg_temp.p(7)),
            (select claimed_by from public.slots where id = pg_temp.t('chips')) $$,
  $$ values (0, null::uuid) $$,
  'their reply and the thing they held on the event still to come are gone'
);
set local role authenticated;
select pg_temp.act_as(7);
select throws_ok(
  $$ select public.claim_guest(pg_temp.s('game_link'), pg_temp.s('taylor_tok')) $$,
  'RD055', 'guest_not_found', 'a removed guest can''t claim their way back in');

-- Make it a round ----------------------------------------------------------------------------

select pg_temp.act_as(7);
select throws_ok($$ select public.make_round(pg_temp.t('past'), 'Party people') $$,
  'RD056', 'not_host', 'a guest can''t make it a round');
select pg_temp.act_as(1);
select throws_ok($$ select public.make_round(pg_temp.t('game'), 'Gamers') $$,
  'RD059', 'event_not_over', 'not before the one-off is over');
select throws_ok($$ select public.make_round(pg_temp.t('trivia'), 'Trivia team') $$,
  'RD060', 'not_a_one_off', 'not for a group event');
do $$
begin
  perform pg_temp.act_as(1);
  perform set_config('test.round', public.make_round(pg_temp.t('past'), 'Party people')::text, true);
end
$$;
reset role;
select results_eq(
  $$ select user_id, role from public.memberships
      where group_id = pg_temp.t('round') and left_at is null order by role desc $$,
  $$ values (pg_temp.p(1), 'owner'::text), (pg_temp.p(7), 'member') $$,
  'make_round: a group with the host as owner and the account that answered going before it ended; not Morgan, who answered after'
);
select results_eq(
  $$ select group_id, host_left_at is null from public.events where id = pg_temp.t('past') $$,
  $$ values (pg_temp.t('round'), true) $$,
  'the event moved into the new group'
);
select results_eq(
  $$ select name, user_id from public.event_guests where event_id = pg_temp.t('past') order by name $$,
  $$ values ('Lee'::text, null::uuid), ('Morgan', pg_temp.p(6)) $$,
  'the new member''s guest row went; the web guest and Morgan stay guests'
);
set local role authenticated;
select is(pg_temp.seen(7, 'events', 'id', pg_temp.t('past')), 1, 'Taylor reads it as a member now');
select pg_temp.act_as(7);
select results_eq($$ select title from public.my_one_offs() $$, $$ select null::text where false $$,
  'and it is no longer a one-off in anyone''s selector');

-- The policies' once-per-query form (review P-04) ----------------------------------------------

select is(
  (select count(*)::int from pg_policies
    where schemaname = 'public'
      and (coalesce(qual, '') || ' ' || coalesce(with_check, '')) like '%can_see_event%'),
  0,
  'no policy calls can_see_event per row any more'
);
select is(
  (select string_agg(tablename || ': ' || policyname, '; ' order by tablename, policyname)
     from pg_policies
    where schemaname = 'public'
      and tablename in ('events', 'rsvps', 'slots', 'event_messages', 'event_chat_state',
                        'expenses', 'expense_shares', 'secret_santa', 'ss_participants',
                        'ss_exclusions', 'ss_assignments', 'ss_wishes', 'date_poll_options',
                        'date_poll_votes', 'reminders', 'nudges', 'notifications',
                        'event_links', 'event_guests')
      and (coalesce(qual, '') || ' ' || coalesce(with_check, ''))
          not like '%= ANY ((%my_event_ids()%)::uuid[])%'),
  'events: Members make events in their group, as the host',
  'every event policy but the insert (whose row isn''t there yet) asks my_event_ids once, = any ((select ...)::uuid[])'
);
select ok(
  (select bool_and(p.provolatile = 's' and p.prosecdef)
     from pg_proc p where p.oid = 'public.my_event_ids()'::regprocedure),
  'my_event_ids is stable and runs as its owner, so the planner asks it once as an InitPlan'
);
select ok(
  not has_function_privilege('anon', 'public.my_event_ids()', 'execute')
  and has_function_privilege('authenticated', 'public.my_event_ids()', 'execute'),
  'my_event_ids: signed in only'
);

select * from finish();
rollback;
