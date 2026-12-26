// The database's list of files to delete, and Storage, both as the service
// role with plain fetch. The key is only ever sent to SUPABASE_URL.

/** The private bucket, as 20261226020000_event_photos.sql makes it. */
export const BUCKET = "event-photos";

export interface PhotoFiles {
  /** The files to delete now, at most 1,000 (event_photo_files_due). */
  due(): Promise<string[]>;
  /** Deletes them from Storage. One already gone is no error. */
  remove(paths: string[]): Promise<void>;
  /** Crosses them off (event_photo_files_cleared). */
  cleared(paths: string[]): Promise<void>;
}

/** A call was refused or couldn't be made. It names the call, never a file. */
export class PhotoFilesError extends Error {
  constructor(readonly call: string, readonly status: number) {
    super(`${call} answered ${status}`);
  }
}

export class SupabasePhotoFiles implements PhotoFiles {
  private readonly base: string;
  private readonly headers: Record<string, string>;

  constructor(supabaseUrl: string, serviceRoleKey: string, private readonly fetcher: typeof fetch = fetch) {
    this.base = supabaseUrl.replace(/\/+$/, "");
    // Storage reads the key from the bearer, the database's API from apikey.
    // A new secret key (sb_secret_...) isn't a JWT: the gateway turns it
    // into one from apikey, so it goes there alone, as send-push sends it.
    this.headers = { apikey: serviceRoleKey, "Content-Type": "application/json" };
    if (serviceRoleKey.split(".").length === 3) this.headers["Authorization"] = `Bearer ${serviceRoleKey}`;
  }

  async due(): Promise<string[]> {
    const response = await this.call("event_photo_files_due", "POST", "/rest/v1/rpc/event_photo_files_due", {});
    const paths: unknown = await response.json().catch(() => null);
    if (!Array.isArray(paths) || paths.some((path) => typeof path !== "string")) {
      throw new PhotoFilesError("event_photo_files_due", response.status);
    }
    return paths;
  }

  async remove(paths: string[]): Promise<void> {
    const response = await this.call("storage remove", "DELETE", `/storage/v1/object/${BUCKET}`, { prefixes: paths });
    await response.body?.cancel();
  }

  async cleared(paths: string[]): Promise<void> {
    const response = await this.call(
      "event_photo_files_cleared",
      "POST",
      "/rest/v1/rpc/event_photo_files_cleared",
      { paths },
    );
    await response.body?.cancel();
  }

  private async call(name: string, method: string, path: string, body: unknown): Promise<Response> {
    let response: Response;
    try {
      response = await this.fetcher(`${this.base}${path}`, {
        method,
        headers: this.headers,
        body: JSON.stringify(body),
      });
    } catch {
      throw new PhotoFilesError(name, 0);
    }
    if (!response.ok) {
      await response.body?.cancel();
      throw new PhotoFilesError(name, response.status);
    }
    return response;
  }
}
