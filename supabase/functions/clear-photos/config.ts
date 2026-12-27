// clear-photos' settings, all from the Edge runtime's environment. None is
// ever written in the repo or logged.
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY  set by the Edge runtime
//   SEND_PUSH_SECRET  the function secret send-push already has: the
//                     database wakes both with it, so there is nothing more
//                     to set

export type Config = {
  supabaseUrl: string;
  serviceRoleKey: string;
  sendPushSecret: string | undefined;
};

export function readConfig(env: (name: string) => string | undefined): Config {
  return {
    supabaseUrl: env("SUPABASE_URL") ?? "",
    serviceRoleKey: env("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    sendPushSecret: env("SEND_PUSH_SECRET"),
  };
}
