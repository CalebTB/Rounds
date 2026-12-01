// send-push's settings, all from the Edge runtime's environment. None is
// ever written in the repo or logged.
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY  set by the Edge runtime
//   SEND_PUSH_SECRET          a function secret; the same value as the Vault
//                             secret send_push_secret
//   FIREBASE_SERVICE_ACCOUNT  a function secret: the Firebase service
//                             account's JSON key. Unset: LogSender

export type Config = {
  supabaseUrl: string | undefined;
  serviceRoleKey: string | undefined;
  sendPushSecret: string | undefined;
  firebaseServiceAccount: string | undefined;
};

export function readConfig(env: (name: string) => string | undefined): Config {
  return {
    supabaseUrl: env("SUPABASE_URL"),
    serviceRoleKey: env("SUPABASE_SERVICE_ROLE_KEY"),
    sendPushSecret: env("SEND_PUSH_SECRET"),
    firebaseServiceAccount: env("FIREBASE_SERVICE_ACCOUNT"),
  };
}
