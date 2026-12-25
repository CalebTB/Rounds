-- Delete group (Caleb, Dec 10): the owner deletes a group for everyone.
--
-- Until now a group went only with its owner's account, when they were its
-- last active member (20261205180701_sole_owner_delete_account.sql). Group
-- settings had Transfer ownership and nothing else. Caleb asked for a
-- Delete group of its own, and chose on Dec 10 when it works: with members
-- still in, but not while any cost in the group has an unpaid share, so
-- nobody's money vanishes with it (the spec's expense guard, which already
-- refuses deleting an event that is owed on).
--
-- New server functions, in docs/names.json:
--   group_has_unpaid_shares  whether any cost in the group is still owed
--                            on: Group settings turns Delete group off
--                            with "Settle up first." while it is
--   delete_group             the owner deletes the group and everything
--                            in it
--
-- No new table and no new policy: both functions are security definer and
-- check their caller inside, as every function that touches more than one
-- person does. What a deleted group takes with it is what the delete
-- account path already takes for a sole owner, by the same cascades: its
-- events (and with them RSVPs, date polls and votes, chat and chat state,
-- bring list, Secret Santa, reminders, guests and links, notifications and
-- nudges for those events), its circles, invites, memberships and its own
-- notifications. Costs whose shares are all paid go with their events.
-- One-offs have no group and are untouched. Storage isn't touched here:
-- the app deletes the group's photo after the group is gone.
--
-- Errors (the codes are the existing ones):
--   RD001  not_signed_in   no signed-in caller
--   RD006  not_a_member    the caller isn't an active member of the group,
--                          or there is no such group
--   RD021  not_owner       the caller isn't the group's owner
--   RD038  unpaid_shares   delete_group: a cost in the group has an unpaid
--                          share

-- group_has_unpaid_shares: whether anything in the group is still owed.
create function public.group_has_unpaid_shares(group_id uuid)
returns boolean
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- True while any share of any cost on any of the group's events, circle
-- events included, is unpaid, whoever owes it, people who have left or
-- deleted their account included. Only the owner may ask: it is what
-- Group settings needs to turn Delete group off, and the owner may not be
-- in every circle, so it reads past the shares' own access rules.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   the caller isn't an active member of the group,
--                        or there is no such group
--   RD021 not_owner      the caller isn't the group's owner
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(group_has_unpaid_shares.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  if not exists (
    select 1 from public.groups g
     where g.id = group_has_unpaid_shares.group_id
       and g.owner_id = caller
  ) then
    raise exception using errcode = 'RD021', message = 'not_owner';
  end if;

  return exists (
    select 1
      from public.expense_shares s
      join public.expenses x on x.id = s.expense_id
      join public.events e on e.id = x.event_id
     where e.group_id = group_has_unpaid_shares.group_id
       and s.paid_at is null
  );
end;
$$;

comment on function public.group_has_unpaid_shares(uuid) is
  'Whether any cost on the group''s events still has an unpaid share. Owner only: Group settings turns Delete group off while it is true. Errors: RD001 not_signed_in, RD006 not_a_member, RD021 not_owner.';

revoke all on function public.group_has_unpaid_shares(uuid) from public, anon, authenticated;
grant execute on function public.group_has_unpaid_shares(uuid) to authenticated;

-- delete_group: the owner deletes the group for everyone.
create function public.delete_group(group_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Deletes the group row, which takes everything in it by cascade (see the
-- header). Every member loses it at once; nobody is told by a push.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   the caller isn't an active member of the group,
--                        or there is no such group
--   RD021 not_owner      the caller isn't the group's owner, which is also
--                        what a delete gets after a transfer that landed
--                        first
--   RD038 unpaid_shares  a cost in the group has an unpaid share
-- Holds the group's row for update, so a transfer, a removal, a leave and
-- a join take turns with it: a join either commits first and goes with
-- the group, or waits and then finds no group. A cost added meanwhile is
-- still caught: the events' own guard (refuse_delete_while_owed) refuses
-- the cascade with RD038 too. All of it happens, or none does.
declare
  caller constant uuid := auth.uid();
  current_owner uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(delete_group.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  select g.owner_id into current_owner
    from public.groups g
   where g.id = delete_group.group_id
     for update;

  if current_owner is distinct from caller then
    raise exception using errcode = 'RD021', message = 'not_owner';
  end if;

  if exists (
    select 1
      from public.expense_shares s
      join public.expenses x on x.id = s.expense_id
      join public.events e on e.id = x.event_id
     where e.group_id = delete_group.group_id
       and s.paid_at is null
  ) then
    raise exception using errcode = 'RD038', message = 'unpaid_shares';
  end if;

  delete from public.groups g where g.id = delete_group.group_id;
end;
$$;

comment on function public.delete_group(uuid) is
  'The owner deletes the group and everything in it for every member: events and all on them, circles, invites, memberships and its notifications. Refused while any cost in it has an unpaid share. Errors: RD001 not_signed_in, RD006 not_a_member, RD021 not_owner, RD038 unpaid_shares.';

revoke all on function public.delete_group(uuid) from public, anon, authenticated;
grant execute on function public.delete_group(uuid) to authenticated;
