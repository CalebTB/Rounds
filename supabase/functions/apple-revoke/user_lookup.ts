// Who is calling: the user behind the caller's JWT, read from Supabase Auth
// (GET /auth/v1/user), and whether they have an Apple identity. Never logs
// the JWT.

export type Caller =
  | { kind: "none" }
  | { kind: "user"; hasApple: boolean };

type AuthUser = {
  id?: unknown;
  identities?: Array<{ provider?: unknown } | null> | null;
  app_metadata?: { provider?: unknown; providers?: unknown } | null;
};

/** True when the user has signed in with Apple, by identities or app_metadata. */
export function hasAppleIdentity(user: AuthUser): boolean {
  if (Array.isArray(user.identities) && user.identities.some((identity) => identity?.provider === "apple")) {
    return true;
  }
  const meta = user.app_metadata ?? {};
  if (Array.isArray(meta.providers) && meta.providers.includes("apple")) return true;
  return meta.provider === "apple";
}

/** The caller, or kind "none" when Auth doesn't answer 2xx with a user. */
export async function lookupCaller(
  fetchFn: typeof fetch,
  supabaseUrl: string,
  apiKey: string,
  jwt: string,
): Promise<Caller> {
  let response: Response;
  try {
    response = await fetchFn(`${supabaseUrl.replace(/\/+$/, "")}/auth/v1/user`, {
      headers: { Authorization: `Bearer ${jwt}`, apikey: apiKey },
    });
  } catch {
    return { kind: "none" };
  }
  if (!response.ok) {
    await response.body?.cancel();
    return { kind: "none" };
  }
  let user: AuthUser | null;
  try {
    user = await response.json();
  } catch {
    return { kind: "none" };
  }
  if (!user || typeof user.id !== "string" || user.id === "") return { kind: "none" };
  return { kind: "user", hasApple: hasAppleIdentity(user) };
}
