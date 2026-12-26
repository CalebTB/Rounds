import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { clearPhotos, MAX_BATCHES } from "./clear_photos.ts";
import type { PhotoFiles } from "./photo_files.ts";

/** Storage and the list, in memory. */
class FakeFiles implements PhotoFiles {
  readonly removed: string[] = [];
  refuses = false;
  constructor(readonly listed: string[], private readonly batch: number) {}
  due() {
    return Promise.resolve(this.listed.slice(0, this.batch));
  }
  remove(paths: string[]) {
    if (this.refuses) return Promise.reject(new Error("refused"));
    this.removed.push(...paths);
    return Promise.resolve();
  }
  cleared(paths: string[]) {
    for (const path of paths) this.listed.splice(this.listed.indexOf(path), 1);
    return Promise.resolve();
  }
}

const names = (count: number) => Array.from({ length: count }, (_, i) => `event/${i}.jpg`);

Deno.test("deletes every file due, batch after batch, and crosses each off", async () => {
  const files = new FakeFiles(names(5), 2);
  assertEquals(await clearPhotos(files), 5);
  assertEquals(files.removed, names(5));
  assertEquals(files.listed, []);
});

Deno.test("nothing due: asks once and deletes nothing", async () => {
  const files = new FakeFiles([], 2);
  assertEquals(await clearPhotos(files), 0);
  assertEquals(files.removed, []);
});

Deno.test("a file Storage didn't delete stays listed for the next wake", async () => {
  const files = new FakeFiles(names(3), 2);
  files.refuses = true;
  await assertRejects(() => clearPhotos(files));
  assertEquals(files.listed, names(3));
});

Deno.test("one wake ends, however long the list", async () => {
  const files = new FakeFiles(names(MAX_BATCHES + 3), 1);
  assertEquals(await clearPhotos(files), MAX_BATCHES);
  assertEquals(files.listed.length, 3);
});
