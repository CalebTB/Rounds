-- Deleting your account as the only one left in your group (Dec 5 fix).
--
-- delete_account refused every group owner with RD022 owner_must_transfer.
-- An owner who is their group's only active member has nobody to transfer
-- to, so they could never delete their account, and the stores require
-- that they can. Now:
--   - an owner whose group has another active member is still refused with
--     RD022, as before;
--   - an owner who is their group's only active member deletes the whole
--     group with their account: its events and all that hangs off them
--     (RSVPs, date polls and votes, chat, the bring list, Secret Santa,
--     costs and shares, reminders, notifications and nudges), its invites
--     and its memberships, the rows of people who already left included.
--
-- How the delete gets past the guards, in this function only:
--   - events_refuse_delete_while_owed refuses deleting an event with an
--     unpaid share. The group's costs are deleted first (their shares go
--     with them), so by the time the events go there is nothing owed.
--   - secret_santa_keep_after_draw refuses deleting a drawn Secret Santa,
--     but only when deleted directly (trigger depth 1). Here it goes by
--     cascade from the group, so the guard lets it through, as it already
--     does when an event is deleted.
-- Neither guard is changed, so they hold as before for everyone else.
--
-- Reports about a chat message in the deleted group stay, with message_id
-- null and the message_body they copied, as when a message is deleted.
--
-- Storage: the app deletes the group's photo object first, as it does the
-- profile photo. This function only deletes rows.

create or replace function public.delete_account()
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Deletes the caller's account. In order, all or nothing:
--   1. if they own a group and are its only active member, deletes that
--      group and everything in it: first its costs (and their shares), so
--      the unpaid-share guard on events lets the events go, then the group,
--      which takes its events, invites and memberships with it by cascade,
--      and with the events their RSVPs, date polls and votes, chat, chat
--      state, bring list, Secret Santa, reminders, notifications and nudges,
--      whoever's they are, people who already left included
--   2. leaves every other group they are in, as leave_group does: left_at,
--      which deletes their reminders still to come; the live invite stays
--   3. deletes their RSVPs, date poll votes, chat messages and chat state,
--      wish lists, phones, reminders, notifications, notification settings,
--      the blocks they made and the nudges they sent or got
--   4. scrubs the profile to id and display_name: deleted_at now; birthday,
--      birth year, pay links and photo null; birthday reminders and calendar
--      birthdays off; inbox_seen_at null; a fresh ics_token nobody is told
--   5. deletes their auth.users row (and with it Auth's own rows for them)
-- In a group they leave, their costs and shares stay, so friends still see
-- what is owed; so do the events they host, their Secret Santa places and
-- the reports they made.
-- The app deletes the profile photo and a deleted group's photo objects
-- first; storage isn't touched here.
-- Someone with no profile only loses their auth.users row.
-- Errors, checked in this order:
--   RD001 not_signed_in        no signed-in caller
--   RD022 owner_must_transfer  the caller owns a group that has another
--                              active member: they transfer it first, as
--                              for leave_group
-- Holds the rows of the groups they are in, as leave_group does, so it
-- takes turns with a transfer and a removal; then the groups they own, for
-- update, so a join to one either commits first and is counted here, or
-- waits and then finds no group; then their profile.
declare
  caller constant uuid := auth.uid();
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  perform 1
     from public.groups g
    where g.id in (
            select m.group_id from public.memberships m
             where m.user_id = caller and m.left_at is null)
    order by g.id
      for no key update;

  perform 1
     from public.groups g
    where g.owner_id = caller
    order by g.id
      for update;

  if exists (
    select 1
      from public.groups g
      join public.memberships m
        on m.group_id = g.id
       and m.left_at is null
       and m.user_id <> caller
     where g.owner_id = caller
  ) then
    raise exception using errcode = 'RD022', message = 'owner_must_transfer';
  end if;

  -- Every group the caller still owns has no other active member: it goes.
  delete from public.expenses x
   using public.events e, public.groups g
   where x.event_id = e.id
     and e.group_id = g.id
     and g.owner_id = caller;

  delete from public.groups g where g.owner_id = caller;

  perform 1 from public.profiles p
   where p.id = caller and p.deleted_at is null
     for update;

  if found then
    update public.memberships m
       set left_at = now()
     where m.user_id = caller
       and m.left_at is null;

    delete from public.rsvps r where r.user_id = caller;
    delete from public.date_poll_votes v where v.user_id = caller;
    delete from public.event_messages em where em.user_id = caller;
    delete from public.event_chat_state cs where cs.user_id = caller;
    delete from public.ss_wishes w where w.user_id = caller;
    delete from public.device_tokens d where d.user_id = caller;
    delete from public.reminders r where r.user_id = caller;
    delete from public.notifications n where n.user_id = caller;
    delete from public.notification_prefs np where np.user_id = caller;
    delete from public.blocks b where b.blocker_id = caller;
    delete from public.nudges n where n.from_user = caller or n.to_user = caller;

    update public.profiles p
       set deleted_at = now(),
           birth_month = null,
           birth_day = null,
           birth_year = null,
           birthday_reminders = false,
           venmo = null,
           cashapp = null,
           zelle = null,
           avatar_url = null,
           ics_birthdays = false,
           ics_token = pg_catalog.encode(extensions.gen_random_bytes(24), 'hex'),
           inbox_seen_at = null
     where p.id = caller;
  end if;

  delete from auth.users u where u.id = caller;
end;
$$;

comment on function public.delete_account() is
  'Deletes the caller''s account at once. If they own a group and are its only active member, first deletes that group and everything in it (events, RSVPs, polls and votes, chat, bring list, Secret Santa, costs and shares, invites, memberships, reminders, notifications and nudges, including rows of people who already left); the app deletes the group photo object first. Then leaves their group, deletes their RSVPs, votes, chat messages, wish lists, phones, reminders, notifications, settings, blocks and nudges, scrubs the profile to id and first name, and deletes the auth user. In a group they leave, costs and shares stay. Errors: RD001 not_signed_in, RD022 owner_must_transfer (they own a group with another active member).';

revoke all on function public.delete_account() from public, anon, authenticated;
grant execute on function public.delete_account() to authenticated;
