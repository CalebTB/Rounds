-- Who can read and write profiles, groups, memberships and group_invites.
--
-- The people, set up inside this test's own transaction:
--   The Usuals: Sam (owner) and Jordan. Morgan joined, then left.
--   Book Club:  Riley (owner) and Casey.
--   Alex has a profile and no group. Taylor has neither.
-- Each then reads as a member, as someone outside the group, and signed out.
-- Done when: "Tests prove a test person outside the group can read nothing
-- from the four tables."
begin;
create extension if not exists pgtap with schema extensions;
select plan(96);

-- Setup -----------------------------------------------------------------------

insert into public.profiles (id, display_name, birth_month, birth_day, birth_year) values
  ('00000000-0000-4000-8000-000000000001', 'Sam', 3, 14, 1994),
  ('00000000-0000-4000-8000-000000000002', 'Jordan', 7, 2, 1995),
  ('00000000-0000-4000-8000-000000000003', 'Alex', 11, 30, null),
  ('00000000-0000-4000-8000-000000000004', 'Riley', 1, 9, 1993),
  ('00000000-0000-4000-8000-000000000005', 'Casey', 2, 29, 1996),
  ('00000000-0000-4000-8000-000000000006', 'Morgan', 12, 25, 1992);

-- The groups are made the way the app makes them: through the server
-- functions, as each person.
set local role authenticated;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
do $$ begin
  perform set_config('test.usuals', public.start_group('The Usuals')::text, true);
  perform set_config('test.usuals_code',
    (select i.code from public.group_invite(current_setting('test.usuals')::uuid) i), true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.usuals_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.usuals_code')); end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';
do $$ begin
  perform set_config('test.book_club', public.start_group('Book Club')::text, true);
  perform set_config('test.book_club_code',
    (select i.code from public.group_invite(current_setting('test.book_club')::uuid) i), true);
end $$;

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}';
do $$ begin perform public.join_group(current_setting('test.book_club_code')); end $$;

reset role;

-- Morgan leaves The Usuals. Leaving is a later sprint's server function, so
-- it is set by hand.
update public.memberships set left_at = now()
 where user_id = '00000000-0000-4000-8000-000000000006';

-- Every value in the four tables, kept to compare at the end. Nothing below
-- the setup may change one.
create temp table rows_before as
select 'profiles' as source, md5(string_agg(t::text, '|' order by t::text)) as fingerprint
  from public.profiles t
union all
select 'groups', md5(string_agg(t::text, '|' order by t::text)) from public.groups t
union all
select 'memberships', md5(string_agg(t::text, '|' order by t::text)) from public.memberships t
union all
select 'group_invites', md5(string_agg(t::text, '|' order by t::text)) from public.group_invites t;

-- Row-level security and policies -----------------------------------------------

select ok(
  (select relrowsecurity from pg_class where oid = 'public.profiles'::regclass),
  'profiles: row-level security is on'
);
select ok(
  (select relrowsecurity from pg_class where oid = 'public.groups'::regclass),
  'groups: row-level security is on'
);
select ok(
  (select relrowsecurity from pg_class where oid = 'public.memberships'::regclass),
  'memberships: row-level security is on'
);
select ok(
  (select relrowsecurity from pg_class where oid = 'public.group_invites'::regclass),
  'group_invites: row-level security is on'
);

select policies_are('public', 'profiles', array[
  'People read their own profile and their crewmates''',
  'People make their own profile',
  'People change their own profile'
], 'profiles: read, insert and update policies, and no delete');
select policies_are('public', 'groups', array['Members read their group'],
  'groups: a read policy only');
select policies_are('public', 'memberships', array[
  'Members read their group''s memberships',
  'People read their own memberships'
], 'memberships: read policies only: the group''s rows for its members, and each person''s own (Sprint 8)');
select policies_are('public', 'group_invites', array['Members read their group''s invites'],
  'group_invites: a read policy only');

-- Privileges ----------------------------------------------------------------------

select table_privs_are('public', 'profiles', 'anon', array[]::text[],
  'signed out: no privilege on profiles');
select table_privs_are('public', 'groups', 'anon', array[]::text[],
  'signed out: no privilege on groups');
select table_privs_are('public', 'memberships', 'anon', array[]::text[],
  'signed out: no privilege on memberships');
select table_privs_are('public', 'group_invites', 'anon', array[]::text[],
  'signed out: no privilege on group_invites');

select table_privs_are('public', 'profiles', 'authenticated', array[]::text[],
  'signed in: no table-wide privilege on profiles, only column grants');
select table_privs_are('public', 'groups', 'authenticated', array['SELECT'],
  'signed in: groups is read only');
select table_privs_are('public', 'memberships', 'authenticated', array[]::text[],
  'signed in: no table-wide privilege on memberships, only column grants (Sprint 16: muted is private)');
select results_eq(
  $$ select column_name::text collate "default", privilege_type::text collate "default"
       from information_schema.column_privileges
      where table_schema = 'public' and table_name = 'memberships' and grantee = 'authenticated'
      order by 1, 2 $$,
  $$ values ('group_id'::text, 'SELECT'::text), ('joined_at', 'SELECT'), ('left_at', 'SELECT'),
            ('role', 'SELECT'), ('user_id', 'SELECT') $$,
  'signed in: memberships is read only, every column but muted');
select table_privs_are('public', 'group_invites', 'authenticated', array['SELECT'],
  'signed in: group_invites is read only');

select column_privs_are('public', 'profiles', 'id', 'authenticated',
  array['SELECT', 'INSERT'], 'profiles.id: read and set once, never changed');
select column_privs_are('public', 'profiles', 'display_name', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'profiles.display_name: read and written');
select column_privs_are('public', 'profiles', 'birth_month', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'profiles.birth_month: read and written');
select column_privs_are('public', 'profiles', 'birth_day', 'authenticated',
  array['SELECT', 'INSERT', 'UPDATE'], 'profiles.birth_day: read and written');
select column_privs_are('public', 'profiles', 'birth_year', 'authenticated',
  array['INSERT', 'UPDATE'], 'profiles.birth_year: written, never read');
select column_privs_are('public', 'profiles', 'created_at', 'authenticated',
  array['SELECT'], 'profiles.created_at: read, never written');
select column_privs_are('public', 'profiles', 'birth_year', 'anon',
  array[]::text[], 'profiles.birth_year: nothing when signed out');

select function_privs_are('public', 'is_group_member', array['uuid'], 'anon', array[]::text[],
  'signed out: cannot run is_group_member');
select function_privs_are('public', 'start_group', array['text'], 'anon', array[]::text[],
  'signed out: cannot run start_group');
select function_privs_are('public', 'join_group', array['text'], 'anon', array[]::text[],
  'signed out: cannot run join_group');
select function_privs_are('public', 'group_invite', array['uuid'], 'anon', array[]::text[],
  'signed out: cannot run group_invite');
select function_privs_are('public', 'new_invite_code', array[]::text[], 'anon', array[]::text[],
  'signed out: cannot run new_invite_code');
select function_privs_are('public', 'enforce_max_length', array[]::text[], 'anon', array[]::text[],
  'signed out: cannot run enforce_max_length');
select function_privs_are('public', 'is_group_member', array['uuid'], 'authenticated', array['EXECUTE'],
  'signed in: can run is_group_member');
select function_privs_are('public', 'start_group', array['text'], 'authenticated', array['EXECUTE'],
  'signed in: can run start_group');
select function_privs_are('public', 'join_group', array['text'], 'authenticated', array['EXECUTE'],
  'signed in: can run join_group');
select function_privs_are('public', 'group_invite', array['uuid'], 'authenticated', array['EXECUTE'],
  'signed in: can run group_invite');
select function_privs_are('public', 'new_invite_code', array[]::text[], 'authenticated', array[]::text[],
  'signed in: cannot run new_invite_code; only group_invite draws codes');
select function_privs_are('public', 'enforce_max_length', array[]::text[], 'authenticated', array[]::text[],
  'signed in: cannot run enforce_max_length; it only runs as a trigger');

select results_eq(
  $$ select proname from pg_proc
      where pronamespace = 'public'::regnamespace and prosecdef
      order by proname $$,
  $$ values ('account_send_code'::name), ('add_expense'::name), ('add_slot'::name), ('add_ss_exclusion'::name), ('allow_place_search'::name), ('answer_headcount'::name),
            ('ask_headcount'::name), ('balance_items'::name), ('balance_items'::name), ('birthday_cards'::name), ('birthday_plans_follow_profile'::name), ('birthday_reminders_on'::name), ('bring_from_message'::name),
            ('calendar_feed'::name), ('can_see_event'::name), ('cancel_chip_in'::name), ('cancel_event'::name), ('change_chip_in'::name), ('chat_card_events'::name), ('chat_follows_event'::name),
            ('chat_made_line_data'::name), ('chat_made_source'::name), ('chat_polls_take_line'::name), ('check_event_circle'::name), ('check_rate'::name),
            ('check_rate_on_insert'::name), ('chip_in'::name), ('chip_ins_follow_profile'::name), ('claim_guest'::name), ('claim_guest_row'::name), ('claim_slot'::name), ('claim_web_answers'::name),
            ('claim_web_answers_with_code'::name), ('claim_wish'::name), ('clear_slots_on_cancel'::name), ('close_chat_poll'::name), ('close_headcount'::name), ('close_pass_split_ask'::name), ('close_split_offer'::name),
            ('count_by_hash'::name), ('create_circle'::name), ('create_poll'::name), ('create_poll'::name), ('delete_account'::name),
            ('delete_circle'::name), ('delete_expense'::name), ('delete_group'::name), ('delete_group_message'::name), ('delete_message'::name),
            ('draw_secret_santa'::name), ('drop_birthday_plans_on_leave'::name), ('email_code_check'::name), ('email_code_send'::name), ('event_audience'::name), ('event_guest_reach'::name),
            ('event_link'::name), ('event_people'::name), ('event_photo_files_cleared'::name), ('event_photo_files_due'::name), ('event_photo_may_upload'::name), ('event_photos_follow_profile'::name), ('event_photos_to_trash'::name), ('event_waiting'::name), ('expense_people'::name), ('finish_event_photo'::name), ('follow_circle_members'::name), ('follow_event_guests'::name), ('forget_device'::name), ('group_circles'::name), ('group_has_plus'::name), ('group_has_unpaid_shares'::name), ('group_invite'::name), ('group_limits'::name), ('group_plus'::name),
            ('guest_address_limit'::name), ('guest_answer'::name), ('guest_check_code'::name), ('guest_claim_slot'::name), ('guest_count_miss'::name),
            ('guest_event'::name), ('guest_preview'::name), ('guest_send_code'::name), ('guest_unclaim_slot'::name), ('headcount_to_event'::name),
            ('host_is_going'::name), ('inbox_seen_at'::name), ('invite_preview'::name), ('is_circle_member'::name), ('is_group_member'::name),
            ('is_group_owner'::name), ('join_group'::name), ('leave_circles'::name), ('leave_event'::name), ('leave_group'::name),
            ('make_notification_prefs'::name), ('make_round'::name), ('mark_chat_read'::name), ('mark_group_chat_read'::name), ('mark_inbox_seen'::name),
            ('mark_made_from_message'::name), ('mark_made_in_crew_chat'::name), ('mark_paid'::name), ('mark_paid'::name), ('money_activity'::name),
            ('money_activity'::name), ('money_balances'::name), ('money_balances'::name), ('my_birth_year'::name), ('my_calendar_feed'::name),
            ('my_event_ids'::name), ('my_groups'::name), ('my_locked_crew_chats'::name), ('my_notification_prefs'::name), ('my_one_offs'::name), ('my_photo_event_ids'::name), ('my_split_offers'::name),
            ('notify_people'::name), ('nudge_all'::name), ('nudge_voice'::name), ('open_birthday_card'::name), ('pass_cost'::name), ('pass_split_asks'::name), ('pass_split_charges'::name), ('photo_folder_has_room'::name), ('pick_poll_day'::name), ('plan_chip_in'::name), ('plan_wishlist'::name), ('push_birthday_card'::name), ('react_to_group_message'::name),
            ('react_to_message'::name), ('record_plus_notice'::name), ('record_plus_transaction'::name), ('refuse_delete_while_owed'::name), ('refuse_deleted_account'::name), ('refuse_no_birthday'::name), ('register_device'::name), ('release_claims_on_leave'::name),
            ('release_guest_claims'::name), ('reminders_follow_event'::name), ('reminders_follow_person'::name), ('reminders_follow_rsvp'::name), ('remove_event_photo'::name), ('remove_guest'::name),
            ('remove_member'::name), ('remove_slot'::name), ('remove_ss_exclusion'::name), ('rename_group'::name), ('replace_calendar_link'::name),
            ('replace_event_link'::name), ('replace_group_invite'::name), ('report_event_photo'::name), ('report_group_message'::name), ('report_message'::name), ('reports_forget_messages'::name), ('search_group'::name), ('seen_birthday_plans'::name),
            ('send_balance_nudge'::name), ('send_balance_nudge'::name), ('send_group_message'::name), ('send_message'::name), ('send_nudge'::name),
            ('set_auto_nudges'::name), ('set_calendar_birthdays'::name), ('set_chat_muted'::name), ('set_ends_at'::name), ('set_event_cover'::name), ('set_event_muted'::name), ('set_group_chat_muted'::name),
            ('set_group_muted'::name), ('set_group_nudges_off'::name), ('set_group_photo'::name), ('set_group_theme'::name), ('set_notification_prefs'::name), ('set_nudge_voice'::name), ('set_pay_links'::name),
            ('set_profile_photo'::name), ('set_secret_santa_budget'::name), ('set_test_plus'::name), ('shares_event_with'::name), ('shares_group_with'::name), ('sign_birthday_card'::name), ('split_pass_cost'::name), ('start_chat_poll'::name),
            ('start_chip_in'::name), ('start_event_photo'::name), ('start_group'::name), ('start_plus_purchase'::name), ('take_back_group_reaction'::name), ('take_back_reaction'::name), ('tell_about_event'::name), ('tell_names_drawn'::name),
            ('transfer_ownership'::name), ('unclaim_slot'::name), ('unclaim_wish'::name), ('undo_chip_in'::name), ('undo_mark_paid'::name), ('undo_mark_paid'::name), ('unsplit_pass_cost'::name), ('update_circle'::name),
            ('update_expense'::name), ('vote_in_chat_poll'::name), ('vote_on_poll'::name), ('wake_send_push'::name), ('web_create_event'::name),
            ('wishlist_drop_claims_on_leave'::name), ('wishlist_follow_profile'::name), ('wishlist_place_item'::name) $$,
  'exactly the helper, Sprint 1''s three server functions, Sprint 3''s four Secret Santa functions, Sprint 5''s cancel_event, Sprint 6''s five server functions, notify_people and seven trigger functions, Sprint 7''s three poll functions, Sprint 8''s two helpers and seven server functions, Sprint 9''s five chat functions and its system-line trigger, and Sprint 10''s seven money functions, four money reads and its event delete guard, Sprint 11''s nine You functions and its deleted-account guard, Sprint 12''s four bring list functions and its two bring list triggers, Sprint 13''s invite_preview, and Sprint 14.5''s check_rate, its insert trigger and the photo folder check, and Sprint 16''s my_groups, set_group_muted and the group overloads of create_poll and the six money functions, and Sprint 16.5''s three circle helpers, four circle functions and three circle triggers, and Sprint 17''s my_event_ids, event_people, eight guest and one-off functions, four web guest functions, their two address helpers, two guest triggers, shares_event_with and event_guest_reach, and delete_group and group_has_unpaid_shares (Dec 10), and chat-1''s react_to_message and take_back_reaction, and chat-2''s seven crew chat functions, its report trigger, its seven headcount and poll functions and its poll line trigger, and money-1''s my_split_offers and close_split_offer, and chat-4''s bring_from_message, mark_made_from_message and their two helpers, and chat-5''s chat_card_events, and chat-6''s mark_made_in_crew_chat, and nudges-1''s event_waiting, nudge_all, set_auto_nudges and set_group_nudges_off, and the host-going trigger host_is_going (Dec 16), and Sprint 18''s count_by_hash, two email code helpers, claim_guest_row, two web answer claims, three code functions for the web, web_create_event and guest_preview, and bday-1''s seen_birthday_plans, sign_birthday_card, open_birthday_card, birthday_cards, push_birthday_card and its two plan triggers, and bday-2''s plan_wishlist, claim_wish, unclaim_wish and its two wishlist triggers, and bday-3''s plan_chip_in, five chip-in functions and its account trigger, and set_ends_at and the trigger refuse_no_birthday (Dec 24), and plus-1''s group_has_plus, group_plus, start_plus_purchase, record_plus_notice and set_test_plus, and photos-1''s five event photo functions, its report, its two access helpers, its two triggers and clear-photos'' two, and limits-1''s group_limits, my_locked_crew_chats and the trigger wishlist_place_item, and plus-3''s record_plus_transaction, pass_cost, pass_split_asks, split_pass_cost, unsplit_pass_cost, close_pass_split_ask and pass_split_charges, and plus-2''s nudge_voice and set_nudge_voice, and themes-1''s set_group_theme are security definer'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('group_invite', 'is_group_member', 'join_group', 'start_group',
                      'new_invite_code', 'enforce_max_length')
      and proconfig = array['search_path=pg_catalog, pg_temp']),
  6,
  'all six functions pin search_path to pg_catalog, with pg_temp searched last'
);
select is(
  (select count(*)::int from pg_proc
    where pronamespace = 'public'::regnamespace
      and proconfig is distinct from array['search_path=pg_catalog, pg_temp']),
  0,
  'no function in public leaves search_path open, or the caller''s temp schema first'
);

-- A member: Jordan, in The Usuals -----------------------------------------------

set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000002", "role": "authenticated"}';

select results_eq(
  $$ select id, name from public.groups $$,
  $$ values (current_setting('test.usuals')::uuid, 'The Usuals') $$,
  'member: reads their group, and only their group'
);
select results_eq(
  $$ select user_id, role, left_at is null from public.memberships order by user_id $$,
  $$ values
       ('00000000-0000-4000-8000-000000000001'::uuid, 'owner', true),
       ('00000000-0000-4000-8000-000000000002'::uuid, 'member', true),
       ('00000000-0000-4000-8000-000000000006'::uuid, 'member', false) $$,
  'member: reads every membership of their group, a past member''s included'
);
select results_eq(
  $$ select code from public.group_invites $$,
  $$ values (current_setting('test.usuals_code')) $$,
  'member: reads their group''s invite'
);
select results_eq(
  $$ select display_name, birth_month::int, birth_day::int from public.profiles
      order by display_name $$,
  $$ values ('Jordan', 7, 2), ('Sam', 3, 14) $$,
  'member: reads their own profile and their crewmate''s name and birthday, and no one else''s'
);
select ok(
  public.is_group_member(current_setting('test.usuals')::uuid),
  'member: is_group_member is true for their group'
);
select ok(
  not public.is_group_member(current_setting('test.book_club')::uuid),
  'member: is_group_member is false for another group'
);

-- Outside, in no group: Alex ------------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}';

select is((select count(*)::int from public.groups), 0,
  'in no group: reads no group');
select is((select count(*)::int from public.memberships), 0,
  'in no group: reads no membership');
select is((select count(*)::int from public.group_invites), 0,
  'in no group: reads no invite');
select results_eq(
  $$ select id from public.profiles $$,
  $$ values ('00000000-0000-4000-8000-000000000003'::uuid) $$,
  'in no group: reads their own profile and no other'
);
select ok(
  not public.is_group_member(current_setting('test.usuals')::uuid),
  'in no group: is_group_member is false'
);

-- Outside, in a different group: Riley, in Book Club ------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000004", "role": "authenticated"}';

select is(
  (select count(*)::int from public.groups where id = current_setting('test.usuals')::uuid),
  0, 'in another group: reads nothing of The Usuals from groups');
select is(
  (select count(*)::int from public.memberships where group_id = current_setting('test.usuals')::uuid),
  0, 'in another group: reads nothing of The Usuals from memberships');
select is(
  (select count(*)::int from public.group_invites where group_id = current_setting('test.usuals')::uuid),
  0, 'in another group: reads nothing of The Usuals from group_invites');
select is(
  (select count(*)::int from public.profiles where id in (
     '00000000-0000-4000-8000-000000000001',
     '00000000-0000-4000-8000-000000000002',
     '00000000-0000-4000-8000-000000000006')),
  0, 'in another group: reads no profile of anyone in The Usuals');
select results_eq(
  $$ select name from public.groups $$,
  $$ values ('Book Club') $$,
  'in another group: reads only their own group'
);
select results_eq(
  $$ select display_name from public.profiles order by display_name $$,
  $$ values ('Casey'), ('Riley') $$,
  'in another group: reads only their own crew''s profiles'
);

-- A past member: Morgan, who left The Usuals ---------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000006", "role": "authenticated"}';

select is((select count(*)::int from public.groups), 0,
  'past member: reads no group');
-- From Sprint 8 a person reads their own rows always, so a removal reaches
-- their phone through Realtime. Only their own: nobody else's, the group's
-- other rows included.
select results_eq(
  $$ select user_id, group_id, left_at is not null from public.memberships $$,
  $$ values ('00000000-0000-4000-8000-000000000006'::uuid, current_setting('test.usuals')::uuid, true) $$,
  'past member: reads only their own old membership, and no one else''s'
);
select is((select count(*)::int from public.group_invites), 0,
  'past member: reads no invite');
select results_eq(
  $$ select id from public.profiles $$,
  $$ values ('00000000-0000-4000-8000-000000000006'::uuid) $$,
  'past member: reads their own profile and no other'
);

-- No profile and no group: Taylor -------------------------------------------------

set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}';

select is((select count(*)::int from public.groups), 0, 'no profile: reads no group');
select is((select count(*)::int from public.memberships), 0, 'no profile: reads no membership');
select is((select count(*)::int from public.group_invites), 0, 'no profile: reads no invite');
select is((select count(*)::int from public.profiles), 0, 'no profile: reads no profile');

-- Signed out ------------------------------------------------------------------------

reset role;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';

select throws_ok($$ select id from public.profiles $$, '42501', null,
  'signed out: cannot read profiles');
select throws_ok($$ select id from public.groups $$, '42501', null,
  'signed out: cannot read groups');
select throws_ok($$ select group_id from public.memberships $$, '42501', null,
  'signed out: cannot read memberships');
select throws_ok($$ select code from public.group_invites $$, '42501', null,
  'signed out: cannot read group_invites');

select throws_ok(
  $$ insert into public.profiles (id, display_name, birth_month, birth_day)
     values ('00000000-0000-4000-8000-000000000007', 'Taylor', 5, 17) $$,
  '42501', null, 'signed out: cannot add a profile');
select throws_ok(
  $$ insert into public.groups (name, owner_id)
     values ('Crashers', '00000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'signed out: cannot add a group');
select throws_ok(
  $$ insert into public.memberships (group_id, user_id, role)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000003', 'member') $$,
  '42501', null, 'signed out: cannot add a membership');
select throws_ok(
  $$ insert into public.group_invites (group_id, code, created_by, expires_at)
     values (current_setting('test.usuals')::uuid, 'K7Q2XM',
             '00000000-0000-4000-8000-000000000001', now() + interval '7 days') $$,
  '42501', null, 'signed out: cannot add an invite');

select throws_ok($$ update public.profiles set display_name = 'X' $$, '42501', null,
  'signed out: cannot change a profile');
select throws_ok($$ update public.groups set name = 'X' $$, '42501', null,
  'signed out: cannot change a group');
select throws_ok($$ update public.memberships set role = 'owner' $$, '42501', null,
  'signed out: cannot change a membership');
select throws_ok($$ update public.group_invites set revoked_at = now() $$, '42501', null,
  'signed out: cannot change an invite');

select throws_ok($$ delete from public.profiles $$, '42501', null,
  'signed out: cannot delete a profile');
select throws_ok($$ delete from public.groups $$, '42501', null,
  'signed out: cannot delete a group');
select throws_ok($$ delete from public.memberships $$, '42501', null,
  'signed out: cannot delete a membership');
select throws_ok($$ delete from public.group_invites $$, '42501', null,
  'signed out: cannot delete an invite');

select throws_ok(
  $$ select public.is_group_member(current_setting('test.usuals')::uuid) $$,
  '42501', null, 'signed out: cannot run is_group_member');
select throws_ok($$ select public.start_group('Crashers') $$, '42501', null,
  'signed out: cannot run start_group');
select throws_ok($$ select public.join_group(current_setting('test.usuals_code')) $$, '42501', null,
  'signed out: cannot run join_group');
select throws_ok(
  $$ select * from public.group_invite(current_setting('test.usuals')::uuid) $$,
  '42501', null, 'signed out: cannot run group_invite');

-- No direct writes when signed in: Sam, who owns The Usuals ------------------------

reset role;
set local role authenticated;
set local request.jwt.claims to
  '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';

select throws_ok(
  $$ insert into public.groups (name, owner_id)
     values ('Second Group', '00000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'owner: cannot add a group directly');
select throws_ok($$ update public.groups set name = 'Renamed' $$, '42501', null,
  'owner: cannot change the group directly');
select throws_ok($$ delete from public.groups $$, '42501', null,
  'owner: cannot delete the group directly');

select throws_ok(
  $$ insert into public.memberships (group_id, user_id, role)
     values (current_setting('test.usuals')::uuid, '00000000-0000-4000-8000-000000000003', 'member') $$,
  '42501', null, 'owner: cannot add a member directly');
select throws_ok(
  $$ update public.memberships set role = 'owner'
      where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'owner: cannot change a membership directly');
select throws_ok(
  $$ delete from public.memberships where user_id = '00000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'owner: cannot remove a member directly');

select throws_ok(
  $$ insert into public.group_invites (group_id, code, created_by, expires_at)
     values (current_setting('test.usuals')::uuid, 'K7Q2XM',
             '00000000-0000-4000-8000-000000000001', now() + interval '7 days') $$,
  '42501', null, 'owner: cannot add an invite directly');
select throws_ok($$ update public.group_invites set expires_at = now() + interval '1 year' $$,
  '42501', null, 'owner: cannot change an invite directly');
select throws_ok($$ delete from public.group_invites $$, '42501', null,
  'owner: cannot delete an invite directly');

select throws_ok($$ select public.new_invite_code() $$, '42501', null,
  'owner: cannot draw a code outside group_invite');

reset role;

select results_eq(
  $$ select (select count(*)::int from public.groups),
            (select count(*)::int from public.memberships),
            (select count(*)::int from public.group_invites) $$,
  $$ values (2, 5, 2) $$,
  'nothing the callers tried added or removed a row'
);
select results_eq(
  $$ select 'profiles', md5(string_agg(t::text, '|' order by t::text)) from public.profiles t
     union all
     select 'groups', md5(string_agg(t::text, '|' order by t::text)) from public.groups t
     union all
     select 'memberships', md5(string_agg(t::text, '|' order by t::text)) from public.memberships t
     union all
     select 'group_invites', md5(string_agg(t::text, '|' order by t::text)) from public.group_invites t $$,
  $$ select source, fingerprint from rows_before $$,
  'nothing the callers tried changed a value in any of the four tables'
);

select * from finish();
rollback;
