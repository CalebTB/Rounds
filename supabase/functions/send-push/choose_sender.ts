// Which sender send-push uses: FCM when the function secret
// FIREBASE_SERVICE_ACCOUNT holds a Firebase service account's JSON key,
// otherwise LogSender, which sends nothing. A service account that can't
// be read is an error, not a quiet fall back to logging: send-push then
// claims nothing, and the rows wait for the next wake.

import { FcmSender } from "./fcm_sender.ts";
import { GoogleAccessTokens, parseServiceAccount } from "./google_auth.ts";
import { LogSender } from "./log_sender.ts";
import type { PushSender } from "./sender.ts";

export function chooseSender(
  firebaseServiceAccount: string | undefined,
  fetcher: typeof fetch = fetch,
): PushSender {
  if (!firebaseServiceAccount || firebaseServiceAccount.trim() === "") {
    return new LogSender();
  }
  let account;
  try {
    account = parseServiceAccount(firebaseServiceAccount);
  } catch (error) {
    // The message names a missing field or a JSON fault, never the key.
    const reason = error instanceof SyntaxError ? "isn't JSON" : (error as Error).message;
    throw new Error(`FIREBASE_SERVICE_ACCOUNT can't be read: ${reason}`);
  }
  return new FcmSender(account.project_id, new GoogleAccessTokens(account, fetcher), fetcher);
}
