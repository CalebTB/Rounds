# Design index

Generated from `design/index.json`. One row per board, grouped by the sprint that builds it.
Sprint numbers and names are the ones in `docs/plan/sprint-plan.md`.

## Sprint 0 · Foundations

| Motion | Board | Note |
| --- | --- | --- |
| Motion 3 · Curves, timing + loader | `design/motion/MotionSystem.dc.html` |  |
| Motion 9 · Tabs + bell | `design/motion/MotionNav.dc.html` |  |
| Motion 10 · Screen transitions + sheets | `design/motion/MotionPush.dc.html` |  |
| Motion 11 · Little things: controls | `design/motion/KitControls.dc.html` | Kit of small control motions. Build each tile with the component that uses it. |
| Motion 12 · Little things: feedback | `design/motion/KitFeedback.dc.html` | Kit of feedback motions. Build each tile with the component that uses it. |
| Motion 13 · Little things: ambient + loading | `design/motion/KitAmbient.dc.html` | Kit of ambient and loading motions. Build each tile when its screen arrives. |
| Motion 15 · More little things | `design/motion/KitMore.dc.html` | Kit. Build each tile when its screen arrives. |

## Sprint 1 · Crew and invites

| Screen | Board | Note |
| --- | --- | --- |
| Crew tab | `design/screens/light/MvpCrew.dc.html` |  |
| Invite to group | `design/screens/light/MvpCrewInvite.dc.html` | December builds the code, Copy and Share. The link, QR and Text it come in sprint 13. |
| Crew tab · Just you | `design/screens/light/MvpCrewSolo.dc.html` |  |
| Join or start a group | `design/screens/light/MvpGroup.dc.html` |  |
| Join or start a group · Code didn’t work | `design/screens/light/MvpGroupBadCode.dc.html` |  |
| Join or start a group · Starting one | `design/screens/light/MvpGroupNew.dc.html` |  |
| Home · New group, just you | `design/screens/light/MvpHomeNew.dc.html` |  |
| Home · Friends in, no plans yet | `design/screens/light/MvpHomeNewJoined.dc.html` |  |
| Your profile | `design/screens/light/MvpProfile.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 23 · First arrival on Home | `design/motion/MotionArrive.dc.html` |  |

## Sprint 2 · Events and RSVP

| Screen | Board | Note |
| --- | --- | --- |
| Create event | `design/screens/light/MvpCreate.dc.html` |  |
| Create event · Empty | `design/screens/light/MvpCreateEmpty.dc.html` |  |
| Create event · Where | `design/screens/light/MvpCreateWhere.dc.html` |  |
| Edit event | `design/screens/light/MvpEdit.dc.html` |  |
| Event detail | `design/screens/light/MvpEvent.dc.html` |  |
| Event detail · Host menu | `design/screens/light/MvpEventMenu.dc.html` |  |
| Events tab | `design/screens/light/MvpEvents.dc.html` |  |
| Events tab · Nothing planned | `design/screens/light/MvpEventsEmpty.dc.html` |  |
| Home | `design/screens/light/MvpHome.dc.html` | December builds Up next only. Coming up, the birthday row, balances and the bell come in sprints 5, 6, 8 and 10. |
| Home · Couldn’t load | `design/screens/light/MvpHomeError.dc.html` |  |
| Home · Loading | `design/screens/light/MvpHomeLoading.dc.html` |  |
| Home · Offline | `design/screens/light/MvpHomeOffline.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 5 · RSVP pick | `design/motion/MotionRsvp.dc.html` | Also serves poll votes (sprint 7) and the Secret Santa sign-up (sprint 3). |
| Motion 14 · Card → event page | `design/motion/MotionCard.dc.html` |  |

## Sprint 3 · Secret Santa

| Screen | Board | Note |
| --- | --- | --- |
| Secret Santa · Are you in? | `design/screens/light/MvpSanta.dc.html` |  |
| Secret Santa · Draw confirmation | `design/screens/light/MvpSantaDraw.dc.html` |  |
| Event detail · With Secret Santa | `design/screens/light/MvpSantaEvent.dc.html` |  |
| Secret Santa · Host setup | `design/screens/light/MvpSantaHost.dc.html` |  |
| Secret Santa · You’re in | `design/screens/light/MvpSantaIn.dc.html` |  |
| Secret Santa · Adding a link | `design/screens/light/MvpSantaInEdit.dc.html` |  |
| Secret Santa · Your match, hidden | `design/screens/light/MvpSantaMatch.dc.html` |  |
| Secret Santa · Add a pair | `design/screens/light/MvpSantaPair.dc.html` |  |
| Secret Santa · Your match, revealed | `design/screens/light/MvpSantaRevealed.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 8 · Secret Santa reveal | `design/motion/MotionSanta.dc.html` |  |
| Motion 19 · Tile pick | `design/motion/MotionTile.dc.html` | First used by the person tiles in Secret Santa; also Repeats (sprint 5) and reminder times (sprint 11). |
| Motion 24 · Drawing names | `design/motion/MotionDraw.dc.html` |  |

## Sprint 4 · Sign-in for real

| Screen | Board | Note |
| --- | --- | --- |
| Check your email | `design/screens/light/MvpCode.dc.html` |  |
| Check your email · Expired | `design/screens/light/MvpCodeExpired.dc.html` |  |
| Check your email · Wrong code | `design/screens/light/MvpCodeWrong.dc.html` |  |
| Sign in · Email | `design/screens/light/MvpEmail.dc.html` |  |
| Sign in · Invalid email | `design/screens/light/MvpEmailError.dc.html` |  |
| Sign in · Too many tries | `design/screens/light/MvpEmailLimit.dc.html` |  |
| Sign in · Log in | `design/screens/light/MvpLogin.dc.html` |  |
| Signed out unexpectedly | `design/screens/light/MvpSysSignedOut.dc.html` | Not placed in the Sprint Plan; put with sign-in. |
| Welcome | `design/screens/light/MvpWelcome.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 4 · Code entry | `design/motion/MotionCode.dc.html` |  |

## Sprint 5 · Events, finished

| Screen | Board | Note |
| --- | --- | --- |
| Create event · Repeats | `design/screens/light/MvpCreateRepeats.dc.html` |  |
| Create event · Repeats, custom | `design/screens/light/MvpCreateRepeatsCustom.dc.html` |  |
| Edit event · Cancel confirmation | `design/screens/light/MvpEditCancel.dc.html` |  |
| Event detail · Cancelled | `design/screens/light/MvpEventCancelled.dc.html` |  |
| Past event | `design/screens/light/MvpEventPast.dc.html` |  |
| Events tab · Past | `design/screens/light/MvpEventsPast.dc.html` |  |
| Guest list | `design/screens/light/MvpGuests.dc.html` |  |

## Sprint 6 · Pushes and the bell

| Screen | Board | Note |
| --- | --- | --- |
| Notifications | `design/screens/light/MvpInbox.dc.html` |  |
| Notifications · Nothing yet | `design/screens/light/MvpInboxEmpty.dc.html` |  |
| Allow notifications | `design/screens/light/MvpNotify.dc.html` |  |

## Sprint 7 · Find a date

| Screen | Board | Note |
| --- | --- | --- |
| New event · Set a date or poll | `design/screens/light/MvpNew.dc.html` |  |
| Find a date · Vote | `design/screens/light/MvpPoll.dc.html` |  |
| Find a date · Everyone’s answers | `design/screens/light/MvpPollGrid.dc.html` |  |
| Find a date · Everyone’s answers, 5 days | `design/screens/light/MvpPollGridFive.dc.html` |  |
| Find a date · Host picks | `design/screens/light/MvpPollHost.dc.html` |  |
| Find a date · Start a poll | `design/screens/light/MvpPollNew.dc.html` |  |
| Find a date · Empty | `design/screens/light/MvpPollNewEmpty.dc.html` |  |
| Find a date · Confirm the day | `design/screens/light/MvpPollPick.dc.html` |  |
| Find a date · Date set | `design/screens/light/MvpPollSet.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 22 · Poll becomes the event | `design/motion/MotionPoll.dc.html` |  |

## Sprint 8 · Crew and birthdays, finished

| Screen | Board | Note |
| --- | --- | --- |
| Invite to group · New link | `design/screens/light/MvpCrewInviteNew.dc.html` |  |
| Manage group · Owner | `design/screens/light/MvpManage.dc.html` |  |
| Manage group · Leave confirmation | `design/screens/light/MvpManageLeave.dc.html` |  |
| Manage group · Member | `design/screens/light/MvpManageMember.dc.html` |  |
| Manage group · Owner, photo added | `design/screens/light/MvpManagePhoto.dc.html` |  |
| Manage group · Remove a member | `design/screens/light/MvpManageRemove.dc.html` |  |
| Manage group · Transfer ownership | `design/screens/light/MvpManageTransfer.dc.html` |  |
| Member profile | `design/screens/light/MvpMember.dc.html` |  |
| Member profile · Block confirmation | `design/screens/light/MvpMemberBlock.dc.html` |  |
| Member profile · Blocked | `design/screens/light/MvpMemberBlocked.dc.html` |  |
| Member profile · More menu | `design/screens/light/MvpMemberMenu.dc.html` |  |
| Member profile · No pay links, all square | `design/screens/light/MvpMemberNoPay.dc.html` |  |

## Sprint 9 · Event chat

| Screen | Board | Note |
| --- | --- | --- |
| Event chat | `design/screens/light/MvpChat.dc.html` |  |
| Event chat · After the event | `design/screens/light/MvpChatAfter.dc.html` |  |
| Event chat · Delete confirmation | `design/screens/light/MvpChatDelete.dc.html` |  |
| Event chat · No messages yet | `design/screens/light/MvpChatEmpty.dc.html` |  |
| Event chat · Message not sent | `design/screens/light/MvpChatFailed.dc.html` |  |
| Event chat · Tap a friend’s message | `design/screens/light/MvpChatMenu.dc.html` |  |
| Event chat · Tap your own message | `design/screens/light/MvpChatMenuOwn.dc.html` |  |
| Event chat · Muted | `design/screens/light/MvpChatMuted.dc.html` |  |
| Event chat · Offline | `design/screens/light/MvpChatOffline.dc.html` |  |
| Event chat · Report confirmation | `design/screens/light/MvpChatReport.dc.html` |  |
| Event chat · Reported | `design/screens/light/MvpChatReported.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 21 · Send a message | `design/motion/MotionChat.dc.html` |  |

## Sprint 10 · Money

| Screen | Board | Note |
| --- | --- | --- |
| Expense | `design/screens/light/MvpExpense.dc.html` |  |
| Add expense · Pick the event | `design/screens/light/MvpExpenseEvent.dc.html` |  |
| Expense · You paid | `design/screens/light/MvpExpenseMine.dc.html` |  |
| Add expense | `design/screens/light/MvpExpenseNew.dc.html` |  |
| Add expense · Empty | `design/screens/light/MvpExpenseNewEmpty.dc.html` |  |
| Add expense · Your pay links | `design/screens/light/MvpExpensePayLinks.dc.html` |  |
| Money tab | `design/screens/light/MvpMoney.dc.html` |  |
| Money tab · No costs yet | `design/screens/light/MvpMoneyEmpty.dc.html` |  |
| Money tab · All square | `design/screens/light/MvpMoneySquare.dc.html` |  |
| Owed to you | `design/screens/light/MvpOwed.dc.html` |  |
| Owed to you · Nudged | `design/screens/light/MvpOwedNudged.dc.html` |  |
| Pay links | `design/screens/light/MvpPay.dc.html` |  |
| Settle up | `design/screens/light/MvpSettle.dc.html` |  |
| Settle up · Marked paid | `design/screens/light/MvpSettlePaid.dc.html` |  |
| Settle up · Zelle copied | `design/screens/light/MvpSettleZelle.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 6 · Mark as paid → All square | `design/motion/MotionPaid.dc.html` |  |
| Motion 16 · Add an expense | `design/motion/MotionExpense.dc.html` |  |

## Sprint 11 · You

| Screen | Board | Note |
| --- | --- | --- |
| Calendar feed | `design/screens/light/MvpCalFeed.dc.html` |  |
| Calendar feed · New link | `design/screens/light/MvpCalFeedNew.dc.html` |  |
| Settings | `design/screens/light/MvpSettings.dc.html` |  |
| Settings · Delete account | `design/screens/light/MvpSettingsDelete.dc.html` |  |
| Settings · Scrolled to the end | `design/screens/light/MvpSettingsEnd.dc.html` |  |
| Settings · Pushes off on the phone | `design/screens/light/MvpSettingsOff.dc.html` |  |
| Settings · Sign out | `design/screens/light/MvpSettingsSignOut.dc.html` |  |
| Your profile | `design/screens/light/MvpYou.dc.html` |  |
| Your profile · Edit | `design/screens/light/MvpYouEdit.dc.html` |  |

## Sprint 12 · Bring list

| Screen | Board | Note |
| --- | --- | --- |
| Bring list | `design/screens/light/MvpBring.dc.html` |  |
| Bring list · Nothing yet | `design/screens/light/MvpBringEmpty.dc.html` |  |
| Bring list · Host | `design/screens/light/MvpBringHost.dc.html` |  |
| Bring list · You claimed one | `design/screens/light/MvpBringMine.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 20 · Claim an item | `design/motion/MotionClaim.dc.html` |  |

## Sprint 13 · Getting in, finished

| Screen | Board | Note |
| --- | --- | --- |
| Invite link | `design/screens/light/MvpInvite.dc.html` |  |
| Invite link · Check your email | `design/screens/light/MvpInviteCode.dc.html` |  |
| Invite link · Email | `design/screens/light/MvpInviteEmail.dc.html` |  |
| Invite link · Expired | `design/screens/light/MvpInviteExpired.dc.html` |  |
| Invite link · Already a member | `design/screens/light/MvpInviteMember.dc.html` |  |
| Invite link · Your profile | `design/screens/light/MvpInviteProfile.dc.html` |  |
| Invite link · Make your account | `design/screens/light/MvpInviteSheet.dc.html` |  |
| Web invite page | `design/screens/light/MvpWebInvite.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 1 · Launch → Welcome (first open) | `design/motion/MotionLaunch.dc.html` | Sprint 13 built it. Sprint 14 rebuilds the opening: the mark spins while the app loads, then connects. |

## Sprint 14 · Dark mode

| Motion | Board | Note |
| --- | --- | --- |
| Motion 1 · Launch → Welcome (first open) | `design/motion/MotionLaunch.dc.html` | Sprint 13 built it. Sprint 14 rebuilds the opening: the mark spins while the app loads, then connects. |
| Motion 25 · Starting up (cold start) | `design/motion/MotionStart.dc.html` | Replaces Motion 2. The board is drawn over the v2 Home, with the group selector and five tabs. Build onto today's Home. |
| Motion 26 · Quick load-in (coming back) | `design/motion/MotionResume.dc.html` | Plays after a minute or more in the background. The board is drawn over the v2 Home, with the group selector and five tabs. Build onto today's Home. |

## Sprint 15 · Release

| Screen | Board | Note |
| --- | --- | --- |
| No connection at launch | `design/screens/light/MvpSysOffline.dc.html` | Not placed in the Sprint Plan; put with Release. |
| Update required | `design/screens/light/MvpSysUpdate.dc.html` | Not placed in the Sprint Plan; put with Release. |

## Sprint 16 · Multiple groups

| Screen | Board | Note |
| --- | --- | --- |
| Home | `design/screens/light/V2SelectorHome.dc.html` |  |
| Group selector, open | `design/screens/light/V2SelectorOpen.dc.html` |  |
| Home, loading | `design/screens/light/V2HomeLoading.dc.html` |  |
| Home, offline | `design/screens/light/V2HomeOffline.dc.html` |  |
| Home, couldn’t load | `design/screens/light/V2HomeError.dc.html` |  |
| Start or join another group | `design/screens/light/V2GroupAdd.dc.html` |  |
| Invite link, already in a group | `design/screens/light/V2InviteJoin.dc.html` |  |
| Notifications | `design/screens/light/V2Inbox.dc.html` |  |
| Manage group, with Mute | `design/screens/light/V2ManageMute.dc.html` | Redrawn Dec 8. It replaces the Settings tab board: the app keeps four tabs. |
| Your profile | `design/screens/light/V2You.dc.html` |  |
| Your groups | `design/screens/light/V2YouGroups.dc.html` |  |
| Events tab | `design/screens/light/V2TabEvents.dc.html` |  |
| Crew tab | `design/screens/light/V2TabCrew.dc.html` |  |
| Money tab | `design/screens/light/V2TabMoney.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 18 · Group switcher | `design/motion/MotionGroupsV2.dc.html` | Redrawn on the approved group selector. It replaces the parked Motion 18, which is not built. |

## Sprint 17 · One-off events and guests

| Screen | Board | Note |
| --- | --- | --- |
| New event, who it’s for | `design/screens/light/V2CreateWho.dc.html` |  |
| Who’s it for, the choices | `design/screens/light/V2CreateWhoSheet.dc.html` |  |
| New event, a one-off picked | `design/screens/light/V2CreateOneOff.dc.html` |  |
| One-off, Event tab | `design/screens/light/V2OneOffInside.dc.html` |  |
| One-off, Guests tab | `design/screens/light/V2OneOffGuests.dc.html` |  |
| One-off, Money tab | `design/screens/light/V2OneOffMoney.dc.html` |  |
| One-off, Settings tab | `design/screens/light/V2OneOffSettings.dc.html` |  |
| One-off, Guests tab, host | `design/screens/light/V2OneOffHostGuests.dc.html` |  |
| A guest gets the app | `design/screens/light/V2GuestApp.dc.html` |  |
| Group event with guests | `design/screens/light/V2EventGuests.dc.html` |  |
| Guest list, members and guests | `design/screens/light/V2GuestList.dc.html` |  |
| One-off that’s over, host | `design/screens/light/V2OneOffOver.dc.html` |  |
| Make it a round | `design/screens/light/V2RoundSheet.dc.html` |  |
| Make it a round, new group | `design/screens/light/V2RoundGroup.dc.html` |  |
| Guest RSVP page (web) | `design/screens/light/V2GuestWebRsvp.dc.html` | A web page, not an app screen. Built once, for Sprints 17 and 18. |
| Guest event page (web), after answering | `design/screens/light/V2GuestWebEvent.dc.html` | A web page, not an app screen. Built once, for Sprints 17 and 18. |
| Guest RSVP page, on a computer | `design/screens/light/V2GuestWebRsvpWide.dc.html` | A web page, not an app screen. Built once, for Sprints 17 and 18. |
| Guest event page, on a computer | `design/screens/light/V2GuestWebEventWide.dc.html` | A web page, not an app screen. Built once, for Sprints 17 and 18. |
| One-off, removing a guest | `design/screens/light/V2GuestRemove.dc.html` |  |
| Event detail · Going, asked about Secret Santa | `design/screens/light/MvpSantaEventAsk.dc.html` | Changes a version 1 screen: tapping Going on a Secret Santa event asks this inside the RSVP card (Caleb, Dec 7). Dark: `design/screens/dark/DarkSantaEventAsk.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 28 · Make it a round | `design/motion/MotionRound.dc.html` |  |
| Motion 35 · The Secret Santa question | `design/motion/MotionSantaAsk.dc.html` | Approved Dec 7. It goes with "Event detail · Going, asked about Secret Santa". |
| Motion 36 · I’m in | `design/motion/MotionSantaIn.dc.html` | Approved Dec 7. The question folds away and the Secret Santa card comes back saying You’re in. |
| Motion 37 · Not this year | `design/motion/MotionSantaNo.dc.html` | Approved Dec 7. The question folds away and the Secret Santa card comes back as it was. |

## Sprint 18 · The website: make an event from roundsapp.net

| Screen | Board | Note |
| --- | --- | --- |
| Website · Home | `design/screens/light/SiteHome.dc.html` | A capture of the Rounds Website preview. The preview is the source. |
| Website · Create an event | `design/screens/light/SiteCreate.dc.html` | A capture of the Rounds Website preview. The preview is the source. |
| Website · Host’s page | `design/screens/light/SiteHost.dc.html` | A capture of the Rounds Website preview. The preview is the source. |
| Website · Guest invite | `design/screens/light/SiteInvite.dc.html` | A capture of the Rounds Website preview. The preview is the source. |
| Website · Guest invite, answered | `design/screens/light/SiteInviteAnswered.dc.html` | A capture of the Rounds Website preview. The preview is the source. |
| Website · Your events | `design/screens/light/SiteYourEvents.dc.html` | A capture of the Rounds Website preview. The preview is the source. |
| Website · Home, phone | `design/screens/light/SiteHomePhone.dc.html` | A capture of the Rounds Website preview. The preview is the source. |
| Website · Create an event, phone | `design/screens/light/SiteCreatePhone.dc.html` | A capture of the Rounds Website preview. The preview is the source. |
| Website · Host’s page, phone | `design/screens/light/SiteHostPhone.dc.html` | A capture of the Rounds Website preview. The preview is the source. |
| Website · Guest invite, phone | `design/screens/light/SiteInvitePhone.dc.html` | A capture of the Rounds Website preview. The preview is the source. |
| Website · Guest invite, answered, phone | `design/screens/light/SiteInviteAnsweredPhone.dc.html` | A capture of the Rounds Website preview. The preview is the source. |

## Sprint 19 · Traditions

| Screen | Board | Note |
| --- | --- | --- |
| Past event, with Make it a tradition | `design/screens/light/V2TraditionPast.dc.html` |  |
| Make it a tradition | `design/screens/light/V2TraditionSheet.dc.html` |  |
| Tradition page | `design/screens/light/V2Tradition.dc.html` |  |
| Events tab, Traditions | `design/screens/light/V2TraditionsTab.dc.html` |  |
| Home, a tradition is due | `design/screens/light/V2TraditionDue.dc.html` |  |
| This year’s draft | `design/screens/light/V2TraditionDraft.dc.html` |  |
| Secret Santa, no repeats | `design/screens/light/V2SantaNoRepeats.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 29 · Make it a tradition | `design/motion/MotionTradition.dc.html` |  |

## Sprint 20 · Rotation and fairness

| Screen | Board | Note |
| --- | --- | --- |
| Home, whose round is it | `design/screens/light/V2RoundHome.dc.html` |  |
| This round’s draft | `design/screens/light/V2RoundCreate.dc.html` |  |
| Hosts take turns, as the owner | `design/screens/light/V2RotationSetup.dc.html` |  |
| The repeating event, as the owner | `design/screens/light/V2RotationHistory.dc.html` |  |
| Home, your round to host | `design/screens/light/V2RoundYours.dc.html` |  |
| The repeating event, as anyone else | `design/screens/light/V2RotationHistoryMember.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 30 · The round passes | `design/motion/MotionPass.dc.html` |  |

## Sprint 21 · Money in the event

| Screen | Board | Note |
| --- | --- | --- |
| New event, cost per person | `design/screens/light/V2CostCreate.dc.html` |  |
| Event page, the cost before you answer | `design/screens/light/V2CostEvent.dc.html` |  |
| Home, the host is offered a split | `design/screens/light/V2CostOffer.dc.html` |  |
| Split it after | `design/screens/light/V2CostSplit.dc.html` |  |
| Pay from the event | `design/screens/light/V2CostPay.dc.html` |  |
| A guest’s share, on the web | `design/screens/light/V2CostGuestWeb.dc.html` | A web page, not an app screen. |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 31 · Splitting the cost | `design/motion/MotionSplit.dc.html` |  |

## Sprint 22 · Nudges

| Screen | Board | Note |
| --- | --- | --- |
| Event page, as the host | `design/screens/light/V2NudgeEvent.dc.html` |  |
| Who hasn’t | `design/screens/light/V2NudgeWho.dc.html` |  |
| Who hasn’t, nudged today | `design/screens/light/V2NudgeSent.dc.html` |  |
| Automatic nudges, turned on | `design/screens/light/V2NudgeAuto.dc.html` |  |
| What a nudge says | `design/screens/light/V2NudgePush.dc.html` |  |
| Group Settings, nudges turned down | `design/screens/light/V2NudgeDown.dc.html` |  |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 32 · Nudge all | `design/motion/MotionNudge.dc.html` |  |

## Sprint 23 · Birthday autopilot

| Motion | Board | Note |
| --- | --- | --- |
| Motion 27 · The birthday card opens | `design/motion/V2BdayCardMotion.dc.html` | Replaced by Motion 49 (Caleb, Dec 16). Not built. |

## Sprint 24 · Supporting tools: carpools and circles

| Screen | Board | Note |
| --- | --- | --- |
| Event page, with rides | `design/screens/light/V2RideEvent.dc.html` |  |
| Rides | `design/screens/light/V2Rides.dc.html` |  |
| Offer a ride | `design/screens/light/V2RideOffer.dc.html` |  |
| Crew tab, with circles | `design/screens/light/V2CircleCrew.dc.html` |  |
| A circle | `design/screens/light/V2Circle.dc.html` |  |
| New circle | `design/screens/light/V2CircleNew.dc.html` |  |
| Who’s it for, with circles | `design/screens/light/V2CircleWho.dc.html` |  |
| New event, for a circle | `design/screens/light/V2CircleCreate.dc.html` |  |

## Chat piece 1 · Reactions and replies

Chat ships as one feature in pieces, not numbered sprints (Caleb, Dec 12). Each piece ships with its light and dark boards together.

| Screen | Board | Note |
| --- | --- | --- |
| Hold a friend’s message | `design/screens/light/V2ChatHold.dc.html` | Dark: `design/screens/dark/DarkV2ChatHold.dc.html` |
| Hold your own message | `design/screens/light/V2ChatHoldOwn.dc.html` | Dark: `design/screens/dark/DarkV2ChatHoldOwn.dc.html` |
| Reactions on messages | `design/screens/light/V2ChatReactions.dc.html` | Dark: `design/screens/dark/DarkV2ChatReactions.dc.html` |
| Who reacted | `design/screens/light/V2ChatWhoReacted.dc.html` | Dark: `design/screens/dark/DarkV2ChatWhoReacted.dc.html` |
| Replying to a message | `design/screens/light/V2ChatReplying.dc.html` | Dark: `design/screens/dark/DarkV2ChatReplying.dc.html` |
| Replies in the chat | `design/screens/light/V2ChatReply.dc.html` | Dark: `design/screens/dark/DarkV2ChatReply.dc.html` |
| Reply to a message that’s gone | `design/screens/light/V2ChatReplyGone.dc.html` | Dark: `design/screens/dark/DarkV2ChatReplyGone.dc.html` |
| Mention someone | `design/screens/light/V2ChatMention.dc.html` | Dark: `design/screens/dark/DarkV2ChatMention.dc.html` |
| New messages below | `design/screens/light/V2ChatNewBelow.dc.html` | Dark: `design/screens/dark/DarkV2ChatNewBelow.dc.html` |
| Rounds reactions | `design/screens/light/V2ReactionPack.dc.html` | The six reactions’ art, not a screen. The same in light and dark. Sizes: 30 in the hold row, 24 in Who reacted, 16 on badges. |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 38 · Hold a message (chat) | `design/motion/MotionChatHold.dc.html` | Approved Dec 12. The message lifts, the chat dims, the reaction row pops out and the menu rises under it. |
| Motion 39 · React (chat) | `design/motion/MotionChatReact.dc.html` | Approved Dec 12. A reaction pops onto the bubble, yours turns lavender, and the count rolls. Double tap is thumbs up. |
| Motion 40 · Swipe to reply (chat) | `design/motion/MotionChatSwipe.dc.html` | Approved Dec 12. The message follows your finger, the reply arrow pops in past the line, and the reply bar grows over the box. |
| Motion 41 · Jump to the original (chat) | `design/motion/MotionChatJump.dc.html` | Approved Dec 12. The chat glides to the original, which glows lavender, then a pill takes you back. |

## Chat piece 2 · Crew chat, headcount and polls

Pieces 2 and 3 of the deep dive, with chat polls, planned and built together (Caleb, Dec 13).

| Screen | Board | Note |
| --- | --- | --- |
| Crew tab with the crew chat | `design/screens/light/V2CrewChatCard.dc.html` | Dark: `design/screens/dark/DarkV2CrewChatCard.dc.html` |
| Crew chat | `design/screens/light/V2CrewChat.dc.html` | Dark: `design/screens/dark/DarkV2CrewChat.dc.html` |
| Crew chat, nothing yet | `design/screens/light/V2CrewChatEmpty.dc.html` | Dark: `design/screens/dark/DarkV2CrewChatEmpty.dc.html` |
| Notifications, crew chat | `design/screens/light/V2CrewChatBell.dc.html` | Dark: `design/screens/dark/DarkV2CrewChatBell.dc.html` |
| Ask who’s free | `design/screens/light/V2HeadcountAsk.dc.html` | Dark: `design/screens/dark/DarkV2HeadcountAsk.dc.html` |
| Headcount in the crew chat | `design/screens/light/V2HeadcountCard.dc.html` | Dark: `design/screens/dark/DarkV2HeadcountCard.dc.html` |
| Headcount, ready to make an event | `design/screens/light/V2HeadcountHost.dc.html` | Dark: `design/screens/dark/DarkV2HeadcountHost.dc.html` |
| New event from a headcount | `design/screens/light/V2CreateFromHeadcount.dc.html` | Dark: `design/screens/dark/DarkV2CreateFromHeadcount.dc.html` |
| Headcount became an event | `design/screens/light/V2HeadcountDone.dc.html` | Dark: `design/screens/dark/DarkV2HeadcountDone.dc.html` |
| Add to the chat | `design/screens/light/V2ChatAddMenu.dc.html` | Dark: `design/screens/dark/DarkV2ChatAddMenu.dc.html` |
| New poll | `design/screens/light/V2PollAsk.dc.html` | Dark: `design/screens/dark/DarkV2PollAsk.dc.html` |
| Poll in the chat | `design/screens/light/V2PollCard.dc.html` | Dark: `design/screens/dark/DarkV2PollCard.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 42 · The headcount fills (chat) | `design/motion/MotionHeadcountFill.dc.html` | Approved Dec 12. Asking: the card unfolds out of the message box. Answering live: the bar grows, a face drops into its row and the count rolls. Polls use it too. |
| Motion 43 · Headcount becomes the event (chat) | `design/motion/MotionHeadcountEvent.dc.html` | Approved Dec 12. The In row folds into Going, the card turns into an event card with its date tile, and a toast lands. Built on Motion 22. |

## Chat piece 4 · Messages that do things

Hold a message and turn it into part of the plan: a bring list item, a cost split, an event or a date poll, from the usual form filled in from the message. What was made lands as a grey line under it. Drawn and approved with their dark twins on Dec 14 (Caleb).

| Screen | Board | Note |
| --- | --- | --- |
| Hold a message, with plan actions | `design/screens/light/V2ChatHoldPlan.dc.html` | Dark: `design/screens/dark/DarkV2ChatHoldPlan.dc.html` |
| Add to bring list, filled from a message | `design/screens/light/V2BringFromChat.dc.html` | Dark: `design/screens/dark/DarkV2BringFromChat.dc.html` |
| Split the cost, filled from a message | `design/screens/light/V2ExpenseFromChat.dc.html` | Dark: `design/screens/dark/DarkV2ExpenseFromChat.dc.html` |
| New event, filled from a message | `design/screens/light/V2CreateFromChat.dc.html` | Dark: `design/screens/dark/DarkV2CreateFromChat.dc.html` |
| Find a date, filled from a message | `design/screens/light/V2PollFromChat.dc.html` | Dark: `design/screens/dark/DarkV2PollFromChat.dc.html` |
| What was made, as grey lines | `design/screens/light/V2ChatMadeLines.dc.html` | Dark: `design/screens/dark/DarkV2ChatMadeLines.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 45 · A plan lands in the chat (chat) | `design/motion/MotionChatPlanLands.dc.html` | Approved Dec 14. The form slides away, the grey line unfolds under the message it came from, and the message glows once (Motion 41’s glow). A grey line only, no card (Caleb, Dec 14). |

## Chat piece 5 · Live cards

An event or a date poll made in the chat shows as a live card where its grey line was. Cards only for things to answer: bring list items and costs stay grey lines (Caleb, Dec 14). No new motion: it reuses Motions 5, 14, 21, 42 and 45.

| Screen | Board | Note |
| --- | --- | --- |
| RSVP card | `design/screens/light/V2ChatCardRsvp.dc.html` | Dark: `design/screens/dark/DarkV2ChatCardRsvp.dc.html` |
| Date poll card | `design/screens/light/V2ChatCardPoll.dc.html` | Dark: `design/screens/dark/DarkV2ChatCardPoll.dc.html` |
| A card whose plan is gone | `design/screens/light/V2ChatCardGone.dc.html` | Dark: `design/screens/dark/DarkV2ChatCardGone.dc.html` |
| A card on an older version | `design/screens/light/V2ChatCardOld.dc.html` | Dark: `design/screens/dark/DarkV2ChatCardOld.dc.html` |

## Chat piece 6 · Suggestions

The last piece of the Chat feature. Pieces 4 to 6 are built side by side (Caleb, Dec 14).

| Screen | Board | Note |
| --- | --- | --- |
| A suggestion under your message | `design/screens/light/V2ChatSuggest.dc.html` | Dark: `design/screens/dark/DarkV2ChatSuggest.dc.html` |
| More than one suggestion | `design/screens/light/V2ChatSuggestMore.dc.html` | Dark: `design/screens/dark/DarkV2ChatSuggestMore.dc.html` |
| A card with people waiting | `design/screens/light/V2ChatCardWaiting.dc.html` | Dark: `design/screens/dark/DarkV2ChatCardWaiting.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 44 · A suggestion appears (chat) | `design/motion/MotionChatSuggest.dc.html` | Approved Dec 14. Once your message settles, a chip rises under it, for you alone, opening its row as it rises. Not now fades it; a tap opens the filled form (Motion 10). |

## Chat piece 7 · Smoother chat moments

Cards and grey lines in a chat stop jumping. No new screens: the cards keep their piece 5 boards, and the bring list and cost pages keep theirs (Caleb, Dec 19).

| Motion | Board | Note |
| --- | --- | --- |
| Motion 51 · A card settles into the chat (chat) | `design/motion/MotionChatCardSettles.dc.html` | Approved Dec 19. No grey line first: a card is simply there when you open or scroll the chat, or its skeleton at the card’s full size. A new one opens its own room under the message and rises into it (Motion 21). |
| Motion 52 · A grey line opens its page over the chat (chat) | `design/motion/MotionChatLineOpens.dc.html` | Approved Dec 19. The underlined bring item or cost slides its page in over the event chat (Motion 10), what you tapped glows once (Motion 41’s glow), and Back returns to the chat. |

## What’s new piece 1 · The preview

After every store update, Rounds shows a short deck of drawn cards once, over a blurred Home. A window floating over the app, not a sheet (Caleb, Dec 16), with the windows before and after peeking in. Every window is as tall as the release’s tallest card. The window is a design-system component: `design/system/components/Window/README.md`. The three options on the canvas’s “Window options” page are a record of the choice and are not copied.

| Screen | Board | Note |
| --- | --- | --- |
| The deck, first card | `design/screens/light/V2WhatsNew.dc.html` | Dark: `design/screens/dark/DarkV2WhatsNew.dc.html` |
| A card, with both neighbours peeking | `design/screens/light/V2WhatsNewCard.dc.html` | Dark: `design/screens/dark/DarkV2WhatsNewCard.dc.html` |
| Also new, the last card, with Done | `design/screens/light/V2WhatsNewAlso.dc.html` | Dark: `design/screens/dark/DarkV2WhatsNewAlso.dc.html` |
| A release with one card (no peeks, no dots) | `design/screens/light/V2WhatsNewOne.dc.html` | Dark: `design/screens/dark/DarkV2WhatsNewOne.dc.html` |
| Largest text size (no peeks, the window fills, the card scrolls) | `design/screens/light/V2WhatsNewLarge.dc.html` | Dark: `design/screens/dark/DarkV2WhatsNewLarge.dc.html` |
| Settings, the What’s new row | `design/screens/light/V2SettingsWhatsNew.dc.html` | Dark: `design/screens/dark/DarkV2SettingsWhatsNew.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 46 · What’s new, card to card | `design/motion/MotionWhatsNew.dc.html` | Approved Dec 16. A beat after Home’s arrival (Motion 25), Home blurs and frosts over, the heading fades in and the deck rises. Next slides the deck one window as the next grows from 94%; closing drops it and clears the blur. Reduce Motion fades only. |

## Tour piece 1 · A first look around

Someone who has just started or joined their first group is offered a short tour, once. The offer is the What’s new window alone, with a second, plain Not now button (`design/system/components/Window/README.md`). Each stop dims the real screen, leaves one real control clear with a coral ring, and points a tip at it: the `Tip` component, `design/system/components/Tip/README.md`. Nine stops at most (Caleb, Dec 16). The boards show a joiner’s full tour; a starter alone sees six of the nine. The Circles stop follows `dev`’s circle tiles where the board’s differ (Caleb, Dec 16).

| Screen | Board | Note |
| --- | --- | --- |
| The offer, over a starter’s blurred Home | `design/screens/light/V2TourOffer.dc.html` | Dark: `design/screens/dark/DarkV2TourOffer.dc.html` |
| Stop 1, the group selector (top bar, tip below) | `design/screens/light/V2TourStopGroups.dc.html` | Dark: `design/screens/dark/DarkV2TourStopGroups.dc.html` |
| Stop 2, the bell (top bar, tip below) | `design/screens/light/V2TourStopBell.dc.html` | Dark: `design/screens/dark/DarkV2TourStopBell.dc.html` |
| Stop 3, New event (top bar, tip below) | `design/screens/light/V2TourStop.dc.html` | Dark: `design/screens/dark/DarkV2TourStop.dc.html` |
| Stop 4, Reply on Coming up (low on the screen, tip above) | `design/screens/light/V2TourStopLow.dc.html` | Dark: `design/screens/dark/DarkV2TourStopLow.dc.html` |
| Stop 5, the Events tab (tab bar) | `design/screens/light/V2TourStopEvents.dc.html` | Dark: `design/screens/dark/DarkV2TourStopEvents.dc.html` |
| Stop 6, the Crew tab (tab bar) | `design/screens/light/V2TourStopTab.dc.html` | Dark: `design/screens/dark/DarkV2TourStopTab.dc.html` |
| Stop 7, Crew chat, on the Crew tab | `design/screens/light/V2TourStopCrewChat.dc.html` | Dark: `design/screens/dark/DarkV2TourStopCrewChat.dc.html` |
| Stop 8, Circles, on the Crew tab (tip above) | `design/screens/light/V2TourStopCircles.dc.html` | Dark: `design/screens/dark/DarkV2TourStopCircles.dc.html` |
| Stop 9, the Money tab, the last stop with Done | `design/screens/light/V2TourStopLast.dc.html` | Dark: `design/screens/dark/DarkV2TourStopLast.dc.html` |
| Largest text size on a small phone (375 × 667), stop 3 | `design/screens/light/V2TourLarge.dc.html` | Dark: `design/screens/dark/DarkV2TourLarge.dc.html` |
| Settings, the Take the tour row under What’s new | `design/screens/light/V2SettingsTour.dc.html` | Dark: `design/screens/dark/DarkV2SettingsTour.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 47 · The tour’s offer | `design/motion/MotionTourOffer.dc.html` | Approved Dec 16. After setup, once the “You’re in” toast has gone and a beat has passed, Home blurs and frosts over and the window rises; at a cold start it is already there as the launch lifts, nothing rising. Show me drops the window as the dim comes in, then the first ring pops in and the tip rises. Not now, the X, a tap on the blur or a swipe down drop it. Reduce Motion fades only. |
| Motion 48 · Stop to stop | `design/motion/MotionTourStops.dc.html` | Approved Dec 16. On one screen the spot glides to the next control as the tip fades out and rises back in beside it. To another tab the spot and tip fade, the tab crossfades (Motion 9), the control scrolls into view, then the spot pops in and the tip rises. Done or Skip fade everything out. Reduce Motion crossfades each stop in place. |

## Birthday piece 1 · The card

Two weeks before a friend’s birthday, Rounds opens a secret birthday plan for everyone in the group but them, and friends sign one group card. On the day the birthday person gets the card: an envelope over Home (What’s new’s window) that opens into the plum card with every note, a card that waits on Home all day, and a home for their cards on their profile. Approved by Caleb on Dec 16, 2026, with Motion 49 in place of Motion 27. The five Dec 6 boards this piece builds moved here from Sprint 23; the wishlist and the gift chip-in stay there for `bday-2` and `bday-3`.

| Screen | Board | Note |
| --- | --- | --- |
| Crew tab, a birthday plan open | `design/screens/light/V2BdayCrew.dc.html` | Dark: `design/screens/dark/DarkV2BdayCrew.dc.html` |
| A friend’s profile, a birthday plan open | `design/screens/light/V2BdayMember.dc.html` | Dark: `design/screens/dark/DarkV2BdayMember.dc.html` |
| Home, a birthday two weeks out (Dec 6) | `design/screens/light/V2BdayHome.dc.html` | Dark: `design/screens/dark/DarkV2BdayHome.dc.html` |
| The pushes: heads-up, and the card push (Dec 6) | `design/screens/light/V2BdayPush.dc.html` | Dark: `design/screens/dark/DarkV2BdayPush.dc.html` |
| Birthday plan (Dec 6) | `design/screens/light/V2BdayPlan.dc.html` | `bday-1` builds the Group card row only; the wishlist and chip-in rows are `bday-2` and `bday-3`. Dark: `design/screens/dark/DarkV2BdayPlan.dc.html` |
| Sign the group card (Dec 6) | `design/screens/light/V2BdayCard.dc.html` | Uses the tilt and confetti-turn angles and the display text style, in `design/tokens.json` since `bday-1` (Dec 18). Dark: `design/screens/dark/DarkV2BdayCard.dc.html` |
| Sign the group card, signed | `design/screens/light/V2BdayCardSigned.dc.html` | Dark: `design/screens/dark/DarkV2BdayCardSigned.dc.html` |
| Home, the day before, not signed | `design/screens/light/V2BdayHomeLast.dc.html` | Dark: `design/screens/dark/DarkV2BdayHomeLast.dc.html` |
| More pushes: last call, friends on the day, an older Rounds | `design/screens/light/V2BdayPushMore.dc.html` | Dark: `design/screens/dark/DarkV2BdayPushMore.dc.html` |
| Your birthday, the card arrives | `design/screens/light/V2BdayEnvelope.dc.html` | Dark: `design/screens/dark/DarkV2BdayEnvelope.dc.html` |
| Home on your birthday | `design/screens/light/V2BdayHomeDay.dc.html` | Dark: `design/screens/dark/DarkV2BdayHomeDay.dc.html` |
| The card, opened on the day (Dec 6) | `design/screens/light/V2BdayCardOpen.dc.html` | Uses the tilt and confetti-turn angles and the display text style, in `design/tokens.json` since `bday-1` (Dec 18). Dark: `design/screens/dark/DarkV2BdayCardOpen.dc.html` |
| The card, at the end | `design/screens/light/V2BdayCardThanks.dc.html` | Dark: `design/screens/dark/DarkV2BdayCardThanks.dc.html` |
| Crew chat on your birthday | `design/screens/light/V2BdayCrewChatDay.dc.html` | Dark: `design/screens/dark/DarkV2BdayCrewChatDay.dc.html` |
| Home on a friend’s birthday | `design/screens/light/V2BdayHomeToday.dc.html` | Dark: `design/screens/dark/DarkV2BdayHomeToday.dc.html` |
| Your profile, the Birthday cards section | `design/screens/light/V2BdayYouCards.dc.html` | `bday-1` builds the Birthday cards section only; Your wishlist is `bday-2`. Dark: `design/screens/dark/DarkV2BdayYouCards.dc.html` |
| Birthday plan, after the day | `design/screens/light/V2BdayPlanAfter.dc.html` | `bday-1` builds the Group card row only. Dark: `design/screens/dark/DarkV2BdayPlanAfter.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 34 · Signing the card | `design/motion/MotionSign.dc.html` | Uses the tilt and confetti-turn angles and the display text style, in `design/tokens.json` since `bday-1` (Dec 18). |
| Motion 49 · The card arrives and opens | `design/motion/MotionCardArrives.dc.html` | Approved Dec 16; replaces Motion 27 as the one card motion. On the first landing on Home that day it comes by itself: Home blurs, the envelope rises in the window and opens into the plum card. From Home’s card or a card on your profile a tap starts it at the window. It ends with the plum card, the greeting and confetti, the sheet, and the notes landing. Reduce Motion gets the fast crossfade. Uses the tilt and confetti-turn angles and the display text style, in `design/tokens.json` since `bday-1` (Dec 18). |

## Birthday piece 2 · The wishlist

Everyone can keep a short wishlist of links on their own profile. During a friend’s birthday plan, friends open it from the plan and claim one so nobody doubles up; a claimed wish reads Taken to friends, with no name on it, and never changes for its owner. Approved by Caleb on Dec 17, 2026, with the `bday-2` plan. The two Dec 6 boards moved here from Sprint 23; the plan’s Wishlist row is drawn on `V2BdayPlan` and `V2BdayPlanAfter`, under “Birthday piece 1 · The card”, and the Your wishlist section on `V2BdayYouCards` there too.

| Screen | Board | Note |
| --- | --- | --- |
| Your profile, with a wishlist (Dec 6) | `design/screens/light/V2BdayWishMine.dc.html` | Dark: `design/screens/dark/DarkV2BdayWishMine.dc.html` |
| A friend’s wishlist (Dec 6) | `design/screens/light/V2BdayWish.dc.html` | `bday-2` leaves out “The group’s chip-in” on a wish: that is `bday-3`. Dark: `design/screens/dark/DarkV2BdayWish.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 20 · Claim an item | `design/motion/MotionClaim.dc.html` | Built in Sprint 12 for the bring list; `bday-2` plays it when a friend claims a wish. |

## Birthday piece 3 · The gift chip-in

During a birthday plan one friend starts a chip-in for one gift with a target. Friends choose their own amount, pay the organiser through the organiser’s pay links and mark it paid; everyone in the plan sees who’s in and what’s left. Rounds never moves the money, and the birthday person never sees it. Approved by Caleb on Dec 17, 2026. The three Dec 6 chip-in boards and Motion 33 moved here from Sprint 23; Motion 6 was built in Sprint 10 and is listed here too, since Mark as paid plays it. The plan’s Gift chip-in row is on `V2BdayPlan` and `V2BdayPlanAfter` (Birthday piece 1), and a wish that is the chip-in’s gift on `V2BdayWish`.

| Screen | Board | Note |
| --- | --- | --- |
| Start a chip-in (Dec 6) | `design/screens/light/V2BdayChipInNew.dc.html` | Dark: `design/screens/dark/DarkV2BdayChipInNew.dc.html` |
| Gift chip-in (Dec 6) | `design/screens/light/V2BdayChipIn.dc.html` | Dark: `design/screens/dark/DarkV2BdayChipIn.dc.html` |
| Chip in (Dec 6) | `design/screens/light/V2BdayChipInPay.dc.html` | Dark: `design/screens/dark/DarkV2BdayChipInPay.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 6 · Mark as paid → All square | `design/motion/MotionPaid.dc.html` |  |
| Motion 33 · The chip-in fills | `design/motion/MotionChip.dc.html` |  |

## Rounds+ piece 1 · The pass

One person buys Rounds+ for a group, yearly or monthly, and everyone in it has it. A free group sees one plain row in Group settings, only the word Rounds+, which opens the Buy screen: the one place that says what Rounds+ gives. Once bought, the row opens the pass: who it is on, when it renews, and the way to Apple’s own page. Android sells nothing in 2.0. Boards approved by Caleb on Dec 27, 2026, 4:34 PM Central; the plan is `docs/sprints/plus-plan.md`. Each row names the part that builds it. The boards’ sample pictures stay on the canvas: the boards name them as `./photo-<name>.jpg`.

| Screen | Board | Note |
| --- | --- | --- |
| The Buy screen | `design/screens/light/V2PlusBuy.dc.html` | Dark: `design/screens/dark/DarkV2PlusBuy.dc.html`. Part B. Yearly is picked when it opens. |
| Monthly picked | `design/screens/light/V2PlusBuyMonthly.dc.html` | Dark: `design/screens/dark/DarkV2PlusBuyMonthly.dc.html`. Part B. |
| Apple’s own payment sheet | `design/screens/light/V2PlusBuyApple.dc.html` | Dark: `design/screens/dark/DarkV2PlusBuyApple.dc.html`. Apple’s own sheet: drawn to show the step, nothing to build, no golden. |
| Paid, and turning it on | `design/screens/light/V2PlusBuying.dc.html` | Dark: `design/screens/dark/DarkV2PlusBuying.dc.html`. Part B. |
| The thank-you | `design/screens/light/V2PlusThanks.dc.html` | Dark: `design/screens/dark/DarkV2PlusThanks.dc.html`. Part B. |
| Apple couldn’t take it | `design/screens/light/V2PlusBuyFailed.dc.html` | Dark: `design/screens/dark/DarkV2PlusBuyFailed.dc.html`. Part B. |
| Paid, and it’s taking a while | `design/screens/light/V2PlusBuySlow.dc.html` | Dark: `design/screens/dark/DarkV2PlusBuySlow.dc.html`. Part B. |
| A kid buys, and a parent has to say yes | `design/screens/light/V2PlusBuyPending.dc.html` | Dark: `design/screens/dark/DarkV2PlusBuyPending.dc.html`. Part B. Apple’s Ask to Buy. |
| Someone else just bought it | `design/screens/light/V2PlusTaken.dc.html` | Dark: `design/screens/dark/DarkV2PlusTaken.dc.html`. Part B. |
| Restore, and nothing to bring back | `design/screens/light/V2PlusRestoreNone.dc.html` | Dark: `design/screens/dark/DarkV2PlusRestoreNone.dc.html`. Part B. |
| Group settings without Rounds+, one plain row | `design/screens/light/V2PlusManageFree.dc.html` | Dark: `design/screens/dark/DarkV2PlusManageFree.dc.html`. Part C. |
| Group settings, bought, and it’s on you | `design/screens/light/V2PlusManageOn.dc.html` | Dark: `design/screens/dark/DarkV2PlusManageOn.dc.html`. Part C. |
| Group settings, bought, as anyone else sees it | `design/screens/light/V2PlusManageMember.dc.html` | Dark: `design/screens/dark/DarkV2PlusManageMember.dc.html`. Part C. |
| Group settings, ended | `design/screens/light/V2PlusManageLapsed.dc.html` | Dark: `design/screens/dark/DarkV2PlusManageLapsed.dc.html`. Part C. |
| Getting it back | `design/screens/light/V2PlusBuyAgain.dc.html` | Dark: `design/screens/dark/DarkV2PlusBuyAgain.dc.html`. Part B. |
| Restore, and it’s back | `design/screens/light/V2PlusRestored.dc.html` | Dark: `design/screens/dark/DarkV2PlusRestored.dc.html`. Part B. |
| The pass, when it’s on you | `design/screens/light/V2PlusPass.dc.html` | Dark: `design/screens/dark/DarkV2PlusPass.dc.html`. Part C. |
| The pass, as anyone else sees it | `design/screens/light/V2PlusPassMember.dc.html` | Dark: `design/screens/dark/DarkV2PlusPassMember.dc.html`. Part C. |
| Apple couldn’t charge you | `design/screens/light/V2PlusPassGrace.dc.html` | Dark: `design/screens/dark/DarkV2PlusPassGrace.dc.html`. Part C. The buyer only. |
| Renewal is off | `design/screens/light/V2PlusPassEnding.dc.html` | Dark: `design/screens/dark/DarkV2PlusPassEnding.dc.html`. Part C. |
| The buyer has left | `design/screens/light/V2PlusPassLeft.dc.html` | Dark: `design/screens/dark/DarkV2PlusPassLeft.dc.html`. Part C. |
| Leaving a group you pay for | `design/screens/light/V2PlusLeave.dc.html` | Dark: `design/screens/dark/DarkV2PlusLeave.dc.html`. Part D. |
| Deleting a group you pay for | `design/screens/light/V2PlusDelete.dc.html` | Dark: `design/screens/dark/DarkV2PlusDelete.dc.html`. Part D. |
| Deleting your account while you pay | `design/screens/light/V2PlusDeleteAccount.dc.html` | Dark: `design/screens/dark/DarkV2PlusDeleteAccount.dc.html`. Part D. |
| The same plain row, on Android | `design/screens/light/V2PlusDroidManageFree.dc.html` | Dark: `design/screens/dark/DarkV2PlusDroidManageFree.dc.html`. Part C. |
| What it is, with nothing to buy, on Android | `design/screens/light/V2PlusDroidBuy.dc.html` | Dark: `design/screens/dark/DarkV2PlusDroidBuy.dc.html`. Part B. |
| On, seen from Android | `design/screens/light/V2PlusDroidPass.dc.html` | Dark: `design/screens/dark/DarkV2PlusDroidPass.dc.html`. Part C. |
| The Buy screen, small phone, largest text | `design/screens/light/V2PlusBuyLarge.dc.html` | Dark: `design/screens/dark/DarkV2PlusBuyLarge.dc.html`. Part B. |
| The same, scrolled down | `design/screens/light/V2PlusBuyLargeEnd.dc.html` | Dark: `design/screens/dark/DarkV2PlusBuyLargeEnd.dc.html`. Part B. |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 66 · Opening Rounds+ | `design/motion/MotionPlusBuy.dc.html` | Approved Dec 27. The Rounds+ row in Group settings, or Renew, opens the Buy screen from the bottom, and the three photos fan out as it lands. Tap a plan and the ring, check and button change together. Pulling down closes it, following the finger as in Motion 53. Reduce Motion: it fades in with the photos already fanned. |
| Motion 67 · Buying it, to thank you | `design/motion/MotionPlusThanks.dc.html` | Approved Dec 27. The button works while Rounds+ turns on, then the plum grows, everyone’s faces pop in and the confetti lands, with one light tap on the phone as the faces start. Still nothing after ten seconds: it says you’ve paid and it’s on its way. Reduce Motion: one fade, confetti already down. |
| Motion 68 · Rounds+ turns on | `design/motion/MotionPlusOn.dc.html` | Approved Dec 27. Back in Group settings, once the thank-you is all the way down, the row says On and the new rows open. Reduce Motion: the changes fade, nothing slides. |

## Rounds+ piece 2 · The small extras

Members of a group with Rounds+ can pick the app’s icon on their own iPhone from five: Coral, Mono, Party, Daylight and Midnight (Caleb’s five, Dec 25, 2026; the icons that match a theme come in a later release). Everyone keeps today’s icon, called Standard. The picker is in Settings under Appearance, and its row shows only once one of the person’s groups has Rounds+ (Caleb, Dec 27, 2026). Android keeps its icon in 2.0. Boards approved by Caleb on Dec 25, 2026. The icons’ art is in `design/system/assets/AppIcons/`: each of the five as it looks by default, dark, and in gray for the iPhone’s tinted and clear styles. These icons are the one exception to the logo rule against recolouring the mark. The owner of a Rounds+ group also picks how its nudges are worded, from three voices: Standard, Playful and Dry. Those boards and words were approved by Caleb on Dec 27, 2026, 4:34 PM Central.

| Screen | Board | Note |
| --- | --- | --- |
| Settings, the App icon row under Appearance | `design/screens/light/V2SettingsAppIcon.dc.html` | Dark: `design/screens/dark/DarkV2SettingsAppIcon.dc.html` |
| Pick an icon, with Rounds+ | `design/screens/light/V2AppIconPick.dc.html` | Dark: `design/screens/dark/DarkV2AppIconPick.dc.html` |
| Tap one, and the phone says it changed | `design/screens/light/V2AppIconChanged.dc.html` | Dark: `design/screens/dark/DarkV2AppIconChanged.dc.html`. The message is the iPhone’s own: not drawn by the app, and no golden. |
| Picked | `design/screens/light/V2AppIconPicked.dc.html` | Dark: `design/screens/dark/DarkV2AppIconPicked.dc.html` |
| The five on a Home Screen | `design/screens/light/V2AppIconHome.dc.html` | Dark: `design/screens/dark/DarkV2AppIconHome.dc.html`. The phone’s own screen, for the icons’ art. Not a screen of the app. |
| The five in every iPhone style | `design/screens/light/V2AppIconStyles.dc.html` | Dark: `design/screens/dark/DarkV2AppIconStyles.dc.html`. Default, dark, tinted and clear, for the icons’ art (`design/system/assets/AppIcons/`). Not a screen of the app. |
| Nudge voice in Group settings, for the owner | `design/screens/light/V2NudgeVoiceRow.dc.html` | Dark: `design/screens/dark/DarkV2NudgeVoiceRow.dc.html`. Part A2. |
| Nudge voice, Standard, as today | `design/screens/light/V2NudgeVoice.dc.html` | Dark: `design/screens/dark/DarkV2NudgeVoice.dc.html`. Part A2. |
| Nudge voice, Playful | `design/screens/light/V2NudgeVoicePlayful.dc.html` | Dark: `design/screens/dark/DarkV2NudgeVoicePlayful.dc.html`. Part A2. |
| Nudge voice, Dry | `design/screens/light/V2NudgeVoiceDry.dc.html` | Dark: `design/screens/dark/DarkV2NudgeVoiceDry.dc.html`. Part A2. |
| Nudge voice, it didn’t save | `design/screens/light/V2NudgeVoiceFailed.dc.html` | Dark: `design/screens/dark/DarkV2NudgeVoiceFailed.dc.html`. Part A2. |
| A nudge on a phone, Playful | `design/screens/light/V2NudgeVoicePushPlayful.dc.html` | Dark: `design/screens/dark/DarkV2NudgeVoicePushPlayful.dc.html`. Part A1. The server’s words: no golden, the push words test holds them. |
| A nudge on a phone, Dry | `design/screens/light/V2NudgeVoicePushDry.dc.html` | Dark: `design/screens/dark/DarkV2NudgeVoicePushDry.dc.html`. Part A1. The server’s words: no golden, the push words test holds them. |
| Every nudge in the three voices | `design/screens/light/V2NudgeVoiceWords.dc.html` | Dark: `design/screens/dark/DarkV2NudgeVoiceWords.dc.html`. Part A1. The words, as approved. The server’s words: no golden, the push words test holds them. |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 63 · Picking an icon | `design/motion/MotionAppIcon.dc.html` | Approved Dec 25. The row darkens under your finger, the new check pops in as the old one fades to a ring, then the iPhone shows its own message. Back in Settings the row wears the new icon. If the iPhone can’t change it, the check goes back and a toast says so. Reduce Motion: the check fades, nothing pops or slides. |
| Motion 69 · Picking a voice | `design/motion/MotionNudgeVoice.dc.html` | Approved Dec 27. The check pops in and the three sample nudges change their words, top to bottom, without changing size. Back in Group settings the row has the new name. If it doesn’t save, the check and the words go back and a toast says so. Reduce Motion: the words change together with one fade. |

## Rounds+ piece 3 · Split the cost of the pass

Whoever bought Rounds+ can share what it cost with the group, the way an event’s cost is shared. Paying back never unlocks anything: everyone has Rounds+ either way. Boards approved by Caleb on Dec 27, 2026, 4:34 PM Central; the plan is `docs/sprints/plus-plan.md`. Each row names the part that builds it.

| Screen | Board | Note |
| --- | --- | --- |
| The offer, on the thank-you | `design/screens/light/V2PlusThanksSplit.dc.html` | Dark: `design/screens/dark/DarkV2PlusThanksSplit.dc.html`. Part B. |
| Even shares, everyone in | `design/screens/light/V2PlusSplit.dc.html` | Dark: `design/screens/dark/DarkV2PlusSplit.dc.html`. Part B. |
| Two people left out | `design/screens/light/V2PlusSplitLeftOut.dc.html` | Dark: `design/screens/dark/DarkV2PlusSplitLeftOut.dc.html`. Part B. |
| Shares you change yourself | `design/screens/light/V2PlusSplitUneven.dc.html` | Dark: `design/screens/dark/DarkV2PlusSplitUneven.dc.html`. Part B. |
| Split, and back on the thank-you | `design/screens/light/V2PlusThanksDone.dc.html` | Dark: `design/screens/dark/DarkV2PlusThanksDone.dc.html`. Part B. |
| The offer, on the pass | `design/screens/light/V2PlusPassSplit.dc.html` | Dark: `design/screens/dark/DarkV2PlusPassSplit.dc.html`. Part B. |
| Split, seen from the pass | `design/screens/light/V2PlusPassShares.dc.html` | Dark: `design/screens/dark/DarkV2PlusPassShares.dc.html`. Part B. |
| Money, for the one who paid | `design/screens/light/V2PlusMoney.dc.html` | Dark: `design/screens/dark/DarkV2PlusMoney.dc.html`. Part M. |
| The cost, for the one who paid | `design/screens/light/V2PlusCost.dc.html` | Dark: `design/screens/dark/DarkV2PlusCost.dc.html`. Part M. |
| Money, for everyone else | `design/screens/light/V2PlusMoneyMember.dc.html` | Dark: `design/screens/dark/DarkV2PlusMoneyMember.dc.html`. Part M. |
| The cost, for everyone else | `design/screens/light/V2PlusCostMember.dc.html` | Dark: `design/screens/dark/DarkV2PlusCostMember.dc.html`. Part M. |
| Paying your share | `design/screens/light/V2PlusSettle.dc.html` | Dark: `design/screens/dark/DarkV2PlusSettle.dc.html`. Part M. |
| Everyone in the split gets one push | `design/screens/light/V2PlusSplitPush.dc.html` | Dark: `design/screens/dark/DarkV2PlusSplitPush.dc.html`. Part N. The server’s words: no golden, the push words test holds them. |
| In the bell | `design/screens/light/V2PlusInbox.dc.html` | Dark: `design/screens/dark/DarkV2PlusInbox.dc.html`. Part M. |
| It renewed: split it again? | `design/screens/light/V2PlusRenewAsk.dc.html` | Dark: `design/screens/dark/DarkV2PlusRenewAsk.dc.html`. Part B. |
| Nobody else in | `design/screens/light/V2PlusSplitOne.dc.html` | Dark: `design/screens/dark/DarkV2PlusSplitOne.dc.html`. Part B. |
| It didn’t go through | `design/screens/light/V2PlusSplitFailed.dc.html` | Dark: `design/screens/dark/DarkV2PlusSplitFailed.dc.html`. Part B. |
| The split, small phone, largest text | `design/screens/light/V2PlusSplitLarge.dc.html` | Dark: `design/screens/dark/DarkV2PlusSplitLarge.dc.html`. Part B. |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 70 · Splitting the pass | `design/motion/MotionPlusSplit.dc.html` | Approved Dec 27. Split it opens from the bottom. Tap a friend and they fade back while everyone’s share changes in place. After Split the screen goes all the way down, and only then does the offer turn into the receipt (Caleb, Dec 27). Reduce Motion: the screen fades, the card swaps with no slide. |
| Motion 71 · Paid back, and renewals | `design/motion/MotionPlusShare.dc.html` | Approved Dec 27. A friend marks their share paid: Paid pops in, the row closes and the totals change, as for any other cost. A year later the renewal card on Home asks once. Reduce Motion: things fade and the list closes up at once. |

## Limits piece 1 · Rounds+ opens the limits

The limits the app has today stay for free groups, and a Rounds+ group gets more: any emoji on a message, 12 choices in a chat poll, 30 wishlist links, 10 days in Find a date, and a crew chat that is kept. A free group is never told what it doesn’t have: no line, lock, card or hint at a limit, and no seventh spot in the hold menu (Caleb, Dec 27, 2026). Only a group whose Rounds+ ended sees the two grey lines in the crew chat. Boards approved by Caleb on Dec 27, 2026; the plan is `docs/sprints/limits-search-plan.md`. Drawn on the Chat, Birthdays and Find a date canvases.

| Screen | Board | Note |
| --- | --- | --- |
| Hold a message · any emoji | `design/screens/light/V2ReactMore.dc.html` | Dark: `design/screens/dark/DarkV2ReactMore.dc.html`. The seventh spot shows only with Rounds+. |
| Hold your own message · any emoji | `design/screens/light/V2ReactMoreOwn.dc.html` | Dark: `design/screens/dark/DarkV2ReactMoreOwn.dc.html` |
| Any emoji · iPhone | `design/screens/light/V2EmojiPick.dc.html` | Dark: `design/screens/dark/DarkV2EmojiPick.dc.html`. The keyboard is the iPhone’s own, drawn close, not exact. |
| Any emoji · Android | `design/screens/light/V2EmojiPickDroid.dc.html` | Dark: `design/screens/dark/DarkV2EmojiPickDroid.dc.html`. The picker is Google’s own (`androidx.emoji2:emoji2-emojipicker`), drawn close, not exact. |
| Only an emoji works here | `design/screens/light/V2EmojiLetters.dc.html` | Dark: `design/screens/dark/DarkV2EmojiLetters.dc.html`. Typing a letter shows the hint and sends nothing. |
| Emoji reactions in the chat | `design/screens/light/V2EmojiReacted.dc.html` | Dark: `design/screens/dark/DarkV2EmojiReacted.dc.html` |
| Hold again · your emoji is in the row | `design/screens/light/V2EmojiYours.dc.html` | Dark: `design/screens/dark/DarkV2EmojiYours.dc.html` |
| Who reacted, with emoji | `design/screens/light/V2EmojiWho.dc.html` | Dark: `design/screens/dark/DarkV2EmojiWho.dc.html` |
| New poll · Rounds+, past 6 | `design/screens/light/V2PollAskEight.dc.html` | Dark: `design/screens/dark/DarkV2PollAskEight.dc.html` |
| New poll · Rounds+, all 12 | `design/screens/light/V2PollAskTwelve.dc.html` | Dark: `design/screens/dark/DarkV2PollAskTwelve.dc.html` |
| New poll · all 12, largest text | `design/screens/light/V2PollAskTwelveLarge.dc.html` | Dark: `design/screens/dark/DarkV2PollAskTwelveLarge.dc.html` |
| A poll with 12 choices | `design/screens/light/V2PollCardTwelve.dc.html` | Dark: `design/screens/dark/DarkV2PollCardTwelve.dc.html` |
| A poll with 12 choices, opened | `design/screens/light/V2PollCardTwelveOpen.dc.html` | Dark: `design/screens/dark/DarkV2PollCardTwelveOpen.dc.html` |
| A poll with 12 choices, largest text | `design/screens/light/V2PollCardTwelveLarge.dc.html` | Dark: `design/screens/dark/DarkV2PollCardTwelveLarge.dc.html` |
| Crew chat · Rounds+ | `design/screens/light/V2CrewChatKept.dc.html` | Dark: `design/screens/dark/DarkV2CrewChatKept.dc.html` |
| Crew chat · Rounds+, nothing yet | `design/screens/light/V2CrewChatKeptEmpty.dc.html` | Dark: `design/screens/dark/DarkV2CrewChatKeptEmpty.dc.html` |
| Crew chat · scrolled to what’s locked | `design/screens/light/V2CrewChatLocked.dc.html` | Dark: `design/screens/dark/DarkV2CrewChatLocked.dc.html`. Only a group whose Rounds+ ended sees the grey line. Tapping it opens the Buy screen. |
| Crew chat · two weeks before they go | `design/screens/light/V2CrewChatClearing.dc.html` | Dark: `design/screens/dark/DarkV2CrewChatClearing.dc.html`. Only a group whose Rounds+ ended sees the grey line, 14 days before the messages go. |
| Your wishlist · Rounds+, 22 links | `design/screens/light/V2WishMany.dc.html` | Dark: `design/screens/dark/DarkV2WishMany.dc.html` |
| Your wishlist · all 22 shown | `design/screens/light/V2WishManyOpen.dc.html` | Dark: `design/screens/dark/DarkV2WishManyOpen.dc.html` |
| Your wishlist · after Rounds+ ends | `design/screens/light/V2WishLapsed.dc.html` | Dark: `design/screens/dark/DarkV2WishLapsed.dc.html`. After Rounds+ ends every link is kept. Add comes back under 10. Nothing says why. |
| Find a date · free group, all 5 days, as today | `design/screens/light/V2DaysFull.dc.html` | Dark: `design/screens/dark/DarkV2DaysFull.dc.html`. A free group, as today. It is there to prove nothing was added. |
| Find a date · Rounds+, 10 days | `design/screens/light/V2DaysTen.dc.html` | Dark: `design/screens/dark/DarkV2DaysTen.dc.html` |
| Find a date · 10 days, largest text | `design/screens/light/V2DaysTenLarge.dc.html` | Dark: `design/screens/dark/DarkV2DaysTenLarge.dc.html` |
| Vote · 10 days | `design/screens/light/V2DaysTenVote.dc.html` | Dark: `design/screens/dark/DarkV2DaysTenVote.dc.html` |
| Vote · 10 days, largest text | `design/screens/light/V2DaysTenVoteLarge.dc.html` | Dark: `design/screens/dark/DarkV2DaysTenVoteLarge.dc.html` |
| Host picks · 10 days | `design/screens/light/V2DaysTenPick.dc.html` | Dark: `design/screens/dark/DarkV2DaysTenPick.dc.html` |
| Everyone’s answers · 10 days | `design/screens/light/V2DaysTenGrid.dc.html` | Dark: `design/screens/dark/DarkV2DaysTenGrid.dc.html` |
| Everyone’s answers · slid to the last days | `design/screens/light/V2DaysTenGridEnd.dc.html` | Dark: `design/screens/dark/DarkV2DaysTenGridEnd.dc.html` |
| Everyone’s answers · 10 days, largest text | `design/screens/light/V2DaysTenGridLarge.dc.html` | Dark: `design/screens/dark/DarkV2DaysTenGridLarge.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 74 · Any emoji | `design/motion/MotionAnyEmoji.dc.html` | Approved Dec 27. The six and the seventh spot pop in as today (duration-fast, ease-pop). Tap the spot: the menu fades (duration-fast), the message and its row lift clear of the phone’s own emoji keyboard (duration-base, ease-settle), your emoji flies to its place as the blur clears, and the badge pops when it lands. Reduce Motion: nothing flies or lifts, each step crossfades. |
| Motion 75 · Longer polls, older messages | `design/motion/MotionLimitChat.dc.html` | Approved Dec 27. One of Motion 75’s three boards; change all three together. A new choice opens above Add and Add moves down with it (duration-base, ease-settle); a long poll unfolds the rest under its first six; after a renewal the grey line fades and older messages fade in above (duration-fast). Reduce Motion: every change crossfades in place. |
| Motion 75 · A longer wishlist | `design/motion/MotionLimitWish.dc.html` | Approved Dec 27. One of Motion 75’s three boards. A new link takes Add’s place and Add moves along (duration-base, ease-settle); Show all unfolds the rest and the list grows down, each new row fading in (duration-fast). Folded only past 10 links. Reduce Motion: every change crossfades in place. |
| Motion 75 · Up to 10 days | `design/motion/MotionLimitDays.dc.html` | Approved Dec 27. One of Motion 75’s three boards. A new day pops into Add’s place and Add moves along (duration-base, ease-settle); at a free group’s fifth day Add fades out, as today (duration-fast); with Rounds+ Add starts a second row; in Everyone’s answers the days slide under your finger and the names stay put. Reduce Motion: every change crossfades in place. |

## Search piece 1 · Search

One search for a Rounds+ group’s chats, events and places, opened from a magnifying glass on the Events tab and in the crew chat. A free group has no search and nothing in its place (Caleb, Dec 27, 2026). Boards approved by Caleb on Dec 27, 2026; the plan is `docs/sprints/limits-search-plan.md`. Drawn on the canvas Rounds · Search.

| Screen | Board | Note |
| --- | --- | --- |
| A free group · the Events tab, as today | `design/screens/light/V2SearchHiddenEvents.dc.html` | Dark: `design/screens/dark/DarkV2SearchHiddenEvents.dc.html`. A free group, as today: no magnifying glass and no gap where it would be. |
| A free group · the crew chat, as today | `design/screens/light/V2SearchHiddenChat.dc.html` | Dark: `design/screens/dark/DarkV2SearchHiddenChat.dc.html`. A free group, as today: no magnifying glass and no gap where it would be. |
| With Rounds+ · search on the Events tab | `design/screens/light/V2SearchFromEvents.dc.html` | Dark: `design/screens/dark/DarkV2SearchFromEvents.dc.html` |
| With Rounds+ · search in the crew chat | `design/screens/light/V2SearchFromChat.dc.html` | Dark: `design/screens/dark/DarkV2SearchFromChat.dc.html`. Part C. |
| Search · before you type | `design/screens/light/V2SearchEmpty.dc.html` | Dark: `design/screens/dark/DarkV2SearchEmpty.dc.html` |
| Search · results while you type | `design/screens/light/V2SearchTyping.dc.html` | Dark: `design/screens/dark/DarkV2SearchTyping.dc.html` |
| Search · a slow connection | `design/screens/light/V2SearchLoading.dc.html` | Dark: `design/screens/dark/DarkV2SearchLoading.dc.html` |
| Search · results, grouped | `design/screens/light/V2SearchResults.dc.html` | Dark: `design/screens/dark/DarkV2SearchResults.dc.html` |
| Search · opened from the crew chat | `design/screens/light/V2SearchResultsChat.dc.html` | Dark: `design/screens/dark/DarkV2SearchResultsChat.dc.html`. Part C. |
| Search · all the messages | `design/screens/light/V2SearchAll.dc.html` | Dark: `design/screens/dark/DarkV2SearchAll.dc.html` |
| Search · more than 20 found | `design/screens/light/V2SearchMore.dc.html` | Dark: `design/screens/dark/DarkV2SearchMore.dc.html` |
| Search · nothing found | `design/screens/light/V2SearchNothing.dc.html` | Dark: `design/screens/dark/DarkV2SearchNothing.dc.html` |
| Search · offline | `design/screens/light/V2SearchOffline.dc.html` | Dark: `design/screens/dark/DarkV2SearchOffline.dc.html` |
| Search · didn’t load | `design/screens/light/V2SearchFailed.dc.html` | Dark: `design/screens/dark/DarkV2SearchFailed.dc.html` |
| Search · largest text | `design/screens/light/V2SearchLarge.dc.html` | Dark: `design/screens/dark/DarkV2SearchLarge.dc.html` |
| A message opens in the crew chat | `design/screens/light/V2SearchFoundCrew.dc.html` | Dark: `design/screens/dark/DarkV2SearchFoundCrew.dc.html`. Part C. |
| A message opens in an event’s chat | `design/screens/light/V2SearchFoundEvent.dc.html` | Dark: `design/screens/dark/DarkV2SearchFoundEvent.dc.html`. Part C. “Chat clears 30 days after the event” is `photos-2`’s; until then the notice reads as today. |
| A place opens a sheet | `design/screens/light/V2SearchPlace.dc.html` | Dark: `design/screens/dark/DarkV2SearchPlace.dc.html` |
| A message that’s gone since | `design/screens/light/V2SearchGone.dc.html` | Dark: `design/screens/dark/DarkV2SearchGone.dc.html`. Part C. |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 76 · Search opens | `design/motion/MotionSearchOpen.dc.html` | Approved Dec 27. When Rounds+ starts the magnifying glass pops in, once (duration-fast, ease-pop). Tapped, it grows into the field (duration-base, ease-settle), the page behind fades to search with Cancel (duration-fast), the keyboard rises, and results crossfade in place as you type. Cancel shrinks the field back to the glass. Reduce Motion: the search page crossfades in. |
| Motion 77 · A result opens | `design/motion/MotionSearchFound.dc.html` | Approved Dec 27. The chat slides in already on that message, a ring grows around it and fades as in Motion 41 (duration-slow, twice), and the arrow to the newest messages pops in. Newest crossfades the chat to today; Back slides to the results where you left them. Reduce Motion: pages crossfade, and the ring fades in and out without growing. |

## Photos piece 1 · Event photos and the album

An event is two pages, Details and Photos, side by side under one switch. With Rounds+ everyone in the group adds photos to an event while it is on and after, opens one full screen, saves or shares it, and finds every event’s photos in the group album from the Crew tab. A group without Rounds+ has no Photos page on any event (Caleb, Dec 27, 2026), and one whose Rounds+ ended keeps what it has and can’t add. The open photo is dark in light and dark. Approved by Caleb on Dec 25, 2026, with the whole Rounds · Photos canvas; the status pill sits on the title’s line (Caleb, Dec 25). The boards’ sample pictures stay on the canvas: the boards name them as `./photo-<name>.jpg`. The canvas’s other boards, for covers, the ask in the chat and the collage, come with the pieces that build them.

| Screen | Board | Note |
| --- | --- | --- |
| Past event, Details | `design/screens/light/V2EventDetails.dc.html` | Dark: `design/screens/dark/DarkV2EventDetails.dc.html` |
| Photos, a full event | `design/screens/light/V2PhotosAll.dc.html` | Dark: `design/screens/dark/DarkV2PhotosAll.dc.html` |
| Photos, scrolled down | `design/screens/light/V2PhotosScrolled.dc.html` | Dark: `design/screens/dark/DarkV2PhotosScrolled.dc.html` |
| Photos, the first three | `design/screens/light/V2PhotosFew.dc.html` | Dark: `design/screens/dark/DarkV2PhotosFew.dc.html` |
| Photos, none yet | `design/screens/light/V2PhotosEmpty.dc.html` | Dark: `design/screens/dark/DarkV2PhotosEmpty.dc.html` |
| Photos, loading | `design/screens/light/V2PhotosLoading.dc.html` | Dark: `design/screens/dark/DarkV2PhotosLoading.dc.html` |
| Photos didn’t load | `design/screens/light/V2PhotosError.dc.html` | Dark: `design/screens/dark/DarkV2PhotosError.dc.html` |
| While it’s on, Details | `design/screens/light/V2EventDetailsUpcoming.dc.html` | Dark: `design/screens/dark/DarkV2EventDetailsUpcoming.dc.html` |
| While it’s on, no photos yet | `design/screens/light/V2PhotosLiveEmpty.dc.html` | Dark: `design/screens/dark/DarkV2PhotosLiveEmpty.dc.html` |
| While it’s on, Photos | `design/screens/light/V2PhotosUpcoming.dc.html` | Dark: `design/screens/dark/DarkV2PhotosUpcoming.dc.html` |
| Add photos | `design/screens/light/V2PhotosAdd.dc.html` | Dark: `design/screens/dark/DarkV2PhotosAdd.dc.html` |
| The phone’s own photo picker | `design/screens/light/V2PhotosPicker.dc.html` | Dark: `design/screens/dark/DarkV2PhotosPicker.dc.html`. The phone’s own screen: drawn to show the step, nothing to build. |
| The phone’s own camera | `design/screens/light/V2PhotosCamera.dc.html` | Dark: `design/screens/dark/DarkV2PhotosCamera.dc.html`. The phone’s own screen: drawn to show the step, nothing to build. |
| The phone’s own camera, use or retake | `design/screens/light/V2PhotosCameraUse.dc.html` | Dark: `design/screens/dark/DarkV2PhotosCameraUse.dc.html`. The phone’s own screen: drawn to show the step, nothing to build. |
| Photos uploading | `design/screens/light/V2PhotosUploading.dc.html` | Dark: `design/screens/dark/DarkV2PhotosUploading.dc.html` |
| Uploads carry on while you’re on Details | `design/screens/light/V2PhotosUploadingEvent.dc.html` | Dark: `design/screens/dark/DarkV2PhotosUploadingEvent.dc.html` |
| Two photos didn’t upload | `design/screens/light/V2PhotosFailed.dc.html` | Dark: `design/screens/dark/DarkV2PhotosFailed.dc.html` |
| Adding with no connection | `design/screens/light/V2PhotosOffline.dc.html` | Dark: `design/screens/dark/DarkV2PhotosOffline.dc.html` |
| An event that’s full | `design/screens/light/V2PhotosFull.dc.html` | Dark: `design/screens/dark/DarkV2PhotosFull.dc.html` |
| One photo, full screen | `design/screens/light/V2PhotoOpen.dc.html` | Dark: `design/screens/dark/DarkV2PhotoOpen.dc.html` |
| A wide photo, full screen | `design/screens/light/V2PhotoWide.dc.html` | Dark: `design/screens/dark/DarkV2PhotoWide.dc.html` |
| Zoomed in, controls away | `design/screens/light/V2PhotoZoom.dc.html` | Dark: `design/screens/dark/DarkV2PhotoZoom.dc.html` |
| The phone asks, the first save | `design/screens/light/V2PhotoSaveAsk.dc.html` | Dark: `design/screens/dark/DarkV2PhotoSaveAsk.dc.html`. The phone’s own screen: drawn to show the step, nothing to build. |
| Saved to your phone | `design/screens/light/V2PhotoSaved.dc.html` | Dark: `design/screens/dark/DarkV2PhotoSaved.dc.html` |
| Saving is turned off | `design/screens/light/V2PhotoSaveOff.dc.html` | Dark: `design/screens/dark/DarkV2PhotoSaveOff.dc.html` |
| The phone’s own share sheet | `design/screens/light/V2PhotoShare.dc.html` | Dark: `design/screens/dark/DarkV2PhotoShare.dc.html`. The phone’s own screen: drawn to show the step, nothing to build. |
| Photo menu, your own photo | `design/screens/light/V2PhotoMenuOwn.dc.html` | Dark: `design/screens/dark/DarkV2PhotoMenuOwn.dc.html` |
| Photo menu, for the host | `design/screens/light/V2PhotoMenu.dc.html` | Dark: `design/screens/dark/DarkV2PhotoMenu.dc.html` |
| Photo menu, someone else’s photo | `design/screens/light/V2PhotoMenuOther.dc.html` | Dark: `design/screens/dark/DarkV2PhotoMenuOther.dc.html` |
| Remove a photo | `design/screens/light/V2PhotoRemove.dc.html` | Dark: `design/screens/dark/DarkV2PhotoRemove.dc.html` |
| After a photo is removed | `design/screens/light/V2PhotoRemoved.dc.html` | Dark: `design/screens/dark/DarkV2PhotoRemoved.dc.html` |
| Report a photo | `design/screens/light/V2PhotoReport.dc.html` | Dark: `design/screens/dark/DarkV2PhotoReport.dc.html` |
| After a photo is reported | `design/screens/light/V2PhotoReported.dc.html` | Dark: `design/screens/dark/DarkV2PhotoReported.dc.html` |
| Someone removed it while you looked | `design/screens/light/V2PhotoGone.dc.html` | Dark: `design/screens/dark/DarkV2PhotoGone.dc.html` |
| The album on the Crew tab | `design/screens/light/V2AlbumCrew.dc.html` | Dark: `design/screens/dark/DarkV2AlbumCrew.dc.html` |
| The group album | `design/screens/light/V2Album.dc.html` | Dark: `design/screens/dark/DarkV2Album.dc.html` |
| The album, jumped to 2026 | `design/screens/light/V2AlbumYear.dc.html` | Dark: `design/screens/dark/DarkV2AlbumYear.dc.html` |
| The album, nothing in it yet | `design/screens/light/V2AlbumEmpty.dc.html` | Dark: `design/screens/dark/DarkV2AlbumEmpty.dc.html` |
| The album, loading | `design/screens/light/V2AlbumLoading.dc.html` | Dark: `design/screens/dark/DarkV2AlbumLoading.dc.html` |
| The album in Group settings | `design/screens/light/V2AlbumManage.dc.html` | Dark: `design/screens/dark/DarkV2AlbumManage.dc.html` |
| Photos after Rounds+ ends | `design/screens/light/V2PhotosLapsed.dc.html` | Dark: `design/screens/dark/DarkV2PhotosLapsed.dc.html` |
| The album after Rounds+ ends | `design/screens/light/V2AlbumLapsed.dc.html` | Dark: `design/screens/dark/DarkV2AlbumLapsed.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 53 · A photo opens | `design/motion/MotionPhotoOpen.dc.html` | Approved Dec 25. A tile grows into the photo, full screen, and the photo goes back to its tile. Pulling down to close is one fluid motion, with no hold or swap between the drag and the return (Caleb, Dec 25). Reduce Motion gets the fast crossfade. |
| Motion 54 · Photos arrive | `design/motion/MotionPhotosArrive.dc.html` | Approved Dec 25. Photos added on this phone take their places in the grid, dimmed under a ring that fills, and the dimming lifts as each one is up. |
| Motion 55 · Save, menu and remove | `design/motion/MotionPhotoSave.dc.html` | Approved Dec 25. Save and Saved, the photo’s menu, and a removed photo’s place closing in the grid. |
| Motion 56 · Through the album | `design/motion/MotionAlbum.dc.html` | Approved Dec 25. From the Crew tab’s card into the album, through its years and into an event’s photos. A picture fades in over its tile as it loads. |
| Motion 60 · Swipe between Details and Photos | `design/motion/MotionEventPages.dc.html` | Approved Dec 25. An event’s two pages, Details and Photos, side by side under one switch: a swipe or a tap moves between them (Caleb, Dec 25). |

## Photos piece 2 · More from the photos

The day after an event its chat asks for photos, in a group with Rounds+; the photos go on the event, the card counts them, and the chat lasts a month and says so before it clears. Up to six of an event’s photos make one collage to share, in three layouts. The host gives an event a cover, a picture that shows on Home, on its row and at the top of the event before, during and after; covers are free for every group (Caleb, Dec 25). Approved by Caleb on Dec 25, 2026, with the whole Rounds · Photos canvas, and copied here on his yes of Dec 27, 2026, from version `1798252245-22a4`. The boards’ sample pictures stay on the canvas: the boards name them as `./photo-<name>.jpg`. Each note names the part that builds the board. Menus are built with the one bordered list (Caleb, Dec 27), where a board still draws stacked boxes. Nothing here tells a group without Rounds+ what it lacks (Caleb, Dec 27).

| Screen | Board | Note |
| --- | --- | --- |
| Home, covers on what’s next | `design/screens/light/V2HomeUpNextCover.dc.html` | Dark: `design/screens/dark/DarkV2HomeUpNextCover.dc.html`. Part C. |
| Home, while an event is on | `design/screens/light/V2HomeOnNow.dc.html` | Dark: `design/screens/dark/DarkV2HomeOnNow.dc.html`. Part C. |
| Home, no cover on what’s next | `design/screens/light/V2HomeCoverMixed.dc.html` | Dark: `design/screens/dark/DarkV2HomeCoverMixed.dc.html`. Part C. |
| Events, covers on some rows | `design/screens/light/V2EventsCovers.dc.html` | Dark: `design/screens/dark/DarkV2EventsCovers.dc.html`. Part C. |
| Upcoming event with a cover | `design/screens/light/V2EventCoverUpcoming.dc.html` | Dark: `design/screens/dark/DarkV2EventCoverUpcoming.dc.html`. Part C. |
| Its Photos page, before the event | `design/screens/light/V2EventCoverUpcomingPhotos.dc.html` | Dark: `design/screens/dark/DarkV2EventCoverUpcomingPhotos.dc.html`. Part C. |
| While it’s on, with a cover | `design/screens/light/V2EventCoverToday.dc.html` | Dark: `design/screens/dark/DarkV2EventCoverToday.dc.html`. Part C. |
| While it’s on, its Photos page | `design/screens/light/V2EventCoverTodayPhotos.dc.html` | Dark: `design/screens/dark/DarkV2EventCoverTodayPhotos.dc.html`. Part C. |
| Scrolled, the cover folds away | `design/screens/light/V2EventCoverScrolled.dc.html` | Dark: `design/screens/dark/DarkV2EventCoverScrolled.dc.html`. Part C. |
| New event, Event cover is a row | `design/screens/light/V2CreateCover.dc.html` | Dark: `design/screens/dark/DarkV2CreateCover.dc.html`. Part C. |
| The phone’s own picker, one photo | `design/screens/light/V2CoverPhone.dc.html` | Dark: `design/screens/dark/DarkV2CoverPhone.dc.html`. Part C. The phone’s own screen: drawn to show the step, nothing to build. |
| Any photo fills the space by itself | `design/screens/light/V2CoverFits.dc.html` | Dark: `design/screens/dark/DarkV2CoverFits.dc.html`. Part C. A sheet of shapes, not a screen: the same photo in each space a cover fills. |
| New event, with a cover | `design/screens/light/V2CreateCovered.dc.html` | Dark: `design/screens/dark/DarkV2CreateCovered.dc.html`. Part C. |
| Sent, the cover is still uploading | `design/screens/light/V2CoverUploading.dc.html` | Dark: `design/screens/dark/DarkV2CoverUploading.dc.html`. Part C. |
| The cover didn’t upload | `design/screens/light/V2CoverFailed.dc.html` | Dark: `design/screens/dark/DarkV2CoverFailed.dc.html`. Part C. |
| The host’s menu, Event cover is new | `design/screens/light/V2EventMenuUpcoming.dc.html` | Dark: `design/screens/dark/DarkV2EventMenuUpcoming.dc.html`. Part C. Drawn with the older stacked boxes: built with the one bordered list (Caleb, Dec 27), so read it for its rows, icons and words. |
| Edit event, change its cover | `design/screens/light/V2EditCovered.dc.html` | Dark: `design/screens/dark/DarkV2EditCovered.dc.html`. Part C. |
| Event cover, once it has one | `design/screens/light/V2CoverChange.dc.html` | Dark: `design/screens/dark/DarkV2CoverChange.dc.html`. Part C. Drawn with the older stacked boxes: built with the one bordered list (Caleb, Dec 27), so read it for its rows, icons and words. |
| Use a photo already on the event | `design/screens/light/V2CoverFromEvent.dc.html` | Dark: `design/screens/dark/DarkV2CoverFromEvent.dc.html`. Part C. |
| After the cover is removed | `design/screens/light/V2CoverRemoved.dc.html` | Dark: `design/screens/dark/DarkV2CoverRemoved.dc.html`. Part C. |
| Free group, an event with a cover | `design/screens/light/V2FreeEventCover.dc.html` | Dark: `design/screens/dark/DarkV2FreeEventCover.dc.html`. Part C. A group without Rounds+: covers are free for everyone (Caleb, Dec 25). |
| Free group, change or remove it | `design/screens/light/V2FreeCoverChange.dc.html` | Dark: `design/screens/dark/DarkV2FreeCoverChange.dc.html`. Part C. Drawn with the older stacked boxes: built with the one bordered list (Caleb, Dec 27), so read it for its rows, icons and words. |
| Free group, after the event | `design/screens/light/V2FreePastCover.dc.html` | Dark: `design/screens/dark/DarkV2FreePastCover.dc.html`. Part C. |
| Free group, its Photos page | `design/screens/light/V2FreePastCoverLocked.dc.html` | Dark: `design/screens/dark/DarkV2FreePastCoverLocked.dc.html`. Part C. The locked Photos page under the cover is `photos-1`’s, as built. |
| The ask, as a notification | `design/screens/light/V2PhotosPush.dc.html` | Dark: `design/screens/dark/DarkV2PhotosPush.dc.html`. Part A. A notification on the lock screen: the words are what is built. |
| The ask, the morning after | `design/screens/light/V2ChatPhotoAsk.dc.html` | Dark: `design/screens/dark/DarkV2ChatPhotoAsk.dc.html`. Part A. |
| The ask once photos are in | `design/screens/light/V2ChatPhotoCount.dc.html` | Dark: `design/screens/dark/DarkV2ChatPhotoCount.dc.html`. Part A. |
| Three days before the chat clears | `design/screens/light/V2ChatClearsSoon.dc.html` | Dark: `design/screens/dark/DarkV2ChatClearsSoon.dc.html`. Part A. |
| Make a collage from the photos | `design/screens/light/V2CollageStart.dc.html` | Dark: `design/screens/dark/DarkV2CollageStart.dc.html`. Part B. |
| Pick up to six | `design/screens/light/V2CollagePick.dc.html` | Dark: `design/screens/dark/DarkV2CollagePick.dc.html`. Part B. |
| Six picked, the rest wait | `design/screens/light/V2CollagePickFull.dc.html` | Dark: `design/screens/dark/DarkV2CollagePickFull.dc.html`. Part B. |
| Collage, grid | `design/screens/light/V2CollageGrid.dc.html` | Dark: `design/screens/dark/DarkV2CollageGrid.dc.html`. Part B. |
| Collage, big one | `design/screens/light/V2CollageBig.dc.html` | Dark: `design/screens/dark/DarkV2CollageBig.dc.html`. Part B. |
| Collage, prints | `design/screens/light/V2CollagePrints.dc.html` | Dark: `design/screens/dark/DarkV2CollagePrints.dc.html`. Part B. |
| Collage of six | `design/screens/light/V2CollageSix.dc.html` | Dark: `design/screens/dark/DarkV2CollageSix.dc.html`. Part B. |
| Sharing a collage, the phone’s own sheet | `design/screens/light/V2CollageShare.dc.html` | Dark: `design/screens/dark/DarkV2CollageShare.dc.html`. Part B. The share sheet is the phone’s own. |
| Each layout with one to six photos | `design/screens/light/V2CollageSizes.dc.html` | Dark: `design/screens/dark/DarkV2CollageSizes.dc.html`. Part B. A sheet of layouts, not a screen: each of the three with one to six photos. |
| Past event menu, for the host | `design/screens/light/V2EventMenuPast.dc.html` | Dark: `design/screens/dark/DarkV2EventMenuPast.dc.html`. Part C. Drawn with the older stacked boxes: built with the one bordered list (Caleb, Dec 27), so read it for its rows, icons and words. |
| Pick the event’s cover | `design/screens/light/V2CoverPick.dc.html` | Dark: `design/screens/dark/DarkV2CoverPick.dc.html`. Part C. |
| Make a photo the cover | `design/screens/light/V2PhotoMenuCover.dc.html` | Dark: `design/screens/dark/DarkV2PhotoMenuCover.dc.html`. Part C. Drawn with the older stacked boxes: built with the one bordered list (Caleb, Dec 27), so read it for its rows, icons and words. |
| Photo menu, on the cover photo | `design/screens/light/V2PhotoMenuCovered.dc.html` | Dark: `design/screens/dark/DarkV2PhotoMenuCovered.dc.html`. Part C. Drawn with the older stacked boxes: built with the one bordered list (Caleb, Dec 27), so read it for its rows, icons and words. |
| Past event with a cover, Details | `design/screens/light/V2EventCover.dc.html` | Dark: `design/screens/dark/DarkV2EventCover.dc.html`. Part C. |
| Past event with a cover, Photos | `design/screens/light/V2EventCoverPhotos.dc.html` | Dark: `design/screens/dark/DarkV2EventCoverPhotos.dc.html`. Part C. |
| Past events with covers | `design/screens/light/V2EventsPastCover.dc.html` | Dark: `design/screens/dark/DarkV2EventsPastCover.dc.html`. Part C. |
| Home, the week after an event | `design/screens/light/V2HomeCover.dc.html` | Dark: `design/screens/dark/DarkV2HomeCover.dc.html`. Part C. “Last weekend” shows for a week, in a group with Rounds+ only. |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 57 · The ask in the chat | `design/motion/MotionPhotoAsk.dc.html` | Approved Dec 25. The ask settles into the event’s chat as every card does (Motion 51) and is one card, updated in place: the question becomes a count, a row of photos opens in it and each photo pops into its spot. The clock chip turns yellow before the chat clears. Reduce Motion: the card and photos crossfade in. Part A. |
| Motion 58 · Making a collage | `design/motion/MotionCollage.dc.html` | Approved Dec 25. A number pops on a picked photo, the picked photos move into the collage in the order they were picked, and a new layout moves every photo; prints tilt as they land. The name, date and mark never move or change size. Reduce Motion: layouts crossfade. Part B. |
| Motion 59 · A photo becomes the cover | `design/motion/MotionCover.dc.html` | Approved Dec 25. From an open photo’s menu the photo moves to the top of its event, and a past event with a cover opens from its row and shrinks back into it, Home’s Last weekend card too. Picking another cover crossfades the picture in place. Reduce Motion: the photo crossfades between places. Part C. |
| Motion 61 · An event with a cover opens | `design/motion/MotionCoverOpens.dc.html` | Approved Dec 25. Motion 14 with a picture: the card grows into the page and its picture grows to the top, the words fade and never grow; Back returns all of it, from where the picture is if the page was scrolled. Scrolled, the picture goes with the page and the small name fades in. Events with no cover open as they do today. Reduce Motion: a crossfade, nothing grows. Part C. |
| Motion 62 · Choosing a cover | `design/motion/MotionCoverPick.dc.html` | Approved Dec 25. The phone’s own picker comes and goes, the picture pops into the Event cover row, the row’s words make room and Add becomes Change. Nothing to position: the picture fills each space from its middle (Caleb, Dec 25). Sent with a cover, the event opens with it on top and a small ring until it is uploaded. Reduce Motion: the picture fades in, nothing pops. Part C. |

## Themes piece 1 · Ocean, Forest, Sunset, Mono

The owner of a group with Rounds+ picks how the app looks for everyone in it: the original look or one of four themes, light and dark. A free group has no Theme row, and neither does one whose Rounds+ ended; its pick is kept and comes back with Rounds+ (Caleb, Dec 27, 2026). Boards approved by Caleb on Dec 27, 2026; the plan is `docs/sprints/themes-plan.md`. Drawn on the canvas Rounds Themes. The colors are in `design/system/themes.md`.

| Screen | Board | Note |
| --- | --- | --- |
| Group settings, Theme is a new row | `design/screens/light/V2ThemeSettings.dc.html` | Dark: `design/screens/dark/DarkV2ThemeSettings.dc.html`. The Theme row shows only with Rounds+. |
| Pick a theme | `design/screens/light/V2ThemePick.dc.html` | Dark: `design/screens/dark/DarkV2ThemePick.dc.html`. Each row wears its own theme, in the phone’s light or dark side. |
| Ocean picked, and the app wears it | `design/screens/light/V2ThemePicked.dc.html` | Dark: `design/screens/dark/DarkV2ThemePicked.dc.html` |
| Back in Group settings | `design/screens/light/V2ThemeSettingsPicked.dc.html` | Dark: `design/screens/dark/DarkV2ThemeSettingsPicked.dc.html` |
| It couldn’t save, so it goes back | `design/screens/light/V2ThemeFailed.dc.html` | Dark: `design/screens/dark/DarkV2ThemeFailed.dc.html` |
| A member’s Group settings, to read only | `design/screens/light/V2ThemeMember.dc.html` | Dark: `design/screens/dark/DarkV2ThemeMember.dc.html`. The line under the rows says “or theme” only while the Theme row shows. |
| Forest picked | `design/screens/light/V2ThemePickedForest.dc.html` | Dark: `design/screens/dark/DarkV2ThemePickedForest.dc.html` |
| Sunset picked | `design/screens/light/V2ThemePickedSunset.dc.html` | Dark: `design/screens/dark/DarkV2ThemePickedSunset.dc.html` |
| Mono picked | `design/screens/light/V2ThemePickedMono.dc.html` | Dark: `design/screens/dark/DarkV2ThemePickedMono.dc.html` |

| Motion | Board | Note |
| --- | --- | --- |
| Motion 72 · Changing the theme | `design/motion/MotionThemeChange.dc.html` | Approved Dec 27. The new check pops in (duration-fast, ease-pop) as the old one fades to a ring (duration-fast), and every color fades to the new look (duration-base, ease-settle), tab bar and all. A member’s phone plays the same fade a few seconds later. If it can’t save, the same fade takes it back and a toast says so. Only colors and shadows change. Reduce Motion: a plain cut. |
| Motion 73 · Switching groups | `design/motion/MotionThemeGroups.dc.html` | Approved Dec 27. Motion 18 as it is, with the colors fading to the new group’s look from the tap (duration-base, ease-settle). Two groups with the same look: no fade. A one-off always has the original look. Reduce Motion: the look cuts, and the new Home fades in without moving. |

## Dark

Every light board has a twin in `design/screens/dark/` with the same name and a `Dark` prefix.
Sprint 14 checks each one. A v2 app screen (Sprint 16 on) has its twin under a `DarkV2` name, approved on Dec 6, and Sprint 25 checks those. The website and the guest web pages have none: they follow the browser. Boards that exist only in dark:

- `design/screens/dark/DarkPalette.dc.html`
