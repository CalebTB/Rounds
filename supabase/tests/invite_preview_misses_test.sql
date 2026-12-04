-- invite_preview's limits on wrong codes (Sprint 13): per network address and
-- for all addresses together; and invite_preview_misses, which nobody reads
-- or writes from the app.
--
-- Sam starts The Usuals, code K7Q2XM, set by hand; Riley starts Book Club,
-- whose old invite EXP2XM expired. Taylor has a profile and no group. The
-- limits are 10 misses per address and 200 for all, in 60 minutes, from
-- app_config. The window is tested by moving missed_at into the past, never
-- by waiting: inside one test every now() is the same moment. Each address is
-- set in request.headers, as PostgREST sets it. In x-forwarded-for the first
-- entry is the client's own (spoofable) and the last the gateway's.
begin;
create extension if not exists pgtap with schema extensions;
select plan(43);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000007', 'Taylor', 6, 6);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform public.group_invite(current_setting('test.usuals')::uuid);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform set_config('test.book', public.start_group('Book Club')::text, true); end $$;

reset role;
update public.group_invites set code = 'K7Q2XM'
 where group_id = current_setting('test.usuals')::uuid;
insert into public.group_invites (group_id, code, created_by, created_at, expires_at)
values (current_setting('test.book')::uuid, 'EXP2XM', '00000000-0000-4000-8000-000000000004',
        now() - interval '8 days', now() - interval '1 day');

-- Helper for the tests below: n calls with one code, the statuses in order.
create function pg_temp.lookups(code text, n integer)
returns text
language plpgsql
as $$
declare
  outcomes text := '';
begin
  for i in 1 .. n loop
    outcomes := outcomes || (select p.status from public.invite_preview(code) p) || ' ';
  end loop;
  return btrim(outcomes);
end;
$$;
grant execute on function pg_temp.lookups(text, integer) to anon, authenticated;

select results_eq(
  $$ select key, value from public.app_config
      where key like 'invite_preview_misses_%' order by key $$,
  $$ values ('invite_preview_misses_all_max_count', '200'::jsonb),
            ('invite_preview_misses_max_count', '10'::jsonb),
            ('invite_preview_misses_window_minutes', '60'::jsonb) $$,
  'the limits are 10 misses per address and 200 for all, in 60 minutes, in app_config'
);


-- Below the limit, then over it, signed out -------------------------------------

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
set local request.headers to '{"x-forwarded-for": "6.6.6.6, 198.51.100.7"}';

select is(
  pg_temp.lookups('ZZZZZZ', 9),
  'unknown unknown unknown unknown unknown unknown unknown unknown unknown',
  '9 wrong codes from one address are each unknown'
);
select is(
  (select status from public.invite_preview('K7Q2XM')),
  'live',
  'after 9 misses the right code still shows'
);
select is(
  pg_temp.lookups('EXP2XM', 5),
  'expired expired expired expired expired',
  'an expired code is answered, and isn''t a miss'
);
select is(
  (select status from public.invite_preview('YYYYYY')),
  'unknown',
  'the 10th miss is still answered'
);
select throws_ok(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  'RD046', 'too_many_preview_tries',
  'over the limit, the right code is refused with RD046'
);
select throws_ok(
  $$ select * from public.invite_preview('EXP2XM') $$,
  'RD046', 'too_many_preview_tries',
  'over the limit, an expired code is refused too'
);
select throws_ok(
  $$ select * from public.invite_preview('ZZZZZZ') $$,
  'RD046', 'too_many_preview_tries',
  'over the limit, a wrong code is refused'
);


-- Which header is the address ---------------------------------------------------

set local request.headers to '{"x-forwarded-for": "1.2.3.4, 198.51.100.7"}';
select throws_ok(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  'RD046', 'too_many_preview_tries',
  'a new spoofed first entry in x-forwarded-for doesn''t reset the count'
);
set local request.headers to '{"x-forwarded-for": "198.51.100.7"}';
select throws_ok(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  'RD046', 'too_many_preview_tries',
  'nor does dropping it: the last entry is the address'
);
set local request.headers to '{"x-forwarded-for": "5.5.5.5,  198.51.100.7  "}';
select throws_ok(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  'RD046', 'too_many_preview_tries',
  'the address is trimmed'
);
set local request.headers to '{"x-forwarded-for": "198.51.100.7, 198.51.100.8"}';
select is(
  (select status from public.invite_preview('K7Q2XM')),
  'live',
  'the refused address as a first entry, before another address, isn''t refused'
);
set local request.headers to '{"cf-connecting-ip": "198.51.100.7", "x-forwarded-for": "198.51.100.8"}';
select throws_ok(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  'RD046', 'too_many_preview_tries',
  'cf-connecting-ip comes before x-forwarded-for'
);
set local request.headers to '{"cf-connecting-ip": "198.51.100.8", "x-forwarded-for": "198.51.100.7"}';
select is(
  (select status from public.invite_preview('K7Q2XM')),
  'live',
  'so a refused x-forwarded-for doesn''t matter beside a cf-connecting-ip'
);
set local request.headers to '{"x-real-ip": "198.51.100.7"}';
select throws_ok(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  'RD046', 'too_many_preview_tries',
  'with neither, x-real-ip is the address'
);
set local request.headers to '{"x-forwarded-for": "198.51.100.8", "x-real-ip": "198.51.100.7"}';
select is(
  (select status from public.invite_preview('K7Q2XM')),
  'live',
  'x-real-ip is only used with no x-forwarded-for'
);


-- Signed in from the refused address, and another address -----------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
set local request.headers to '{"x-forwarded-for": "198.51.100.7"}';
select throws_ok(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  'RD046', 'too_many_preview_tries',
  'signed in from the refused address, Taylor is refused too: the address is the key'
);
set local request.headers to '{"x-forwarded-for": "198.51.100.9"}';
select is(
  pg_temp.lookups('ZZZZZZ', 10),
  'unknown unknown unknown unknown unknown unknown unknown unknown unknown unknown',
  'signed in from another address, 10 misses are answered'
);
select throws_ok(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  'RD046', 'too_many_preview_tries',
  'and the 11th lookup is refused'
);


-- What is stored ------------------------------------------------------------------

reset role;
select is(
  (select count(*) from public.invite_preview_misses
    where address_hash = sha256(convert_to('198.51.100.7', 'UTF8'))),
  10::bigint,
  '10 misses are stored for the refused address: refusals and expired codes aren''t counted'
);
select is(
  (select count(*) from public.invite_preview_misses
    where address_hash in (sha256(convert_to('6.6.6.6', 'UTF8')),
                           sha256(convert_to('1.2.3.4', 'UTF8')))),
  0::bigint,
  'nothing is stored against a spoofed first entry'
);
select is(
  (select count(*) from public.invite_preview_misses
    where address_hash in (convert_to('198.51.100.7', 'UTF8'), convert_to('198.51.100.9', 'UTF8'))),
  0::bigint,
  'only a hash of the address is stored, never the address'
);


-- The window, and pruning -----------------------------------------------------------

update public.invite_preview_misses set missed_at = now() - interval '61 minutes'
 where address_hash = sha256(convert_to('198.51.100.7', 'UTF8'));
insert into public.invite_preview_misses (address_hash, missed_at)
select sha256(convert_to('192.0.2.50', 'UTF8')), now() - interval '2 hours'
  from generate_series(1, 3);

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
set local request.headers to '{"x-forwarded-for": "198.51.100.7"}';
select is(
  (select status from public.invite_preview('K7Q2XM')),
  'live',
  'once the misses are older than the window, the address is let back in'
);
select is(
  (select status from public.invite_preview('WWWWWW')),
  'unknown',
  'and a new miss is answered'
);

reset role;
select is(
  (select count(*) from public.invite_preview_misses
    where address_hash = sha256(convert_to('198.51.100.7', 'UTF8'))),
  1::bigint,
  'a new miss prunes its address''s misses that left the window'
);
select is(
  (select count(*) from public.invite_preview_misses
    where address_hash = sha256(convert_to('192.0.2.50', 'UTF8'))),
  0::bigint,
  'and other addresses'' old misses too'
);


-- No address at all ------------------------------------------------------------------

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
set local request.headers to '{}';
select is(
  pg_temp.lookups('ZZZZZZ', 10),
  'unknown unknown unknown unknown unknown unknown unknown unknown unknown unknown',
  'with no address header, 10 misses are answered'
);
select throws_ok(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  'RD046', 'too_many_preview_tries',
  'then the next lookup with no address is refused'
);
set local request.headers to '';
select throws_ok(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  'RD046', 'too_many_preview_tries',
  'every caller with no address shares one count: the limit fails closed'
);
set local request.headers to '{"x-forwarded-for": "198.51.100.10"}';
select is(
  (select status from public.invite_preview('K7Q2XM')),
  'live',
  'a caller with an address isn''t held up by them'
);


-- The limit for all addresses --------------------------------------------------------

-- Fill the window to 199 misses, one per made-up address, so no address is
-- near its own limit.
reset role;
insert into public.invite_preview_misses (address_hash)
select sha256(convert_to('192.0.2.' || i || '.spread', 'UTF8'))
  from generate_series(1, 199 - (
    select count(*)::integer from public.invite_preview_misses
     where missed_at > now() - interval '60 minutes')) i;
select is(
  (select count(*) from public.invite_preview_misses
    where missed_at > now() - interval '60 minutes'),
  199::bigint,
  '199 misses in the window, from many addresses'
);

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
set local request.headers to '{"x-forwarded-for": "198.51.100.20"}';
select is(
  (select status from public.invite_preview('VVVVVV')),
  'unknown',
  'the 200th miss, from a fresh address, is answered'
);
set local request.headers to '{"x-forwarded-for": "198.51.100.21"}';
select throws_ok(
  $$ select * from public.invite_preview('K7Q2XM') $$,
  'RD046', 'too_many_preview_tries',
  'then the right code from a fresh address is refused: all addresses are over the limit'
);
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select * from public.invite_preview('EXP2XM') $$,
  'RD046', 'too_many_preview_tries',
  'signed in too, any code'
);

reset role;
update public.invite_preview_misses set missed_at = now() - interval '61 minutes';
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select is(
  (select status from public.invite_preview('K7Q2XM')),
  'live',
  'once the misses leave the window, lookups are answered again'
);


-- The table: nobody reads or writes it from the app -------------------------------------

reset role;
select ok(
  (select relrowsecurity from pg_catalog.pg_class
    where oid = 'public.invite_preview_misses'::regclass),
  'row-level security is on for invite_preview_misses'
);
select is_empty(
  $$ select privilege_type from information_schema.role_table_grants
      where table_schema = 'public' and table_name = 'invite_preview_misses'
        and grantee in ('anon', 'authenticated', 'PUBLIC') $$,
  'anon, authenticated and PUBLIC have no privilege on invite_preview_misses'
);

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select count(*) from public.invite_preview_misses $$,
  '42501', null,
  'signed out, the misses can''t be read'
);
select throws_ok(
  $$ insert into public.invite_preview_misses (address_hash)
     values (sha256(convert_to('198.51.100.7', 'UTF8'))) $$,
  '42501', null,
  'signed out, a miss can''t be written'
);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ delete from public.invite_preview_misses $$,
  '42501', null,
  'signed in with no group (Taylor), the misses can''t be cleared'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select count(*) from public.invite_preview_misses $$,
  '42501', null,
  'a group member (Sam) can''t read the misses'
);
select throws_ok(
  $$ insert into public.invite_preview_misses (address_hash)
     values (sha256(convert_to('198.51.100.7', 'UTF8'))) $$,
  '42501', null,
  'a group member can''t write a miss'
);
select throws_ok(
  $$ update public.invite_preview_misses set missed_at = now() - interval '1 day' $$,
  '42501', null,
  'a group member can''t move a miss out of the window'
);

select * from finish();
rollback;
