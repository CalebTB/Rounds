-- Who can reach what Sprint 8 adds: row-level security, policies, grants and
-- function privileges for blocks, reports, the group photo, memberships'
-- own-row policy and Realtime, and the new functions. And the birth year:
-- no table, column, function, notification or Realtime change hands it to
-- anyone.
--
-- The behaviour, person by person, is in crew_manage_test.sql,
-- blocks_reports_test.sql, group_photos_test.sql and
-- birthday_pushes_test.sql. Here: the rules themselves, and every test
-- person trying for a birth year through each new path.
-- Done when: "A birth year is never sent to another phone."
begin;
create extension if not exists pgtap with schema extensions;
select plan(61);

-- Row-level security and policies -----------------------------------------------

select ok((select relrowsecurity from pg_class where oid = 'public.blocks'::regclass),
  'blocks: row-level security is on');
select ok((select relrowsecurity from pg_class where oid = 'public.reports'::regclass),
  'reports: row-level security is on');
select policies_are('public', 'blocks', array[
  'Blockers read their own blocks',
  'People block someone in their group',
  'Blockers unblock'
], 'blocks: read, insert and delete policies, and no update');
select policies_are('public', 'reports', array[
  'Reporters read their own reports',
  'People report someone in their group'
], 'reports: read and insert policies only');
select is(
  (select count(*)::int from pg_policies
    where schemaname = 'public' and tablename in ('blocks', 'reports', 'memberships')
      and roles <> '{authenticated}'),
  0, 'every policy on blocks, reports and memberships is for signed-in callers only');
select is(
  (select count(*)::int from pg_policies
    where schemaname = 'public' and tablename in ('blocks', 'reports')
      and coalesce(qual, '') || coalesce(with_check, '') !~ 'auth\.uid\(\)'),
  0, 'every policy on blocks and reports keys on the caller');
select is(
  (select count(*)::int from pg_policies
    where schemaname = 'public' and tablename in ('blocks', 'reports') and cmd = 'INSERT'
      and with_check !~ 'shares_group_with'),
  0, 'adding a block or a report asks shares_group_with, which asks is_group_member');
select is(
  (select qual from pg_policies
    where schemaname = 'public' and tablename = 'memberships'
      and policyname = 'People read their own memberships'),
  '(user_id = ( SELECT auth.uid() AS uid))',
  'memberships: the new policy answers for the caller''s own rows and nothing else');

-- Privileges --------------------------------------------------------------------

select table_privs_are('public', 'blocks', 'anon', array[]::text[],
  'signed out: no privilege on blocks');
select table_privs_are('public', 'reports', 'anon', array[]::text[],
  'signed out: no privilege on reports');
select table_privs_are('public', 'blocks', 'authenticated', array['SELECT', 'DELETE'],
  'signed in: read and delete blocks; insert is by column');
select table_privs_are('public', 'reports', 'authenticated', array[]::text[],
  'signed in: no table-wide privilege on reports, only column grants');
select column_privs_are('public', 'blocks', 'blocker_id', 'authenticated',
  array['SELECT', 'INSERT'], 'blocks.blocker_id: read and set once');
select column_privs_are('public', 'blocks', 'blocked_id', 'authenticated',
  array['SELECT', 'INSERT'], 'blocks.blocked_id: read and set once');
select column_privs_are('public', 'blocks', 'created_at', 'authenticated',
  array['SELECT'], 'blocks.created_at: the server''s');
select column_privs_are('public', 'reports', 'reporter_id', 'authenticated',
  array['SELECT', 'INSERT'], 'reports.reporter_id: read and set once');
select column_privs_are('public', 'reports', 'reported_user_id', 'authenticated',
  array['SELECT', 'INSERT'], 'reports.reported_user_id: read and set once');
select column_privs_are('public', 'reports', 'message_id', 'authenticated',
  array['SELECT'], 'reports.message_id: read, not set until chat');
select column_privs_are('public', 'reports', 'message_body', 'authenticated',
  array[]::text[], 'reports.message_body: nothing from the app');
select column_privs_are('public', 'reports', 'resolved_at', 'authenticated',
  array[]::text[], 'reports.resolved_at: nothing from the app');
select column_privs_are('public', 'reports', 'resolution', 'authenticated',
  array[]::text[], 'reports.resolution: nothing from the app');
select column_privs_are('public', 'profiles', 'birthday_reminders', 'authenticated',
  array['UPDATE'], 'profiles.birthday_reminders: changed by its owner, never read directly');
select column_privs_are('public', 'profiles', 'birthday_reminders', 'anon',
  array[]::text[], 'profiles.birthday_reminders: nothing when signed out');
select column_privs_are('public', 'profiles', 'birth_year', 'authenticated',
  array['INSERT', 'UPDATE'], 'profiles.birth_year: still written, never read');
select column_privs_are('public', 'profiles', 'birth_year', 'anon',
  array[]::text[], 'profiles.birth_year: still nothing when signed out');
select table_privs_are('public', 'groups', 'authenticated', array['SELECT'],
  'groups: still read only, photo_url included');

-- Functions ----------------------------------------------------------------------

select is(
  (select array_agg(proname::text order by proname) from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('rename_group', 'remove_member', 'leave_group', 'transfer_ownership',
                      'replace_group_invite', 'set_group_photo', 'birthday_reminders_on',
                      'is_group_owner', 'shares_group_with', 'group_photo_group_id')
      and has_function_privilege('authenticated', oid, 'execute')
      and not has_function_privilege('anon', oid, 'execute')
      and not has_function_privilege('public', oid, 'execute')),
  array['birthday_reminders_on', 'group_photo_group_id', 'is_group_owner', 'leave_group',
        'remove_member', 'rename_group', 'replace_group_invite', 'set_group_photo',
        'shares_group_with', 'transfer_ownership'],
  'signed in can run the seven server functions and three helpers; signed out can run none');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('resolve_report', 'queue_birthday_pushes', 'remove_from_group')
      and (has_function_privilege('anon', oid, 'execute')
           or has_function_privilege('authenticated', oid, 'execute')
           or has_function_privilege('service_role', oid, 'execute')
           or has_function_privilege('public', oid, 'execute'))),
  0, 'nobody signed in or out, nor the service role, can run resolve_report, queue_birthday_pushes or remove_from_group');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('resolve_report', 'queue_birthday_pushes', 'remove_from_group')
      and has_function_privilege('postgres', oid, 'execute')),
  3, 'the database''s owner (the dashboard, pg_cron) can run all three');
select is(
  (select array_agg(proname::text order by proname) from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('rename_group', 'remove_member', 'leave_group', 'transfer_ownership',
                      'replace_group_invite', 'set_group_photo', 'birthday_reminders_on',
                      'is_group_owner', 'shares_group_with', 'group_photo_group_id',
                      'resolve_report', 'queue_birthday_pushes', 'remove_from_group')
      and not prosecdef),
  array['group_photo_group_id', 'queue_birthday_pushes', 'remove_from_group', 'resolve_report'],
  'of Sprint 8''s functions, only the path reader and the three the owner alone runs run as their caller');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('rename_group', 'remove_member', 'leave_group', 'transfer_ownership',
                      'replace_group_invite', 'set_group_photo', 'birthday_reminders_on',
                      'is_group_owner', 'shares_group_with', 'group_photo_group_id',
                      'resolve_report', 'queue_birthday_pushes', 'remove_from_group')
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  13, 'all thirteen pin search_path to pg_catalog, with pg_temp searched last');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('rename_group', 'remove_member', 'leave_group', 'transfer_ownership',
                      'replace_group_invite', 'set_group_photo', 'birthday_reminders_on',
                      'is_group_owner', 'shares_group_with', 'group_photo_group_id',
                      'resolve_report', 'queue_birthday_pushes', 'remove_from_group')
      and regexp_replace(prosrc, '--[^\n]*', '', 'g') ~ '(^|[^.a-z_])(groups|memberships|group_invites|profiles|notifications|device_tokens|reports|objects|is_group_member|is_group_owner|notify_people|new_invite_code|remove_from_group|group_photo_group_id)\s*[ (]'),
  0, 'they name every table and function with its schema, comments aside');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('rename_group', 'remove_member', 'leave_group', 'transfer_ownership',
                      'replace_group_invite', 'set_group_photo', 'resolve_report',
                      'queue_birthday_pushes', 'birthday_reminders_on')),
  9, 'each server function has one signature, so PostgREST never has to choose');

-- Realtime ----------------------------------------------------------------------------

select results_eq(
  $$ select tablename::text collate "default" from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' order by tablename $$,
  $$ values ('chat_poll_votes'), ('chat_polls'), ('date_poll_votes'), ('event_messages'), ('event_photos'), ('expense_shares'), ('expenses'), ('group_message_reactions'),
            ('group_messages'), ('group_passes'), ('group_themes'), ('headcount_answers'), ('headcounts'), ('memberships'), ('message_reactions'), ('rsvps') $$,
  'memberships joins rsvps in Realtime, and from Sprint 9 event_messages, from Sprint 10 expenses and expense_shares, from chat-1 message_reactions, from chat-2 group_messages, group_message_reactions, headcounts, headcount_answers, chat_polls and chat_poll_votes, from chat-5 date_poll_votes, from plus-1 group_passes, from photos-1 event_photos, from themes-1 group_themes; nothing else is published');
select is(
  (select relreplident::text from pg_class where oid = 'public.memberships'::regclass),
  'd', 'memberships keeps the default replica identity: the phone reads the new row');
select is(
  (select count(*)::int from pg_publication_tables
    where pubname = 'supabase_realtime' and 'birth_year' = any(attnames)),
  0, 'Done when: no published table has a birth year to send');

-- The birth year, every way in --------------------------------------------------------

-- Sprint 11 decided two may: my_birth_year hands the caller their own, and
-- delete_account clears it. Each is tested in you_profile_test.sql and
-- delete_account_test.sql.
select is(
  (select array_agg(proname::text order by proname) from pg_proc
    where pronamespace = 'public'::regnamespace and prosrc like '%birth_year%'),
  array['delete_account', 'my_birth_year'],
  'no function in public touches birth_year, Sprint 8''s included, but Sprint 11''s my_birth_year and delete_account');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and ('public.profiles'::regtype = prorettype
           or 'public.profiles'::regtype = any(coalesce(proallargtypes, proargtypes::oid[])))),
  0, 'no function in public takes or returns a whole profiles row');
select is(
  (select count(*)::int from pg_views v
    where v.schemaname in ('public', 'storage') and v.definition ~ 'birth_year'),
  0, 'no view reads a birth year');

-- The years are looked for as whole numbers (\m and \M, Postgres's word
-- edges): a leaked year stands alone, as a value, in JSON or in a date
-- such as 1994-03-14, while the same digits inside a random id or a
-- timestamp's microseconds (a1994b, .199412) are not a year. Matching bare
-- digits failed CI once (Dec 2): a random id or timestamp held a year's digits.
-- A group to look in: Sam owns The Usuals, Jordan is in it, Morgan has left.
-- Everyone has a birth year on file.
insert into public.profiles (id, display_name, birth_month, birth_day, birth_year) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14, 1994),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 3, 14, 1995),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30, 1990),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9, 1993),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29, 1996),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25, 1992);

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;
do $$
declare
  i integer;
begin
  foreach i in array array[2, 6] loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    perform public.join_group(current_setting('test.code'));
  end loop;
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.leave_group(current_setting('test.usuals')::uuid); end $$;
reset role;
do $$ begin perform public.queue_birthday_pushes('2030-03-07 12:00 UTC'); end $$;

select is(
  (select count(*)::int from public.notifications
    where data::text ~ '\m(1990|1992|1993|1994|1995|1996)\M'),
  0, 'no notification written carries anyone''s birth year');

-- Every test person, and signed out, reads every row they can reach through
-- the tables Sprint 8 touches, and none holds a birth year.
create temp table seen (person text, rows_text text);
grant insert, select on seen to authenticated, anon;

set local role authenticated;
do $$
declare
  i integer;
begin
  for i in 1 .. 7 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    insert into seen
    select i::text, concat_ws('|',
      (select string_agg(concat_ws(',', g.id, g.name, g.owner_id, g.photo_url, g.created_at), ';')
         from public.groups g),
      (select string_agg(concat_ws(',', m.group_id, m.user_id, m.role, m.joined_at, m.left_at), ';')
         from public.memberships m),
      (select string_agg(concat_ws(',', p.id, p.display_name, p.birth_month, p.birth_day, p.created_at), ';')
         from public.profiles p),
      (select string_agg(concat_ws(',', n.kind, n.actor_id, n.data), ';') from public.notifications n),
      (select string_agg(concat_ws(',', b.blocker_id, b.blocked_id), ';') from public.blocks b),
      (select string_agg(concat_ws(',', r.reporter_id, r.reported_user_id), ';') from public.reports r),
      public.birthday_reminders_on()::text);
  end loop;
end $$;
reset role;

select is(
  (select count(*)::int from seen where rows_text ~ '\m(1990|1992|1993|1994|1995|1996)\M'),
  0, 'Done when: no test person reads a birth year from the group, memberships, profiles, notifications, blocks or reports');
select is(
  (select array_agg(person order by person) from seen
    where rows_text like '%birthday%' and rows_text like '%Sam%' and rows_text like '%Jordan%'),
  array['1', '2'],
  'and the check above isn''t empty: Sam and Jordan each read the other''s profile and their birthday row');

-- Each test person asks for birth_year by name, through the new paths too.
set local role authenticated;
do $$
declare
  i integer;
  refused integer := 0;
begin
  for i in 1 .. 7 loop
    perform set_config('request.jwt.claims', format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}', lpad(i::text, 12, '0')), true);
    begin
      perform p.birth_year from public.profiles p;
    exception when insufficient_privilege then
      refused := refused + 1;
    end;
    begin
      perform m.user_id from public.memberships m
        join public.profiles p on p.id = m.user_id where p.birth_year > 0;
    exception when insufficient_privilege then
      refused := refused + 1;
    end;
    begin
      perform b.blocked_id from public.blocks b
        join public.profiles p on p.id = b.blocked_id order by p.birth_year;
    exception when insufficient_privilege then
      refused := refused + 1;
    end;
    begin
      update public.profiles p set birthday_reminders = true
       where p.id = auth.uid() returning p.birth_year into strict i;
    exception when insufficient_privilege then
      refused := refused + 1;
    end;
  end loop;
  perform set_config('test.refused', refused::text, true);
end $$;
reset role;
select is(current_setting('test.refused')::int, 28,
  'every test person is refused a birth year four ways: reading it, filtering on it through memberships, sorting by it through blocks, and reading it back from an update');

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok($$ select birth_year from public.profiles $$, '42501', null,
  'signed out: can''t read a birth year');
select throws_ok($$ select user_id from public.memberships $$, '42501', null,
  'signed out: can''t read memberships, their own or anyone''s');
reset role;

-- Every function the app can call, as a member of the group: none returns a
-- birth year.
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select is(
  (select concat_ws('|',
     (select string_agg(r.code || r.expires_at::text, ',')
        from public.replace_group_invite(current_setting('test.usuals')::uuid) r),
     public.birthday_reminders_on()::text,
     public.is_group_owner(current_setting('test.usuals')::uuid)::text,
     public.shares_group_with('00000000-0000-4000-8000-000000000002')::text,
     public.group_photo_group_id(current_setting('test.usuals') || '/x.jpg')::text)
   ~ '\m(1990|1992|1993|1994|1995|1996)\M'),
  false, 'no function the app calls returns a birth year');
select is(public.is_group_owner(current_setting('test.usuals')::uuid), true,
  'is_group_owner: true for the owner');
select is(public.shares_group_with('00000000-0000-4000-8000-000000000006'), false,
  'shares_group_with: false for someone who left');
select is(public.shares_group_with(null), false, 'shares_group_with: false for nobody');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
select is(public.is_group_owner(current_setting('test.usuals')::uuid), false,
  'is_group_owner: false for a member');
select is(public.shares_group_with('00000000-0000-4000-8000-000000000001'), true,
  'shares_group_with: true for a crewmate');
select is(public.shares_group_with('00000000-0000-4000-8000-000000000004'), false,
  'shares_group_with: false for someone outside');
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
select is(public.is_group_owner(current_setting('test.usuals')::uuid), false,
  'is_group_owner: false for someone who left');
select is(public.shares_group_with('00000000-0000-4000-8000-000000000001'), false,
  'shares_group_with: false once you have left');
reset role;

-- The checks on the new rows ----------------------------------------------------------

select throws_ok(
  $$ insert into public.blocks (blocker_id, blocked_id)
     values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001') $$,
  '23514', null, 'blocks_not_self holds even for the database''s owner');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id)
     values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001') $$,
  '23514', null, 'reports_not_self holds even for the database''s owner');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id, resolved_at)
     values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002', now()) $$,
  '23514', null, 'a resolved report needs its resolution');
select throws_ok(
  $$ insert into public.reports (reporter_id, reported_user_id, resolved_at, resolution)
     values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002', now(), 'banned') $$,
  '23514', null, 'a resolution is dismissed or member_removed');
select throws_ok(
  $$ update public.groups set photo_url = 'elsewhere/x.jpg' where id = current_setting('test.usuals')::uuid $$,
  '23514', null, 'groups_photo_url_in_group: a photo path sits under its own group''s id');
select throws_ok(
  $$ insert into public.notifications (user_id, kind) values ('00000000-0000-4000-8000-000000000001', 'birthdays') $$,
  '23514', null, 'the kinds check still refuses a kind it doesn''t know');
select lives_ok(
  $$ insert into public.notifications (user_id, kind, actor_id, data)
     values ('00000000-0000-4000-8000-000000000001', 'event_new', null, '{}'),
            ('00000000-0000-4000-8000-000000000001', 'poll_picked', null, '{}'),
            ('00000000-0000-4000-8000-000000000001', 'birthday',
             '00000000-0000-4000-8000-000000000003', '{"year": 2031}') $$,
  'and takes birthday, keeping the kinds before it');

select * from finish();
rollback;
