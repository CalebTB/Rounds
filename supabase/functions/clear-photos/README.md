# clear-photos

Deletes the files of event photos that are gone, from Storage's private bucket `event-photos` (photos-1, `supabase/migrations/20261226020000_event_photos.sql`).

A row in `storage.objects` can't be deleted with SQL without leaving its file behind, so the database can't do this itself. When a photo goes, however it goes (removed, or with its event, its group or its adder's account), the trigger `event_photos_to_trash` lists its two files in `event_photo_trash` and `kick_clear_photos()` wakes this function through `pg_net`. The `pg_cron` job `clear_event_photos` wakes it again every 15 minutes while any file is due, so a wake that fails is made up for.

Each wake reads the files due (`event_photo_files_due`, 1,000 at a time), deletes them through the Storage API, then marks them deleted (`event_photo_files_cleared`). Their rows stay, so a removed photo's id is never used again. It takes nothing from the request and answers `{"deleted": <count>}`.

Nobody can open a photo's files from the moment its row is gone, whether or not this has run: Storage's read policy asks for the row. A link made before then works until the file is deleted.

## Turning it on

There is nothing to set up where pushes already work. The database finds it beside send-push: it takes the Vault secrets `send_push_url` and `send_push_secret` (`supabase/functions/send-push/README.md`) and changes the address's last part to `clear-photos`. The function checks the same `SEND_PUSH_SECRET`. `verify_jwt = false` comes from `supabase/config.toml`, because the database calls it without a JWT.

Where those secrets aren't set, as on the local stack, nothing wakes it and the files wait in `event_photo_trash`:

```sql
select count(*) from public.event_photo_trash where cleared_at is null;
```

## Tests

`deno test` in this folder.
