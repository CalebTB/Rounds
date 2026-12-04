# Sprint 13 · Getting in, finished

Dates: Dec 4 to . Status: in progress. Branch `sprint-13/getting-in`.

## What was built

_Filled in by `/handoff`._

## What was left out, and why

- **Sign in with Google:** the entry's "Not yet". It has no board.

## Schema changes

_Filled in by `/handoff`._

## Decisions made along the way

Approved by Caleb before the build (Dec 4):

1. **Build now, domain later.** The domain stays one setting (`AppConfig.webBase`, empty until it is bought). The two link files and the web invite page are written into `web/` ready to host. The "Done when" steps that need a real link on a real phone wait for the domain.
2. **Sign in with Apple on iPhone only.** Android keeps email. Apple asks for it on iOS only, and Android would need Apple's web sign-in with a key renewed every six months.
3. **The invite preview as the board draws it,** before sign-in: who invited you, the group, faces, the count and the next plan. It goes only to a live code. Wrong lookups are capped per network address, like the cap on wrong typed codes.
4. **An expired or replaced code shows only who to ask,** the inviter's first name. An unknown code shows the expired screen with no name.
5. **The app's own link scheme, `rounds://`.** `rounds://join/<code>` opens an invite and `rounds://auth` is the email link's way back, until the domain is set. Once the domain is set, shared links and the email link use it.
6. **Someone in another group taps an invite:** a screen laid out like "already a member" names their own group, says Rounds is one group at a time, and has "Open <their group>".

Made while building, each for Caleb to keep or change:

7. **Copy invite link in an event's More menu copies the group's invite link.** An event has no link of its own. Both the host's menu and a member's menu have it.

## Names added or changed

## Known bugs and rough edges

## Done-when checks

## Where the next sprint picks up
