-- Sprint 16.7 · Clean-up (20261209080523_clean_up.sql).
--
-- Sam starts The Usuals; Jordan, Alex and Riley join. "Swap" has Secret
-- Santa on and all four in.
-- Done when:
--   "Draws on the same people give different pairs, and no draw breaks an
--   exclusion": the draw no longer follows setseed, so a caller can't
--   seed or predict it (review S-06). Exclusions are draw_secret_santa_test's.
--   "service_role can't read rate_counts": the access audit's two nits.
-- Also: the four functions whose unused variable went keep their grants.
begin;
create extension if not exists pgtap with schema extensions;
select plan(16);

-- service_role: the audit's nits ------------------------------------------------

select ok(not has_table_privilege('service_role', 'public.rate_counts', 'select'),
  'Done when: service_role can''t read rate_counts');
select ok(not has_table_privilege('service_role', 'public.rate_counts', 'insert, update, delete, truncate'),
  'service_role can''t write rate_counts either');
select ok(not has_function_privilege('service_role', 'public.check_rate_on_insert()', 'execute'),
  'service_role can''t run check_rate_on_insert');
select ok(not has_function_privilege('service_role', 'public.photo_folder_has_room(text, text)', 'execute'),
  'service_role can''t run photo_folder_has_room');
select ok(has_function_privilege('authenticated', 'public.photo_folder_has_room(text, text)', 'execute'),
  'a signed-in person still can, for the storage insert policies');
select ok(not has_function_privilege('anon', 'public.photo_folder_has_room(text, text)', 'execute'),
  'a signed-out caller still can''t');
select ok(not has_table_privilege('authenticated', 'public.rate_counts', 'select'),
  'nobody signed in reads rate_counts');
select ok(not has_table_privilege('anon', 'public.rate_counts', 'select'),
  'nobody signed out reads rate_counts');

-- The four functions keep who may run them -------------------------------------

select ok(has_function_privilege('authenticated', 'public.draw_secret_santa(uuid)', 'execute')
      and not has_function_privilege('anon', 'public.draw_secret_santa(uuid)', 'execute'),
  'draw_secret_santa: signed in only, as before');
select ok(has_function_privilege('authenticated', 'public.add_ss_exclusion(uuid, uuid, uuid)', 'execute')
      and not has_function_privilege('anon', 'public.add_ss_exclusion(uuid, uuid, uuid)', 'execute'),
  'add_ss_exclusion: signed in only, as before');
select ok(has_function_privilege('authenticated', 'public.claim_slot(uuid)', 'execute')
      and not has_function_privilege('anon', 'public.claim_slot(uuid)', 'execute'),
  'claim_slot: signed in only, as before');
select ok(has_function_privilege('authenticated', 'public.unclaim_slot(uuid)', 'execute')
      and not has_function_privilege('anon', 'public.unclaim_slot(uuid)', 'execute'),
  'unclaim_slot: signed in only, as before');
select ok(pg_get_functiondef('public.draw_secret_santa(uuid)'::regprocedure) !~ '[^_]random\(\)',
  'draw_secret_santa no longer shuffles with random()');

-- Setup -------------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
  perform set_config('test.swap', public.create_event(current_setting('test.usuals')::uuid,
    'Swap', event_starts_on => '2026-12-19', secret_santa_on => true)::text, true);
end $$;

do $$
declare
  i integer;
begin
  for i in 1 .. 4 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    if i > 1 then
      perform public.join_group(current_setting('test.code'));
    end if;
    insert into public.ss_participants (event_id, user_id, joined)
    values (current_setting('test.swap')::uuid, auth.uid(), true);
  end loop;
end $$;
reset role;

-- 20 draws, each after the same setseed ------------------------------------------
-- With random(), each would come out the same. Four people have 9 ways to
-- draw, so 20 draws all alike by chance is about one in 10^18.

create temp table draws (draw integer, pairs text);

do $$
declare
  n integer;
begin
  for n in 1 .. 20 loop
    perform setseed(0.5);
    set local role authenticated;
    perform set_config('request.jwt.claims',
      '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
    perform public.draw_secret_santa(current_setting('test.swap')::uuid);
    reset role;

    insert into draws (draw, pairs)
    select n, string_agg(a.giver || '>' || a.receiver, ',' order by a.giver)
      from public.ss_assignments a
     where a.event_id = current_setting('test.swap')::uuid;

    delete from public.ss_assignments a where a.event_id = current_setting('test.swap')::uuid;
    update public.secret_santa s set drawn_at = null
     where s.event_id = current_setting('test.swap')::uuid;
  end loop;
end $$;

select is((select count(*)::int from draws where pairs is not null), 20,
  '20 draws ran, each without an error');
select ok((select count(distinct pairs) from draws) > 1,
  'Done when: the same people, drawn after the same setseed, get different pairs');
select is((select count(*)::int from draws where pairs ~ '([0-9a-f-]{36})>\1'), 0,
  'nobody draws themselves');

select * from finish();
rollback;
