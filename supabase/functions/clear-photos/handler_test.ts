import { assertEquals } from "jsr:@std/assert@1";
import { SECRET_HEADER } from "../send-push/secret.ts";
import { readConfig } from "./config.ts";
import { handle } from "./handler.ts";

const URL_ = "https://project.supabase.co/functions/v1/clear-photos";
const SHARED = "shared";

function deps(secret: string | undefined = SHARED, run?: () => Promise<number>) {
  let runs = 0;
  return {
    get runs() {
      return runs;
    },
    secret,
    run: () => {
      runs++;
      return run ? run() : Promise.resolve(4);
    },
  };
}

const post = (secret?: string) =>
  new Request(URL_, { method: "POST", body: "{}", headers: secret ? { [SECRET_HEADER]: secret } : {} });

Deno.test("the database's call does the work and says how much", async () => {
  const response = await handle(post(SHARED), deps());
  assertEquals(response.status, 200);
  assertEquals(await response.json(), { deleted: 4 });
});

Deno.test("no secret, a wrong one, or none set: refused before any work", async () => {
  for (const [given, set] of [[undefined, SHARED], ["other", SHARED], [SHARED, ""]] as const) {
    const d = deps(set);
    const response = await handle(post(given), d);
    assertEquals(response.status, 401);
    await response.body?.cancel();
    assertEquals(d.runs, 0);
  }
});

Deno.test("only a POST", async () => {
  const d = deps();
  const response = await handle(new Request(URL_, { headers: { [SECRET_HEADER]: SHARED } }), d);
  assertEquals(response.status, 405);
  await response.body?.cancel();
  assertEquals(d.runs, 0);
});

Deno.test("a failure answers 500 and names nothing", async () => {
  const response = await handle(post(SHARED), deps(SHARED, () => Promise.reject(new Error("down"))));
  assertEquals(response.status, 500);
  assertEquals(await response.json(), { error: "clear_failed" });
});

Deno.test("the settings come from the runtime, with send-push's secret", () => {
  const env: Record<string, string> = { SUPABASE_URL: "u", SUPABASE_SERVICE_ROLE_KEY: "k", SEND_PUSH_SECRET: "s" };
  assertEquals(readConfig((name) => env[name]), { supabaseUrl: "u", serviceRoleKey: "k", sendPushSecret: "s" });
  assertEquals(readConfig(() => undefined), { supabaseUrl: "", serviceRoleKey: "", sendPushSecret: undefined });
});
