-- Sprint 18, Part A: the website's one-offs (web_create_event) and their
-- limits, a web guest proving an email (guest_send_code, guest_check_code),
-- the app's two claims of web answers (claim_web_answers,
-- claim_web_answers_with_code, with account_send_code), the link preview
-- (guest_preview), who may call each, and that nobody reads a proven email
-- or a code through the API.
--
-- The people (the seed's accounts, each with a confirmed email
-- <first name>@example.test): Sam hosts from the web with no profile yet;
-- Jordan and Taylor also make one-offs from the web; Alex has never used the
-- app and answers on the web as a guest, proving alex@example.test; Riley
-- signs in to the app with another address (Apple's Hide My Email) and
-- proves on the web hidden.riley@example.test; Morgan tries an email that
-- isn't theirs. Addresses are in the documentation ranges (RFC 5737).
begin;
create extension if not exists pgtap with schema extensions;
select plan(96);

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

-- Runs a statement and returns '<SQLSTATE> <detail>' of what it raised, or
-- 'ok'. throws_ok can't see the detail, which names the limit.
create function pg_temp.raised(statement text)
returns text
language plpgsql
as $$
declare
  state text;
  extra text;
begin
  execute statement;
  return 'ok';
exception when others then
  get stacked diagnostics state = returned_sqlstate, extra = pg_exception_detail;
  return state || ' ' || coalesce(extra, '');
end;
$$;

-- web_create_event as the host Edge Function calls it: one-off at noon on
-- Jun 6 2030, Chicago.
create function pg_temp.make(host integer, address text, title text, host_name text default null,
                             event_id uuid default null)
returns jsonb
language sql
as $$
  select public.web_create_event(
    host_id => pg_temp.p(host), host_name => host_name,
    host_birth_month => case when host_name is null then null else 3 end::smallint,
    host_birth_day => case when host_name is null then null else 14 end::smallint,
    address => address,
    event_title => title, event_starts_at => '2030-06-06 12:00-05',
    event_time_zone => 'America/Chicago', event_place_name => 'The park',
    bring_list_on => true, new_event_id => event_id);
$$;

grant execute on all functions in schema pg_temp to anon, authenticated, service_role;

-- Who may call what ---------------------------------------------------------------------------

select ok(
  bool_and(not has_function_privilege('anon', f, 'execute')
           and not has_function_privilege('authenticated', f, 'execute')
           and has_function_privilege('service_role', f, 'execute')),
  'the web''s new functions: the service role only, never signed in or signed out'
) from unnest(array['public.guest_send_code(text, text, text, text)',
                    'public.guest_check_code(text, text, text, text, text)',
                    'public.account_send_code(uuid, text, text)',
                    'public.web_create_event(uuid, text, smallint, smallint, text, text, timestamptz, text, text, text, text, boolean, uuid)',
                    'public.guest_preview(text)']) f;
select ok(
  bool_and(has_function_privilege('authenticated', f, 'execute')
           and not has_function_privilege('anon', f, 'execute')),
  'the app''s two claims: signed in only'
) from unnest(array['public.claim_web_answers()',
                    'public.claim_web_answers_with_code(text, text)']) f;
select ok(
  bool_and(not has_function_privilege('anon', f, 'execute')
           and not has_function_privilege('authenticated', f, 'execute')
           and not has_function_privilege('service_role', f, 'execute')),
  'the helpers: nobody, the service role included'
) from unnest(array['public.count_by_hash(text, bytea)', 'public.clean_email(text)',
                    'public.email_code_send(uuid, uuid, text, bytea)',
                    'public.email_code_check(uuid, uuid, text, text)',
                    'public.claim_guest_row(uuid)']) f;
select ok(
  bool_and(not has_table_privilege(r, 'public.email_codes', priv)),
  'email_codes: no privilege for anyone, the service role included'
) from unnest(array['anon', 'authenticated', 'service_role']) r,
       unnest(array['SELECT', 'INSERT', 'UPDATE', 'DELETE']) priv;
select ok(
  bool_and(not has_column_privilege(r, 'public.event_guests', 'proven_email', priv)),
  'event_guests.proven_email: granted to nobody, the service role included'
) from unnest(array['anon', 'authenticated', 'service_role']) r,
       unnest(array['SELECT', 'INSERT', 'UPDATE']) priv;
select is(
  (select relrowsecurity from pg_class where oid = 'public.email_codes'::regclass),
  true, 'email_codes has row-level security on');


-- Making a one-off from the web -----------------------------------------------------------------

set local role service_role;
select throws_ok($$ select pg_temp.make(1, '198.51.100.1', 'Picnic') $$,
  'RD002', 'no_profile', 'a host with no profile and no name: no_profile');
select throws_ok($$ select pg_temp.make(1, '198.51.100.1', 'Picnic', '   ') $$,
  'RD002', 'no_profile', 'a name of spaces is no name');
select throws_ok(
  $$ select public.web_create_event(pg_temp.p(1), 'Sam Rivera', 3::smallint, null, '198.51.100.1', 'Picnic',
       '2030-06-06 12:00-05', 'America/Chicago') $$,
  '23514', null, 'a month with no day: refused');
-- Sprint 18 (Caleb, Dec 13): a profile may have no birthday yet; the app asks for it later.
reset role;
insert into auth.users (id, email) values (pg_temp.p(8), 'quinn@example.test');
set local role service_role;
select is(
  public.web_create_event(pg_temp.p(8), 'Quinn', null, null, '198.51.100.80', 'Brunch',
    '2030-06-06 12:00-05', 'America/Chicago') ->> 'status',
  'made', 'a new host with a name and no birthday: made');
select results_eq(
  $$ select display_name, birth_month, birth_day from public.profiles where id = pg_temp.p(8) $$,
  $$ values ('Quinn'::text, null::smallint, null::smallint) $$,
  'their profile has no birthday yet, for the app to ask');
select throws_ok(
  $$ select public.web_create_event(gen_random_uuid(), 'Ghost', 3::smallint, 14::smallint,
       '198.51.100.1', 'Picnic', '2030-06-06 12:00-05', 'America/Chicago') $$,
  'RD001', 'not_signed_in', 'an account that doesn''t exist: not_signed_in');
select set_config('test.picnic_made',
  pg_temp.make(1, '198.51.100.1', '  Picnic  ', '  Sam Rivera ', pg_temp.p(9001))::text, true);
reset role;

select is((pg_temp.s('picnic_made')::jsonb) ->> 'status', 'made', 'made: status made');
select is((pg_temp.s('picnic_made')::jsonb) ->> 'event_id', pg_temp.p(9001)::text,
  'with the id the page picked');
select matches((pg_temp.s('picnic_made')::jsonb) ->> 'code', '^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$',
  'and its live link code, 8 characters as in the app');
select is((pg_temp.s('picnic_made')::jsonb) ->> 'code',
  (select l.code from public.event_links l where l.event_id = pg_temp.p(9001) and l.ended_at is null),
  'the code is the event''s live link');
select results_eq(
  $$ select e.group_id, e.creator_id, e.title, e.guests_on, e.bring_list_on, e.starts_at,
            e.starts_on, e.time_zone, e.place_name
       from public.events e where e.id = pg_temp.p(9001) $$,
  $$ values (null::uuid, pg_temp.p(1), 'Picnic'::text, true, true,
             '2030-06-06 12:00-05'::timestamptz, null::date, 'America/Chicago'::text, 'The park'::text) $$,
  'a one-off: no group, Sam hosts, guests on, a start time only, the title trimmed');
select results_eq(
  $$ select display_name, birth_month, birth_day, birth_year from public.profiles where id = pg_temp.p(1) $$,
  $$ values ('Sam Rivera'::text, 3::smallint, 14::smallint, null::smallint) $$,
  'Sam had no profile: it is made with the name, trimmed, and the birthday from the form');
select is(
  (select count(*)::int from public.rate_counts where kind = 'events'), 0,
  'the web''s one-off isn''t counted by check_rate');

set local role service_role;
select is(pg_temp.make(1, '198.51.100.1', 'Another title', 'Someone else', pg_temp.p(9001)),
  pg_temp.s('picnic_made')::jsonb, 'sent again with the same id: the same event, nothing changed');
reset role;
select is((select display_name from public.profiles where id = pg_temp.p(1)), 'Sam Rivera',
  'an existing profile keeps its name');
select is(
  (select count(*)::int from public.rate_counts
    where kind = 'web_events_account'
      and address_hash = sha256(convert_to('account:' || pg_temp.p(1)::text, 'UTF8'))),
  1, 'the retry counted nothing: one for the account');

set local role service_role;
select throws_ok(
  $$ select public.web_create_event(pg_temp.p(1), null, null, null, '198.51.100.1', 'No time',
       null, 'America/Chicago') $$,
  '23514', null, 'no start time: refused, as create_event refuses it');
select throws_ok(
  $$ select public.web_create_event(pg_temp.p(1), null, null, null, '198.51.100.1', '   ',
       '2030-06-06 12:00-05', 'America/Chicago') $$,
  '23514', null, 'an empty title: refused');
reset role;

-- Done when 4: a script is refused once it passes the limit.
set local role service_role;
select is(pg_temp.raised($$ select pg_temp.make(1, '198.51.100.1', 'Second') $$), 'ok', 'Sam''s second');
select is(pg_temp.raised($$ select pg_temp.make(1, '198.51.100.1', 'Third') $$), 'ok', 'third');
select is(pg_temp.raised($$ select pg_temp.make(1, '198.51.100.1', 'Fourth') $$), 'ok', 'fourth');
select is(pg_temp.raised($$ select pg_temp.make(1, '198.51.100.1', 'Fifth') $$), 'ok', 'fifth');
select is(pg_temp.raised($$ select pg_temp.make(1, '198.51.100.9', 'Sixth') $$),
  'RD047 web_events_account',
  'the sixth in a day, from any address: too_many_writes, detail web_events_account');
reset role;
select is((select count(*)::int from public.events where creator_id = pg_temp.p(1)), 5,
  'and nothing was made');

insert into public.profiles (id, display_name, birth_month, birth_day) values
  (pg_temp.p(2), 'Jordan', 7, 2), (pg_temp.p(3), 'Alex Kim', 1, 5), (pg_temp.p(4), 'Riley', 2, 9),
  (pg_temp.p(6), 'Morgan', 10, 30), (pg_temp.p(7), 'Taylor', 12, 1);

set local role service_role;
do $$
begin
  for n in 1..5 loop
    perform pg_temp.make(2, '198.51.100.1', 'Jordan''s ' || n);
  end loop;
end
$$;
select is(pg_temp.raised($$ select pg_temp.make(7, '198.51.100.1', 'Taylor''s first') $$),
  'RD047 web_events_address',
  'ten from one address in a day, across accounts: the eleventh is refused, detail web_events_address');
select is(pg_temp.raised($$ select pg_temp.make(7, '198.51.100.2', 'Taylor''s first') $$), 'ok',
  'the same account from another address is fine');
reset role;

-- A day, not an hour: other counters' prunes leave the web's rows alone.
insert into public.rate_counts (kind, address_hash, counted_at) values
  ('web_events_address', sha256(convert_to('203.0.113.50', 'UTF8')), now() - interval '2 hours');
set local role service_role;
select is(pg_temp.raised($$ select public.guest_event('ZZZZZZZZ', null, '203.0.113.51') $$), 'ok',
  'a guest miss from another address');
reset role;
select is(
  (select count(*)::int from public.rate_counts
    where kind = 'web_events_address'
      and address_hash = sha256(convert_to('203.0.113.50', 'UTF8'))),
  1, 'a web one-off counted two hours ago is still counted');


-- A guest answers, then proves an email -------------------------------------------------------------

set local role service_role;
select set_config('test.link', (pg_temp.s('picnic_made')::jsonb) ->> 'code', true);
select set_config('test.alex',
  public.guest_answer(pg_temp.s('link'), null, 'Alex', 'going', 1, '192.0.2.10') ->> 'token', true);
select set_config('test.hidden',
  public.guest_answer(pg_temp.s('link'), null, 'Riley', 'maybe', 0, '192.0.2.11') ->> 'token', true);
select set_config('test.casey',
  public.guest_answer(pg_temp.s('link'), null, 'Casey', 'no', 0, '192.0.2.12') ->> 'token', true);

select throws_ok(
  $$ select public.guest_send_code(pg_temp.s('link'), repeat('0', 64), 'alex@example.test', '192.0.2.10') $$,
  'RD055', 'guest_not_found', 'a token that names no guest: guest_not_found');
select throws_ok(
  $$ select public.guest_send_code('ZZZZZZZZ', pg_temp.s('alex'), 'alex@example.test', '192.0.2.10') $$,
  'RD055', 'guest_not_found', 'an unknown code: the same');
select throws_ok(
  $$ select public.guest_send_code(pg_temp.s('link'), pg_temp.s('alex'), 'not an email', '192.0.2.10') $$,
  '23514', 'invalid_email', 'something that can''t be an email: invalid_email');

select set_config('test.sent',
  public.guest_send_code(pg_temp.s('link'), pg_temp.s('alex'), '  Alex@Example.TEST ', '192.0.2.10')::text,
  true);
select is((pg_temp.s('sent')::jsonb) ->> 'status', 'sent', 'a code is made: status sent');
select matches((pg_temp.s('sent')::jsonb) ->> 'email_code', '^[0-9]{6}$', 'six digits');
select is((pg_temp.s('sent')::jsonb) ->> 'event_title', 'Picnic',
  'with the event''s name for the email');
select is(
  (select array_agg(k order by k) from jsonb_object_keys(pg_temp.s('sent')::jsonb) k),
  array['email_code', 'event_title', 'status'], 'and nothing else about the event');
reset role;
select ok(
  (select c.code_hash <> sha256(convert_to((pg_temp.s('sent')::jsonb) ->> 'email_code', 'UTF8'))
          and c.email_hash = sha256(convert_to('alex@example.test', 'UTF8'))
     from public.email_codes c),
  'only hashes are kept: the code with the row''s id, the email in lower case');

set local role service_role;
select set_config('test.wrong_code',
  lpad(((((pg_temp.s('sent')::jsonb) ->> 'email_code')::integer + 1) % 1000000)::text, 6, '0'), true);
select is(
  public.guest_check_code(pg_temp.s('link'), pg_temp.s('alex'), 'alex@example.test',
                          pg_temp.s('wrong_code'), '192.0.2.10'),
  '{"status": "wrong_code"}'::jsonb, 'a wrong code: wrong_code');
select is(
  public.guest_check_code(pg_temp.s('link'), pg_temp.s('alex'), 'someone@example.test',
                          (pg_temp.s('sent')::jsonb) ->> 'email_code', '192.0.2.10'),
  '{"status": "wrong_code"}'::jsonb, 'the right code for another email: the same');
select is(
  public.guest_check_code(pg_temp.s('link'), pg_temp.s('casey'), 'alex@example.test',
                          (pg_temp.s('sent')::jsonb) ->> 'email_code', '192.0.2.12'),
  '{"status": "wrong_code"}'::jsonb, 'Alex''s code from another guest''s browser: the same');
reset role;
select is((select tries from public.email_codes c
            join public.event_guests g on g.id = c.guest_id where g.name = 'Alex'), 2,
  'each wrong try at Alex''s code is counted');

set local role service_role;
select is(
  public.guest_check_code(lower(pg_temp.s('link')), pg_temp.s('alex'), 'ALEX@example.test ',
                          (pg_temp.s('sent')::jsonb) ->> 'email_code', '192.0.2.10'),
  '{"status": "proven"}'::jsonb, 'the right code, any case: proven');
select is(
  public.guest_check_code(pg_temp.s('link'), pg_temp.s('alex'), 'alex@example.test',
                          (pg_temp.s('sent')::jsonb) ->> 'email_code', '192.0.2.10'),
  '{"status": "wrong_code"}'::jsonb, 'a used code: wrong_code, as a wrong one');
select is(
  public.guest_event(pg_temp.s('link'), pg_temp.s('alex'), '192.0.2.10') -> 'guest' ->> 'proven_email',
  'alex@example.test', 'the guest page shows the token''s holder the email they proved');
select is(
  public.guest_event(pg_temp.s('link'), pg_temp.s('casey'), '192.0.2.12') -> 'guest' -> 'proven_email',
  'null'::jsonb, 'another guest sees only their own: none');
select ok(
  position('alex@example.test' in public.guest_event(pg_temp.s('link'), pg_temp.s('casey'), '192.0.2.12')::text) = 0,
  'and Alex''s email appears nowhere on their page');
reset role;
select is((select proven_email from public.event_guests where name = 'Alex'), 'alex@example.test',
  'Alex''s row holds the proven email, in lower case');
select is((select count(*)::int from auth.users where email ilike 'alex%'), 1,
  'and no account was made: only the seed''s');

-- Expired, out of tries, replaced.
set local role service_role;
select set_config('test.r1',
  public.guest_send_code(pg_temp.s('link'), pg_temp.s('hidden'), 'hidden.riley@example.test', '192.0.2.11') ->> 'email_code',
  true);
reset role;
update public.email_codes set expires_at = now() - interval '1 second'
 where guest_id = (select id from public.event_guests where name = 'Riley');
set local role service_role;
select is(
  public.guest_check_code(pg_temp.s('link'), pg_temp.s('hidden'), 'hidden.riley@example.test',
                          pg_temp.s('r1'), '192.0.2.11'),
  '{"status": "wrong_code"}'::jsonb, 'an expired code: wrong_code, as a wrong one');
select set_config('test.r2',
  public.guest_send_code(pg_temp.s('link'), pg_temp.s('hidden'), 'hidden.riley@example.test', '192.0.2.11') ->> 'email_code',
  true);
do $$
begin
  for n in 1..5 loop
    perform public.guest_check_code(pg_temp.s('link'), pg_temp.s('hidden'), 'hidden.riley@example.test',
      lpad(((pg_temp.s('r2')::integer + n) % 1000000)::text, 6, '0'), '192.0.2.11');
  end loop;
end
$$;
select is(
  public.guest_check_code(pg_temp.s('link'), pg_temp.s('hidden'), 'hidden.riley@example.test',
                          pg_temp.s('r2'), '192.0.2.11'),
  '{"status": "wrong_code"}'::jsonb, 'after five wrong tries even the right code is refused');
select is(
  pg_temp.raised($$ select public.guest_send_code(pg_temp.s('link'), pg_temp.s('hidden'),
                     'hidden.riley@example.test', '192.0.2.11') $$),
  'ok', 'a third code to one email in the hour');
select is(
  pg_temp.raised($$ select public.guest_send_code(pg_temp.s('link'), pg_temp.s('hidden'),
                     'hidden.riley@example.test', '192.0.2.11') $$),
  'RD047 email_codes_email', 'a fourth code to one email in the hour: detail email_codes_email');
reset role;
delete from public.rate_counts where kind = 'email_codes_email';
set local role service_role;
select set_config('test.r3',
  public.guest_send_code(pg_temp.s('link'), pg_temp.s('hidden'), 'hidden.riley@example.test', '192.0.2.11') ->> 'email_code',
  true);
select set_config('test.r4',
  public.guest_send_code(pg_temp.s('link'), pg_temp.s('hidden'), 'hidden.riley@example.test', '192.0.2.11') ->> 'email_code',
  true);
select ok(
  pg_temp.s('r3') = pg_temp.s('r4')
  or public.guest_check_code(pg_temp.s('link'), pg_temp.s('hidden'), 'hidden.riley@example.test',
                             pg_temp.s('r3'), '192.0.2.11') = '{"status": "wrong_code"}'::jsonb,
  'a new code replaces the one before');
select is(
  public.guest_check_code(pg_temp.s('link'), pg_temp.s('hidden'), 'hidden.riley@example.test',
                          pg_temp.s('r4'), '192.0.2.11'),
  '{"status": "proven"}'::jsonb, 'the newest code works');
reset role;
select is((select count(*)::int from public.email_codes), 0, 'a code that checked out is gone');

-- Sends per address.
delete from public.rate_counts where kind like 'email_codes_%';
insert into public.rate_counts (kind, address_hash)
select 'email_codes_address', sha256(convert_to('192.0.2.12', 'UTF8')) from generate_series(1, 10);
set local role service_role;
select is(
  pg_temp.raised($$ select public.guest_send_code(pg_temp.s('link'), pg_temp.s('casey'),
                     'casey@example.test', '192.0.2.12') $$),
  'RD047 email_codes_address', 'ten codes asked for from one address in the hour: detail email_codes_address');
reset role;
insert into public.rate_counts (kind, address_hash)
select 'guest_misses', sha256(convert_to('192.0.2.13', 'UTF8')) from generate_series(1, 10);
set local role service_role;
select throws_ok(
  $$ select public.guest_send_code(pg_temp.s('link'), pg_temp.s('casey'), 'casey@example.test', '192.0.2.13') $$,
  'RD052', 'too_many_guest_tries', 'an address over the guest pages'' miss limit is refused codes too');
reset role;


-- The host never reads a proven email -----------------------------------------------------------------

set local role authenticated;
select pg_temp.act_as(1);
select throws_ok($$ select proven_email from public.event_guests $$, '42501', null,
  'the host can''t read proven_email');
select is((select count(*)::int from public.event_guests where event_id = pg_temp.p(9001)), 3,
  'though they read their guests');
select ok(
  position('example.test' in (select jsonb_agg(to_jsonb(x))::text
                                from public.event_people(pg_temp.p(9001)) x)) = 0,
  'and event_people shows no email');
select throws_ok($$ select * from public.email_codes $$, '42501', null, 'nor any code');
reset role;
set local role anon;
select throws_ok($$ select proven_email from public.event_guests $$, '42501', null,
  'signed out: nothing either');
reset role;


-- Done when 5: Alex installs the app and signs in with that email ----------------------------------------

set local role authenticated;
select pg_temp.act_as(3);
select is(public.claim_web_answers(), array[pg_temp.p(9001)],
  'Alex''s first sign-in: the Picnic is claimed and its id returned');
reset role;
select results_eq(
  $$ select r.response, r.plus_ones from public.rsvps r
      where r.event_id = pg_temp.p(9001) and r.user_id = pg_temp.p(3) $$,
  $$ values ('going'::text, 1) $$, 'their answer and plus-one are saved in the app');
select results_eq(
  $$ select g.user_id, g.answer, g.proven_email from public.event_guests g where g.name = 'Alex' $$,
  $$ values (pg_temp.p(3), null::text, null::text) $$,
  'the row is theirs, and the proven email is cleared');
set local role authenticated;
select pg_temp.act_as(3);
select ok(pg_temp.p(9001) = any (public.my_event_ids()), 'Alex now reaches the Picnic');
select is(public.claim_web_answers(), '{}'::uuid[], 'signing in again claims nothing new');
select pg_temp.act_as(6);
select is(public.claim_web_answers(), '{}'::uuid[], 'Morgan, whose email no guest proved: nothing');
select pg_temp.act_as(5);
select throws_ok($$ select public.claim_web_answers() $$, 'RD002', 'no_profile',
  'Casey, with no profile yet: no_profile, to try again later');
reset role;
select set_config('request.jwt.claims', '', true);
select throws_ok($$ select public.claim_web_answers() $$, 'RD001', 'not_signed_in',
  'no signed-in caller: not_signed_in');


-- Done when 6: Riley signs in with Hide My Email, and proves the web's email in the app -------------------------

set local role authenticated;
select pg_temp.act_as(4);
select is(public.claim_web_answers(), '{}'::uuid[],
  'Riley''s account email isn''t the one proven on the web: nothing claimed at sign-in');
reset role;
set local role service_role;
select throws_ok(
  $$ select public.account_send_code(gen_random_uuid(), 'hidden.riley@example.test', '192.0.2.20') $$,
  'RD001', 'not_signed_in', 'a code for an account that doesn''t exist: not_signed_in');
select set_config('test.morgan',
  public.account_send_code(pg_temp.p(6), 'someone.else@example.test', '192.0.2.21') ->> 'email_code', true);
select set_config('test.riley',
  public.account_send_code(pg_temp.p(4), 'Hidden.Riley@example.test', '192.0.2.20') ->> 'email_code', true);
reset role;
set local role authenticated;
select pg_temp.act_as(6);
select is(public.claim_web_answers_with_code('hidden.riley@example.test', pg_temp.s('morgan')),
  '{"status": "wrong_code"}'::jsonb,
  'Morgan, with their own code, can''t claim another email: wrong_code, learning nothing');
select is(public.claim_web_answers_with_code('someone.else@example.test', pg_temp.s('morgan')),
  '{"status": "claimed", "event_ids": []}'::jsonb,
  'their own email, with no web answers: claimed, nothing');
select pg_temp.act_as(4);
select throws_ok($$ select public.claim_web_answers_with_code('nope', '000000') $$,
  '23514', 'invalid_email', 'not an email: invalid_email');
select is(public.claim_web_answers_with_code('hidden.riley@example.test', pg_temp.s('morgan')),
  '{"status": "wrong_code"}'::jsonb, 'someone else''s code: wrong_code');
select is(public.claim_web_answers_with_code('HIDDEN.riley@example.test', pg_temp.s('riley')),
  jsonb_build_object('status', 'claimed', 'event_ids', jsonb_build_array(pg_temp.p(9001))),
  'Riley''s code: the Picnic is claimed');
select is(public.claim_web_answers_with_code('hidden.riley@example.test', pg_temp.s('riley')),
  '{"status": "wrong_code"}'::jsonb, 'the code is used up');
reset role;
select results_eq(
  $$ select r.response from public.rsvps r where r.event_id = pg_temp.p(9001) and r.user_id = pg_temp.p(4) $$,
  $$ values ('maybe'::text) $$, 'Riley''s answer from the web is saved');

-- Someone who already reaches the event: the row goes, their own answer stays.
set local role service_role;
select set_config('test.sam_guest',
  public.guest_answer(pg_temp.s('link'), null, 'Sam again', 'no', 0, '192.0.2.30') ->> 'token', true);
select set_config('test.sam_code',
  public.guest_send_code(pg_temp.s('link'), pg_temp.s('sam_guest'), 'sam@example.test', '192.0.2.30') ->> 'email_code',
  true);
select is(
  public.guest_check_code(pg_temp.s('link'), pg_temp.s('sam_guest'), 'sam@example.test',
                          pg_temp.s('sam_code'), '192.0.2.30'),
  '{"status": "proven"}'::jsonb, 'the host answers their own link from another browser and proves their email');
reset role;
set local role authenticated;
select pg_temp.act_as(1);
select is(public.claim_web_answers(), array[pg_temp.p(9001)], 'Sam''s sign-in claims it');
reset role;
select is((select count(*)::int from public.event_guests where name = 'Sam again'), 0,
  'Sam already reaches the Picnic: the guest row is deleted');


-- claim_guest still works as before ------------------------------------------------------------------

set local role service_role;
select set_config('test.casey_proof',
  public.guest_send_code(pg_temp.s('link'), pg_temp.s('casey'), 'casey.web@example.test', '192.0.2.40') ->> 'email_code',
  true);
select is(
  public.guest_check_code(pg_temp.s('link'), pg_temp.s('casey'), 'casey.web@example.test',
                          pg_temp.s('casey_proof'), '192.0.2.40'),
  '{"status": "proven"}'::jsonb, 'Casey proves an email too');
reset role;
insert into public.profiles (id, display_name, birth_month, birth_day) values (pg_temp.p(5), 'Casey', 4, 4);
set local role authenticated;
select pg_temp.act_as(5);
select is(public.claim_guest(pg_temp.s('link'), pg_temp.s('casey')), pg_temp.p(9001),
  'Casey opens Rounds from the page instead: claim_guest claims the row');
reset role;
select results_eq(
  $$ select g.user_id, g.token_hash, g.proven_email from public.event_guests g where g.name = 'Casey' $$,
  $$ values (pg_temp.p(5), null::bytea, null::text) $$,
  'with the token and the proven email cleared');


-- The link preview -----------------------------------------------------------------------------------

set local role service_role;
select is(public.guest_preview(lower(pg_temp.s('link'))), '{"status": "live", "title": "Picnic"}'::jsonb,
  'a live link: its name, and only its name');
select is(public.guest_preview('ZZZZZZZZ'), '{"status": "plain"}'::jsonb, 'an unknown code: plain');
reset role;
select is((select count(*)::int from public.rate_counts where kind = 'guest_preview_misses'), 1,
  'and a miss is counted for every address together');
insert into public.rate_counts (kind, address_hash)
select 'guest_preview_misses', sha256(convert_to('guest_preview', 'UTF8')) from generate_series(1, 199);
set local role service_role;
select is(public.guest_preview(pg_temp.s('link')), '{"status": "plain"}'::jsonb,
  'over the misses limit, even a live link previews plain');
reset role;
delete from public.rate_counts where kind = 'guest_preview_misses';
set local role authenticated;
select pg_temp.act_as(1);
select public.cancel_event(pg_temp.p(9001));
reset role;
set local role service_role;
select is(public.guest_preview(pg_temp.s('link')), '{"status": "plain"}'::jsonb, 'a cancelled event: plain');
reset role;


-- join_group counts only wrong invite codes by address -------------------------------------------------------

insert into public.rate_counts (kind, address_hash)
select 'guest_answers', sha256(convert_to('203.0.113.77', 'UTF8')) from generate_series(1, 12);
set local role authenticated;
select pg_temp.act_as(2);
select set_config('test.group', public.start_group('Jordan''s crew')::text, true);
select set_config('test.invite',
  (select g.code from public.group_invite(pg_temp.s('group')::uuid) g), true);
select pg_temp.act_as(7);
select set_config('request.headers', '{"cf-connecting-ip": "203.0.113.77"}', true);
select is(public.join_group(pg_temp.s('invite')), pg_temp.s('group')::uuid,
  'twelve guest answers from an address don''t count as wrong invite codes');

select * from finish();
rollback;
