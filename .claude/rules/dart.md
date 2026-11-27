---
paths:
  - "lib/**/*.dart"
---

# Dart and Flutter rules

- Values come from the theme, which is generated from `design/tokens.json`. Never write a colour, text style, space, radius, size, curve or duration in a widget. `scripts/check_dart.py` rejects it.
- Token names stay the same in Dart, in camelCase: `space-4` is `space4`, `duration-base` is `durationBase`, `ease-settle` is `easeSettle`.
- No fixed widths or heights, and no sizing from the screen width. Use flexible layouts, minimum sizes and padding.
- Never check whether the theme is dark. Both themes carry the same names.
- Words on screen come from the strings file. The app name comes from the app config.
- A file does one job and stays under the line limit in `scripts/guard_config.json`. Split by job: screen, parts of the screen, state, repository, model.
- A widget never calls Supabase. Screens read state; state calls a repository; the repository is the only code that knows the table names.
- Depend on interfaces for anything that will change: auth, the clock, the share sheet, storage.
- Use the phone's own date, time, photo, camera, file and share screens, and its own permission prompts.
- Motion: curve and duration tokens only, text never changes size, and Reduce Motion gets the fast crossfade.
- Don't leave unused code, and don't delete code you didn't write without asking. `/prune` handles removal.
