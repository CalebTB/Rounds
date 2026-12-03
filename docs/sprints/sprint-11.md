# Sprint 11 · You

Dates: Dec 2 to . Status: in progress.

## What was built

## What was left out, and why

## Schema changes

## Decisions made along the way

Approved by Caleb before the build (Dec 2):

1. **No domain yet.** The domain is one value in the app config. Until it exists, the calendar feed link is the Supabase function's own address, so the feed can be tried in Apple Calendar now. Terms, privacy and the delete-account page are drafted as static pages in `web/`, to host when the domain comes.
2. **The `ics` function** is deployed to live by Caleb (deploying functions stays on the deny list). It takes calls without a sign-in; the token in the link is the key.
3. **Delete account is one server function.** It refuses an owner, scrubs the profile to the first name and `deleted_at`, removes the rest, and deletes the sign-in account itself. `profiles` no longer cascades from `auth.users`, so the scrubbed row stays and old balances still read. Signing in again with the same email makes a new person who starts at setup.
4. **Balance reminders** stops the balance nudge and "paid you back" (`balance_nudge`, `balance_paid`), as the board's "When you owe, or someone pays you." says. A new cost (`expense_new`) always goes.
5. **Birthday reminders follows `MvpYouEdit`:** the switch decides whether your group is told about your birthday, and the push moves to a week before ("Your group gets a heads-up a week before."). Sprint 8 had it as whether you are told about others', on the day.
6. **A profile photo shows wherever a face does,** through the shared Avatar (the Avatar README), from a private `profile-photos` bucket that group-mates read through signed links, as Sprint 8's group photos do.
7. **The development sign-out behind the top bar's avatar goes.** The avatar opens your profile; Settings' Sign out replaces it. In development builds Sign out returns to "Sign in as".
8. **Help and contact** has no address yet. The app config holds none and the row is hidden until it is filled.
9. **Turn on** in the pushes-off banner asks the phone first if it has never been asked (someone tapped Not now), and otherwise opens the phone's Settings for Rounds.

## Names added or changed

## Known bugs and rough edges

## Done-when checks

## Where the next sprint picks up
