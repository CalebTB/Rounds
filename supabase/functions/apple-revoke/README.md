# apple-revoke

Revokes a person's Sign in with Apple token when they delete their account. App Review Guideline 5.1.1(v) asks an app that offers Sign in with Apple to revoke the token through Apple's REST API on account deletion. The app gets a fresh authorization code from Apple's sheet and sends it here before the account goes.

## The contract

```
POST <SUPABASE_URL>/functions/v1/apple-revoke
Authorization: Bearer <the caller's Supabase JWT>
Content-Type: application/json

{"authorization_code": "<code from Apple's sheet>"}
```

`verify_jwt` stays on (the default), so the gateway refuses a call without a valid JWT before the function runs.

| Status | Body | When |
| --- | --- | --- |
| `204` | none | Revoked |
| `400` | `{"error":"bad_request"}` | No code, an empty one, or a body that isn't JSON |
| `401` | `{"error":"not_signed_in"}` | No bearer, or Auth doesn't return a user for it |
| `409` | `{"error":"not_apple"}` | The user has no Apple identity |
| `503` | `{"error":"not_configured"}` | An Apple secret is missing, or the key isn't a P-256 `.p8` |
| `502` | `{"error":"apple_refused"}` | Apple's token or revoke call failed or answered non-2xx |

Any method but `POST` answers 405.

The checks run in this order: bearer, body, secrets, the user behind the bearer, their Apple identity, then Apple.

## What it does

1. Reads the caller from `GET <SUPABASE_URL>/auth/v1/user` with their bearer, and checks `identities` or `app_metadata.providers` includes `apple`.
2. Signs a client secret: an ES256 JWT with `kid` = `APPLE_KEY_ID`, `iss` = `APPLE_TEAM_ID`, `sub` = `APPLE_CLIENT_ID`, `aud` = `https://appleid.apple.com`, five minutes long. Web Crypto only.
3. Exchanges the code at `https://appleid.apple.com/auth/token` and takes the refresh token, or the access token when there is none.
4. Revokes that token at `https://appleid.apple.com/auth/revoke`.

It logs only the outcome, `apple-revoke: <kind>`. Never the code, the tokens, the key or the secret.

## Environment

The Edge runtime sets these itself:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`, or on the new API keys `SUPABASE_PUBLISHABLE_KEYS` (its `default` entry is used)

Caleb sets these as project secrets. Never put them in the repo:

- `APPLE_TEAM_ID`
- `APPLE_KEY_ID`
- `APPLE_CLIENT_ID`, the bundle id `com.calebbyers.rounds`
- `APPLE_PRIVATE_KEY`, the `.p8` file's text

## One-time setup (Caleb)

Agents are not allowed to set secrets or deploy functions.

1. In the Apple Developer portal, under Keys, make a key with Sign in with Apple enabled for the App ID `com.calebbyers.rounds`, and download the `.p8`. Note its key id.
2. Set the four secrets on the project:

   ```bash
   supabase secrets set APPLE_TEAM_ID=8BMWV7FR7N APPLE_KEY_ID=<key id> APPLE_CLIENT_ID=com.calebbyers.rounds APPLE_PRIVATE_KEY="$(cat AuthKey_XXXX.p8)"
   ```

3. Deploy:

   ```bash
   supabase functions deploy apple-revoke
   ```

## Tests

`deno test` in this folder. Deno isn't installed on Caleb's Mac, so they also run under Node 25 with type stripping and a small shim that defines `Deno.test` and maps `jsr:@std/assert@1` to `node:assert`.

## Files

- `handler.ts` turns a request into a response, and reads the environment.
- `user_lookup.ts` reads the caller from Supabase Auth and checks for an Apple identity.
- `client_secret.ts` imports the `.p8` and signs the client secret.
- `apple_client.ts` makes Apple's token and revoke calls.
- `index.ts` wires the real environment, `fetch` and clock to `Deno.serve`.
- `test_support.ts` holds the tests' fakes: a recording `fetch`, a P-256 key and a JWT decoder.
