-- The text rules on events: the title, place name and address follow
-- Sprint 1's four name rules, character for character, and the note follows
-- them too, except that it may run to several lines.
--
-- The rules are compared with groups.name's as the database holds them, so a
-- character dropped from one copy shows here. The writes go straight to the
-- table, as the host (Sam), so nothing is trimmed for them first.
begin;
create extension if not exists pgtap with schema extensions;
select plan(39);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14);
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin perform set_config('test.usuals', public.start_group('The Usuals')::text, true); end $$;
reset role;

-- The same rules as groups.name ----------------------------------------------------------

create temp table same_rule as
select c.conname,
       replace(pg_get_constraintdef(c.oid), '((' || col.name || ' ', '((name ')
         = pg_get_constraintdef(g.oid) as same
  from (values ('title'), ('place_name'), ('address'), ('note')) as col (name)
 cross join (values ('trimmed'), ('one_line'), ('no_direction_override'), ('visible')) as rule (name)
  join pg_constraint c on c.conname = 'events_' || col.name || '_' || rule.name
                      and c.conrelid = 'public.events'::regclass
  join pg_constraint g on g.conname = 'groups_name_' || rule.name
                      and g.conrelid = 'public.groups'::regclass;

select is((select same from same_rule where conname = 'events_title_trimmed'), true,
  'events.title is trimmed, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_title_one_line'), true,
  'events.title is one line, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_title_no_direction_override'), true,
  'events.title has no text-direction control, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_title_visible'), true,
  'events.title has a character that shows, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_place_name_trimmed'), true,
  'events.place_name is trimmed, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_place_name_one_line'), true,
  'events.place_name is one line, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_place_name_no_direction_override'), true,
  'events.place_name has no text-direction control, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_place_name_visible'), true,
  'events.place_name has a character that shows, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_address_trimmed'), true,
  'events.address is trimmed, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_address_one_line'), true,
  'events.address is one line, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_address_no_direction_override'), true,
  'events.address has no text-direction control, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_address_visible'), true,
  'events.address has a character that shows, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_note_trimmed'), true,
  'events.note is trimmed, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_note_no_direction_override'), true,
  'events.note has no text-direction control, by the same rule as groups.name');
select is((select same from same_rule where conname = 'events_note_visible'), true,
  'events.note has a character that shows, by the same rule as groups.name');
select is((select count(*)::int from same_rule where conname = 'events_note_one_line'), 0,
  'events.note has no one-line rule: it may run to several lines');

select trigger_is('public', 'events', 'events_title_max_length', 'public', 'enforce_max_length',
  'events.title is capped by enforce_max_length');
select trigger_is('public', 'events', 'events_place_name_max_length', 'public', 'enforce_max_length',
  'events.place_name is capped by enforce_max_length');
select trigger_is('public', 'events', 'events_address_max_length', 'public', 'enforce_max_length',
  'events.address is capped by enforce_max_length');
select trigger_is('public', 'events', 'events_note_max_length', 'public', 'enforce_max_length',
  'events.note is capped by enforce_max_length');

-- Straight to the table, as the host ------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on)
     values (current_setting('test.usuals')::uuid, auth.uid(), ' Swap', '2026-12-31') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_trimmed"',
  'an untrimmed title written straight to the table is refused'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, place_name)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31', '') $$,
  '23514', 'new row for relation "events" violates check constraint "events_place_name_trimmed"',
  'an empty place name is refused; no place is null'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, address)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31', '12 Elm St ') $$,
  '23514', 'new row for relation "events" violates check constraint "events_address_trimmed"',
  'an untrimmed address is refused'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, address)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31', U&'\00A0\200B') $$,
  '23514', null,
  'an address with nothing that shows is refused'
);
select lives_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, place_name, address)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31',
             U&'Caf\00E9 \00DCber \+01F37B', U&'\4E0A\6D77\5E02 1 \53F7') $$,
  'a place name and an address with accents, an emoji and Chinese are accepted'
);

select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, note)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31', '') $$,
  '23514', 'new row for relation "events" violates check constraint "events_note_trimmed"',
  'an empty note is refused; no note is null'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, note)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31', E'Bring a gift\n') $$,
  '23514', 'new row for relation "events" violates check constraint "events_note_trimmed"',
  'a note ending in a line break is refused'
);
select lives_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, note)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31',
             E'Bring a gift.\n\nUnder $30.') $$,
  'a note on several lines, with a blank line, is accepted'
);
select lives_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, note)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31',
             E'Bring:\r\n\t- a gift\r\n\t- a snack') $$,
  'a note with Windows line breaks and tabs, as pasted, is accepted'
);
select lives_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, note)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31',
             U&'Bring a gift\2028Under $30\2029See you') $$,
  'a note with Unicode line and paragraph separators is accepted'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, note)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31', U&'Bring\001B[31m a gift') $$,
  '23514', 'new row for relation "events" violates check constraint "events_note_no_control"',
  'an escape character in a note is refused'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, note)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31', U&'Bring\007F a gift') $$,
  '23514', 'new row for relation "events" violates check constraint "events_note_no_control"',
  'a delete character in a note is refused'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, note)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31', U&'Bring\0085a gift') $$,
  '23514', 'new row for relation "events" violates check constraint "events_note_no_control"',
  'a C1 control (U+0085) in a note is refused'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, note)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31', E'Bring\x0ba gift') $$,
  '23514', 'new row for relation "events" violates check constraint "events_note_no_control"',
  'a vertical tab in a note is refused'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, note)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31', U&'\2066Bring a gift') $$,
  '23514', 'new row for relation "events" violates check constraint "events_note_no_direction_override"',
  'a text-direction isolate in a note is refused'
);
select throws_ok(
  $$ insert into public.events (group_id, creator_id, title, starts_on, note)
     values (current_setting('test.usuals')::uuid, auth.uid(), 'Swap', '2026-12-31', U&'\FE0F\200D') $$,
  '23514', 'new row for relation "events" violates check constraint "events_note_visible"',
  'a note with nothing that shows is refused'
);

-- The rules hold for a change, not only for a new event.
select throws_ok(
  $$ update public.events set place_name = E'Sam''s\tplace' where title = 'Swap' $$,
  '23514', 'new row for relation "events" violates check constraint "events_place_name_one_line"',
  'a tab in a place name is refused on a change too'
);
select throws_ok(
  $$ update public.events set title = U&'Swap\2029' where title = 'Swap' $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_one_line"',
  'a paragraph separator in a title is refused on a change too'
);

reset role;
select is((select count(*)::int from public.events), 4,
  'only the four accepted events were saved');

select * from finish();
rollback;
