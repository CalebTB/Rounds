-- Pay links (Sprint 10): set_pay_links, and the rules on profiles.venmo,
-- cashapp and zelle. Who reads them is in money_access_test.sql.
--
-- The Usuals: Sam (owner) and Jordan. Taylor is signed in with no profile.
begin;
create extension if not exists pgtap with schema extensions;
select plan(27);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select is(
  public.set_pay_links('  @jordan-k ', ' $jordan_k', '  jordan@example.com  '),
  '{"venmo": "jordan-k", "cashapp": "jordan_k", "zelle": "jordan@example.com"}'::jsonb,
  'Jordan saves all three: trimmed, the @ and $ taken off, and returned as saved');
select results_eq(
  $$ select venmo, cashapp, zelle from public.profiles where id = auth.uid() $$,
  $$ values ('jordan-k'::text, 'jordan_k'::text, 'jordan@example.com'::text) $$,
  'they are on his profile');
reset role;
select results_eq(
  $$ select venmo, cashapp, zelle from public.profiles
      where id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values (null::text, null::text, null::text) $$,
  'nobody else''s profile changes');
set local role authenticated;

select is(
  public.set_pay_links('@ jordan-k', null, '(555) 123-4567'),
  '{"venmo": "jordan-k", "cashapp": null, "zelle": "(555) 123-4567"}'::jsonb,
  'null clears Cash App; a space after the @ goes too; Zelle can be a phone number as typed');
select is(
  public.set_pay_links('', '   ', '@'),
  '{"venmo": null, "cashapp": null, "zelle": "@"}'::jsonb,
  'empty or blank clears a link');
select is(
  public.set_pay_links('@', '$', null),
  '{"venmo": null, "cashapp": null, "zelle": null}'::jsonb,
  'an @ or $ alone is nothing, so clears it');
select is(
  public.set_pay_links('JordanK_99', 'JK99', 'j@example.com'),
  '{"venmo": "JordanK_99", "cashapp": "JK99", "zelle": "j@example.com"}'::jsonb,
  'letters, digits and _ are kept as typed');

select throws_ok($$ select public.set_pay_links('jordan k', null, null) $$, '23514', null,
  'a Venmo name with a space is refused');
select throws_ok($$ select public.set_pay_links('jo@rdan', null, null) $$, '23514', null,
  'a Venmo name with an @ inside is refused');
select throws_ok($$ select public.set_pay_links('@@jordan', null, null) $$, '23514', null,
  'only one @ comes off');
select throws_ok($$ select public.set_pay_links('jordan?amount=5', null, null) $$, '23514', null,
  'a Venmo name that would change the link is refused');
select throws_ok($q$ select public.set_pay_links(null, '$$jordank', null) $q$, '23514', null,
  'only one $ comes off a cashtag');
select throws_ok($$ select public.set_pay_links(null, 'jordan k', null) $$, '23514', null,
  'a cashtag with a space is refused');
select throws_ok($$ select public.set_pay_links(null, 'jördan', null) $$, '23514', null,
  'a cashtag with a letter outside A to Z is refused');
select throws_ok($$ select public.set_pay_links(null, null, E'jordan@\nexample.com') $$, '23514', null,
  'a Zelle handle on two lines is refused');
select throws_ok($$ select public.set_pay_links(null, null, E'jordan‮@example.com') $$, '23514', null,
  'a Zelle handle with a text-direction control is refused');
select throws_ok($$ select public.set_pay_links(null, null, E'​') $$, '23514', null,
  'a Zelle handle with nothing that shows is refused');
select throws_ok($$ select public.set_pay_links(repeat('j', 101), null, null) $$,
  '23514', 'venmo is longer than 100 characters', 'Venmo at most pay_link_max_length');
select throws_ok($$ select public.set_pay_links(null, repeat('j', 101), null) $$,
  '23514', 'cashapp is longer than 100 characters', 'Cash App too');
select throws_ok($$ select public.set_pay_links(null, null, repeat('j', 101)) $$,
  '23514', 'zelle is longer than 100 characters', 'Zelle too');
select lives_ok(
  $$ select public.set_pay_links(repeat('j', 100), repeat('j', 100), repeat('j', 100)) $$,
  '100 characters each is fine');
select is(
  (select (value #>> '{}')::int from public.app_config where key = 'pay_link_max_length'),
  100, 'the limit the app shows lives in app_config');
select results_eq(
  $$ select char_length(venmo), char_length(cashapp), char_length(zelle)
       from public.profiles where id = auth.uid() $$,
  $$ values (100, 100, 100) $$,
  'and was saved');
select throws_ok($$ select public.set_pay_links('@fine', 'bad name', null) $$, '23514', null,
  'one bad link refuses the whole save (the last check shows the good one wasn''t kept)');

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok($$ select public.set_pay_links('taylor', null, null) $$,
  'RD002', 'no_profile', 'Taylor, with no profile, has nowhere to save them');

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok($$ select public.set_pay_links('x', null, null) $$,
  'RD001', 'not_signed_in', 'nobody signed in is refused');

reset role;
select results_eq(
  $$ select char_length(venmo), char_length(cashapp), char_length(zelle)
       from public.profiles where id = '00000000-0000-4000-8000-000000000002' $$,
  $$ values (100, 100, 100) $$,
  'Jordan''s links are as he last saved them');

select * from finish();
rollback;
