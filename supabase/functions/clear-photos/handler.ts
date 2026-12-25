// The request: a POST from the database's kick_clear_photos carrying the
// secret it shares with send-push. Anything else is refused before any
// work. Its body is ignored: what to delete comes from the database alone.
// Answers with how many files it deleted, never with their names.

import { SECRET_HEADER, secretMatches } from "../send-push/secret.ts";

export type HandlerDeps = {
  /** SEND_PUSH_SECRET. Unset refuses everyone. */
  secret: string | undefined;
  /** One wake's work: how many files it deleted. */
  run: () => Promise<number>;
};

export async function handle(request: Request, deps: HandlerDeps): Promise<Response> {
  if (!secretMatches(request.headers.get(SECRET_HEADER), deps.secret)) {
    return reply(401, { error: "unauthorized" });
  }
  if (request.method !== "POST") {
    return reply(405, { error: "method_not_allowed" });
  }
  try {
    return reply(200, { deleted: await deps.run() });
  } catch (error) {
    console.error(`clear-photos: ${(error as Error).message}`);
    return reply(500, { error: "clear_failed" });
  }
}

function reply(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}
