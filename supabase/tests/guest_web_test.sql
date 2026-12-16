-- The guest pages' server functions (Sprint 17), as the guest Edge Function
-- calls them with the service key: guest_event, guest_answer,
-- guest_claim_slot and guest_unclaim_slot; who may call them; the link's
-- life (made with the event, replaced, ended); a removed web guest; and the
-- per-address limits (guest_misses, guest_answers).
--
-- The people: Sam hosts the one-off Picnic (Jun 6 2030, bring list on, Cups
-- and Plates, both added by Sam), Going on it as its host, and is in The Usuals with Jordan, who
-- doesn't reach the Picnic. Web guests Alex, Bo and others answer from
-- addresses in the documentation ranges (RFC 5737).
begin;
create extension if not exists pgtap with schema extensions;
select plan(54);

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

-- Who may call them ---------------------------------------------------------------------------

select ok(
  bool_and(not has_function_privilege('anon', f, 'execute')
           and not has_function_privilege('authenticated', f, 'execute')
           and has_function_privilege('service_role', f, 'execute')),
  'the four web functions: the service role only, never signed in or signed out'
) from unnest(array['public.guest_event(text, text, text)',
                    'public.guest_answer(text, text, text, text, integer, text)',
                    'public.guest_claim_slot(text, text, uuid)',
                    'public.guest_unclaim_slot(text, text, uuid)']) f;
select ok(
  bool_and(not has_function_privilege('anon', f, 'execute')
           and not has_function_privilege('authenticated', f, 'execute')
           and not has_function_privilege('service_role', f, 'execute')),
  'the address helpers: nobody, the service role included'
) from unnest(array['public.guest_address_limit(text, text)',
                    'public.guest_count_miss(bytea)']) f;
select ok(
  bool_and(has_function_privilege('authenticated', f, 'execute')
           and not has_function_privilege('anon', f, 'execute')),
  'the app''s guest functions: signed in only'
) from unnest(array['public.event_link(uuid)', 'public.replace_event_link(uuid)',
                    'public.remove_guest(uuid)', 'public.claim_guest(text, text)',
                    'public.set_event_muted(uuid, boolean)', 'public.leave_event(uuid)',
                    'public.my_one_offs()', 'public.make_round(uuid, text)',
                    'public.event_people(uuid)']) f;

-- Setup ------------------------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  (pg_temp.p(1), 'Sam Rivera', 3, 14), (pg_temp.p(2), 'Jordan', 7, 2);

set local role authenticated;
do $$
begin
  perform pg_temp.act_as(1);
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code', (select g.code from public.group_invite(pg_temp.s('usuals')::uuid) g), true);
  perform pg_temp.act_as(2);
  perform public.join_group(pg_temp.s('code'));
  perform pg_temp.act_as(1);
  perform set_config('test.picnic', public.create_event(null, 'Picnic',
    event_starts_at => '2030-06-06 12:00-05', event_place_name => 'The park',
    bring_list_on => true)::text, true);
  perform set_config('test.cups', (public.add_slot(pg_temp.s('picnic')::uuid, 'Cups')).id::text, true);
  perform set_config('test.plates', (public.add_slot(pg_temp.s('picnic')::uuid, 'Plates')).id::text, true);
  perform set_config('test.trivia', public.create_event(pg_temp.s('usuals')::uuid, 'Trivia',
    event_starts_on => '2030-11-25')::text, true);
end
$$;

-- The link ---------------------------------------------------------------------------------

select pg_temp.act_as(1);
select is(
  (select count(*)::int from public.event_links l
    where l.event_id = pg_temp.s('picnic')::uuid and l.ended_at is null),
  1, 'a one-off is made with its live link');
select matches(public.event_link(pg_temp.s('picnic')::uuid), '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$',
  'its code: 8 characters from the invite code''s alphabet');
select is(public.event_link(pg_temp.s('picnic')::uuid),
  (select code from public.event_links where event_id = pg_temp.s('picnic')::uuid),
  'asking again returns the same live code');
select throws_ok($$ select public.event_link(pg_temp.s('trivia')::uuid) $$,
  'RD057', 'guests_off', 'a group event without guests has no link');
select pg_temp.act_as(2);
select throws_ok($$ select public.event_link(pg_temp.s('picnic')::uuid) $$,
  'RD007', 'event_not_found', 'someone who doesn''t reach the one-off can''t ask for its link');
select pg_temp.act_as(1);
select set_config('test.link', public.event_link(pg_temp.s('picnic')::uuid), true);
do $$
begin
  perform pg_temp.act_as(1);
  perform set_config('test.trivia_guests', public.create_event(pg_temp.s('usuals')::uuid,
    'Trivia plus', event_starts_on => '2030-11-26', event_guests_on => true)::text, true);
end
$$;
select pg_temp.act_as(2);
select throws_ok($$ select public.event_link(pg_temp.s('trivia_guests')::uuid) $$,
  'RD056', 'not_host', 'a member who isn''t the host can''t ask for a group event''s link');

-- Before answering ---------------------------------------------------------------------------

reset role;
set local role service_role;
select is(public.guest_event('ZZZZ-ZZZZ', null, '192.0.2.1'), '{"status": "unknown"}'::jsonb,
  'an unknown code: status unknown');
reset role;
select is(
  (select count(*)::int from public.rate_counts r
    where r.kind = 'guest_misses'
      and r.address_hash = sha256(convert_to('192.0.2.1', 'UTF8'))),
  1, 'and the miss is counted against the address''s sha256');
set local role service_role;
select results_eq(
  $$ select x -> 'status', x -> 'event' ->> 'title', x -> 'event' ->> 'host_first_name',
            x -> 'event' ->> 'place_name', x -> 'counts', x -> 'guest', x -> 'people', x -> 'slots'
       from (select public.guest_event(lower(pg_temp.s('link')), null, '192.0.2.2') as x) y $$,
  $$ values ('"live"'::jsonb, 'Picnic'::text, 'Sam'::text, 'The park'::text,
             '{"going": 1, "maybe": 0}'::jsonb, 'null'::jsonb, 'null'::jsonb, 'null'::jsonb) $$,
  'a live code in any case: the event and the counts (Sam, Going as host), no guest, no names, no bring list; the host by first name only'
);
select ok(
  not (public.guest_event(pg_temp.s('link'), null, '192.0.2.2') -> 'event' ?| array['id', 'group_id', 'creator_id']),
  'the event comes without its id, its group or its host''s id'
);

-- Answering ------------------------------------------------------------------------------------

select set_config('test.alex', public.guest_answer(pg_temp.s('link'), null, '  Alex Kim  ', 'maybe', 3,
  '192.0.2.3')::text, true);
select results_eq(
  $$ select pg_temp.s('alex')::jsonb ->> 'status', pg_temp.s('alex')::jsonb ->> 'token' ~ '^[0-9a-f]{64}$' $$,
  $$ values ('saved'::text, true) $$,
  'a first answer is saved and returns a new token'
);
reset role;
select results_eq(
  $$ select g.name, g.answer, g.plus_ones, g.user_id, g.link_id is not null,
            g.token_hash = sha256(convert_to(pg_temp.s('alex')::jsonb ->> 'token', 'UTF8'))
       from public.event_guests g where g.id = (pg_temp.s('alex')::jsonb ->> 'guest_id')::uuid $$,
  $$ values ('Alex Kim'::text, 'maybe'::text, 0, null::uuid, true, true) $$,
  'the row: the name trimmed, plus-ones 0 for a maybe, no account, only the token''s sha256 kept'
);
set local role service_role;
select results_eq(
  $$ select x ->> 'guest_id', x ->> 'token'
       from (select public.guest_answer(pg_temp.s('link'), pg_temp.s('alex')::jsonb ->> 'token',
                                        'Alex Kim', 'going', 2, '192.0.2.3') as x) y $$,
  $$ values (pg_temp.s('alex')::jsonb ->> 'guest_id', pg_temp.s('alex')::jsonb ->> 'token') $$,
  'answering again with the token changes the same row and keeps the token'
);
select is(public.guest_event(pg_temp.s('link'), null, '192.0.2.2') -> 'counts',
  '{"going": 4, "maybe": 0}'::jsonb, 'the count takes in plus-ones: Sam, and Alex with 2');
select throws_ok(
  $$ select public.guest_answer(pg_temp.s('link'), null, '   ', 'going', 0, '192.0.2.3') $$,
  '23514', null, 'an empty name is refused');
select throws_ok(
  $$ select public.guest_answer(pg_temp.s('link'), null, 'Bo', 'sure', 0, '192.0.2.3') $$,
  '23514', null, 'an unknown answer is refused');
select throws_ok(
  $$ select public.guest_answer(pg_temp.s('link'), null, 'Bo', 'going', 9, '192.0.2.3') $$,
  '23514', null, 'more plus-ones than plus_ones_max is refused');
select set_config('test.bo', public.guest_answer(pg_temp.s('link'), null, 'Bo', 'going', 0,
  '192.0.2.4')::text, true);
reset role;
select results_eq(
  $$ select kind, group_id, data ->> 'actor_name', data ->> 'answer', pushed_at is null
       from public.notifications
      where user_id = pg_temp.p(1) and event_id = pg_temp.s('picnic')::uuid
      order by created_at, data ->> 'actor_name', data ->> 'answer' desc $$,
  $$ values ('guest_answered'::text, null::uuid, 'Alex Kim'::text, 'maybe'::text, true),
            ('guest_answered', null, 'Alex Kim', 'going', true),
            ('guest_answered', null, 'Bo', 'going', true) $$,
  'each new answer or change tells the host, in a row with no group, to be pushed'
);
set local role service_role;
select results_eq(
  $$ select x -> 'guest' ->> 'name', x -> 'guest' ->> 'answer',
            jsonb_array_length(x -> 'people'),
            (select string_agg(q ->> 'first_name', ',') from jsonb_array_elements(x -> 'people') q
              where (q ->> 'is_you')::boolean),
            true
       from (select public.guest_event(pg_temp.s('link'), pg_temp.s('alex')::jsonb ->> 'token',
                                       '192.0.2.3') as x) y $$,
  $$ values ('Alex Kim'::text, 'going'::text, 3, 'Alex'::text, true) $$,
  'with a token: that guest (the full name they typed), and who''s coming (Sam, Alex and Bo), by first name'
);

-- The bring list from the web ------------------------------------------------------------------

select is(
  (public.guest_claim_slot(pg_temp.s('link'), pg_temp.s('alex')::jsonb ->> 'token',
                           pg_temp.s('cups')::uuid)).claimed_by_guest::text,
  pg_temp.s('alex')::jsonb ->> 'guest_id', 'a web guest claims Cups');
select is(
  (public.guest_claim_slot(pg_temp.s('link'), pg_temp.s('alex')::jsonb ->> 'token',
                           pg_temp.s('cups')::uuid)).claimed_by_guest::text,
  pg_temp.s('alex')::jsonb ->> 'guest_id', 'claiming it again changes nothing');
select throws_ok(
  $$ select public.guest_claim_slot(pg_temp.s('link'), pg_temp.s('alex')::jsonb ->> 'token',
                                    pg_temp.s('plates')::uuid) $$,
  'RD042', 'already_claimed', 'a guest holds one thing per event');
select throws_ok(
  $$ select public.guest_claim_slot(pg_temp.s('link'), pg_temp.s('bo')::jsonb ->> 'token',
                                    pg_temp.s('cups')::uuid) $$,
  'RD041', 'slot_taken', 'another guest can''t take it');
select throws_ok(
  $$ select public.guest_claim_slot(pg_temp.s('link'), 'not-a-token', pg_temp.s('plates')::uuid) $$,
  'RD055', 'guest_not_found', 'a wrong token claims nothing');
select throws_ok(
  $$ select public.guest_claim_slot('ZZZZZZZZ', 'not-a-token', pg_temp.s('plates')::uuid) $$,
  'RD055', 'guest_not_found', 'an unknown code gives the same error as a wrong token: no code oracle');
select throws_ok(
  $$ select public.guest_unclaim_slot('ZZZZZZZZ', 'not-a-token', pg_temp.s('plates')::uuid) $$,
  'RD055', 'guest_not_found', 'and so does giving a thing back');
select throws_ok(
  $$ select public.guest_unclaim_slot(pg_temp.s('link'), 'not-a-token', pg_temp.s('plates')::uuid) $$,
  'RD055', 'guest_not_found', 'a right code with a wrong token reads the same');
select is(
  (select q ->> 'claimer_first_name'
     from jsonb_array_elements(public.guest_event(pg_temp.s('link'), pg_temp.s('bo')::jsonb ->> 'token',
                                                  '192.0.2.4') -> 'slots') q
    where q ->> 'label' = 'Cups'),
  'Alex', 'the bring list shows who holds each thing');
reset role;
set local role authenticated;
select pg_temp.act_as(1);
select throws_ok($$ select public.claim_slot(pg_temp.s('cups')::uuid) $$,
  'RD041', 'slot_taken', 'the host can''t take a thing a web guest holds');
reset role;
set local role service_role;
select throws_ok(
  $$ select public.guest_unclaim_slot(pg_temp.s('link'), pg_temp.s('bo')::jsonb ->> 'token',
                                      pg_temp.s('cups')::uuid) $$,
  'RD043', 'not_your_slot', 'a guest can''t give back what another holds');
select lives_ok(
  $$ select public.guest_unclaim_slot(pg_temp.s('link'), pg_temp.s('alex')::jsonb ->> 'token',
                                      pg_temp.s('cups')::uuid) $$,
  'the guest gives Cups back');
select lives_ok(
  $$ select public.guest_claim_slot(pg_temp.s('link'), pg_temp.s('bo')::jsonb ->> 'token',
                                    pg_temp.s('plates')::uuid) $$,
  'Bo claims Plates');

-- A removed web guest -----------------------------------------------------------------------------

reset role;
set local role authenticated;
select pg_temp.act_as(1);
select lives_ok($$ select public.remove_guest((pg_temp.s('bo')::jsonb ->> 'guest_id')::uuid) $$,
  'the host removes Bo');
reset role;
select is((select claimed_by_guest from public.slots where id = pg_temp.s('plates')::uuid), null,
  'what Bo held is open again');
set local role service_role;
select is(public.guest_event(pg_temp.s('link'), pg_temp.s('bo')::jsonb ->> 'token', '192.0.2.4') -> 'guest',
  'null'::jsonb, 'Bo''s token no longer names a guest');
select throws_ok(
  $$ select public.guest_claim_slot(pg_temp.s('link'), pg_temp.s('bo')::jsonb ->> 'token',
                                    pg_temp.s('plates')::uuid) $$,
  'RD055', 'guest_not_found', 'nor can it claim');

-- A new link ends the old one ---------------------------------------------------------------------

reset role;
set local role authenticated;
select pg_temp.act_as(1);
select set_config('test.new_link', public.replace_event_link(pg_temp.s('picnic')::uuid), true);
select isnt(pg_temp.s('new_link'), pg_temp.s('link'), 'replace_event_link makes a new code');
select is(public.event_link(pg_temp.s('picnic')::uuid), pg_temp.s('new_link'), 'which is the live one');
reset role;
set local role service_role;
select is(public.guest_event(pg_temp.s('link'), null, '192.0.2.5'), '{"status": "ended"}'::jsonb,
  'the old code: status ended');
select is(public.guest_answer(pg_temp.s('link'), null, 'Cy', 'going', 0, '192.0.2.5'),
  '{"status": "ended"}'::jsonb, 'an answer on the old code is refused, as ended');
select throws_ok(
  $$ select public.guest_claim_slot(pg_temp.s('link'), pg_temp.s('alex')::jsonb ->> 'token',
                                    pg_temp.s('cups')::uuid) $$,
  'RD055', 'guest_not_found', 'the bring list refuses the old code, with the same error as a wrong token');
select is(public.guest_event(pg_temp.s('new_link'), pg_temp.s('alex')::jsonb ->> 'token', '192.0.2.3')
            -> 'guest' ->> 'name',
  'Alex Kim', 'a guest who answered keeps their row on the new code');

-- Limits per address ----------------------------------------------------------------------------

reset role;
update public.app_config set value = '3' where key = 'guest_misses_max_count';
update public.app_config set value = '2' where key = 'guest_answers_max_count';
set local role service_role;
select is(
  (select count(*)::int from (
     select public.guest_event('AAAA000' || n, null, '203.0.113.9') ->> 'status' as st
       from generate_series(1, 3) n) x where st = 'unknown'),
  3, 'three unknown codes from one address are each a miss');
select throws_ok(
  $$ select public.guest_event(pg_temp.s('new_link'), null, ' 203.0.113.9 ') $$,
  'RD052', 'too_many_guest_tries', 'then that address is refused, the right code included');
select throws_ok(
  $$ select public.guest_answer(pg_temp.s('new_link'), null, 'Dee', 'going', 0, '203.0.113.9') $$,
  'RD052', 'too_many_guest_tries', 'answering from it is refused too');
select is(public.guest_event(pg_temp.s('new_link'), null, '203.0.113.10') ->> 'status', 'live',
  'another address still opens the link');
select is(
  (select count(*)::int from (
     select public.guest_answer(pg_temp.s('new_link'), null, 'Eve ' || n, 'going', 0,
                                '203.0.113.20') ->> 'status' as st
       from generate_series(1, 2) n) x where st = 'saved'),
  2, 'two answers from one address are saved');
select throws_ok(
  $$ select public.guest_answer(pg_temp.s('new_link'), null, 'Eve 3', 'going', 0, '203.0.113.20') $$,
  'RD053', 'too_many_guest_answers', 'the third in the window is refused');
reset role;
select is(
  (select count(*)::int from public.rate_counts r
    where r.address_hash = sha256(convert_to('203.0.113.20', 'UTF8')) and r.kind = 'guest_answers'),
  2, 'answers are counted by the address''s sha256, kind guest_answers');

-- A cancelled event -------------------------------------------------------------------------------

set local role authenticated;
select pg_temp.act_as(1);
select public.cancel_event(pg_temp.s('picnic')::uuid);
reset role;
set local role service_role;
select throws_ok(
  $$ select public.guest_answer(pg_temp.s('new_link'), pg_temp.s('alex')::jsonb ->> 'token',
                                'Alex Kim', 'no', 0, '192.0.2.30') $$,
  'RD015', 'event_cancelled', 'no answer on a cancelled event');
select is(public.guest_event(pg_temp.s('new_link'), null, '192.0.2.30') -> 'event' ->> 'status',
  'cancelled', 'the page shows it is cancelled');

select * from finish();
rollback;
