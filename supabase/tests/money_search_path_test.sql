-- Sprint 10's paths can't be hijacked through the caller's temp schema.
--
-- The same trap as definer_search_path_test.sql, which explains it: first
-- thing in the session, Alex plants temp types named uuid, text, int4, int8,
-- bool, timestamptz and jsonb whose check counts its calls and writes down
-- every role it runs as other than the signed-in one. Every money function
-- runs as its owner (add_expense, update_expense, delete_expense, mark_paid,
-- undo_mark_paid, send_balance_nudge, set_pay_links, money_balances,
-- balance_items, money_activity and expense_people), and with them
-- share_expense, notify_people, the limit triggers and is_group_member in
-- the policies. None of the caller's code may run as that owner.
--   Sam, Jordan and Alex make their profiles; Sam starts The Usuals and the
--   others join. Sam makes Friendsgiving.
--   Sam saves his pay links, adds two costs, changes one, deletes the other
--   and reads every money read.
--   Jordan marks paid, undoes it, and nudges Sam back.
--   Alex adds a cost, is refused changing Sam's, marks paid what he owes Sam
--   and is nudged.
begin;
create extension if not exists pgtap with schema extensions;
select plan(10);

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
create domain pg_temp.int8 as pg_catalog.int8 check (pg_temp.hijack(value::pg_catalog.text));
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

-- Profiles, the group and the event --------------------------------------------------------

do $$
declare
  person record;
begin
  for person in
    select * from (values (1, 'Sam'), (2, 'Jordan'), (3, 'Alex')) as p(n, name)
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
      perform pg_catalog.set_config('test.party', public.create_event(
        pg_catalog.current_setting('test.usuals')::pg_catalog.uuid, 'Friendsgiving',
        event_starts_at => '2030-11-28 22:00:00+00'::pg_catalog.timestamptz,
        event_time_zone => 'America/Chicago')::pg_catalog.text, true);
    else
      perform public.join_group(pg_catalog.current_setting('test.code'));
    end if;
  end loop;
end $$;

-- Sam does everything a payer does --------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$
declare
  party pg_catalog.uuid := pg_catalog.current_setting('test.party')::pg_catalog.uuid;
  everyone pg_catalog.uuid[] := array['00000000-0000-4000-8000-000000000001',
    '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003']::pg_catalog.uuid[];
begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.set_pay_links('@sam', '$sam', 'sam@example.com');
  perform public.add_expense('e0000000-0000-4000-8000-000000000001'::pg_catalog.uuid, party,
    1000, 'Groceries', everyone);
  perform public.add_expense('e0000000-0000-4000-8000-000000000002'::pg_catalog.uuid, party,
    500, 'Ice', everyone);
  perform public.update_expense('e0000000-0000-4000-8000-000000000001'::pg_catalog.uuid, party,
    1200, 'Groceries and pie', everyone);
  perform public.delete_expense('e0000000-0000-4000-8000-000000000002'::pg_catalog.uuid);
  perform pg_catalog.set_config('test.sam_reads', pg_catalog.concat_ws(',',
    (select pg_catalog.count(*) from public.money_balances()),
    (select pg_catalog.count(*) from public.balance_items(
       '00000000-0000-4000-8000-000000000002'::pg_catalog.uuid)),
    (select pg_catalog.count(*) from public.money_activity()),
    (select pg_catalog.count(*) from public.expense_people(
       'e0000000-0000-4000-8000-000000000001'::pg_catalog.uuid)),
    (select pg_catalog.count(*) from public.expense_shares)), true);
  perform pg_catalog.set_config('test.in_sam', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Jordan marks paid, undoes it, and is nudged later ----------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$
declare
  marked pg_catalog.jsonb;
begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  marked := public.mark_paid('00000000-0000-4000-8000-000000000001'::pg_catalog.uuid, 'i_owe');
  perform pg_catalog.set_config('test.undone', public.undo_mark_paid(
    '00000000-0000-4000-8000-000000000001'::pg_catalog.uuid, 'i_owe',
    (marked operator(pg_catalog.->>) 'paid_at')::pg_catalog.timestamptz)::pg_catalog.text, true);
  perform pg_catalog.set_config('test.in_jordan', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- Alex adds, is refused, pays and nudges ----------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$
declare
  party pg_catalog.uuid := pg_catalog.current_setting('test.party')::pg_catalog.uuid;
begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.add_expense('e0000000-0000-4000-8000-000000000003'::pg_catalog.uuid, party,
    900, 'Wine', array['00000000-0000-4000-8000-000000000001',
                       '00000000-0000-4000-8000-000000000003']::pg_catalog.uuid[]);
  begin
    perform public.update_expense('e0000000-0000-4000-8000-000000000001'::pg_catalog.uuid, party,
      1, 'Mine now', array['00000000-0000-4000-8000-000000000003']::pg_catalog.uuid[]);
    perform pg_catalog.set_config('test.alex_change', 'changed', true);
  exception when sqlstate 'RD033' then
    perform pg_catalog.set_config('test.alex_change', 'RD033', true);
  end;
  perform public.mark_paid('00000000-0000-4000-8000-000000000001'::pg_catalog.uuid, 'i_owe');
  perform public.send_balance_nudge('00000000-0000-4000-8000-000000000001'::pg_catalog.uuid);
  perform pg_catalog.set_config('test.in_alex', pg_catalog.current_setting('test.ran_as'), true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform pg_catalog.set_config('test.ran_as', '', true);
  perform public.send_balance_nudge('00000000-0000-4000-8000-000000000002'::pg_catalog.uuid);
  perform pg_catalog.set_config('test.in_nudge', pg_catalog.current_setting('test.ran_as'), true);
end $$;

-- The trap comes down before anything else runs.
drop domain pg_temp.jsonb;
drop domain pg_temp.timestamptz;
drop domain pg_temp.bool;
drop domain pg_temp.int8;
drop domain pg_temp.int4;
drop domain pg_temp.text;
drop domain pg_temp.uuid;
drop function pg_temp.hijack(pg_catalog.text);
reset role;

-- What ran --------------------------------------------------------------------------------------

select ok(current_setting('test.trap_live')::int >= 2,
  'the trap is live: casts to uuid and text in the caller''s own SQL run it');
select is(current_setting('test.in_sam'), '',
  'set_pay_links, add_expense, update_expense, delete_expense, share_expense, notify_people, the limit triggers and the four reads ran none of the caller''s code as their owner');
select is(current_setting('test.in_jordan'), '',
  'mark_paid and undo_mark_paid ran none of the caller''s code as their owner');
select is(current_setting('test.in_alex'), '',
  'add_expense, a refused update_expense, mark_paid and send_balance_nudge ran none of the caller''s code as their owner');
select is(current_setting('test.in_nudge'), '',
  'send_balance_nudge ran none of the caller''s code as its owner');
select is(current_setting('test.alex_change'), 'RD033',
  'with the trap set, Alex still can''t change Sam''s cost');
select is(current_setting('test.sam_reads'), '2,1,1,3,3',
  'with the trap set, Sam''s reads saw Jordan''s and Alex''s balances, Jordan''s one share, the one cost left and its three people');
select is(current_setting('test.undone'), '1', 'with the trap set, Jordan''s Undo put his share back');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('add_expense', 'update_expense', 'delete_expense', 'mark_paid',
                      'undo_mark_paid', 'send_balance_nudge', 'set_pay_links', 'money_balances',
                      'balance_items', 'money_activity', 'expense_people', 'refuse_delete_while_owed')
      and prosecdef
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  18, 'the twelve that run as their owner, and Sprint 16''s six group overloads, pin search_path to pg_catalog, with pg_temp searched last');
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname = 'share_expense'
      and not prosecdef
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  1, 'share_expense runs as its caller (only ever the owner), with the same path');

select * from finish();
rollback;
