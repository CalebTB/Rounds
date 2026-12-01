// Puts send-push together from its settings: the store, the sender (chosen
// once per worker, so FCM's access token is reused), and the handler's
// dependencies. Kept apart from index.ts so it runs outside Deno.serve.

import { chooseSender } from "./choose_sender.ts";
import type { Config } from "./config.ts";
import type { HandlerDeps } from "./handler.ts";
import { PostgrestStore } from "./postgrest_store.ts";
import type { PushSender } from "./sender.ts";
import { sendPending } from "./send_pending.ts";

export function makeDeps(config: Config, fetcher: typeof fetch = fetch): HandlerDeps {
  let sender: PushSender | null = null;
  return {
    secret: config.sendPushSecret,
    run: () => {
      if (!config.supabaseUrl || !config.serviceRoleKey) {
        throw new Error("SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is not set");
      }
      sender ??= chooseSender(config.firebaseServiceAccount, fetcher);
      const store = new PostgrestStore(config.supabaseUrl, config.serviceRoleKey, fetcher);
      return sendPending(store, sender);
    },
  };
}
