# Address search and recent places · the plan, with amendment 1

**Approved by Caleb on Dec 25, 2026** ("approved of all plans", project chat, 2:48 PM Central), with the Decided lists as written. Part of `2.0-plan.md`. Written by the coordinator on Dec 25, 2026, from Caleb's calls of Dec 24.

**Amendment 1, approved by Caleb on Dec 27, 2026** (card "Approve it", 11:53 AM Central, answering "Approve the address search plan, for Rounds+ groups only?"). Written that day from his calls and the search boards he approved at 11:48 AM Central. **Part A, recent places, isn't changed by this and doesn't wait for it.**

## How "paid" was read

Caleb wrote "approved and let it be a paid thing i guess". This plan takes that to mean:

- **Address search is for Rounds+ groups only.** A group without it sees no search: no lock, no label and no mention, which is his Dec 27 rule for search and the limits.
- **Recent places stay free for every group.**
- **One-offs get neither,** because they have no group to hold a pass or a history.

The card he approved said the first two lines in words. The third is ours, and was in this plan when he approved it.

## What amendment 1 changes

1. **Geoapify on both phones, in place of Apple's search on iPhone only.** As we read Apple's rules, an app can't save an address found with Apple's search, and putting it on an event is saving it. (Builds 1 and 3, Decided 1 and 5.)
2. **Search needs Rounds+.** "Free for everyone" now covers recent places only.
3. **A new server part, C.** The phone asks our server, which checks for Rounds+ and then asks Geoapify. The Geoapify key stays on the server.
4. **A credit line under the results,** with two links: "© OpenStreetMap contributors. Powered by Geoapify." Both are required.
5. **The privacy policy and both stores' privacy answers** say that typed searches go to Geoapify.
6. **A quick test of the data first.** Nobody has tried Geoapify on places near Caleb yet.
7. **The files Parts B and C own,** and where the shared list from `menus-1` comes in.

## Caleb's words

| When (Dec 27, Central) | What he said |
| --- | --- |
| 11:40 AM | "for apple we can use the apple maps then for android we can use geoapify" |
| 11:40 AM | "i dont care really about saving addresses right now, i just want the search function to be for find addresses by street or place name" |
| 11:48 AM | "approved and let it be a paid thing i guess" |

Between the second and the third, he was told why Apple's search doesn't fit, and was shown the search screens drawn with Geoapify on both phones. The third answers those screens.

**Depends on:** recent places depend on nothing. Search needs `plus-1` Part A (in `dev`) and the groundwork from `limits-1` (Part G, being built), which tells the phone whether a group has Rounds+.

## Piece `places-1`

**Goal:** in the Where sheet, tap a place the group has used before. With Rounds+, also type a street or a place's name and pick the real address from a list.

**Boards:** approved by Caleb on Dec 27, 2026, on [Rounds · Events and RSVP](https://claude.ai/artifact/W7Fe6U77vGeaH5gf1M9W8F#page-planned), Planned page, each with a dark twin (`Dark` before its name).

- Recent places, approved 11:35 AM: `V2Where`, `V2WherePicked`, `V2WhereRemoved`, `V2WhereType`, `V2WhereMatch`, `V2WhereOwn`, `V2WhereFirst`, `V2WhereDroid`, `V2WhereDroidType`.
- Search, approved 11:48 AM: `V2WhereResults`, `V2WhereMore`, `V2WhereFound`, `V2WhereStreet`, `V2WhereStreetPicked`, `V2WhereAddress`, `V2WhereHome`, `V2WhereLooking`, `V2WhereNothing`, `V2WhereOffline`, `V2WhereDroidResults`, `V2WhereDroidAddress`.

**Builds**

1. **Address search on both phones, with Rounds+.** Type a street or a place's name in the first box, or a street in the address box, and pick a real address from the list. The name and address fill in. Typing your own text and keeping it still works, as today.
2. **Recent places, both phones, free:** the Where sheet offers up to five places the group has used, most recent first, one tap to use. Each can be removed from the list.
3. **Without Rounds+ the sheet is the recent places one,** on both phones, and nothing in it mentions search.
4. Tapping a place on an event opens Maps as it does today: Apple Maps on an iPhone.
5. **The server asks Geoapify, not the phone.** It refuses anyone who isn't in the group, and a group without Rounds+.
6. **The credit line** under every list of results, with its two links.
7. **The privacy policy and the stores' privacy answers** name Geoapify and what it's sent.

**Motions:** 78 (`MotionPlaceSearch`, finding a place) and 79 (`MotionPlaceRecent`, recent places).

**Tour:** no change. The Where sheet isn't a stop.

**Not yet:** a map in the app; asking for your location; search in one-offs or on the website's Create page; opening hours, phone numbers or photos of a place; keeping a place's spot on the map; an address book.

**Done when**

1. **The data is good enough.** Of ten real places and streets Caleb knows, at least eight show up in the first five results with the right address. This is tried first, before Part B is built.
2. On a real iPhone and a real Android phone, picking a result fills the name and address, and everyone on the event sees them.
3. Recent places show the group's last places, and never another group's or a circle's you aren't in.
4. A group without Rounds+ sees no search and no mention of it, and the server refuses the call. The same once Rounds+ ends, its days of grace excepted.
5. When a group gets Rounds+, search is there the next time the sheet opens, without closing the app.
6. With no connection, or with Geoapify down, the sheet still takes your own words and your recent places.
7. The Geoapify key isn't in the app or in the repo.
8. The credit line shows under every list of results, and both links open.
9. The policy and the privacy answers name Geoapify before 2.0 is sent to the stores.
10. The sheet matches its boards, light and dark, on a small and a large phone and at the largest text size.

## Decided

**From the approved plan, as they now read:**

1. **Geoapify, on both phones** (Caleb, Dec 27). Replaces "Apple's search, iPhone only". Google's is still skipped because it can cost money (Caleb, Dec 24).
2. Recent places come from the group's own past events. No new table unless the build finds it needs one.
3. Rounds does not ask for location for this. Results lean toward the town of the group's last place with an address. Replaces "Results near you come first only if location is already allowed".
4. Only the name and address the person picked are saved, as text, as today.
5. Apple's rules on saving a searched address were checked. This is our reading of them, not a lawyer's, and it's why search uses Geoapify.

**Added by amendment 1. Caleb's calls, Dec 27:**

6. Search finds an address by street or by place name.
7. Search is a paid thing, read as "How 'paid' was read" says above.

**Written on the boards, so approved with them:**

8. The first box takes a street too. A street picked there stands in as the name until you change it. Picking in the address box keeps the name you typed.
9. Search waits for a short pause in your typing. Gray rows show only after a second of waiting.
10. If search itself is down, the note says "Search isn't working right now" and the rest still works.

**New defaults, not drawn anywhere. Approving says yes to them, and any can change:**

11. **The saved address leaves out the country:** "12 Canal Street, Springfield, IL 62701". The row in the list shows the same line. (The boards' town is made up, so it has no state.)
12. **A house number you typed is never dropped.** Some streets are in the data without every house. If only the street is found, picking it keeps your number.
13. **Up to five results,** from the second letter on.
14. **100 lookups an hour for each person.** One pick takes about three to five. Past that they see the same "isn't working right now" note.
15. **What Geoapify gets:** the words typed, the country the phone is set to, and once each time the sheet is searched, the group's last address, to lean toward its town. No name, no account, and our server's network address instead of the phone's.
16. **We don't store or log what people search for.** Geoapify says it generally deletes requests within 24 hours.
17. **If Rounds+ ends while the sheet is open,** search goes away quietly and what was typed stays.
18. **Recent places don't wait for search.** If search is held up, the Join ships recent places alone and search gets its own pull request later. Nothing else in 2.0 waits for search.

## Geoapify, checked Dec 27

| What | What its site says |
| --- | --- |
| Cost | Free for 3,000 lookups a day, up to 5 a second, no card. One lookup for each pause in typing, so roughly 600 to 1,000 picks a day across all of Rounds, testing included |
| Past that | The [pricing page](https://www.geoapify.com/pricing/) says they email and ask for an upgrade, and can block an account that ignores them. The next plan is $59 a month |
| Selling with it | The pricing page allows the free plan in commercial apps in production. The older [terms](https://www.geoapify.com/terms-and-conditions/) (Feb 2024) say "with some limitations" and to ask them |
| Saving an address | The [home page](https://www.geoapify.com/) says results can be stored. The terms don't mention it |
| Credit | OpenStreetMap always, Geoapify on the free plan. Its pages talk about websites and never about apps; ours goes right under the results |
| Privacy | The [policy](https://www.geoapify.com/privacy-policy/) says requests are generally kept no longer than 24 hours, on servers in the EU |

The three soft spots (selling, saving, the credit in an app) are worth one email, below. The build doesn't wait for the answer, but 2.0 shouldn't ship search without it.

## What needs Caleb

| When | What |
| --- | --- |
| Done, Dec 27 | His yes to this amendment. It also covers copying the approved Where boards and Motions 78 and 79 into `design/`, one new setting in the spec's `app_config` row, and the privacy wording in Part C |
| Before Part B | **The ten-place test, about five minutes.** Type ten places and streets you know into the demo on [Geoapify's page](https://www.geoapify.com/address-autocomplete/) and count how many come up right. Eight or more and search goes ahead. Fewer, and this plan comes back to you |
| Before Part C is tried on staging | Make the free Geoapify account and a key, and save it in Supabase as `GEOAPIFY_API_KEY` (Edge Functions, Secrets), on staging and on live. Never in a chat or the repo |
| Before 2.0 ships | The email below, from the account's address |
| The Close | The phone steps, and the changed privacy answers in App Store Connect and Google Play |

> Hi, I make Rounds, a small iPhone and Android app for friend groups, and I'd like to use the Free plan for address autocomplete. Three quick questions. Can the Free plan be used in production when search is part of a paid subscription in the app? Can we save the address a person picks on their event, for good? And is a linked "© OpenStreetMap contributors. Powered by Geoapify." right under the results enough credit in a mobile app?

## Parts

| Part | What it builds | Branch | Starts after | Files it owns |
| --- | --- | --- | --- | --- |
| A | Recent places, both phones | `places-1/recent` | boards approved | `lib/features/places/` (new: the last five places from the group's own past events, the places removed on this phone, the list with its × and Undo, Motion 79); `lib/features/event_form/where_sheet.dart`; `lib/features/event_form/event_form_page.dart` (only opening the Where sheet, to say which group it is for); `lib/features/poll_form/poll_form_page.dart` (the same one call; `limits-1` C owns that folder, so if it is being built at the same time, leave the call to the Join); one block in `lib/l10n/app_en.arb` under the prefix `places`; one new amounts file in `lib/core/theme/` if Motion 79 needs it. Uses the shared bordered list from `menus-1` A (`lib/core/widgets/sheet/`) and doesn't change it |
| C | Search on the server, and the privacy words. Own pull request | `places-1/search-server` | this amendment approved | See "Part C" |
| B | Address search in the Where sheet, both phones | `places-1/search` | this amendment approved; the ten-place test passed; A pushed; `limits-1` G pushed | See "Part B" |
| Join and Close | One pull request "Places 1 · Find the place", closed by the same thread | `places-1/places` | A and B pushed, C in `dev` (Decided 18) | `docs/built-boards.json`, `test/board_shots/`, `test/goldens/`; any conflict between A and B; `design/` for the 21 boards with their dark twins, the two motion boards, `INDEX.md` and `index.json`, copied by script from the canvas |

**The order.** A and C run side by side. B starts from A's branch, because both change `where_sheet.dart`, and it can build against a stand-in while C is finished.

**The shared list.** A starts from the first commit of `menus-1` Part A (`menus-1/list`), which is the bordered list every menu now uses (`menus-1-plan.md`, Decided 11). B gets it through A. Neither changes it.

**How to read "Owns".** A part changes only its own files, their tests, and its part note in `docs/sprints/`. Each thread checks its list against `dev` first and says if they differ. The lists were checked against `dev` at `3ede6c6`.

### Part C · Search on the server

- **Builds:** Builds 5 and 7, and the server side of Done when 4, 7 and 9.
- **Owns:**
  - `supabase/functions/place-search/` (new, with its README and tests) and its block in `supabase/config.toml`.
  - One new file in `supabase/migrations/`: `allow_place_search`, a new kind for `check_rate`, and the `app_config` key `rate_place_searches_max_count` (100). Its tests in `supabase/tests/`, and the list of definer functions in `crew_access_test.sql`.
  - `docs/names.json`, the `app_config` row in `docs/spec/v1-feature-spec.md`, and the secret's row in `docs/RELEASES.md`.
  - `web/privacy/index.html` and `docs/app-store/privacy-answers.md`.
  - `docs/sprints/places-plan.md`: this plan, committed unchanged once approved. If A committed the older one, this replaces it, by script.
- **Gives B:** one call. In: the group, the words, which box, the group's last address or the spot already found for it, and the phone's country. Out: up to five results, each a name, an address and whether it's a place or a street, and the spot to send next time.
- **Notes:**
  - The function calls `allow_place_search` as the signed-in person, before it asks Geoapify. The order of refusals: RD001 not signed in, RD006 not in the group, RD105 `plus_only`, RD047 too many. Someone outside the group learns nothing.
  - Endpoint: `/v1/geocode/autocomplete`, with `format=json` set, since its docs disagree on the default.
  - **Always send a `bias`.** Its geocoding docs say the default country is guessed from the caller's network address, and that would be our server's. Use the town's spot when there is one, and the phone's country otherwise. It is a lean, never a filter: a trip abroad has to be found too.
  - The town's spot is found once for each opening of the sheet and handed back to the phone. It's kept in no table.
  - The address box asks for streets: leave out results with no street.
  - Names are cut to `place_name_max_length` (60) and addresses to `address_max_length` (200).
  - Give up after a few seconds and say so. With no key set, answer "not configured", as `guest` does.
  - Log only what failed, never the words, an address or a person.
  - Start `check_rate` from its newest version, in `20261226020000_event_photos.sql`, and add to `app_config`'s comment rather than writing it out again.
  - **The policy** gets a line under "Services that help run Rounds": Geoapify, finding an address when you search for one, and what Decided 15 says it gets.
  - **Apple's answers:** add Search History, not linked to the person, for App Functionality only. That's the cautious reading, since Geoapify can hold a request for a day. **Google's draft:** In-app search history.
  - Run `/rls-audit` on it.

### Part B · Search in the Where sheet

- **Builds:** Builds 1, 3 and 6, Motion 78.
- **Boards:** the search list above.
- **Owns:** `lib/features/places/search/` (new: the results, the gray rows, the notes, the credit line, its repository); `lib/features/event_form/where_sheet.dart`, after A; one block in `lib/l10n/app_en.arb` under the prefix `placeSearch`; its amounts in `lib/core/theme/` if Motion 78 needs them; its fake in `test/support/`.
- **Leaves alone:** A's own files in `lib/features/places/`, the shared list, `event_form_page.dart` and `poll_form_page.dart`. A already tells the sheet which group it's for.
- **Notes:**
  - Whether a group has Rounds+ comes from `limits-1` G's one provider. A phone that doesn't know yet shows the free sheet.
  - The last address to lean toward is the newest one in A's recent places, so it's always one the person can see.
  - An answer to older words never replaces the answer to newer ones.
  - RD105 means Rounds+ ended: read the limits again and show the free sheet. RD047 and anything else that fails show the note from Decided 10.
  - The links in the credit go through the app's link opener.

### Join and Close

- **The Join** merges A and B into one pull request, with every golden it changes under "Look changes".
- **The Close** runs the full checks on `dev`, `/rls-audit` and a `reviewer` pass against this plan, and writes the phone steps, the piece's note and `docs/HANDOFF.md`. On staging, `set_test_plus` turns a group's Rounds+ on and off to watch search come and go.

## What else is touching these files

| Work | Where it meets this | What to do |
| --- | --- | --- |
| `menus-1` A (being built) | The shared list | A starts from its first commit |
| `menus-1` B | Two other files in `event_form/` | No clash |
| `limits-1` G (being built) | The provider for Rounds+ | B starts once it's pushed |
| `limits-1` C | It owns `poll_form/` | Only A meets it, as A's row says |
| `photos-2` C (not started) | It owns all of `event_form/` | It starts after A is merged, and leaves `where_sheet.dart` to B |

## What else changes with this

- `2.0-plan.md`: its features table, its Free and Rounds+ table, step 4 of the order of work, Decided 5 and "The rule" said address search was Apple's and for everyone. Corrected Dec 27.
- Whether the Buy screen lists address search among what Rounds+ gives is for the pass boards, not this plan.
