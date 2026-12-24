// Sprint 18's email codes, three POST actions:
//   send_code     {code, token, email, turnstile}  a web guest asks for a code
//                                              to keep their answer for the app
//   check_code    {code, token, email, email_code}  and types it
//   account_code  {email}, Authorization: Bearer <access token>
//                                              the app, for "Answered an
//                                              invite on the web?"
// The SQL makes the code and returns it; it is emailed here and never sent
// back. Logs only what failed: never an email, a code or a token.

import type { AccountLookup } from "./account.ts";
import { clientAddress } from "./address.ts";
import { accountCodeEmail, guestCodeEmail } from "./email_words.ts";
import { type GuestStore, StoreError } from "./guest_store.ts";
import type { Email, Mailer } from "./mailer.ts";
import { codeErrorFor } from "./outcomes.ts";
import { ok, refuse, type Reply } from "./reply.ts";
import { codeFrom, emailCodeFrom, isEmail, isTurnstileToken } from "./shapes.ts";
import { type Turnstile, turnstileRefusal } from "./turnstile.ts";

export type CodeDeps = {
  store: GuestStore;
  /** Null when neither RESEND_API_KEY nor MAILPIT_URL is set: no code is made. */
  mailer: Mailer | null;
  /** Null when there are no database settings. */
  accounts: AccountLookup | null;
  /** Null when TURNSTILE_SECRET_KEY isn't set: a web guest gets no code. */
  turnstile: Turnstile | null;
  log: (line: string) => void;
};

export const CODE_ACTIONS: readonly string[] = ["send_code", "check_code", "account_code"];

export async function codeAction(
  request: Request,
  body: Record<string, unknown>,
  token: string | null,
  deps: CodeDeps,
): Promise<Reply> {
  try {
    switch (body.action) {
      case "send_code":
        return await sendCode(request, body, token, deps);
      case "check_code":
        return await checkCode(request, body, token, deps);
      default:
        return await accountCode(request, body, deps);
    }
  } catch (error) {
    if (!(error instanceof StoreError)) throw error;
    const code = codeErrorFor(error.code);
    if (code === "server_error") deps.log(`guest: ${error.message}`);
    return refuse(code);
  }
}

async function sendCode(request: Request, body: Record<string, unknown>, token: string | null, deps: CodeDeps) {
  if (token === null || !isEmail(body.email) || !isTurnstileToken(body.turnstile)) return refuse("bad_request");
  const code = codeFrom(body.code);
  if (code === null) return refuse("guest_not_found");
  if (deps.mailer === null) return refuse("not_configured");
  const address = clientAddress(request.headers);
  const refusal = await turnstileRefusal(deps.turnstile, body.turnstile, address, deps.log);
  if (refusal !== null) return refuse(refusal);
  const sent = await deps.store.sendCode(code, token, body.email, address);
  const to = body.email.trim();
  return await deliver(guestCodeEmail(to, sent.email_code, sent.event_title ?? ""), deps);
}

async function checkCode(request: Request, body: Record<string, unknown>, token: string | null, deps: CodeDeps) {
  const emailCode = emailCodeFrom(body.email_code);
  if (token === null || !isEmail(body.email) || emailCode === null) return refuse("bad_request");
  const code = codeFrom(body.code);
  if (code === null) return refuse("guest_not_found");
  const checked = await deps.store.checkCode(code, token, body.email, emailCode, clientAddress(request.headers));
  return ok({ status: checked.status });
}

async function accountCode(request: Request, body: Record<string, unknown>, deps: CodeDeps) {
  if (!isEmail(body.email)) return refuse("bad_request");
  if (deps.accounts === null || deps.mailer === null) return refuse("not_configured");
  const accountId = await deps.accounts.idFor(request.headers.get("Authorization"));
  if (accountId === null) return refuse("not_signed_in");
  const sent = await deps.store.accountCode(accountId, body.email, clientAddress(request.headers));
  return await deliver(accountCodeEmail(body.email.trim(), sent.email_code), deps);
}

/** Emails the code. The answer never carries it. */
async function deliver(email: Email, deps: CodeDeps): Promise<Reply> {
  try {
    await deps.mailer!.send(email);
  } catch (error) {
    deps.log(`guest: email ${(error as Error).message}`);
    return refuse("email_unavailable");
  }
  return ok({ status: "sent" });
}
