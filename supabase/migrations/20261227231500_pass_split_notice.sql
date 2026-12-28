-- Rounds+ piece 3 (plus-3), Part N: telling people about a split of the
-- pass, and renewals that stop asking (docs/sprints/plus-plan.md, amendment
-- 2, "plus-3 Part N").
--
-- 20261226060000_group_cost.sql made the split and told nobody, because its
-- words had no approved board. They have one now (V2PlusSplitPush,
-- V2PlusInbox, V2PlusRenewAsk).
--
-- New here:
--   notifications       a kind, pass_split: "Sam split Rounds+ among 7 of
--                       you. Your share is $3.57." One row for each person
--                       in a split but the buyer, with their own share.
--   app_config          pass_split_min_app_version "2.0.0": send-push sends
--                       a pass_split push only to a phone at or above it,
--                       since only that phone can open the share (Decided
--                       29). The bell's row is written for everyone; an
--                       older app leaves out a kind it doesn't know.
--   pass_charges        ask_declined_at: when the buyer said "Not this
--                       time" to splitting this charge.
--   keep_split_ask_closed   a trigger on pass_charges: once the buyer of a
--                       monthly pass has said so, each later monthly charge
--                       of that pass starts with its ask closed. A yearly
--                       pass goes on asking once at each renewal.
--
-- Changed here:
--   split_pass_cost     writes the pass_split rows, and counts as one of
--                       the caller's costs (check_rate, expenses), as
--                       add_expense does, now that it sends pushes.
--   unsplit_pass_cost   takes those rows away with the split.
--   drop_refunded_split   takes away the row of each person whose unpaid
--                       share a refund removes.
--   close_pass_split_ask  keeps that the answer was "Not this time".
--   pass_split_asks     also answers who shared the pass last time:
--                       last_user_ids and last_people_count. Dropped and
--                       made again, as its columns change. No released
--                       phone calls it.
--
-- Nobody is pushed at a renewal: the card on Home, from pass_split_asks, is
-- the ask.
--
-- Access: nothing new to call. A pass_split row is read as any other bell
-- row, by its own person while they are in the group. pass_charges still has
-- no policy and no grant. The five the buyer calls keep who may run them.
--
-- No new error code: RD047 too_many_writes is used again. RD125, the first
-- code kept for this part, is still free.


-- pass_charges: the buyer said "Not this time" --------------------------------------------

alter table public.pass_charges
  add column ask_declined_at timestamptz,
  add constraint pass_charges_declined_is_closed
    check (ask_declined_at is null or ask_closed_at is not null);

comment on column public.pass_charges.ask_declined_at is
  'When the buyer said "Not this time" to splitting it (close_pass_split_ask). On a monthly charge it also ends the asking for the pass''s later monthly charges (keep_split_ask_closed). Null when they split it, or haven''t answered.';
comment on column public.pass_charges.ask_closed_at is
  'When the buyer answered whether to split it, by splitting or by saying not now, or when it was charged if they had already ended the asking (keep_split_ask_closed). Null: still to ask, once (Builds 4).';

create function public.keep_split_ask_closed()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
-- Before a charge is written: a monthly one whose buyer has said "Not this
-- time" to an earlier monthly charge of the same pass starts with its ask
-- closed, so pass_split_asks leaves it out and pass_cost says ask_open
-- false. It can still be split from the pass in Group settings.
begin
  if new.plan = 'monthly'
     and new.ask_closed_at is null
     and exists (
       select 1
         from public.pass_charges c
        where c.pass_id = new.pass_id
          and c.buyer_id = new.buyer_id
          and c.plan = 'monthly'
          and c.ask_declined_at is not null)
  then
    new.ask_closed_at := pg_catalog.now();
  end if;
  return new;
end;
$$;

comment on function public.keep_split_ask_closed() is
  'Trigger: a monthly pass charge starts with its ask closed when its buyer already said "Not this time" to an earlier monthly charge of the same pass (plus-3).';

revoke all on function public.keep_split_ask_closed() from public, anon, authenticated;

create trigger pass_charges_keep_split_ask_closed
  before insert on public.pass_charges
  for each row
  execute function public.keep_split_ask_closed();


-- notifications: the kind pass_split ------------------------------------------------------

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known check (kind in (
    'event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge', 'santa_nudge',
    'santa_drawn', 'reminder', 'poll_new', 'poll_nudge', 'poll_picked', 'birthday',
    'chat_message', 'expense_new', 'balance_paid', 'balance_nudge', 'slot_removed',
    'guest_answered', 'chat_reaction', 'chat_mention', 'crew_message', 'event_nudge',
    'birthday_heads_up', 'birthday_last_call', 'birthday_card', 'birthday_today',
    'pass_split'));


-- app_config ------------------------------------------------------------------------------

insert into public.app_config (key, value) values
  ('pass_split_min_app_version', '"2.0.0"');


-- Comments that list things -----------------------------------------------------------------

-- Each is added to where it stands, not written out again, so a part built
-- beside this one can add to the same comment.
do $$
declare
  edit record;
  now_says text;
begin
  for edit in
    select *
      from (values
        ('table public.app_config',
         pg_catalog.obj_description('public.app_config'::pg_catalog.regclass, 'pg_class'),
         ' whose notifications carry answer buttons);',
         ' whose notifications carry answer buttons); pass_split_min_app_version (the first app version sent the push that the Rounds+ pass was split);'),
        ('column public.notifications.kind',
         (select pg_catalog.col_description(a.attrelid, a.attnum)
            from pg_catalog.pg_attribute a
           where a.attrelid = 'public.notifications'::pg_catalog.regclass and a.attname = 'kind'),
         ' or birthday_today',
         ', birthday_today or pass_split'),
        ('column public.notifications.data',
         (select pg_catalog.col_description(a.attrelid, a.attnum)
            from pg_catalog.pg_attribute a
           where a.attrelid = 'public.notifications'::pg_catalog.regclass and a.attname = 'data'),
         ' Amounts in cents, never written out.',
         ' pass_split (no event, plus-3): group_name, expense_id, amount_cents (what Apple charged), people_count (everyone in the split) and share_cents (this person''s own). Amounts in cents, never written out.'),
        ('column public.notifications.actor_id',
         (select pg_catalog.col_description(a.attrelid, a.attnum)
            from pg_catalog.pg_attribute a
           where a.attrelid = 'public.notifications'::pg_catalog.regclass and a.attname = 'actor_id'),
         ' who marked for balance_paid;',
         ' the pass''s buyer for pass_split; who marked for balance_paid;'),
        ('function public.check_rate(text)',
         pg_catalog.obj_description('public.check_rate(text)'::pg_catalog.regprocedure, 'pg_proc'),
         ' add_expense,',
         ' add_expense, split_pass_cost,'),
        ('function public.notify_people(uuid[], text, uuid, uuid, jsonb, uuid)',
         pg_catalog.obj_description(
           'public.notify_people(uuid[], text, uuid, uuid, jsonb, uuid)'::pg_catalog.regprocedure, 'pg_proc'),
         '(balance_paid, balance_nudge,',
         '(balance_paid, balance_nudge, pass_split,')
      ) as e(what, says, old_words, new_words)
  loop
    now_says := pg_catalog.replace(edit.says, edit.old_words, edit.new_words);
    if edit.says is null or now_says = edit.says then
      raise exception 'the comment on % no longer says "%"', edit.what, edit.old_words;
    end if;
    execute pg_catalog.format('comment on %s is %L', edit.what, now_says);
  end loop;
end;
$$;


-- A refund --------------------------------------------------------------------------------

create or replace function public.drop_refunded_split(charge_id uuid)
returns void
language plpgsql
volatile
set search_path = pg_catalog, pg_temp
as $$
-- A refund takes back what is still owed on the charge's split: every
-- unpaid share of someone other than the buyer goes, and when that leaves
-- nobody but the buyer in it, the cost goes too. A share already paid stays
-- as it is: that money is between the two of them.
-- Holds the cost's row for update first, as update_expense does, so a
-- mark_paid at the same moment either lands first and its share stays, or
-- waits and finds nothing to mark.
-- Someone whose share goes loses its bell row with it (pass_split), read or
-- not, so the bell never asks for a share that is gone.
-- Runs as its caller, which can only be the database's owner.
declare
  cost record;
begin
  select x.id, x.payer_id
    into cost
    from public.expenses x
   where x.pass_charge_id = drop_refunded_split.charge_id
     for update;

  if not found then
    return;
  end if;

  delete from public.notifications n
   where n.kind = 'pass_split'
     and (n.data ->> 'expense_id') = cost.id::text
     and n.user_id in (
       select s.user_id
         from public.expense_shares s
        where s.expense_id = cost.id
          and s.user_id <> cost.payer_id
          and s.paid_at is null);

  delete from public.expense_shares s
   where s.expense_id = cost.id
     and s.user_id <> cost.payer_id
     and s.paid_at is null;

  if not exists (
    select 1 from public.expense_shares s
     where s.expense_id = cost.id
       and s.user_id <> cost.payer_id
  ) then
    delete from public.expenses x where x.id = cost.id;
  end if;
end;
$$;

comment on function public.drop_refunded_split(uuid) is
  'After a refund: deletes the unpaid shares of everyone but the buyer on the charge''s split, with their pass_split bell rows, and the cost itself when nobody but the buyer is left in it. Internal: only the database''s owner runs it.';


-- Who is still to be asked, and who shared it last time -------------------------------------

drop function public.pass_split_asks();

create function public.pass_split_asks()
returns table (
  charge_id uuid,
  group_id uuid,
  group_name text,
  plan text,
  amount_cents integer,
  currency text,
  charged_at timestamptz,
  renewal boolean,
  last_user_ids uuid[],
  last_people_count integer
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The caller's charges they haven't answered about yet: bought by them, in
-- a group they are still an active member of, open (pass_charge_state) and
-- with no ask_closed_at. The newest first, then by group name. renewal is
-- false for a pass's first charge, which the thank-you moment offers to
-- split, and true for each one after, which is asked about once (Builds 4).
-- An ask ends by splitting (split_pass_cost) or by saying not now
-- (close_pass_split_ask); after a not now on a monthly pass its renewals are
-- never asked about (keep_split_ask_closed).
-- Who shared it last time, from the split of the same pass's charge just
-- before this one:
--   last_people_count  how many were in it, the buyer too when they were
--   last_user_ids      those of them still in the group, so all of them can
--                      be in the next split, the longest in the group first
-- 0 and an empty list when there was no charge before, it wasn't split, or
-- Apple refunded it.
-- Errors: RD001 not_signed_in.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  return query
  select c.id,
         c.group_id,
         g.name,
         c.plan,
         c.amount_cents,
         c.currency,
         c.charged_at,
         exists (
           select 1 from public.pass_charges o
            where o.pass_id = c.pass_id
              and o.period_ends_at < c.period_ends_at),
         last_split.user_ids,
         last_split.people_count
    from public.pass_charges c
    join public.groups g on g.id = c.group_id
    left join lateral (
      select o.id, o.refunded_at
        from public.pass_charges o
       where o.pass_id = c.pass_id
         and o.period_ends_at < c.period_ends_at
       order by o.period_ends_at desc, o.created_at desc, o.id
       limit 1
    ) before on true
   cross join lateral (
      select coalesce(
               pg_catalog.array_agg(s.user_id order by m.joined_at, s.user_id)
                 filter (where m.user_id is not null),
               '{}'::uuid[]) as user_ids,
             pg_catalog.count(*)::integer as people_count
        from public.expenses x
        join public.expense_shares s on s.expense_id = x.id
        left join public.memberships m
          on m.group_id = c.group_id
         and m.user_id = s.user_id
         and m.left_at is null
       where x.pass_charge_id = before.id
         and before.refunded_at is null
    ) last_split
   where c.buyer_id = caller
     and c.ask_closed_at is null
     and public.is_group_member(c.group_id)
     and public.pass_charge_state(c) = 'open'
   order by c.charged_at desc, g.name, c.id;
end;
$$;

comment on function public.pass_split_asks() is
  'The caller''s pass charges still to ask about, across their groups, newest first: charge_id, group_id, group_name, plan, amount_cents, currency, charged_at, renewal (false for a pass''s first charge), and who shared the charge before: last_user_ids (those still in the group) and last_people_count (everyone who was in it), empty and 0 when it wasn''t split or was refunded. Only charges they paid, in groups they are in, that can be split now and haven''t been answered. Errors: RD001 not_signed_in.';

revoke all on function public.pass_split_asks() from public, anon, authenticated;
grant execute on function public.pass_split_asks() to authenticated;


-- The buyer's writes ------------------------------------------------------------------------

create or replace function public.split_pass_cost(charge_id uuid, shares jsonb)
returns public.expenses
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The buyer shares one charge out. shares is who is in and what each owes:
--   [{"user_id": "<uuid>", "amount_cents": 1000}, ...]
-- each person once, each amount a whole number of cents above zero. The
-- buyer may be in or out, and someone else has to be in. The phone starts
-- from even shares, the buyer included, and the buyer may change them
-- (Builds 2); the server takes whatever adds up.
-- Adding up: the shares come to the charge's amount, or short of it by
-- fewer cents than there are people in, which is what an even split
-- leaves over when the buyer is out. Never more than Apple charged
-- (Builds 5).
-- Makes the cost: the charge's amount, the caller as payer, on the group,
-- with one share per person; the caller's own is born paid. Closes the
-- charge's ask. Returns the expenses row.
-- Tells everyone in it but the buyer: one notifications row each, of kind
-- pass_split, in the group, with the buyer as actor and
--   {actor_name, group_name, expense_id, amount_cents, people_count,
--    share_cents}
-- amount_cents the whole charge, people_count everyone in it, share_cents
-- that person's own share. send-push sends it to phones at or above
-- app_config's pass_split_min_app_version, unless balance reminders are off
-- or the group is muted.
-- Errors, checked in this order:
--   RD001 not_signed_in         no signed-in caller
--   RD106 pass_cost_not_found   no such charge, the caller didn't pay it,
--                               or isn't an active member of its group
--   RD108 pass_cost_split       it is already split
--   RD107 pass_cost_closed      refunded, its period ended, or not the
--                               period the group has
--   23514 pass_shares_shape     shares isn't such a list
--   RD035 nobody_to_split_with  nobody but the caller is in
--   RD023 member_not_found      someone in it isn't an active member of the
--                               group
--   23514 pass_shares_total     the shares don't add up to the charge
--   RD047 too_many_writes       the caller has added rate_expenses_max_count
--                               costs in rate_window_minutes (check_rate,
--                               detail expenses): a split now sends pushes,
--                               and can be taken back and made again
-- Holds the group's row against a delete, a leave and a removal, so
-- delete_group either sees this cost's unpaid shares or lands first and
-- this finds no charge, and nobody is given a share as they go; then the
-- charge's row, so two splits take turns and a refund waits. Runs as its
-- owner, because the phone has no grant on the three tables; it checks the
-- caller itself. All the writes happen, or none do.
declare
  caller constant uuid := auth.uid();
  charge public.pass_charges;
  made public.expenses;
  head_count integer;
  total bigint;
  told record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select c.* into charge
    from public.pass_charges c
   where c.id = split_pass_cost.charge_id;

  if not found
     or charge.buyer_id is distinct from caller
     or not public.is_group_member(charge.group_id)
  then
    raise exception using errcode = 'RD106', message = 'pass_cost_not_found';
  end if;

  perform 1 from public.groups g where g.id = charge.group_id for share;

  select c.* into charge
    from public.pass_charges c
   where c.id = split_pass_cost.charge_id
     for update;

  -- Read again under the locks: the buyer may have left, or been removed,
  -- while this call waited.
  if not found or not public.is_group_member(charge.group_id) then
    raise exception using errcode = 'RD106', message = 'pass_cost_not_found';
  end if;

  if exists (select 1 from public.expenses x where x.pass_charge_id = charge.id) then
    raise exception using errcode = 'RD108', message = 'pass_cost_split';
  end if;

  if public.pass_charge_state(charge) <> 'open' then
    raise exception using errcode = 'RD107', message = 'pass_cost_closed';
  end if;

  if split_pass_cost.shares is null
     or pg_catalog.jsonb_typeof(split_pass_cost.shares) <> 'array'
     or pg_catalog.jsonb_array_length(split_pass_cost.shares) = 0
     or exists (
       select 1
         from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value)
        where pg_catalog.jsonb_typeof(item.value) <> 'object'
           or pg_catalog.jsonb_typeof(item.value -> 'user_id') is distinct from 'string'
           or (item.value ->> 'user_id')
                !~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
           or pg_catalog.jsonb_typeof(item.value -> 'amount_cents') is distinct from 'number'
           or (item.value ->> 'amount_cents') !~ '^[1-9][0-9]{0,8}$')
     or (select pg_catalog.count(*) <> pg_catalog.count(distinct pg_catalog.lower(item.value ->> 'user_id'))
           from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value))
  then
    raise exception using
      errcode = 'check_violation',
      message = 'shares must list each person once with a whole amount above zero',
      constraint = 'pass_shares_shape';
  end if;

  if not exists (
    select 1
      from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value)
     where (item.value ->> 'user_id')::uuid <> caller
  ) then
    raise exception using errcode = 'RD035', message = 'nobody_to_split_with';
  end if;

  if exists (
    select 1
      from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value)
     where not exists (
       select 1 from public.memberships m
        where m.group_id = charge.group_id
          and m.user_id = (item.value ->> 'user_id')::uuid
          and m.left_at is null)
  ) then
    raise exception using errcode = 'RD023', message = 'member_not_found';
  end if;

  select pg_catalog.count(*)::integer,
         pg_catalog.sum((item.value ->> 'amount_cents')::bigint)
    into head_count, total
    from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value);

  if total > charge.amount_cents or total <= charge.amount_cents - head_count then
    raise exception using
      errcode = 'check_violation',
      message = 'the shares must add up to the charge',
      constraint = 'pass_shares_total';
  end if;

  perform public.check_rate('expenses');

  insert into public.expenses as x (group_id, pass_charge_id, payer_id, amount_cents, note)
  values (charge.group_id, charge.id, caller, charge.amount_cents, 'Rounds+')
  returning x.* into made;

  insert into public.expense_shares (expense_id, user_id, amount_cents, paid_at, marked_by)
  select made.id,
         (item.value ->> 'user_id')::uuid,
         (item.value ->> 'amount_cents')::integer,
         case when (item.value ->> 'user_id')::uuid = caller then now() end,
         case when (item.value ->> 'user_id')::uuid = caller then caller end
    from pg_catalog.jsonb_array_elements(split_pass_cost.shares) as item(value);

  update public.pass_charges c
     set ask_closed_at = coalesce(c.ask_closed_at, now())
   where c.id = charge.id;

  -- One call per amount, so an even split wakes send-push once or twice.
  for told in
    select s.amount_cents as share_cents,
           pg_catalog.array_agg(s.user_id order by s.user_id) as people
      from public.expense_shares s
     where s.expense_id = made.id
       and s.user_id <> caller
     group by s.amount_cents
     order by s.amount_cents
  loop
    perform public.notify_people(
      told.people, 'pass_split', null, caller,
      pg_catalog.jsonb_build_object(
        'expense_id', made.id,
        'group_name', (select g.name from public.groups g where g.id = made.group_id),
        'amount_cents', made.amount_cents,
        'people_count', head_count,
        'share_cents', told.share_cents),
      made.group_id);
  end loop;

  return made;
end;
$$;

comment on function public.split_pass_cost(uuid, jsonb) is
  'The buyer shares one pass charge out: shares is [{user_id, amount_cents}], each person once, adding up to the charge (or short by fewer cents than people in). Makes the group''s cost with the caller as payer and their own share born paid, and closes the charge''s ask. Tells everyone in it but the caller (pass_split), each with their own share. Counts as one of the caller''s costs (check_rate, expenses). Returns the expenses row. Errors: RD001 not_signed_in, RD106 pass_cost_not_found, RD108 pass_cost_split, RD107 pass_cost_closed, 23514 pass_shares_shape, RD035 nobody_to_split_with, RD023 member_not_found, 23514 pass_shares_total, RD047 too_many_writes.';

create or replace function public.unsplit_pass_cost(charge_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The buyer takes a charge's split back, with its shares, while nobody but
-- them has paid: the way to change who is in or what each owes. The charge
-- can be split again while it is open. Its ask stays closed. Nobody is
-- told, and the bell rows that told them about it (pass_split) go with it,
-- read or not, so the bell never asks for a share that is gone; one not yet
-- pushed isn't sent.
-- Errors, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD106 pass_cost_not_found  no such charge, the caller didn't pay it, or
--                              isn't an active member of its group
--   RD109 pass_cost_not_split  it isn't split
--   RD034 share_paid           someone but the caller has paid their share
-- Locks the cost's row first, as delete_expense does, so a mark_paid at the
-- same moment either lands first (and this is refused) or waits for it.
declare
  caller constant uuid := auth.uid();
  charge public.pass_charges;
  cost_id uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select c.* into charge
    from public.pass_charges c
   where c.id = unsplit_pass_cost.charge_id;

  if not found
     or charge.buyer_id is distinct from caller
     or not public.is_group_member(charge.group_id)
  then
    raise exception using errcode = 'RD106', message = 'pass_cost_not_found';
  end if;

  select x.id into cost_id
    from public.expenses x
   where x.pass_charge_id = charge.id
     for update;

  if not found then
    raise exception using errcode = 'RD109', message = 'pass_cost_not_split';
  end if;

  if exists (
    select 1 from public.expense_shares s
     where s.expense_id = cost_id
       and s.user_id <> caller
       and s.paid_at is not null
  ) then
    raise exception using errcode = 'RD034', message = 'share_paid';
  end if;

  delete from public.notifications n
   where n.kind = 'pass_split'
     and (n.data ->> 'expense_id') = cost_id::text
     and n.user_id in (
       select s.user_id from public.expense_shares s where s.expense_id = cost_id);

  delete from public.expenses x where x.id = cost_id;
end;
$$;

comment on function public.unsplit_pass_cost(uuid) is
  'The buyer takes a pass charge''s split back, with its shares and the pass_split bell rows about it, while nobody but them has paid. It can be split again while the charge is open. Tells nobody. Errors: RD001 not_signed_in, RD106 pass_cost_not_found, RD109 pass_cost_not_split, RD034 share_paid.';

create or replace function public.close_pass_split_ask(charge_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- The buyer said not now: the charge's ask is closed and isn't made again
-- (Builds 4). It can still be split from the pass in Group settings while
-- it is open. Closing a closed ask changes nothing: one answered by a split
-- isn't a not now.
-- On a monthly pass this is the last ask: every later monthly charge of the
-- pass starts with its ask closed (keep_split_ask_closed), and one that
-- came in while the card for an earlier month was still up is closed with
-- it. A yearly pass asks once at each renewal.
-- Holds the pass's row, which a renewal updates before it writes its charge
-- (record_plus_notice), so a renewal at the same moment either lands first
-- and is closed here, or waits and starts closed.
-- Errors, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD106 pass_cost_not_found  no such charge, the caller didn't pay it, or
--                              isn't an active member of its group
declare
  caller constant uuid := auth.uid();
  answered record;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not exists (
    select 1
      from public.pass_charges c
     where c.id = close_pass_split_ask.charge_id
       and c.buyer_id = caller
       and public.is_group_member(c.group_id)
  ) then
    raise exception using errcode = 'RD106', message = 'pass_cost_not_found';
  end if;

  perform 1
    from public.group_passes p
    join public.pass_charges c on c.pass_id = p.id
   where c.id = close_pass_split_ask.charge_id
     for update of p;

  update public.pass_charges c
     set ask_closed_at = now(),
         ask_declined_at = now()
   where c.id = close_pass_split_ask.charge_id
     and c.ask_closed_at is null
  returning c.pass_id, c.plan into answered;

  if found and answered.plan = 'monthly' then
    update public.pass_charges c
       set ask_closed_at = now()
     where c.pass_id = answered.pass_id
       and c.buyer_id = caller
       and c.plan = 'monthly'
       and c.ask_closed_at is null;
  end if;
end;
$$;

comment on function public.close_pass_split_ask(uuid) is
  'The buyer answers not now to splitting a pass charge: its ask is closed and isn''t made again, and on a monthly pass neither is any later one. It can still be split while it is open. Errors: RD001 not_signed_in, RD106 pass_cost_not_found.';
