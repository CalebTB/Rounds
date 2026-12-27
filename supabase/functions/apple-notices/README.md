# apple-notices

How the server learns that a group has Rounds+ (plus-1, `docs/sprints/plus-plan.md`, Builds 2), and what Apple charged
for it (plus-3, Builds 5). The phone never decides: a pass is written only from something Apple signed, and so is the
amount its buyer may share with the group.

Two callers post here, and neither is trusted for itself:

- **Apple**, with an App Store Server Notification (version 2) each time a subscription is bought, renewed, turned off,
  fails to renew, comes back, or is refunded.
- **The phone that made a purchase**, with the signed transaction StoreKit gave it, so the group has Rounds+ a moment
  after the sheet closes instead of whenever Apple's notice arrives. It tells the server nothing Apple wouldn't.

What counts is Apple's signature. Everything Apple signs is a JWS carrying its certificate chain. The function checks the
chain back to Apple Root CA - G3, which it holds itself (`apple_root.ts`), checks the signature, and checks the purchase
is this app's (`com.calebbyers.rounds`). Then it hands what Apple signed to the SQL function `record_plus_transaction`
through PostgREST with the service key. That function is granted to the service role alone. It passes the pass on to
`record_plus_notice`, which holds every rule about what a transaction does to a pass
(`supabase/migrations/20261225210000_rounds_plus_pass.sql`), and keeps the transaction's charge in `pass_charges`
(`supabase/migrations/20261226060000_group_cost.sql`).

The gateway checks no JWT (`verify_jwt = false` in `supabase/config.toml`): Apple has none.

## Requests

| Request | From | Does |
| --- | --- | --- |
| `POST {"signedPayload": "<JWS>"}` | Apple | Proves the notification, reads the transaction and the renewal information inside it, records the pass |
| `POST {"signedTransaction": "<JWS>"}` | The phone | Proves the transaction (`serverVerificationData` from `in_app_purchase`, StoreKit 2), records the pass |

The type of a notification decides nothing. The transaction's own dates and the renewal information say what the pass is
now: when the paid period ends, whether Apple will renew it, Apple's grace days, a refund.

What Apple charged is read from the same signed transaction: its own `transactionId`, `purchaseDate`, `price` (Apple
signs the price times 1000, a whole number) and `currency` (ISO 4217). The server keeps the price to the cent in that
currency, and that amount is the most a buyer can share out. A transaction Apple signed no price for, or a price of
nothing, is still a pass; it just leaves nothing to split. Apple's price is what the product is priced at in the buyer's
storefront. Where Apple adds sales tax on top of that price, the tax isn't in it.

`record_plus_transaction` arrives with its migration. If this function is deployed before the migration is in the
database it answers `store_failed` (the database has no such function yet) and Apple sends the notice again.

Which group and which buyer a purchase is for comes from its `appAccountToken`: the id `start_plus_purchase` gave the
phone before Apple's sheet opened. A purchase made without one can't be placed and is left alone (`unknown_token`).

## Answers

Every answer is JSON. `200 {"status": ...}` means there is no reason to send it again:

| Status | When |
| --- | --- |
| `recorded` | The pass was written |
| `noted` | Apple's side was noted and the group's pass left as it was: the buyer has left the group, or the group is gone |
| `stale` | Older than what is already held. An old notice never undoes a newer one |
| `unknown_token` | A purchase with no token, or one this database never gave out (bought against the other database) |
| `unknown_product` | A subscription of this app's that isn't a Rounds+ product |
| `ignored` | Nothing to do: no transaction in it, not an auto-renewable subscription, Family Sharing, or not the App Store or its sandbox |
| `test` | Apple's test notification (App Store Connect, "Request a Test Notification") |

Refusals are `{"error": "<code>"}`:

| Code | Status | When |
| --- | --- | --- |
| `bad_request` | 400 | Not one of the two requests, over 128 KB, or a signed subscription missing a part |
| `not_apple` | 400 | The JWS isn't signed by Apple: the chain doesn't reach the root held here, a certificate was out of date when it was signed, the signature doesn't match, or it isn't ES256 |
| `wrong_app` | 400 | Signed by Apple, for another app |
| (none) | 405 | Not POST |
| `store_failed` | 503 | The database refused or couldn't be reached. Apple sends a notice again, for up to three days |
| `not_configured` | 503 | The runtime gave no database address or key |

It logs one line per request: who sent it, the notification's type and the outcome. Never a JWS, a token, a transaction
id or a group.

## What it checks, and doesn't

- The chain is exactly three certificates. The leaf carries Apple's App Store marker, the intermediate Apple's Worldwide
  Developer Relations marker and may sign others, the intermediate is signed by the root held here and the leaf by the
  intermediate. The root sent in the chain is never the one trusted.
- Every certificate must be good at the time Apple signed (the payload's `signedDate`), as Apple's own App Store Server
  Library checks.
- The algorithm must be ES256 and the leaf's key P-256.
- Not checked: whether Apple has since revoked a certificate (OCSP). Apple's library makes that an online option; this
  function has no call out besides the database.
- Sandbox and Production are both taken. TestFlight and App Review buy in the sandbox against the live server, so live
  has to take sandbox purchases; a sandbox pass is kept apart from a production one (`environment` on `group_passes`).
  Xcode's local StoreKit testing isn't signed by Apple and is refused.

## Environment

No secret of its own. `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` are set by the Edge runtime. Apple's root
certificate is public and is in the code.

## Setting it up with Apple (Caleb)

Agents don't deploy functions. A merge into `dev` deploys this to staging, and a release into `main` to live. In App
Store Connect, once the Paid Apps agreement is done:

1. **Subscriptions.** Nine subscription groups, one per pass a person can hold at once (`plus_slots` in `app_config`,
   9), each with a yearly and a monthly product. Apple allows one live subscription per subscription group, so each
   pass a person buys needs a group of its own. Nobody is told there is a limit (Caleb, Dec 27, 2026): nine is the
   ceiling the tables were built for, and someone paying for nine groups at once has no slot for a tenth
   (`RD095 plus_no_slot`). 18 products in all:

   | Subscription group | Yearly, $39.99 | Monthly, $4.99 |
   | --- | --- | --- |
   | Rounds+ pass 1 | `com.calebbyers.rounds.plus.1.yearly` | `com.calebbyers.rounds.plus.1.monthly` |
   | Rounds+ pass 2 | `com.calebbyers.rounds.plus.2.yearly` | `com.calebbyers.rounds.plus.2.monthly` |
   | Rounds+ pass 3 | `com.calebbyers.rounds.plus.3.yearly` | `com.calebbyers.rounds.plus.3.monthly` |
   | Rounds+ pass 4 | `com.calebbyers.rounds.plus.4.yearly` | `com.calebbyers.rounds.plus.4.monthly` |
   | Rounds+ pass 5 | `com.calebbyers.rounds.plus.5.yearly` | `com.calebbyers.rounds.plus.5.monthly` |
   | Rounds+ pass 6 | `com.calebbyers.rounds.plus.6.yearly` | `com.calebbyers.rounds.plus.6.monthly` |
   | Rounds+ pass 7 | `com.calebbyers.rounds.plus.7.yearly` | `com.calebbyers.rounds.plus.7.monthly` |
   | Rounds+ pass 8 | `com.calebbyers.rounds.plus.8.yearly` | `com.calebbyers.rounds.plus.8.monthly` |
   | Rounds+ pass 9 | `com.calebbyers.rounds.plus.9.yearly` | `com.calebbyers.rounds.plus.9.monthly` |

   The product ids must be exactly these: the server reads the pass number and the plan out of the id. A group's
   reference name is only seen in App Store Connect and can be anything, as long as each number has a group to itself.
   The names people see (each group's and each product's display name) are yours to word.

   In each group give the yearly and the monthly product the **same level** (Apple's advice for the same thing at two
   lengths), or put yearly above monthly. Never monthly above yearly: the server orders a subscription's periods by
   when they end. Leave **Family Sharing off** on all 18: a shared pass is ignored.

   All nine groups should exist before a build with Rounds+ goes to TestFlight or App Review. A person is always given
   the lowest pass number Apple isn't still charging them for, so pass 1 is what nearly everyone buys, and a missing
   higher one only shows when someone buys for that many groups: Apple then has nothing to sell and the purchase
   fails on the phone.

2. **Billing Grace Period**, on, under the app's Subscriptions. Without it Apple gives no grace days and a failed
   renewal lapses at once.
3. **App Store Server Notifications**, under App Information, version 2. Production Server URL:
   `https://<live project ref>.supabase.co/functions/v1/apple-notices`. Sandbox Server URL: staging's
   (`https://<staging-dev ref>.supabase.co/functions/v1/apple-notices`) while Rounds+ is being built, then live's before
   a build with Rounds+ goes to TestFlight or App Review.
4. **Request a Test Notification** there. The function's log shows `apple-notices: notice TEST test`.

## Tests

```sh
cd supabase/functions/apple-notices && deno test
```

Nothing calls out. The tests make a certificate chain in Apple's shape and sign with it (`test_support.ts`), and
`apple_root_test.ts` proves the reader and the chain check against real certificates of Apple's
(`apple_certs_fixture.ts`) and checks the held root's fingerprint.

## Files

- `handler.ts` turns a request into a response.
- `jws.ts` proves a JWS; `chain.ts` its certificate chain; `x509.ts` and `der.ts` read a certificate.
- `apple_root.ts` is Apple Root CA - G3. Changing it changes who can say a group has Rounds+.
- `notice.ts` turns Apple's payload into `record_plus_transaction`'s arguments.
- `pass_store.ts` is the `PassStore` interface and its PostgREST call.
- `config.ts` holds the settings; `index.ts` wires it all to `Deno.serve`.
