// ics: the calendar feed at <SUPABASE_URL>/functions/v1/ics/<token>.ics,
// from the SQL function calendar_feed. See README.md.
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY  set by the Edge runtime. Never
//   written in the repo or logged.

import { type Feed, type FeedStore, PostgrestFeedStore } from "./feed_store.ts";
import { handle } from "./handler.ts";

const supabaseUrl = Deno.env.get("SUPABASE_URL");
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

const store: FeedStore = supabaseUrl && serviceRoleKey
  ? new PostgrestFeedStore(supabaseUrl, serviceRoleKey)
  : {
    feed: (): Promise<Feed | null> =>
      Promise.reject(new Error("SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is not set")),
  };

Deno.serve((request) => handle(request, { store, now: () => new Date() }));
