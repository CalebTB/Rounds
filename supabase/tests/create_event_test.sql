-- create_event: an active member makes an event in their group, as its host,
-- with its Secret Santa row when the switch is on. All of it or none of it.
--
-- The Usuals: Sam (owner) and Jordan. Morgan joined, then left.
-- Book Club:  Riley (owner).
-- Alex has a profile and no group. Taylor has neither.
begin;
create extension if not exists pgtap with schema extensions;
select plan(75);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin perform set_config('test.book_club', public.start_group('Book Club')::text, true); end $$;
reset role;
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

-- The limits (decision 16) ----------------------------------------------------------

select results_eq(
  $$ select key, value from public.app_config
      where key in ('event_title_max_length', 'place_name_max_length',
                    'address_max_length', 'event_note_max_length')
      order by key $$,
  $$ values ('address_max_length', '200'::jsonb), ('event_note_max_length', '500'::jsonb),
            ('event_title_max_length', '60'::jsonb), ('place_name_max_length', '60'::jsonb) $$,
  'app_config: the title and place name are capped at 60, the address at 200, the note at 500'
);
select matches(
  obj_description('public.app_config'::regclass, 'pg_class'),
  'event_title_max_length, place_name_max_length, address_max_length and event_note_max_length',
  'app_config''s comment lists the four new limits'
);

-- Sam makes the swap, with Secret Santa on ---------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select lives_ok(
  $$ select set_config('test.swap', public.create_event(
       event_group_id => current_setting('test.usuals')::uuid,
       event_title => '  Holiday swap  ',
       event_starts_at => '2026-12-05 20:00:00-06',
       event_place_name => E' Sam''s place\t',
       event_address => '  12 Elm St, Austin  ',
       event_note => E'\n Bring a wrapped gift.\n\nNo more than $25. \n',
       secret_santa_on => true)::text, true) $$,
  'a member makes an event with every field and Secret Santa on'
);
select matches(current_setting('test.swap'), '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  'create_event returns an id');
select results_eq(
  $$ select id, group_id, creator_id, title, note, starts_at, starts_on, place_name, address,
            created_at = now()
       from public.events where title = 'Holiday swap' $$,
  $$ values (current_setting('test.swap')::uuid, current_setting('test.usuals')::uuid,
             '00000000-0000-4000-8000-000000000001'::uuid, 'Holiday swap',
             E'Bring a wrapped gift.\n\nNo more than $25.',
             '2026-12-05 20:00:00-06'::timestamptz, null::date,
             'Sam''s place', '12 Elm St, Austin', true) $$,
  'the returned id is the new event: in the group, the caller as host, every text trimmed, a note''s inner lines kept'
);
select results_eq(
  $$ select event_id, budget_cents, drawn_at from public.secret_santa $$,
  $$ values (current_setting('test.swap')::uuid, null::integer, null::timestamptz) $$,
  'with Secret Santa on, the event has its Secret Santa row, with no budget and no draw yet'
);

-- Jordan makes events with Secret Santa off --------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select lives_ok(
  $$ select set_config('test.game_night', public.create_event(
       current_setting('test.usuals')::uuid, 'Game night',
       event_starts_on => '2026-12-12')::text, true) $$,
  'any member makes an event, with a day and no time, leaving the switch out'
);
select lives_ok(
  $$ select set_config('test.brunch', public.create_event(
       current_setting('test.usuals')::uuid, 'Brunch',
       event_starts_on => '2026-12-13', secret_santa_on => false)::text, true) $$,
  'a member makes an event with Secret Santa off'
);
select lives_ok(
  $$ select set_config('test.hike', public.create_event(
       current_setting('test.usuals')::uuid, 'Hike',
       event_starts_on => '2026-12-14', secret_santa_on => null)::text, true) $$,
  'a member makes an event with the switch sent as null'
);
select is(
  (select count(*)::int from public.secret_santa
    where event_id in (current_setting('test.game_night')::uuid, current_setting('test.brunch')::uuid,
                       current_setting('test.hike')::uuid)),
  0,
  'with Secret Santa left out, off or null, the event has no Secret Santa row'
);
select results_eq(
  $$ select creator_id, starts_at, starts_on from public.events
      where id = current_setting('test.game_night')::uuid $$,
  $$ values ('00000000-0000-4000-8000-000000000002'::uuid, null::timestamptz, '2026-12-12'::date) $$,
  'a member who isn''t the owner is the host of the event they make'
);
select lives_ok(
  $$ select set_config('test.blanks', public.create_event(
       current_setting('test.usuals')::uuid, 'Movie night',
       event_starts_on => '2026-12-15',
       event_place_name => '   ', event_address => E'\t\n', event_note => '')::text, true) $$,
  'a member makes an event with blank optional fields'
);
select results_eq(
  $$ select place_name, address, note from public.events
      where id = current_setting('test.blanks')::uuid $$,
  $$ values (null::text, null::text, null::text) $$,
  'a blank place name, address and note are stored as null'
);
select lives_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid,
       U&'No\00EBl \+01F384 \5723\8A95', event_starts_on => '2026-12-24') $$,
  'a title with an accent, an emoji and Chinese is accepted'
);

-- Not a member: RD006 ---------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Crashers',
                                event_starts_on => '2026-12-31') $$,
  'RD006', 'not_a_member', 'in no group: cannot make an event in The Usuals'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, '',
                                event_starts_on => '2026-12-31') $$,
  'RD006', 'not_a_member', 'in no group: a bad title still says only not_a_member'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Gatecrash',
                                event_starts_on => '2026-12-31') $$,
  'RD006', 'not_a_member', 'in another group: cannot make an event in The Usuals'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'One more',
                                event_starts_on => '2026-12-31') $$,
  'RD006', 'not_a_member', 'past member: cannot make an event in the group they left'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Taylor''s party',
                                event_starts_on => '2026-12-31') $$,
  'RD006', 'not_a_member', 'no profile: cannot make an event'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$ select public.create_event(gen_random_uuid(), 'Nowhere', event_starts_on => '2026-12-31') $$,
  'RD006', 'not_a_member', 'no such group: the same error as not a member'
);
-- Since Sprint 17 no group makes a one-off the caller hosts, taking guests.
do $$
begin
  perform set_config('test.one_off',
    public.create_event(null, 'Nowhere', event_starts_on => '2026-12-31')::text, true);
end
$$;
select is(
  (select e.group_id is null and e.guests_on and e.creator_id = auth.uid()
     from public.events e
    where e.id = current_setting('test.one_off')::uuid),
  true,
  'no group given: a one-off the caller hosts, taking guests (Sprint 17)'
);

-- Not signed in: RD001, and signed out ------------------------------------------------------

set local request.jwt.claims to '{"role": "authenticated"}';
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Ghosts',
                                event_starts_on => '2026-12-31') $$,
  'RD001', 'not_signed_in', 'no caller in the token: refused'
);
reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Crashers',
                                event_starts_on => '2026-12-31') $$,
  '42501', null, 'signed out: cannot run create_event at all'
);
reset role;

-- Bad fields: 23514, as Sam ------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, '', event_starts_on => '2026-12-31') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_trimmed"',
  'an empty title is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, E'  \t ', event_starts_on => '2026-12-31') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_trimmed"',
  'a title of only spaces is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, null, event_starts_on => '2026-12-31') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_trimmed"',
  'no title is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, E'Game\nnight', event_starts_on => '2026-12-31') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_one_line"',
  'a title on two lines is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, U&'Game\2028night', event_starts_on => '2026-12-31') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_one_line"',
  'a line separator (U+2028) in a title is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, U&'Game night\202E', event_starts_on => '2026-12-31') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_no_direction_override"',
  'a right-to-left override (U+202E) in a title is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, U&'\2067Game night', event_starts_on => '2026-12-31') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_no_direction_override"',
  'a right-to-left isolate (U+2067) in a title is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, U&'\200B', event_starts_on => '2026-12-31') $$,
  '23514', 'new row for relation "events" violates check constraint "events_title_visible"',
  'a title that is one zero-width space is refused'
);

-- Every title with nothing that shows, each tried on its own. Each must be
-- refused, and by the visible rule.
do $$
declare
  blank text;
  refused_by text;
  accepted text[] := '{}';
  refusals text[] := '{}';
begin
  foreach blank in array array[
    U&'\200B\200B',        -- zero-width spaces
    U&' \200B \200B ',     -- zero-width spaces among spaces, which create_event trims
    U&'\200C', U&'\200D',  -- zero-width non-joiner, joiner
    U&'\200E', U&'\200F', U&'\061C',  -- direction marks
    U&'\2060', U&'\2062',  -- word joiner, invisible times
    U&'\FEFF',             -- byte order mark
    U&'\00AD',             -- soft hyphen
    U&'\034F',             -- combining grapheme joiner
    U&'\115F', U&'\1160', U&'\3164', U&'\FFA0',  -- Hangul fillers
    U&'\17B4', U&'\180E',  -- Khmer vowel inherent, Mongolian vowel separator
    U&'\2800',             -- braille blank
    U&'\FE0F',             -- variation selector
    U&'\+0E0041',          -- tag letter
    U&'\0301', U&'\0301\0302\20DD'  -- combining marks on their own
  ] loop
    begin
      perform public.create_event(current_setting('test.usuals')::uuid, blank,
                                  event_starts_on => '2026-12-31');
      accepted := accepted || array_to_string(
        array(select to_hex(ascii(c)) from regexp_split_to_table(blank, '') c), '+');
      -- Undo the accepted write with this test's own error code.
      raise exception using errcode = 'TU001', message = 'accepted, undone';
    exception
      when check_violation then
        get stacked diagnostics refused_by = constraint_name;
        refusals := refusals || refused_by;
      when sqlstate 'TU001' then
        null;
      when others then
        refusals := refusals || ('error ' || sqlstate);
    end;
  end loop;
  perform set_config('test.blank_accepted', array_to_string(accepted, ', '), true);
  perform set_config('test.blank_refused_by',
    array_to_string(array(select distinct r from unnest(refusals) r), ', '), true);
end $$;
select is(current_setting('test.blank_accepted'), '',
  'every title with nothing that shows is refused (any listed here was accepted)');
select is(current_setting('test.blank_refused_by'), 'events_title_visible',
  'and each is refused by the visible rule');

select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, repeat('x', 61), event_starts_on => '2026-12-31') $$,
  '23514', 'title is longer than 60 characters',
  'a title longer than event_title_max_length (60) is refused'
);
select lives_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, '  ' || repeat('x', 60) || '  ',
                                event_starts_on => '2026-12-31') $$,
  'a title of exactly 60 characters once trimmed is accepted'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap',
       event_starts_at => '2026-12-05 20:00:00-06', event_starts_on => '2026-12-05') $$,
  '23514', 'new row for relation "events" violates check constraint "events_one_start"',
  'an event with both a time and a day is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap') $$,
  '23514', 'new row for relation "events" violates check constraint "events_one_start"',
  'an event with neither a time nor a day is refused (date polls come in Sprint 7)'
);

select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_place_name => repeat('p', 61)) $$,
  '23514', 'place_name is longer than 60 characters',
  'a place name longer than place_name_max_length (60) is refused'
);
select lives_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_place_name => repeat('p', 60)) $$,
  'a place name of exactly 60 characters is accepted'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_place_name => E'Sam''s\nplace') $$,
  '23514', 'new row for relation "events" violates check constraint "events_place_name_one_line"',
  'a place name on two lines is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_place_name => U&'\202ESam''s place') $$,
  '23514', 'new row for relation "events" violates check constraint "events_place_name_no_direction_override"',
  'a text-direction control in a place name is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_place_name => U&'\200B\2060') $$,
  '23514', 'new row for relation "events" violates check constraint "events_place_name_visible"',
  'a place name with nothing that shows is refused, not stored as blank'
);

select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_address => repeat('a', 201)) $$,
  '23514', 'address is longer than 200 characters',
  'an address longer than address_max_length (200) is refused'
);
select lives_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_address => repeat('a', 200)) $$,
  'an address of exactly 200 characters is accepted'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_address => E'12 Elm St\r\nAustin') $$,
  '23514', 'new row for relation "events" violates check constraint "events_address_one_line"',
  'an address on two lines is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_address => U&'12 Elm St \2066Austin') $$,
  '23514', 'new row for relation "events" violates check constraint "events_address_no_direction_override"',
  'a text-direction control in an address is refused'
);

select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_note => repeat('n', 501)) $$,
  '23514', 'note is longer than 500 characters',
  'a note longer than event_note_max_length (500) is refused'
);
select lives_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_note => repeat(E'n\n', 249) || 'nn') $$,
  'a note of exactly 500 characters, over many lines, is accepted'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_note => U&'Bring a gift\202E') $$,
  '23514', 'new row for relation "events" violates check constraint "events_note_no_direction_override"',
  'a text-direction control in a note is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_note => U&'Bring a gift\0007') $$,
  '23514', 'new row for relation "events" violates check constraint "events_note_no_control"',
  'a control character other than a tab or a line break in a note is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Swap', event_starts_on => '2026-12-31',
                                event_note => U&'\200B\200B') $$,
  '23514', 'new row for relation "events" violates check constraint "events_note_visible"',
  'a note with nothing that shows is refused'
);

-- The limit is read from app_config, not written into the function.
reset role;
update public.app_config set value = '10' where key = 'event_title_max_length';
set local role authenticated;
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Holiday swap',
                                event_starts_on => '2026-12-31') $$,
  '23514', 'title is longer than 10 characters',
  'under a lowered event_title_max_length, a longer title is refused'
);
reset role;
update public.app_config set value = '60' where key = 'event_title_max_length';

-- All or nothing ----------------------------------------------------------------------------
-- With the Secret Santa insert made to fail, the event it would go with must
-- not be left behind.

revoke insert on public.secret_santa from authenticated;
set local role authenticated;
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Half saved',
                                event_starts_on => '2026-12-31', secret_santa_on => true) $$,
  '42501', null,
  'when the Secret Santa row can''t be written, create_event fails'
);
reset role;
grant insert (event_id) on public.secret_santa to authenticated;
select is(
  (select count(*)::int from public.events where title = 'Half saved'), 0,
  'and the event is not saved without its Secret Santa row'
);

-- What was written ----------------------------------------------------------------------------

select results_eq(
  $$ select creator_id, count(*)::int from public.events group by creator_id order by creator_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 6),
            ('00000000-0000-4000-8000-000000000002'::uuid, 5) $$,
  'only the accepted events were saved: five of Sam''s and five of Jordan''s, and Sam''s one-off (Sprint 17)'
);
select results_eq(
  $$ select event_id from public.secret_santa $$,
  $$ values (current_setting('test.swap')::uuid) $$,
  'one Secret Santa row, for the one event made with the switch on'
);
select is(
  (select count(*)::int from public.events where group_id <> current_setting('test.usuals')::uuid),
  0,
  'no event was made in any other group'
);


-- The phone picks the id (decision 23) ----------------------------------------------------
-- A send that is retried, because the answer to the first was lost, sends
-- the same id again and must get the same event back, with no second one.
-- Ids: e...01 Sam's swap, e...02 Riley's, in Book Club, e...03 Jordan's.

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select is(
  public.create_event(current_setting('test.book_club')::uuid, 'Book swap',
    event_starts_on => '2026-12-08', new_event_id => 'e0000000-0000-4000-8000-000000000002'),
  'e0000000-0000-4000-8000-000000000002'::uuid,
  'Riley makes an event in Book Club with the id her phone picked'
);
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(
  public.create_event(current_setting('test.usuals')::uuid, 'Card night',
    event_starts_on => '2026-12-19', new_event_id => 'e0000000-0000-4000-8000-000000000003'),
  'e0000000-0000-4000-8000-000000000003'::uuid,
  'Jordan makes an event in The Usuals with the id his phone picked'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(
  public.create_event(current_setting('test.usuals')::uuid, 'Secret swap',
    event_starts_at => '2026-12-18 19:00:00-06', secret_santa_on => true,
    new_event_id => 'e0000000-0000-4000-8000-000000000001'),
  'e0000000-0000-4000-8000-000000000001'::uuid,
  'given an id no event has, create_event makes the event with it and returns it'
);
select results_eq(
  $$ select e.id, e.creator_id, e.title,
            (select count(*)::int from public.secret_santa s where s.event_id = e.id)
       from public.events e where e.title = 'Secret swap' $$,
  $$ values ('e0000000-0000-4000-8000-000000000001'::uuid,
             '00000000-0000-4000-8000-000000000001'::uuid, 'Secret swap', 1) $$,
  'the event has the phone''s id, Sam as host, and its Secret Santa row'
);
-- Counted as the database, so every group's events are in it.
reset role;
select set_config('test.events_before', (select count(*) from public.events)::text, true);
set local role authenticated;

select is(
  public.create_event(current_setting('test.usuals')::uuid, 'Secret swap',
    event_starts_at => '2026-12-18 19:00:00-06', secret_santa_on => true,
    new_event_id => 'e0000000-0000-4000-8000-000000000001'),
  'e0000000-0000-4000-8000-000000000001'::uuid,
  'a retry with the same id returns the same id'
);
select is(
  public.create_event(current_setting('test.usuals')::uuid, '',
    event_starts_on => '2026-12-31', secret_santa_on => false,
    new_event_id => 'e0000000-0000-4000-8000-000000000001'),
  'e0000000-0000-4000-8000-000000000001'::uuid,
  'a retry returns the id before any field is read, even a blank title'
);
select results_eq(
  $$ select (select count(*)::int from public.events where id = 'e0000000-0000-4000-8000-000000000001'),
            (select title from public.events where id = 'e0000000-0000-4000-8000-000000000001'),
            (select starts_at from public.events where id = 'e0000000-0000-4000-8000-000000000001'),
            (select count(*)::int from public.secret_santa
              where event_id = 'e0000000-0000-4000-8000-000000000001'),
            (select count(*)::int from public.secret_santa) $$,
  $$ values (1, 'Secret swap', '2026-12-18 19:00:00-06'::timestamptz, 1, 2) $$,
  'after the retries: one row with that id, unchanged, and its Secret Santa row kept'
);
reset role;
select is(
  (select count(*)::int from public.events), current_setting('test.events_before')::int,
  'and the retries made no other event'
);
set local role authenticated;

select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Card night',
       event_starts_on => '2026-12-19', new_event_id => 'e0000000-0000-4000-8000-000000000003') $$,
  'RD008', 'event_id_taken',
  'the id of a crewmate''s event, which Sam can see, is refused'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Book swap',
       event_starts_on => '2026-12-08', new_event_id => 'e0000000-0000-4000-8000-000000000002') $$,
  'RD008', 'event_id_taken',
  'the id of another group''s event, which Sam can''t see, is refused with the same error'
);
select throws_ok(
  $$ select public.create_event(current_setting('test.book_club')::uuid, 'Secret swap',
       event_starts_on => '2026-12-18', new_event_id => 'e0000000-0000-4000-8000-000000000001') $$,
  'RD006', 'not_a_member',
  'Sam''s own id sent with a group he isn''t in is not_a_member, checked first'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Secret swap',
       event_starts_on => '2026-12-18', new_event_id => 'e0000000-0000-4000-8000-000000000001') $$,
  'RD008', 'event_id_taken',
  'a crewmate sending Sam''s id, in the same group, is refused: it is not their retry'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok(
  $$ select public.create_event(current_setting('test.book_club')::uuid, 'Secret swap',
       event_starts_on => '2026-12-18', new_event_id => 'e0000000-0000-4000-8000-000000000001') $$,
  'RD008', 'event_id_taken',
  'someone in another group sending Sam''s id is refused with the same error'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
select throws_ok(
  $$ select public.create_event(current_setting('test.usuals')::uuid, 'Secret swap',
       event_starts_on => '2026-12-18', new_event_id => 'e0000000-0000-4000-8000-000000000001') $$,
  'RD006', 'not_a_member',
  'someone in no group sending Sam''s id is not_a_member'
);

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$ select set_config('test.null_id', public.create_event(current_setting('test.usuals')::uuid,
       'Server id', event_starts_on => '2026-12-27', new_event_id => null)::text, true) $$,
  'with new_event_id null, create_event still makes the event'
);
select results_eq(
  $$ select id::text from public.events where title = 'Server id' $$,
  $$ values (current_setting('test.null_id')) $$,
  'and the database made its id, which create_event returned'
);

reset role;
select results_eq(
  $$ select e.id, e.creator_id, e.title from public.events e
      where e.id::text like 'e0000000-%' order by e.id $$,
  $$ values
       ('e0000000-0000-4000-8000-000000000001'::uuid, '00000000-0000-4000-8000-000000000001'::uuid, 'Secret swap'),
       ('e0000000-0000-4000-8000-000000000002'::uuid, '00000000-0000-4000-8000-000000000004'::uuid, 'Book swap'),
       ('e0000000-0000-4000-8000-000000000003'::uuid, '00000000-0000-4000-8000-000000000002'::uuid, 'Card night') $$,
  'the refused sends changed none of the three events whose ids they used'
);
select is(
  (select count(*)::int from public.events), current_setting('test.events_before')::int + 1,
  'the only event made since the retries is the one with the database''s id'
);

select * from finish();
rollback;
