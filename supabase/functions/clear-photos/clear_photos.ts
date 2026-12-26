// One wake: the files due, deleted and crossed off, a batch at a time.

import type { PhotoFiles } from "./photo_files.ts";

/** The most batches in one wake, so it always ends. The next wake goes on. */
export const MAX_BATCHES = 10;

/**
 * Deletes every file due and returns how many. A file is crossed off only
 * after Storage has deleted it, so a wake that fails part way leaves the
 * rest listed for the next one. Two wakes at once may both delete a file,
 * which does no harm.
 */
export async function clearPhotos(files: PhotoFiles): Promise<number> {
  let deleted = 0;
  for (let batch = 0; batch < MAX_BATCHES; batch++) {
    const due = await files.due();
    if (due.length === 0) break;
    await files.remove(due);
    await files.cleared(due);
    deleted += due.length;
  }
  return deleted;
}
