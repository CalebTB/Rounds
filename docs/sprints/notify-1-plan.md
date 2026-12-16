# Notifications piece 1 · What always gets through · the plan

**Approved by Caleb on Dec 16, 2026** ("sounds good" in the thread "Plan notifications that always get through", 12:28 AM Central), together with its Decided list.

Written on Dec 16, 2026 (just after midnight, Central), in the thread "Plan notifications that always get through", from piece A of the Notion page "Notification settings deep dive (draft)" (its decisions of Dec 12), and the repo on `dev` at `81aeb88` (Chat pieces 4 to 6 merged, PR 107). Changes Caleb asked for:

- Dec 15, 11:48 PM CT: build piece A of the notification settings next, beside the What's new boards ("Notify A + What's new boards" on the card in "Plan what's next from deep dives").
- Dec 12: features ship in pieces with names. Notification settings becomes the feature **Notifications**, and the deep dive's pieces A to D become `notify-1` to `notify-4`. This plan is `notify-1`.

**Depends on no open pull request.** The only open one is PR 90 (Sprint 18, held by Caleb). It touches `supabase/functions/guest/`, `host/` and two migrations of its own, and none of `notify_people`, `tell_about_event`, `send-push` or `app_config`'s push keys. Whichever merges second keeps its migration timestamps after the other's.

## The piece

**Goal:** one rule decides every push, and a short "always" list gets past every Rounds mute and switch: a mention, and a cancel or a new time or place for a plan you said Going or Maybe to.

**Needs first:** nothing. Chat pieces 1 to 6 and `nudges-1` are in `dev`, which this builds on (mentions, the crew chat, `nudgesOffFor`).

**Screens:** none new, so no boards are needed. Two existing lines change their words (Builds 6): the Mute row in Manage group (`V2ManageMute`, shipped) and the Mute row of a one-off in Your profile. Their layout doesn't change.

**Builds**

1. **One rule, in one place, in `send-push`.** Every claimed row goes through the same checks in this order:
   1. Still in the group (or still reaching the one-off) and still in the plan's circle? If not, nothing. (As today.)
   2. Is it on the always list (Builds 2 and 3)? Then send it.
   3. Otherwise send it only when the group or one-off isn't muted, nudges aren't turned down for it, and the person's Settings switch for its kind is on. (As today.)

   The always list lives in one new file, `supabase/functions/send-push/always.ts`, so each later always item (a carpool driver dropping out, Sprint 24) is one line there.
2. **A mention always gets through.** A `chat_mention` push passes the chat's mute (it already does), the group's mute (an event chat in a group, and the crew chat), the one-off's mute (its host's and a claimed guest's), and the Chat messages switch.
3. **A cancel or a new time or place gets through to people who are coming.** An `event_cancelled` or `event_changed` push passes the group's mute and the one-off's mute when the person's answer is Going or Maybe at the moment it is sent. Someone who answered Can't, or hasn't answered, keeps today's rule: pushed unless they muted, bell row either way.
4. **The database stops holding them back.** Today a one-off's mute writes the row already pushed (`notify_people`, "born pushed"), so `send-push` never sees it. A new migration redefines `notify_people` so a `chat_mention`, `event_changed` or `event_cancelled` row is never born pushed for a one-off's mute; `send-push` then applies Builds 1. Everything else about `notify_people` stays as it is.
5. **A limit on breaking through.** When a mention reaches someone only because it is on the always list (they muted that chat, the crew chat, the group or the one-off, or switched Chat messages off), the same person's next mentions of them in the same chat don't push for 10 minutes. `notify_people` writes those rows born pushed. The message still counts in that chat's unread row in their bell. Someone who muted nothing gets every mention, as today.
6. **Honest words on the mute rows.** Manage group's "No pushes from {groupName}. It still shows in the bell." and the one-off's "No pushes about it. It still shows in the bell." say what still reaches you, for example "Only mentions, and changes to plans you're going to. It all shows in the bell." The thread picks the final words in the strings file and fits them to the largest text size.
7. **Docs.** `send-push`'s README, the comments at the top of `send_pending.ts`, `membership.ts` and `prefs.ts`, the `notify_people` comment, the `app_config` table comment and the spec's `app_config` row all say the new rule.

**Tables:** none new. `app_config` gains `mention_breakthrough_minutes` (10). `notify_people` is redefined (no rename). No new server function, push kind or error code, so `docs/names.json` doesn't change.

**Motions:** none.

**Not yet:** the new Settings switches (`notify-2`, the deep dive's B), group, one-off and chat levels with Plans and mentions (`notify-3`, C), Android notification categories (`notify-4`, D), iOS Time Sensitive, a mention of everyone, folding the Nudges switch into a level (deep dive question 5), merging a host's quick edits into one push, block checks on kinds other than chat, quiet hours, and new words on the Allow notifications screen.

**Done when**

1. A mention reaches someone who muted the group, in the group's event chat and in its crew chat.
2. A mention reaches a one-off's host who muted it, and a claimed guest who muted it.
3. A mention reaches someone with Chat messages switched off, and still reaches someone who muted only that chat.
4. After a mention has broken through for someone, the same person's next mention of them in the same chat inside 10 minutes doesn't push; one after 10 minutes does. Someone who muted nothing gets both, as today.
5. A cancel, and a new time or place, reach someone who answered Going or Maybe and muted the group, or muted the one-off.
6. With the group muted, someone who answered Can't, or hasn't answered, gets no push about the change or cancel, and still has its bell row. Unmuted, they're pushed as today.
7. Nothing else gets past a mute or a switch: a new plan, reminder, chat message, reaction, nudge, new cost, payback, birthday and Secret Santa push in a muted group still sends nothing.
8. Nothing on the always list reaches someone who has left the group, is outside the plan's circle, or blocked the sender (a mention), and a crew mention still skips a phone on 1.5.
9. The two mute rows say what still reaches you, at the smallest phone and the largest text size, and every golden that changes is listed under "Look changes".
10. `deno test supabase/functions/send-push/`, the database tests and `scripts/check_all.py` pass, and GitHub CI is green.

## Decided

Defaults I picked so the plan is complete. Caleb's yes to the plan says yes to these; any can be changed.

1. **Naming:** the feature is Notifications, this piece `notify-1`, its plan `docs/sprints/notify-1-plan.md`, its branch `notify-1/always-list`, its pull request "Notifications 1 · What always gets through". No sprint tag. The deep dive's pieces B, C and D become `notify-2`, `notify-3`, `notify-4`.
2. **One part, one branch, one pull request.** It is about the size of one evening's review: one migration, one new file and edits in `send-push`, two strings, tests. The same thread closes it afterwards on `notify-1/close`. Splitting the server and database halves across two threads would save little and give Caleb two pull requests for one rule.
3. **Maybe counts as going** (suggested in the deep dive, Dec 12). Missing a cancel matters as much to a Maybe.
4. **The answer is read when the push is sent,** not when the row is written, so someone who switches to Can't a second later isn't pushed through their mute. `send-push` reads `rsvps` for the rows' events, only when a batch has a change or cancel in it.
5. **Can't and no answer stay as today** (deep dive question 4). Unmuted, they're still pushed about a change or cancel; muted, bell only. The deep dive suggested bell only for Can't in every case, but a new time can be the one that works for someone who couldn't make the old one, and this piece is about what gets through, not about taking pushes away. If Caleb wants Can't to get bell only everywhere, it is one line in `always.ts` and one in `prefs.ts`.
6. **A date poll that's cancelled** goes to its voters as today and isn't on the always list: nobody has a plan to show up to yet.
7. **A one-off's mute counts as a group mute,** for the host and for a claimed guest, since the deep dive treats them alike ("a one-off plan can be muted like a group", Dec 2).
8. **The mention limit is 10 minutes** (deep dive question 1), kept in `app_config` as `mention_breakthrough_minutes` so it changes without a new build. It counts per sender, per chat, per person, and from the last mention of them by that sender whether it pushed or not, so steady pinging stays quiet. It lives in `notify_people` because only the database knows about a muted chat. No mention of everyone, as before.
9. **What always doesn't mean:** the phone's own settings and Focus still win, blocking still wins (a blocked sender's mention writes nothing, as today), leaving the group or the circle still wins, and the crew chat's app-version gate still applies.
10. **No iOS Time Sensitive** (deep dive question 7) and no Android categories in this piece.
11. **The Nudges switch per group** (`nudgesOffFor`, nudges-1) stays as built. Nudges aren't on the always list. Whether it folds into a level is for `notify-3`.
12. **The mute rows' words change in this piece** (Builds 6), so the app doesn't promise "no pushes" once some get through. This is the only app change: two strings, no layout. If Caleb would rather keep this piece server only, the words wait for `notify-3` and the rows say "No pushes" until then.
13. **Release notes:** the piece note carries a line for the next release: "Muted a group or a plan? Mentions, and changes to plans you're going to, now still reach you."
14. **Deploying:** merging into `dev` deploys the migration and `send-push` to `staging-dev`; production gets them with the next release into `main` (`docs/RELEASES.md`). No secrets change.
15. **The spec's `app_config` row** gains the new key, as Caleb's edit (approving this plan says yes to that edit).
16. **Migration timestamp** after the last one on `dev` when it is built (today `20261216060000`).
17. **Testing,** as Caleb set on Dec 13: the full suites run on GitHub; the thread runs `deno test supabase/functions/send-push/`, the database tests it changed (scratch Postgres or the local stack, see project memory), `flutter analyze` and `scripts/check_all.py`, and makes the changed goldens locally.

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | The rule and the always list: migration, `send-push`, the two mute lines, tests and docs | `notify-1/always-list` | this plan approved | 1 to 10 |
| Close | Checks on `dev`, phone steps, the note and the hand-off | `notify-1/close` | PR merged into `dev` | all, on `dev` |

### Part A · What always gets through

- **Builds:** 1 to 7.
- **Screens and boards:** none new. The Mute row in Manage group (`V2ManageMute`, `DarkV2ManageMute`, shipped: its goldens win) and the one-off's Mute row in Your profile change their detail line only.
- **Owns:**
  - one new migration in `supabase/migrations/`: `notify_people` redefined (Builds 4 and 5) and the `app_config` key, with tests in a new `supabase/tests/always_pushes_test.sql` (plus any assertion in `chat_pushes_test.sql` or `one_off_guests_access_test.sql` that the change makes untrue, updated, never weakened);
  - `supabase/functions/send-push/`: new `always.ts` and `always_test.ts`; `send_pending.ts` (the order of checks), `store.ts`, `postgrest_store.ts` and their tests (a read of the rows' answers in `rsvps`), `types.ts`, the comments in `membership.ts` and `prefs.ts`, `README.md`; new tests in a new `send_pending_always_test.ts` (the existing test file is already 630 lines);
  - `manageMuteDetail` and `oneOffMuteDetail` in `lib/l10n/app_en.arb` and the generated strings, and the goldens that show them;
  - the spec's `app_config` row in `docs/spec/v1-feature-spec.md` (Caleb's edit), and `docs/sprints/notify-1-plan.md` (this plan, committed unchanged) and `docs/sprints/notify-1-part-a.md`.
- **Leaves alone:** `tell_about_event` (who is told stays the same), `send_message`, `send_group_message`, the chat mute (`set_chat_muted`), the switches in Settings, `lib/features/manage/` and `lib/features/one_offs/` beyond the two strings, `supabase/functions/guest/` and `host/` (PR 90's).
- **Gives later pieces:** `isAlways(row, answers)` in `always.ts`, which `notify-2` and `notify-3` call before their switches and levels.
- **Done when:** 1 to 10.
- **Notes:**
  - `notify_people` is long; copy the latest definition (`20261213233320_chat_2_audit_fixes.sql`) and change only the born-pushed `case` and the mention limit, so the diff against it is small. Say so in the part note.
  - `mutedFor` returns a guest's or host's one-off mute from `reach`; the always check runs before it, so it needs no change beyond its comment.
  - A `chat_mention` row is push only (no bell row), so "held" means born pushed and nothing else.

### Close

Starts once the pull request is merged into `dev`. The same thread, `/sprint notify-1 close`:

- the full checks on `dev` (GitHub CI);
- `/rls-audit` for the migration, and a `reviewer` pass against this plan;
- the phone steps, `docs/sprints/notify-1-phone-steps.md`, on two phones against staging: mute a group, get mentioned in its event chat and its crew chat; switch Chat messages off and get mentioned; mute a one-off as a guest and get mentioned; answer Going in a muted group and have the host change the time, then cancel; answer Can't in a muted group and see the bell row with no push; get mentioned twice inside 10 minutes through a mute;
- `/handoff`: the note `docs/sprints/notify-1.md` (with the release notes line) and `docs/HANDOFF.md` rewritten.
