// The request: a POST from the database's kick_send_push (or the pg_cron
// job) carrying the shared secret. Anything without the right secret is
// refused before any work, whatever its method. Answers with a summary of
// what was sent, never with a key, a secret or a token.

import { SECRET_HEADER, secretMatches } from "./secret.ts";
import type { Summary } from "./send_pending.ts";

export type HandlerDeps = {
  /** SEND_PUSH_SECRET. Unset refuses everyone. */
  secret: string | undefined;
  /** One wake's work. */
  run: () => Promise<Summary>;
};

export async function handle(request: Request, deps: HandlerDeps): Promise<Response> {
  if (!secretMatches(request.headers.get(SECRET_HEADER), deps.secret)) {
    return reply(401, { error: "unauthorized" });
  }
  if (request.method !== "POST") {
    return reply(405, { error: "method_not_allowed" });
  }
  try {
    return reply(200, await deps.run());
  } catch (error) {
    console.error(`send-push: ${(error as Error).message}`);
    return reply(500, { error: "send_failed" });
  }
}

function reply(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}
