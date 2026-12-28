-- Both new kinds of notification together (the Join of photos-2).
--
-- 20261227231500_pass_split_notice.sql (plus-3) and
-- 20261228011000_photo_ask.sql (photos-2) were built side by side, and each
-- wrote the whole list of kinds with only its own added. The second to run
-- took the first one's out, so a split of the Rounds+ pass could no longer
-- write its rows. This writes the list once more with both.
--
-- A new kind goes in a new migration that starts from this list.

alter table public.notifications
  drop constraint notifications_kind_known,
  add constraint notifications_kind_known check (kind in (
    'event_new', 'event_changed', 'event_cancelled', 'rsvp_nudge', 'santa_nudge',
    'santa_drawn', 'reminder', 'poll_new', 'poll_nudge', 'poll_picked', 'birthday',
    'chat_message', 'expense_new', 'balance_paid', 'balance_nudge', 'slot_removed',
    'guest_answered', 'chat_reaction', 'chat_mention', 'crew_message', 'event_nudge',
    'birthday_heads_up', 'birthday_last_call', 'birthday_card', 'birthday_today',
    'photo_ask', 'pass_split'));
