-- Sprint 8's paths can't be hijacked through the caller's temp schema.
--
-- The same trap as definer_search_path_test.sql, which explains it: first
-- thing in the session, Alex plants temp types named uuid, text, int4, bool,
-- timestamptz and jsonb whose check counts its calls and writes down every
-- role it runs as other than the signed-in one. rename_group,
-- replace_group_invite, transfer_ownership, remove_member, leave_group,
-- set_group_photo and birthday_reminders_on run as their owner, and so do
-- is_group_owner and shares_group_with inside the blocks, reports and
-- storage policies. None of the caller's code may run as that owner.
--   Sam, Jordan, Alex and Morgan make their profiles; Sam starts The Usuals
--   and the others join.
--   Sam renames it, uploads and sets a photo, and hands it to Jordan.
--   Jordan makes a new code and removes Morgan; Sam leaves.
--   Alex blocks and reports Jordan, and reads his birthday switch.
--   Alex's remove is refused.
begin;
create extension if not exists pgtap with schema extensions;
select plan(12);
-- Storage says which call it is making; the app opens a photo with a signed link.
set local "storage.operation" to 'storage.object.sign';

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
create domain pg_temp.int4 as pg_catalog.int4 check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.bool as pg_catalog.bool check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.timestamptz as pg_catalog.timestamptz
  check (pg_temp.hijack(value::pg_catalog.text));
create domain pg_temp.jsonb as pg_catalog.jsonb check (pg_temp.hijack(value::pg_catalog.text));

-- The trap is live: Alex's own casts run it (as Alex, so no role is
-- written down).
do $$ begin
  perform pg_catalog.set_config('test.trap_calls', '0', true);
  perform '00000000-0000-4000-8000-000000000001'::uuid;
  perform 'x'::text;
  perform pg_catalog.set_config('test.trap_live',
    pg_catalog.current_setting('test.trap_calls'), true);
end $$;

-- Profiles and the group -----------------------------------------------------------------

do $$
declare
  person record;
begin
  for person in
    select * from (values (1, 'Sam'), (2, 'Jordan'), (3, 'Alex'), (6, 'Morgan')) as p(n, name)
  loop
    perform pg_catalog.set_config('request.jwt.claims', pg_catalog.format(
      '{"sub": "00000000-0000-4000-8000-%s", "role": "authenticated"}',
      pg_catalog.lpad(person.n::pg_catalog.text, 12, '0')), true);
    insert into public.profiles (id, display_name, birth_month, birth_day)
    values (auth.uid(), person.name, 1, 1);
    if person.n = 1 then
      perform pg_catalog.set_config('test.usuals',
        public.start_group('The Usuals')::pg_catalog.text, true);
      perform pg_catalog.set_config('test.code',
        (select i.code from public.group_invite(
           pg_catalog.current_setting('test.usuals')::pg_catalog.uuid) i), true);
    else
      perform public.join_group(pg_catalog.current_setting('test.code'));
    end if;
  end loop;
end $$;

-- Sam, the owner -------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$
declare
  photo pg_catalog.text := pg_catalog.current_setting('test.usuals') operator(pg_catalog.||) '/p.jpg';
  usuals pg_catalog.uuid := pg_catalog.current_setting('test.usuals')::pg_catalog.uuid;
begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.rename_group(usuals, 'Friday Crew');
  insert into storage.objects (bucket_id, name, owner) values ('group-photos', photo, auth.uid());
  perform public.set_group_photo(usuals, photo);
  perform public.transfer_ownership(usuals, '00000000-0000-4000-8000-000000000002'::pg_catalog.uuid);
  perform pg_catalog.set_config('test.in_owner', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan, now the owner ------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$
declare
  usuals pg_catalog.uuid := pg_catalog.current_setting('test.usuals')::pg_catalog.uuid;
begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform pg_catalog.set_config('test.new_code',
    (select r.code from public.replace_group_invite(usuals) r), true);
  perform public.remove_member(usuals, '00000000-0000-4000-8000-000000000006'::pg_catalog.uuid);
  perform pg_catalog.set_config('test.in_new_owner', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Sam leaves -----------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.leave_group(pg_catalog.current_setting('test.usuals')::pg_catalog.uuid);
  perform pg_catalog.set_config('test.in_leave', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Alex blocks, reports and reads his switch; his remove is refused ------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  insert into public.blocks (blocker_id, blocked_id)
  values (auth.uid(), '00000000-0000-4000-8000-000000000002');
  insert into public.reports (reporter_id, reported_user_id)
  values (auth.uid(), '00000000-0000-4000-8000-000000000002');
  perform pg_catalog.set_config('test.switch', public.birthday_reminders_on()::pg_catalog.text, true);
  perform pg_catalog.set_config('test.photos',
    (select pg_catalog.count(*) from storage.objects o)::pg_catalog.text, true);
  begin
    perform public.remove_member(pg_catalog.current_setting('test.usuals')::pg_catalog.uuid,
      '00000000-0000-4000-8000-000000000002'::pg_catalog.uuid);
    perform pg_catalog.set_config('test.alex_remove', 'removed', true);
  exception when sqlstate 'RD021' then
    perform pg_catalog.set_config('test.alex_remove', 'RD021', true);
  end;
  perform pg_catalog.set_config('test.in_member', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- The trap comes down before anything else runs.
drop domain pg_temp.jsonb;
drop domain pg_temp.timestamptz;
drop domain pg_temp.bool;
drop domain pg_temp.int4;
drop domain pg_temp.text;
drop domain pg_temp.uuid;
drop function pg_temp.hijack(pg_catalog.text);
reset role;

-- What ran --------------------------------------------------------------------------------------

select ok(current_setting('test.trap_live')::int >= 2,
  'the trap is live: casts to uuid and text in the caller''s own SQL run it');

select is(current_setting('test.in_owner'), '',
  'rename_group, the photo upload''s policy, set_group_photo and transfer_ownership ran none of the caller''s code as their owner');
select is(current_setting('test.in_new_owner'), '',
  'replace_group_invite and remove_member, with the reminders trigger, ran none of the caller''s code as their owner');
select is(current_setting('test.in_leave'), '',
  'leave_group ran none of the caller''s code as its owner');
select is(current_setting('test.in_member'), '',
  'the blocks and reports policies, birthday_reminders_on, the photo read and the refused remove ran none of the caller''s code as their owner');
select is(current_setting('test.alex_remove'), 'RD021',
  'with the trap set, Alex still can''t remove Jordan');

select results_eq(
  $$ select name, owner_id, photo_url from public.groups $$,
  $$ values ('Friday Crew'::text, '00000000-0000-4000-8000-000000000002'::uuid,
             current_setting('test.usuals') || '/p.jpg') $$,
  'with the trap set, the rename, the photo and the transfer landed');
select results_eq(
  $$ select user_id, role, left_at is null from public.memberships order by user_id $$,
  $$ values ('00000000-0000-4000-8000-000000000001'::uuid, 'member'::text, false),
            ('00000000-0000-4000-8000-000000000002'::uuid, 'owner'::text, true),
            ('00000000-0000-4000-8000-000000000003'::uuid, 'member'::text, true),
            ('00000000-0000-4000-8000-000000000006'::uuid, 'member'::text, false) $$,
  'with the trap set, Sam left as a member, Jordan owns the group, and Morgan was removed');
select results_eq(
  $$ select code, revoked_at is not null from public.group_invites order by created_at, code = current_setting('test.new_code') $$,
  $$ values (current_setting('test.code'), true), (current_setting('test.new_code'), true) $$,
  'with the trap set, the new code was made, then revoked by Morgan''s removal');
select results_eq(
  $$ select (select count(*)::int from public.blocks), (select count(*)::int from public.reports),
            current_setting('test.switch'), current_setting('test.photos') $$,
  $$ values (1, 1, 'true'::text, '1'::text) $$,
  'with the trap set, Alex''s block and report landed, his switch read true, and he read the photo');
select isnt(current_setting('test.new_code'), current_setting('test.code'),
  'replace_group_invite drew a new code');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('rename_group', 'remove_member', 'leave_group', 'transfer_ownership',
                      'replace_group_invite', 'set_group_photo', 'birthday_reminders_on',
                      'is_group_owner', 'shares_group_with')
      and prosecdef
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  9, 'the nine that run as their owner pin search_path to pg_catalog, with pg_temp searched last');

select * from finish();
rollback;
