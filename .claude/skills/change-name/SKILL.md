---
description: Rename something everywhere it is referenced, such as the app, a table, a screen, a tab, a file or a command. Finds every use, waits for a yes, then changes them together.
argument-hint: [old name] [new name]
disable-model-invocation: true
---

Rename $0 to $1 across the repo. Nothing changes until Caleb says yes.

1. Run `python3 scripts/rename.py find "$0"` and show Caleb the result, kind by kind: what would change, what is report-only and why, and any place the name sits inside another word.
2. Wait for a yes. If he wants only some kinds changed, do those by hand and say what you skipped.
3. Run `python3 scripts/rename.py apply "$0" "$1"`. It changes code, strings, server code, docs and this setup, renames files and folders, and updates `docs/names.json`. The old name goes on the retired list.
4. Do the steps it reports as left, each the right way:
   - **database**: write a new migration that renames the table or function. Never edit an old one.
   - **platform**: change the display name in the iOS and Android projects. Leave the bundle id alone unless Caleb says otherwise; it can't change after the first store upload.
   - **design** and **mirrors**: list them for Caleb. They change at the source first.
   - **history**: leave past sprint notes as written.
5. Run `python3 scripts/check_all.py`, `flutter analyze` and `flutter test`. A retired name still in use fails the check: fix each one it lists.
6. Record the rename under "Names added or changed" in the sprint note.

For the app name, also tell Caleb what lives outside the repo: the store listings, the domain, the email sender name and the claude.ai docs.
