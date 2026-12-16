-- Deleting your account as the only one left in your group (Dec 5 fix):
-- delete_account deletes the group and everything in it; an owner with
-- another active member is still refused; a member's deletion is unchanged.
--
-- The people, set up inside this test's own transaction:
--   Lake House: Sam (owner), Jordan and Alex. Sam hosts Cabin weekend, with
--     Secret Santa (drawn) and a bring list, and a date poll, Ski trip.
--     Jordan answers going, votes, writes in the chat, claims a slot, wishes,
--     reports Sam's message and owes Sam $10 of a $30 cost; Alex answers no
--     and owes Sam $10. Sam claims a slot. Then Jordan and Alex leave, still
--     owing, so Sam is the only active member left, with a live invite.
--   Book Club: Riley (owner), Casey and Morgan. Riley hosts Chapter one with
--     a bring list; Casey answers going, writes in the chat and claims a
--     slot; Morgan answers no; Casey and Morgan owe Riley $10 each.
-- Done when: "A sole owner can delete their account; the group goes with
-- it, and nothing else changes."
begin;
create extension if not exists pgtap with schema extensions;
select plan(32);

insert into public.profiles (id, display_name, birth_month, birth_day) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 5, 21),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 9, 17);


-- Lake House --------------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.lake', public.start_group('Lake House')::text, true);
  perform set_config('test.lake_code',
    (select i.code from public.group_invite(current_setting('test.lake')::uuid) i), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.lake_code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.lake_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.cabin', public.create_event(
    event_group_id => current_setting('test.lake')::uuid,
    event_title => 'Cabin weekend',
    event_starts_at => now() + interval '10 days',
    secret_santa_on => true,
    bring_list_on => true)::text, true);
  perform set_config('test.ski', public.create_poll(
    gen_random_uuid(), 'Ski trip',
    array[current_date + 30, current_date + 31], poll_time_zone => 'UTC')::text, true);
  perform set_config('test.firewood',
    (public.add_slot(current_setting('test.cabin')::uuid, 'Firewood')).id::text, true);
  perform set_config('test.ice',
    (public.add_slot(current_setting('test.cabin')::uuid, 'Ice')).id::text, true);
  perform public.claim_slot(current_setting('test.ice')::uuid);
  perform public.send_message(current_setting('test.cabin')::uuid, gen_random_uuid(), 'Who brings the boat?');
  perform public.add_expense(gen_random_uuid(), current_setting('test.cabin')::uuid, 3000, 'Groceries',
    array['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
          '00000000-0000-4000-8000-000000000003']::uuid[]);
  insert into public.rsvps (event_id, user_id, response)
  values (current_setting('test.cabin')::uuid, auth.uid(), 'going')
  on conflict (event_id, user_id) do update set response = excluded.response;
  insert into public.ss_participants (event_id, user_id, joined)
  values (current_setting('test.cabin')::uuid, auth.uid(), true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin
  insert into public.rsvps (event_id, user_id, response)
  values (current_setting('test.cabin')::uuid, auth.uid(), 'going');
  insert into public.ss_participants (event_id, user_id, joined)
  values (current_setting('test.cabin')::uuid, auth.uid(), true);
  perform public.vote_on_poll(
    (select o.id from public.date_poll_options o
      where o.event_id = current_setting('test.ski')::uuid
      order by o.id limit 1), true);
  perform public.claim_slot(current_setting('test.firewood')::uuid);
  perform public.send_message(current_setting('test.cabin')::uuid, gen_random_uuid(), 'Not me');
  perform public.report_message(
    (select m.id from public.event_messages m
      where m.event_id = current_setting('test.cabin')::uuid
        and m.user_id = '00000000-0000-4000-8000-000000000001'));
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin
  insert into public.rsvps (event_id, user_id, response)
  values (current_setting('test.cabin')::uuid, auth.uid(), 'no');
  insert into public.ss_participants (event_id, user_id, joined)
  values (current_setting('test.cabin')::uuid, auth.uid(), true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin perform public.draw_secret_santa(current_setting('test.cabin')::uuid); end $$;
reset role;

-- The wish list, written as the owner: delete_account is what is tested.
insert into public.ss_wishes (event_id, user_id, note)
values (current_setting('test.cabin')::uuid, '00000000-0000-4000-8000-000000000002', 'Wool socks');

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.leave_group(current_setting('test.lake')::uuid); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';
do $$ begin perform public.leave_group(current_setting('test.lake')::uuid); end $$;


-- Book Club ---------------------------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book', public.start_group('Book Club')::text, true);
  perform set_config('test.book_code',
    (select i.code from public.group_invite(current_setting('test.book')::uuid) i), true);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.book_code')); end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.book_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.chapter', public.create_event(
    event_group_id => current_setting('test.book')::uuid,
    event_title => 'Chapter one',
    event_starts_at => now() + interval '5 days',
    bring_list_on => true)::text, true);
  perform set_config('test.snacks',
    (public.add_slot(current_setting('test.chapter')::uuid, 'Snacks')).id::text, true);
  perform public.add_expense(gen_random_uuid(), current_setting('test.chapter')::uuid, 3000, 'Books',
    array['00000000-0000-4000-8000-000000000004', '00000000-0000-4000-8000-000000000005',
          '00000000-0000-4000-8000-000000000006']::uuid[]);
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin
  insert into public.rsvps (event_id, user_id, response)
  values (current_setting('test.chapter')::uuid, auth.uid(), 'going');
  perform public.claim_slot(current_setting('test.snacks')::uuid);
  perform public.send_message(current_setting('test.chapter')::uuid, gen_random_uuid(), 'Halfway through');
end $$;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin
  insert into public.rsvps (event_id, user_id, response)
  values (current_setting('test.chapter')::uuid, auth.uid(), 'no');
end $$;
reset role;


-- What belongs to Lake House, and fingerprints of every public table ---------------------

create temp table lake_ids (kind text, id text);
insert into lake_ids
select 'group', current_setting('test.lake')
union all select 'event', e.id::text from public.events e
  where e.group_id = current_setting('test.lake')::uuid
union all select 'expense', x.id::text from public.expenses x
  join public.events e on e.id = x.event_id where e.group_id = current_setting('test.lake')::uuid
union all select 'option', o.id::text from public.date_poll_options o
  join public.events e on e.id = o.event_id where e.group_id = current_setting('test.lake')::uuid
union all select 'report', r.id::text from public.reports r
  join public.event_messages m on m.id = r.message_id
  join public.events e on e.id = m.event_id where e.group_id = current_setting('test.lake')::uuid;

-- A row in Lake House: the group, its events, or a row hanging off them.
create function pg_temp.in_lake(tbl text, j jsonb)
returns boolean
language sql
as $$
  select exists (
    select 1 from lake_ids l
     where (l.kind = 'group' and (j ->> 'group_id' = l.id or (tbl = 'groups' and j ->> 'id' = l.id)))
        or (l.kind = 'event' and (j ->> 'event_id' = l.id or (tbl = 'events' and j ->> 'id' = l.id)))
        or (l.kind = 'expense' and j ->> 'expense_id' = l.id)
        or (l.kind = 'option' and j ->> 'option_id' = l.id))
$$;

-- Left out of "nothing else changes": Lake House's rows, the report about
-- its message (checked on its own), Sam's profile and Sam's own rows.
create function pg_temp.left_out(tbl text, j jsonb)
returns boolean
language sql
as $$
  select pg_temp.in_lake(tbl, j)
      or (tbl = 'reports' and j ->> 'id' in (select l.id from lake_ids l where l.kind = 'report'))
      or (tbl = 'profiles' and j ->> 'id' = '00000000-0000-4000-8000-000000000001')
      or j ->> 'user_id' = '00000000-0000-4000-8000-000000000001'
$$;

-- Per public table: rows in Lake House, and a digest of the rest (of every
-- row when everything is false).
create function pg_temp.tables(everything boolean)
returns table (tbl text, lake_rows bigint, digest text)
language plpgsql
as $$
declare
  t record;
begin
  for t in
    select c.relname::text as name from pg_catalog.pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p')
     order by 1
  loop
    return query execute format(
      'select %L::text,
              count(*) filter (where pg_temp.in_lake(%L, j)),
              coalesce(md5(string_agg(j::text, ''|'' order by j::text)
                             filter (where $1 or not pg_temp.left_out(%L, j))), '''')
         from (select to_jsonb(x) as j from public.%I x) s',
      t.name, t.name, t.name, t.name) using everything;
  end loop;
end;
$$;

create temp table everything_before as select * from pg_temp.tables(true);
create temp table outside_before as select * from pg_temp.tables(false);

select is(
  (select array_agg(tbl order by tbl) from outside_before where lake_rows = 0
     and tbl in ('date_poll_options', 'date_poll_votes', 'event_messages', 'events', 'expense_shares',
                 'expenses', 'group_invites', 'groups', 'memberships', 'notifications', 'reminders',
                 'rsvps', 'secret_santa', 'slots', 'ss_assignments', 'ss_participants', 'ss_wishes')),
  null,
  'before: Lake House has rows in every table its delete must empty');
select ok(
  (select s.drawn_at is not null from public.secret_santa s
    where s.event_id = current_setting('test.cabin')::uuid),
  'before: its Secret Santa is drawn');
select is(
  (select count(*)::int from public.expense_shares s
     join public.expenses x on x.id = s.expense_id
    where x.event_id = current_setting('test.cabin')::uuid
      and s.paid_at is null
      and s.user_id in ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003')),
  2, 'before: Jordan and Alex, who left, still owe Sam');
select is(
  (select array_agg(m.user_id order by m.user_id) from public.memberships m
    where m.group_id = current_setting('test.lake')::uuid and m.left_at is null),
  array['00000000-0000-4000-8000-000000000001']::uuid[],
  'before: Sam is Lake House''s only active member');
select ok(
  exists (select 1 from public.group_invites gi
           where gi.group_id = current_setting('test.lake')::uuid
             and gi.revoked_at is null and gi.expires_at > now()),
  'before: Lake House has a live invite');
select ok(
  exists (select 1 from public.rsvps r
           where r.event_id = current_setting('test.cabin')::uuid
             and r.user_id = '00000000-0000-4000-8000-000000000003' and r.response = 'no')
  and exists (select 1 from public.event_messages m
               where m.event_id = current_setting('test.cabin')::uuid
                 and m.user_id = '00000000-0000-4000-8000-000000000002'),
  'before: rows of people who left stay in Lake House');


-- An owner with another active member is refused ----------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
select throws_ok($$ select public.delete_account() $$, 'RD022', 'owner_must_transfer',
  'Riley owns Book Club with Casey and Morgan in it: refused');
reset role;

select is(
  (select array_agg(row(tbl, digest)::text order by tbl) from pg_temp.tables(true)),
  (select array_agg(row(tbl, digest)::text order by tbl) from everything_before),
  'the refusal changes nothing anywhere');
select ok(
  exists (select 1 from auth.users where id = '00000000-0000-4000-8000-000000000004'),
  'Riley keeps his auth user');


-- Sam, Lake House's only active member, deletes his account -----------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select lives_ok($$ select public.delete_account() $$,
  'Sam, the only active member of the group he owns, deletes his account');
reset role;

select is(
  (select count(*)::int from auth.users where id = '00000000-0000-4000-8000-000000000001'),
  0, 'his auth.users row is gone');
select ok(
  (select deleted_at is not null and avatar_url is null from public.profiles
    where id = '00000000-0000-4000-8000-000000000001'),
  'his profile is scrubbed, as for any deleted account');
select is(
  (select count(*)::int from public.groups where id = current_setting('test.lake')::uuid),
  0, 'Lake House is gone');
select is(
  (select array_agg(tbl order by tbl) from pg_temp.tables(false) where lake_rows > 0),
  null, 'no table has a row of Lake House left');
select is(
  (select count(*)::int from public.secret_santa s
     join lake_ids l on l.kind = 'event' and l.id = s.event_id::text),
  0, 'the drawn Secret Santa went with it');
select is(
  (select count(*)::int from public.ss_assignments a
     join lake_ids l on l.kind = 'event' and l.id = a.event_id::text),
  0, 'and its pairs');
select is(
  (select count(*)::int from public.expense_shares s
     join lake_ids l on l.kind = 'expense' and l.id = s.expense_id::text),
  0, 'the unpaid shares of people who left went with their cost');
select is(
  (select count(*)::int from public.date_poll_votes v
     join lake_ids l on l.kind = 'option' and l.id = v.option_id::text),
  0, 'Jordan''s vote, cast before he left, is gone');
select is(
  (select count(*)::int from public.memberships
    where group_id = current_setting('test.lake')::uuid),
  0, 'every Lake House membership is gone, left ones included');
select is(
  (select count(*)::int from public.group_invites
    where group_id = current_setting('test.lake')::uuid),
  0, 'its invite is gone');
select is(
  (select row(r.message_id, r.message_body, r.reporter_id)::text from public.reports r
     join lake_ids l on l.kind = 'report' and l.id = r.id::text),
  row(null::uuid, 'Who brings the boat?', '00000000-0000-4000-8000-000000000002'::uuid)::text,
  'Jordan''s report stays, with no message and the words it copied');
select is(
  (select array_agg(row(tbl, digest)::text order by tbl) from pg_temp.tables(false)),
  (select array_agg(row(tbl, digest)::text order by tbl) from outside_before),
  'nothing else in the database changed: Book Club, the others, app_config');
select ok(
  (select count(*) = 2 from public.profiles
    where id in ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003')
      and deleted_at is null)
  and (select count(*) = 2 from auth.users
        where id in ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003')),
  'Jordan and Alex, who had left, keep their accounts');


-- Casey, a member of Book Club, deletes her account, as before ----------------------------

create temp table book_events_before as
  select e.* from public.events e where e.group_id = current_setting('test.book')::uuid;

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
select lives_ok($$ select public.delete_account() $$, 'Casey, a member, deletes her account');
reset role;

select is(
  (select count(*)::int from auth.users where id = '00000000-0000-4000-8000-000000000005'),
  0, 'her auth.users row is gone');
select ok(
  (select left_at is not null from public.memberships
    where group_id = current_setting('test.book')::uuid
      and user_id = '00000000-0000-4000-8000-000000000005'),
  'she has left Book Club, as leave_group does');
select is(
  (select array_agg(m.user_id order by m.user_id) from public.memberships m
    where m.group_id = current_setting('test.book')::uuid and m.left_at is null),
  array['00000000-0000-4000-8000-000000000004', '00000000-0000-4000-8000-000000000006']::uuid[],
  'Book Club stays, with Riley and Morgan in it');
select is(
  (select count(*)::int from public.events e
    where e.group_id = current_setting('test.book')::uuid
      and (e.*)::text in (select (b.*)::text from book_events_before b)),
  (select count(*)::int from book_events_before),
  'Book Club''s events are untouched');
select is(
  (select count(*)::int from public.expense_shares s
     join public.expenses x on x.id = s.expense_id
    where x.event_id = current_setting('test.chapter')::uuid
      and s.user_id = '00000000-0000-4000-8000-000000000005'
      and s.paid_at is null),
  1, 'her share stays, so Riley still sees what she owed');
select is(
  (select count(*)::int from public.rsvps where user_id = '00000000-0000-4000-8000-000000000005')
  + (select count(*)::int from public.event_messages where user_id = '00000000-0000-4000-8000-000000000005'),
  0, 'her RSVP and chat message are gone');
select ok(
  (select claimed_by is null from public.slots where id = current_setting('test.snacks')::uuid),
  'her slot claim is released, as when anyone leaves');
select ok(
  exists (select 1 from public.rsvps
           where event_id = current_setting('test.chapter')::uuid
             and user_id = '00000000-0000-4000-8000-000000000006' and response = 'no'),
  'Morgan''s answer stays');

select * from finish();
rollback;
