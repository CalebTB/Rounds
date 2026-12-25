# Raised limits and search · the plan

**Approved by Caleb on Dec 25, 2026** ("approved of all plans", project chat, 2:48 PM Central), with the Decided lists as written. Part of `2.0-plan.md`. Written by the coordinator on Dec 25, 2026, from Caleb's Dec 25 ask ("longer chat history, searching of text") and his rule that free things stay free with their limits.

**Depends on:** `plus-1` Part A in `dev`.

## Piece `limits-1` · Rounds+ opens the limits

**Goal:** the limits the app has today stay for free groups, and a Rounds+ group gets more.

| Limit | Free (as today) | Rounds+ |
| --- | --- | --- |
| Crew chat | Clears after a year | Kept while the group has Rounds+ |
| Reactions | Six | Any emoji |
| Wishlist | 10 links | 30 |
| Chat poll | 6 choices | 12 |
| Find a date | 5 days | 10 |

The event chat's month is in the photos plan (`photos-2`), because it exists to gather photos.

**Needs boards:** the emoji picker on the hold menu, the "more with Rounds+" line where each limit is reached, the crew chat's line about clearing (free, Rounds+, lapsed), a poll with 12 choices and a Find a date with 10 days at the largest text size.

**Builds**

1. Each limit is read from one place on the server that knows whether the group has Rounds+, and the phone asks the server for the group's limits.
2. The crew chat's clearing job skips Rounds+ groups.
3. Any-emoji reactions through the phone's emoji keyboard, with the six still one tap away.
4. Where a free group reaches a limit, a quiet line says Rounds+ raises it.
5. **Lapse:** limits go back. Anything already over them stays as it is and can't be added to. Crew chat older than a year locks and opens again on renewal; it is deleted only if the group stays lapsed for 60 days, after a warning in the chat.

**Done when:** each limit holds on the server for free and Rounds+ groups; nothing a free group can do today is taken away; the crew chat of a Rounds+ group keeps a message older than a year in a test with the clock moved; lapse behaves as written; screens match their boards.

## Piece `search-1` · Search

**Goal:** one search for a group's chats, events and places, for everyone.

**Needs boards:** where search opens from, the search screen (empty, typing, results grouped, nothing found), a result opening its message in the chat, and that motion.

**Builds**

1. Search opens from a magnifying glass on the Events tab and in the crew chat.
2. It finds events by name or place, messages in the crew chat and in event chats that still exist, and places the group has used.
3. Results are grouped (Events, Messages, Places), newest first. A message result opens its chat at that message, briefly lit.
4. It only ever finds what you could already open: your groups, your circles, your events.
5. Free and Rounds+ get the same search. Rounds+ reaches further back only because more is kept.

**Done when:** a word typed finds matching events, messages and places within a second on a group with a year of history; a person never gets a result from a circle or event they aren't in (RLS audit); a message result lands on the right message; screens match their boards.

## Decided

1. The crew chat is kept for Rounds+ groups (my reading of "longer chat history"; changes the Dec 16 call).
2. Search is free for everyone, and searches one group at a time, the one you are in.
3. Search runs on the server with Postgres text search. No outside search service.
4. The numbers above (30, 12, 10) are mine.
5. Birthday card styles and the group's year in money are later.
6. Search is the first thing to leave 2.0 if it runs long, then reactions, wishlist and polls.

## Parts

| Part | What it builds | Branch | Starts after |
| --- | --- | --- | --- |
| `limits-1` A | The limits on the server, the clearing job, lapse rules. Own pull request | `limits-1/server` | `plus-1` A in `dev` |
| `limits-1` B | Any-emoji reactions | `limits-1/reactions` | A pushed, boards approved |
| `limits-1` C | Wishlist, poll and Find a date limits on the phone, the "more with Rounds+" lines, the crew chat's line | `limits-1/screens` | A pushed, boards approved |
| `limits-1` Join and Close | One pull request "Limits 1 · Rounds+ opens the limits", then the close | `limits-1/limits`, `limits-1/close` | B and C pushed |
| `search-1` A | The search index and function on the server. Own pull request | `search-1/server` | this plan approved |
| `search-1` B | The search screen, results, opening a result | `search-1/screen` | A pushed, boards approved |
| `search-1` Close | Full checks, RLS audit, review, phone steps | `search-1/close` | merged |

The files each part owns are added when the boards are approved.
