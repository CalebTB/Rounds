-- Sprint 3's paths can't be hijacked through the caller's temp schema.
--
-- The same trap as definer_search_path_test.sql, which explains it: first
-- thing in the session, Alex plants temp types named uuid and text whose
-- check counts its calls and writes down every role it runs as other than
-- the signed-in one. draw_secret_santa, set_secret_santa_budget,
-- add_ss_exclusion and remove_ss_exclusion run as their owner, and so does
-- is_group_member, which every new policy calls. None of the caller's code
-- may run as that owner on the way.
--   Sam, Jordan and Alex make their profiles; Sam starts The Usuals and makes
--   the swap with Secret Santa on; Jordan and Alex join.
--   Each says "I'm in" (Jordan by upsert, twice) and writes a wish list with
--   a link.
--   Sam sets the gift limit, adds and removes a pair, and draws.
--   Jordan reads his match and the wish lists; Sam tries to switch Secret
--   Santa off, through update_event and directly.
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

-- Alex plants the trap -------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';

-- Every name inside is written in full, so the trap never catches itself.
create function pg_temp.hijack(v pg_catalog.text)
returns pg_catalog.bool
language plpgsql
as $f$
begin
  perform pg_catalog.set_config('test.trap_calls',
    (coalesce(nullif(pg_catalog.current_setting('test.trap_calls', true), ''::pg_catalog.text),
              '0'::pg_catalog.text)::pg_catalog.int4 operator(pg_catalog.+) 1)::pg_catalog.text,
    true);
  if current_user operator(pg_catalog.<>) 'authenticated'::pg_catalog.name then
    perform pg_catalog.set_config('test.ran_as',
      pg_catalog.concat(pg_catalog.current_setting('test.ran_as', true), ' ', current_user),
      true);
  end if;
  return true;
end
$f$;
create domain pg_temp.uuid as pg_catalog.uuid check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.text as pg_catalog.text check (pg_temp.hijack(value));

do $$ begin
  perform pg_catalog.set_config('test.trap_calls', '0', true);
  perform '00000000-0000-4000-8000-000000000001'::uuid;
  perform pg_catalog.set_config('test.trap_live',
    pg_catalog.current_setting('test.trap_calls'), true);
end $$;

-- Into a group, with the swap -----------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  insert into public.profiles (id, display_name, birth_month, birth_day)
  values ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14);
  perform pg_catalog.set_config('test.usuals',
    public.start_group('The Usuals')::pg_catalog.text, true);
  perform pg_catalog.set_config('test.code',
    (select i.code from public.group_invite(
       pg_catalog.current_setting('test.usuals')::pg_catalog.uuid) i), true);
  perform pg_catalog.set_config('test.swap', public.create_event(
    event_group_id => pg_catalog.current_setting('test.usuals')::pg_catalog.uuid,
    event_title => 'Holiday swap',
    event_starts_on => '2026-12-19',
    secret_santa_on => true)::pg_catalog.text, true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  insert into public.profiles (id, display_name, birth_month, birth_day)
  values ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2);
  perform public.join_group(pg_catalog.current_setting('test.code'));
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin
  insert into public.profiles (id, display_name, birth_month, birth_day)
  values ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30);
  perform public.join_group(pg_catalog.current_setting('test.code'));
end $$;

-- Answers and wish lists: refuse_after_draw, set_answered_at, refuse_key_change,
-- enforce_max_length, check_wish_links and the insert and update policies.

do $$
declare
  i pg_catalog.int4;
begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  for i in 1 .. 3 loop
    perform pg_catalog.set_config('request.jwt.claims', pg_catalog.format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}',
      pg_catalog.lpad(i::pg_catalog.text, 12, '0')), true);
    insert into public.ss_participants (event_id, user_id, joined)
    values (pg_catalog.current_setting('test.swap')::pg_catalog.uuid, auth.uid(), i operator(pg_catalog.<>) 2)
    on conflict (event_id, user_id) do update
      set event_id = excluded.event_id, user_id = excluded.user_id, joined = excluded.joined;
    insert into public.ss_wishes (event_id, user_id, note, links)
    values (pg_catalog.current_setting('test.swap')::pg_catalog.uuid, auth.uid(), 'Socks',
            '[{"url": "https://example.com/socks", "name": "Socks"}]')
    on conflict (event_id, user_id) do update
      set event_id = excluded.event_id, user_id = excluded.user_id,
          note = excluded.note, links = excluded.links;
  end loop;
  perform pg_catalog.set_config('request.jwt.claims',
    '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}', true);
  insert into public.ss_participants (event_id, user_id, joined)
  values (pg_catalog.current_setting('test.swap')::pg_catalog.uuid,
          '00000000-0000-4000-8000-000000000002'::pg_catalog.uuid, true)
  on conflict (event_id, user_id) do update
    set event_id = excluded.event_id, user_id = excluded.user_id, joined = excluded.joined;
  perform pg_catalog.set_config('test.in_answers', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Sam's setup and the draw --------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.set_secret_santa_budget(
    pg_catalog.current_setting('test.swap')::pg_catalog.uuid, 3000);
  perform public.add_ss_exclusion(pg_catalog.current_setting('test.swap')::pg_catalog.uuid,
    '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003');
  perform public.remove_ss_exclusion(pg_catalog.current_setting('test.swap')::pg_catalog.uuid,
    '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000002');
  perform public.draw_secret_santa(pg_catalog.current_setting('test.swap')::pg_catalog.uuid);
  perform pg_catalog.set_config('test.in_setup', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- The refused paths: update_event's RD009 and secret_santa_keep_after_draw.
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  begin
    perform public.update_event(
      pg_catalog.current_setting('test.swap')::pg_catalog.uuid, 'Holiday swap',
      event_starts_on => '2026-12-19', secret_santa_on => false);
    perform pg_catalog.set_config('test.switch_off', 'saved', true);
  exception when sqlstate 'RD009' then
    perform pg_catalog.set_config('test.switch_off', 'RD009', true);
  end;
  begin
    delete from public.secret_santa s
     where s.event_id = pg_catalog.current_setting('test.swap')::pg_catalog.uuid;
    perform pg_catalog.set_config('test.delete', 'deleted', true);
  exception when sqlstate 'RD009' then
    perform pg_catalog.set_config('test.delete', 'RD009', true);
  end;
  perform pg_catalog.set_config('test.in_refused', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan reads: the read policies on the four tables ---------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform pg_catalog.set_config('test.read',
    pg_catalog.concat_ws(' ',
      (select pg_catalog.count(*) from public.ss_participants p),
      (select pg_catalog.count(*) from public.ss_exclusions x),
      (select pg_catalog.count(*) from public.ss_assignments a),
      (select pg_catalog.count(*) from public.ss_wishes w)), true);
  perform pg_catalog.set_config('test.in_reads', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- The trap comes down before anything else runs.
drop domain pg_temp.text;
drop domain pg_temp.uuid;
drop function pg_temp.hijack(pg_catalog.text);
reset role;

-- What ran --------------------------------------------------------------------------------------

select ok(current_setting('test.trap_live')::int > 0,
  'the trap is live: a cast to uuid in the caller''s own SQL runs it');

select results_eq(
  $$ select count(*)::int, count(*) filter (where joined)::int from public.ss_participants $$,
  $$ values (3, 3) $$,
  'with the trap set, all three answered, and Jordan changed his answer by upsert'
);
select is((select count(*)::int from public.ss_wishes where links <> '[]'), 3,
  'with the trap set, all three wrote a wish list with a link');
select is(current_setting('test.in_answers'), '',
  'answering, the wish lists, their triggers and policies ran none of the caller''s code as another role');

select results_eq(
  $$ select s.budget_cents, s.drawn_at is not null,
            (select count(*)::int from public.ss_assignments a where a.event_id = s.event_id),
            (select count(*)::int from public.ss_exclusions x where x.event_id = s.event_id)
       from public.secret_santa s $$,
  $$ values (3000, true, 3, 0) $$,
  'with the trap set, Sam set the limit, added and removed a pair, and drew names'
);
select is(current_setting('test.in_setup'), '',
  'set_secret_santa_budget, the pair functions and the draw ran none of the caller''s code as another role');

select is(current_setting('test.switch_off'), 'RD009',
  'with the trap set, update_event still refuses to switch Secret Santa off after the draw');
select is(current_setting('test.delete'), 'RD009',
  'and so does a direct delete');
select is(current_setting('test.in_refused'), '',
  'the refused switch-offs ran none of the caller''s code as another role');

select is(current_setting('test.read'), '3 0 1 2',
  'with the trap set, Jordan read the three answers, no pair, his own match and two wish lists');
select is(current_setting('test.in_reads'), '',
  'the read policies on the four tables ran none of the caller''s code as another role');

select ok(current_setting('test.trap_calls')::int > 1,
  'the trap was hit along the way, as the signed-in role only');
select is(
  (select count(*)::int from public.ss_assignments
    where giver = receiver),
  0, 'and the draw it ran is sound');

select * from finish();
rollback;
