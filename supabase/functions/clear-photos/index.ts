// clear-photos: deletes the files of event photos that are gone (photos-1,
// 20261226020000_event_photos.sql). Woken by the database; see README.md.

import { readConfig } from "./config.ts";
import { clearPhotos } from "./clear_photos.ts";
import { handle } from "./handler.ts";
import { SupabasePhotoFiles } from "./photo_files.ts";

const config = readConfig((name) => Deno.env.get(name));

Deno.serve((request) =>
  handle(request, {
    secret: config.sendPushSecret,
    run: () => clearPhotos(new SupabasePhotoFiles(config.supabaseUrl, config.serviceRoleKey)),
  })
);
