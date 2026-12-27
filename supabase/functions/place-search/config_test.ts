import { assertEquals } from "jsr:@std/assert@1";
import { apiKeyFrom, readConfig } from "./config.ts";

const env = (values: Record<string, string>) => (name: string) => values[name];

Deno.test("the settings come from the environment", () => {
  assertEquals(
    readConfig(
      env({ SUPABASE_URL: "http://supabase.test", SUPABASE_ANON_KEY: "public", GEOAPIFY_API_KEY: " made-up \n" }),
    ),
    { supabaseUrl: "http://supabase.test", apiKey: "public", geoapifyKey: "made-up" },
  );
});

Deno.test("an unset or empty setting is no setting", () => {
  assertEquals(readConfig(env({})), { supabaseUrl: undefined, apiKey: undefined, geoapifyKey: undefined });
  assertEquals(readConfig(env({ GEOAPIFY_API_KEY: "  " })).geoapifyKey, undefined);
});

Deno.test("the public key is the anon key, or the default of the new keys", () => {
  assertEquals(apiKeyFrom(env({ SUPABASE_ANON_KEY: "anon", SUPABASE_PUBLISHABLE_KEYS: '{"default":"new"}' })), "anon");
  assertEquals(apiKeyFrom(env({ SUPABASE_PUBLISHABLE_KEYS: '{"default":"new"}' })), "new");
  assertEquals(apiKeyFrom(env({ SUPABASE_PUBLISHABLE_KEYS: '{"app":"first"}' })), "first");
  assertEquals(apiKeyFrom(env({ SUPABASE_PUBLISHABLE_KEYS: "not json" })), undefined);
  assertEquals(apiKeyFrom(env({})), undefined);
});

Deno.test("the service key is never read", () => {
  const asked: string[] = [];
  readConfig((name) => {
    asked.push(name);
    return undefined;
  });
  assertEquals(asked.includes("SUPABASE_SERVICE_ROLE_KEY"), false);
});
