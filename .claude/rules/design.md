---
paths:
  - "design/**"
---

# Design files

- Everything under `design/` is read-only. A hook blocks the edit.
- If the code and a board disagree, the board is right. If the board looks wrong, stop and say so; don't change either to match.
- The exception is a board that has shipped (`docs/built-boards.json`, `shipped` set): its look comes from the app and its goldens in `test/goldens/`, and the board HTML here stays only as history (`docs/board-shots.md`).
- `design/README.md` says how to read a board. The 390, 844, 54 and 34 pixel values are the artboard, not the app.
