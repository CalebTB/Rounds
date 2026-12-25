// apple-notices' settings. It needs no secret of its own: what Apple sends
// is proven with Apple's public root certificate (apple_root.ts), and the
// database is reached with the key the Edge runtime sets.
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY  set by the Edge runtime. Never
//                                            written in the repo or logged

/** The app's bundle id (docs/names.json, app.bundle_id). It can't change once the app is in the stores. */
export const BUNDLE_ID = "com.calebbyers.rounds";

/** The most a request may hold. Apple's notices are a few thousand bytes. */
export const MAX_BODY_BYTES = 128 * 1024;

export type Config = {
  supabaseUrl: string | undefined;
  serviceRoleKey: string | undefined;
};

export function readConfig(env: (name: string) => string | undefined): Config {
  return {
    supabaseUrl: env("SUPABASE_URL"),
    serviceRoleKey: env("SUPABASE_SERVICE_ROLE_KEY"),
  };
}
