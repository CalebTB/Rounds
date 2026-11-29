-- The wish list's rules: one note and up to ten link tiles, each an http or
-- https link and an optional name (decision 6). Nothing is fetched.
--
-- The note follows events.note's rules, compared as the database holds them.
-- A link name follows groups.name's four rules, and check_wish_links is
-- checked to carry groups.name's character classes exactly. The writes go
-- straight to the table, as the owner (Jordan), as the app sends them.
begin;
create extension if not exists pgtap with schema extensions;
select plan(48);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2);
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.swap', public.create_event(current_setting('test.usuals')::uuid,
    'Holiday swap', event_starts_on => '2026-12-19', secret_santa_on => true)::text, true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
reset role;

-- The limits --------------------------------------------------------------------------

select results_eq(
  $$ select key, value from public.app_config
      where key in ('wish_note_max_length', 'wish_links_max_count',
                    'wish_link_name_max_length', 'wish_link_url_max_length')
      order by key $$,
  $$ values ('wish_link_name_max_length', '60'::jsonb), ('wish_link_url_max_length', '2000'::jsonb),
            ('wish_links_max_count', '10'::jsonb), ('wish_note_max_length', '500'::jsonb) $$,
  'app_config: a note of 500, ten links, a link name of 60 and a link of 2000 characters'
);

-- The same rules as events.note and groups.name -----------------------------------------

select is(
  (select count(*)::int
     from (values ('trimmed'), ('no_control'), ('no_direction_override'), ('visible')) rule (name)
     join pg_constraint w on w.conname = 'ss_wishes_note_' || rule.name
                         and w.conrelid = 'public.ss_wishes'::regclass
     join pg_constraint e on e.conname = 'events_note_' || rule.name
                         and e.conrelid = 'public.events'::regclass
    where pg_get_constraintdef(w.oid) = pg_get_constraintdef(e.oid)),
  4,
  'ss_wishes.note has events.note''s four rules, character for character'
);

-- Each of groups.name's three character classes, as the database holds it,
-- appears in check_wish_links as it stands.
select is(
  (select count(*)::int
     from (values ('one_line'), ('no_direction_override'), ('visible')) rule (name)
     join pg_constraint g on g.conname = 'groups_name_' || rule.name
                         and g.conrelid = 'public.groups'::regclass
    where position(
            substring(pg_get_constraintdef(g.oid) from '''(.*)''::text')
            in (select prosrc from pg_proc where oid = 'public.check_wish_links()'::regprocedure)) > 0),
  3,
  'a link name is checked with groups.name''s character classes, character for character'
);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

insert into public.ss_wishes (event_id, user_id)
values (current_setting('test.swap')::uuid, '00000000-0000-4000-8000-000000000002');

select results_eq(
  $$ select note, links from public.ss_wishes $$,
  $$ values (null::text, '[]'::jsonb) $$,
  'an empty wish list is a null note and no links'
);

-- The note --------------------------------------------------------------------------------

select lives_ok(
  $$ update public.ss_wishes set note = E'Wool socks\nA new card game' $$,
  'a note may run to several lines');
select lives_ok(
  $$ update public.ss_wishes set note = repeat('a', 500) $$,
  'a note of 500 characters is allowed');
select throws_ok(
  $$ update public.ss_wishes set note = repeat('a', 501) $$,
  '23514', 'note is longer than 500 characters', 'a note of 501 characters is refused');
select throws_ok(
  $$ update public.ss_wishes set note = ' socks' $$,
  '23514', 'new row for relation "ss_wishes" violates check constraint "ss_wishes_note_trimmed"',
  'an untrimmed note is refused');
select throws_ok(
  $$ update public.ss_wishes set note = E'socks\u0007' $$,
  '23514', null, 'a note with a control character is refused');
select throws_ok(
  $$ update public.ss_wishes set note = E'socks ‮skcos' $$,
  '23514', 'new row for relation "ss_wishes" violates check constraint "ss_wishes_note_no_direction_override"',
  'a note with a text-direction control is refused');
select throws_ok(
  $$ update public.ss_wishes set note = E'​' $$,
  '23514', 'new row for relation "ss_wishes" violates check constraint "ss_wishes_note_visible"',
  'a note with nothing that shows is refused');
select lives_ok(
  $$ update public.ss_wishes set note = null $$, 'the note can be cleared');

-- Links that are allowed -------------------------------------------------------------------

select lives_ok(
  $$ update public.ss_wishes set links =
       '[{"url": "https://example.com/grill", "name": "Grill set"}, {"url": "http://example.com/socks"}]' $$,
  'an https link with a name, and an http link without one');
select lives_ok(
  $$ update public.ss_wishes set links = '[{"url": "HTTPS://Example.com", "name": null}]' $$,
  'the scheme in any case, and a null name for none');
select lives_ok(
  $$ update public.ss_wishes set links = '[]' $$, 'no links');
select lives_ok(
  $$ update public.ss_wishes set links = (
       select jsonb_agg(jsonb_build_object('url', 'https://example.com/' || i)) from generate_series(1, 10) i) $$,
  'ten links are allowed');
select lives_ok(
  $$ update public.ss_wishes set links = jsonb_build_array(
       jsonb_build_object('url', 'https://example.com/a', 'name', repeat('n', 60))) $$,
  'a link name of 60 characters is allowed');
select lives_ok(
  $$ update public.ss_wishes set links = jsonb_build_array(
       jsonb_build_object('url', 'https://example.com/' || repeat('a', 1980))) $$,
  'a link of 2000 characters is allowed');
select lives_ok(
  $$ update public.ss_wishes set links = jsonb_build_array(
       jsonb_build_object('url', 'https://example.com/a?b=c#d', 'name', 'Grill set, the big one')) $$,
  'a link with a query and a fragment');

-- Links that are refused -------------------------------------------------------------------

select throws_ok(
  $$ update public.ss_wishes set links = (
       select jsonb_agg(jsonb_build_object('url', 'https://example.com/' || i)) from generate_series(1, 11) i) $$,
  '23514', 'links has more than 10 links', 'eleven links are refused');
select throws_ok(
  $$ update public.ss_wishes set links = '{"url": "https://example.com"}' $$,
  '23514', 'links is not a list', 'links that aren''t a list are refused');
select throws_ok(
  $$ update public.ss_wishes set links = 'null' $$,
  '23514', 'links is not a list', 'a JSON null for links is refused');
select throws_ok(
  $$ update public.ss_wishes set links = null $$,
  '23514', 'links is not a list', 'no links is an empty list, not a null');
select throws_ok(
  $$ update public.ss_wishes set links = '["https://example.com"]' $$,
  '23514', 'a link is not {"url": text, "name": text or null}', 'a link that is only a string is refused');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"name": "Grill set"}]' $$,
  '23514', 'a link is not {"url": text, "name": text or null}', 'a link with no url is refused');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"url": 42}]' $$,
  '23514', 'a link is not {"url": text, "name": text or null}', 'a url that isn''t text is refused');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"url": "https://example.com", "name": 7}]' $$,
  '23514', 'a link is not {"url": text, "name": text or null}', 'a name that isn''t text is refused');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"url": "https://example.com", "image": "https://x.test/a.png"}]' $$,
  '23514', 'a link is not {"url": text, "name": text or null}', 'a link with anything else in it is refused');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"url": "ftp://example.com/file"}]' $$,
  '23514', 'a link is not an http or https address', 'an ftp link is refused');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"url": "javascript:alert(1)"}]' $$,
  '23514', 'a link is not an http or https address', 'a javascript: link is refused');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"url": "example.com"}]' $$,
  '23514', 'a link is not an http or https address', 'a link with no scheme is refused');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"url": "https://"}]' $$,
  '23514', 'a link is not an http or https address', 'a link with no site is refused');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"url": "https://example.com/a b"}]' $$,
  '23514', 'a link is not an http or https address', 'a link with a space is refused');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"url": " https://example.com"}]' $$,
  '23514', 'a link is not an http or https address', 'an untrimmed link is refused');
select throws_ok(
  $$ update public.ss_wishes set links = jsonb_build_array(jsonb_build_object('url', E'https://example.com/‮gnp.exe')) $$,
  '23514', 'a link is not an http or https address', 'a link with a text-direction control is refused');
select throws_ok(
  $$ update public.ss_wishes set links = jsonb_build_array(
       jsonb_build_object('url', 'https://example.com/' || repeat('a', 1981))) $$,
  '23514', 'a link is longer than 2000 characters', 'a link of 2001 characters is refused');
select throws_ok(
  $$ update public.ss_wishes set links = jsonb_build_array(
       jsonb_build_object('url', 'https://example.com/a', 'name', repeat('n', 61))) $$,
  '23514', 'a link name is longer than 60 characters', 'a link name of 61 characters is refused');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"url": "https://example.com", "name": ""}]' $$,
  '23514', 'a link name breaks ss_wishes_link_name_trimmed', 'an empty link name is refused; leave it out');
select throws_ok(
  $$ update public.ss_wishes set links = '[{"url": "https://example.com", "name": "Grill set "}]' $$,
  '23514', 'a link name breaks ss_wishes_link_name_trimmed', 'an untrimmed link name is refused');
select throws_ok(
  $$ update public.ss_wishes set links = jsonb_build_array(
       jsonb_build_object('url', 'https://example.com', 'name', E'Grill\nset')) $$,
  '23514', 'a link name breaks ss_wishes_link_name_one_line', 'a link name of two lines is refused');
select throws_ok(
  $$ update public.ss_wishes set links = jsonb_build_array(
       jsonb_build_object('url', 'https://example.com', 'name', E'Grill set')) $$,
  '23514', 'a link name breaks ss_wishes_link_name_one_line', 'a link name with a line separator is refused');
select throws_ok(
  $$ update public.ss_wishes set links = jsonb_build_array(
       jsonb_build_object('url', 'https://example.com', 'name', E'Grill ‮tes')) $$,
  '23514', 'a link name breaks ss_wishes_link_name_no_direction_override',
  'a link name with a text-direction control is refused');
select throws_ok(
  $$ update public.ss_wishes set links = jsonb_build_array(
       jsonb_build_object('url', 'https://example.com', 'name', E'​‍')) $$,
  '23514', 'a link name breaks ss_wishes_link_name_visible', 'a link name with nothing that shows is refused');
select throws_ok(
  $$ update public.ss_wishes set links = jsonb_build_array(
       jsonb_build_object('url', 'https://example.com/a'),
       jsonb_build_object('url', 'mailto:me@example.com')) $$,
  '23514', 'a link is not an http or https address', 'one bad link refuses the whole list');

select results_eq(
  $$ select links from public.ss_wishes $$,
  $$ values ('[{"url": "https://example.com/a?b=c#d", "name": "Grill set, the big one"}]'::jsonb) $$,
  'every refused list left the saved one as it was'
);

-- A lowered limit -------------------------------------------------------------------------
-- Saving the note doesn't recheck links that didn't change, as
-- enforce_max_length does for text.

select lives_ok(
  $$ update public.ss_wishes set links = (
       select jsonb_agg(jsonb_build_object('url', 'https://example.com/' || i)) from generate_series(1, 10) i) $$,
  'Jordan saves ten links');
reset role;
update public.app_config set value = '5' where key = 'wish_links_max_count';
set local role authenticated;
select lives_ok(
  $$ update public.ss_wishes set note = 'Socks', links = links $$,
  'under a lowered limit, the note still saves with the links unchanged');
select throws_ok(
  $$ update public.ss_wishes set links = links || '[{"url": "https://example.com/11"}]' $$,
  '23514', 'links has more than 5 links', 'but changed links are checked against it');
reset role;

select * from finish();
rollback;
