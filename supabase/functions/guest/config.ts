// guest's settings, all from the Edge runtime's environment. None is ever
// written in the repo or logged.
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY  set by the Edge runtime
//   TURNSTILE_SECRET_KEY  a function secret: the Turnstile widget's secret.
//                         Unset, every answer is refused (not_configured)
//   WEB_BASE              the site's address, https://roundsapp.net, the
//                         same setting the app reads. The only origin a
//                         browser may call from; several may be given,
//                         separated by commas (a local stack's page)

export type Config = {
  supabaseUrl: string | undefined;
  serviceRoleKey: string | undefined;
  turnstileSecret: string | undefined;
  webBase: string | undefined;
};

export function readConfig(env: (name: string) => string | undefined): Config {
  return {
    supabaseUrl: env("SUPABASE_URL"),
    serviceRoleKey: env("SUPABASE_SERVICE_ROLE_KEY"),
    turnstileSecret: env("TURNSTILE_SECRET_KEY"),
    webBase: env("WEB_BASE"),
  };
}
