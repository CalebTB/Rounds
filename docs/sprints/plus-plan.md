# Rounds+ · the pass and its extras · the plan

**Approved by Caleb on Dec 25, 2026** ("approved of all plans", project chat, 2:48 PM Central), with the Decided lists as written. Part of `2.0-plan.md`. Written by the coordinator on Dec 25, 2026. The pass's prices and rules come from the Notion page "Rounds+ subscription deep dive" (https://app.notion.com/p/438f662d69e381fea6d5c30461eb6526).

**Amended Dec 27, 2026** (approved by Caleb, 4:27 PM Central): a free group never sees Rounds+ outside the Buy screen. See `hidden-plan.md`.

**Depends on:** Apple's Paid Apps agreement (Caleb) before any test purchase. Part A needs nothing.

## Piece `plus-1` · The pass

**Goal:** one person buys Rounds+ for a group, and the server knows that group has it. Every paid feature asks the server one question: does this group have Rounds+?

**Needs boards (light and dark, with motions):** the Buy screen, the pass in Group settings (not bought, bought, lapsed), the thank-you moment after buying.

**Builds**

1. **The server's record:** which group has Rounds+, who bought it, until when, and whether it is active, in its grace days or lapsed. One function, `group_has_plus`, that every paid rule in the database uses.
2. **Apple tells the server.** A server function receives Apple's purchase and renewal notices and updates the record. The phone never decides on its own that a group has Rounds+.
3. **Buying on iPhone:** the Buy screen with yearly and monthly, Apple's sheet, then the thank-you moment. Restore purchases in the same place.
4. **The pass in Group settings:** what the group has, who bought it, when it renews, and Manage, which opens Apple's subscription page. Without Rounds+ it is one plain row, only the word Rounds+, for every member.
5. **No locked state.** What a free group can't use isn't shown. Any member can open the Buy screen from the Rounds+ row and buy. The Buy screen lists everything Rounds+ gives, address search included, since nothing else in the app does.
6. **Android and older versions:** an Android member of a paid group gets everything and sees "Rounds+ is on" with no Buy button. On Android the free group's row opens the same screen with "Buy on an iPhone for now" and no price.
7. **Lapse:** Apple's grace days count as active. After that the group is lapsed, and each feature follows its own lapse rule. Renewing brings everything back.
8. **A test switch for staging,** so every other piece can be built and tested without a real purchase.

**Done when**

1. A sandbox purchase on a real iPhone turns Rounds+ on for that group within a few seconds, for every member on both phones.
2. Restore works on a second iPhone with the same Apple account.
3. A sandbox lapse turns it off after the grace days, and a renewal turns it back on.
4. A person in two groups who buys for one sees only that one unlocked.
5. Nobody can turn Rounds+ on for a group from the phone alone (RLS audit).
6. The Buy screen and the pass rows match their boards, light and dark.
7. The buyer leaving the group, or deleting their account, follows the Decided rules below.
8. A free group sees Rounds+ in one place only, the row in Group settings.

## Piece `plus-2` · The small extras

**Needs boards:** the nudge voice picker, the app icon picker.

**Builds**

1. **"Rounds+ is on Sam"** in Group settings and on the thank-you moment.
2. **Nudge voices:** the owner picks how the app's nudges are worded for the group, from three voices (today's, playful, dry).
3. **App icons:** members of a Rounds+ group can pick from five icons, on iPhone: Coral, Mono, Party, Daylight and Midnight (Caleb, Dec 25, 8:22 PM; the theme-matched icons come in a later release). Android keeps its icon in 2.0.

**Done when:** each matches its board; a free group doesn't see them; a lapse returns nudges to today's voice and the icon to the standard one.

## Piece `plus-3` · Split the cost of the pass

Caleb, Dec 25: in 2.0. He first said yes to it on Dec 16.

**Goal:** the person who bought Rounds+ can share what it cost with the group, the way a cost on an event is shared. Paying back is between friends: it never unlocks anything, and the group has Rounds+ whether or not anyone pays.

**Needs boards (light and dark, with motions):** the offer to split on the thank-you moment and on the pass in Group settings, the split sheet (who is in, each share), the pass's cost on the Money tab and in balances, and what a member sees when asked for their share.

**Builds**

1. **A cost that belongs to the group, not to an event.** Costs today sit on an event, so this is a new kind, and the Money tab, balances, Settle up and Nudge learn to show it.
2. **Split it:** after buying, or later from the pass in Group settings, the buyer picks who shares it. Even shares by default, the buyer included, and the shares can be changed.
3. **It shows as "Rounds+ for {group}"** in Money and in each person's balance with the buyer, and is paid back and marked paid like any share.
4. **Renewals:** when the pass renews, the buyer is asked once whether to split the new charge. Nothing is split without the buyer saying so.
5. **Only the buyer can split it,** and only for the amount Apple charged.

**Done when:** a buyer splits a yearly pass among four people and each sees their share in Money and in their balance; marking a share paid settles it as an event cost does; a member who never pays loses nothing; delete group's "Settle up first" rule counts these shares too; a renewal asks the buyer once; screens match their boards.

## Decided

1. One pass covers one group. A person in three groups who wants it for all buys three. (Deep dive.) There is no limit anyone is told about on how many groups one person can buy for (Caleb, Dec 27). The real ceiling is nine at once, since Apple needs a subscription group and two products for each pass one person holds: 18 products in App Store Connect ("9 should be fine", Caleb, Dec 27). It was three, the coordinator's default of Dec 25. Pull request 176.
2. Any member can buy, not only the owner.
3. If the buyer leaves the group, the pass stays until the period they paid for ends, then lapses unless someone else buys.
4. Two members can't both buy for the same group: the Buy screen says the group already has it.
5. Buying is Apple's in-app purchase, built directly with Flutter's in-app purchase package, with no outside billing service. Changeable if the `plus-1` Part A thread finds a strong reason.
6. No free trial and no promo codes in 2.0.
7. Three nudge voices and five app icons (Caleb's pick of five, Dec 25, 8:22 PM). The words and the icons are approved on their boards.
8. Splitting the pass: even shares by default, only the buyer can split, paying back never unlocks anything, and money is still settled outside Rounds as today.
9. A member who joins after the split isn't added to it. The buyer can split again at the next renewal.
10. If 2.0 runs long, `plus-3` leaves after search and before the bigger limits.

## Parts

| Part | What it builds | Branch | Starts after |
| --- | --- | --- | --- |
| `plus-1` A | The server's record, `group_has_plus`, Apple's notices, the staging switch. Own pull request | `plus-1/server` | this plan approved |
| `plus-1` B | The Buy screen, buying and restoring, the thank-you moment | `plus-1/buy` | A pushed, boards approved |
| `plus-1` C | The pass in Group settings, the plain row, Android's version | `plus-1/pass-rows` | A pushed, boards approved |
| `plus-1` Join | Merges B and C, board shots, one pull request "Rounds+ 1 · The pass" | `plus-1/pass` | B and C pushed |
| `plus-1` Close | Full checks, RLS audit, review, phone steps with a sandbox purchase | `plus-1/close` | merged, Paid Apps agreement active |
| `plus-2` A | Buyer credit and nudge voices | `plus-2/credit-voices` | `plus-1` A in `dev`, boards approved |
| `plus-2` B | App icons | `plus-2/app-icons` | `plus-1` A in `dev`, boards approved |

| `plus-3` A | The group cost on the server, and Money, balances, Settle up, Nudge and delete group counting it. Own pull request | `plus-3/group-cost` | `plus-1` A in `dev` |
| `plus-3` B | The offer to split, the split sheet, the renewal ask | `plus-3/split` | `plus-3` A pushed, `plus-1` in `dev`, boards approved |
| `plus-3` Close | Full checks, RLS audit, review, phone steps | `plus-3/close` | merged |

B and C run side by side, as do `plus-2` A and B. The files each part owns are added when the boards are approved.
