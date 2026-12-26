---
description: Once built screens ship in a store release, take their screenshots in the iPhone simulator on Caleb's Mac and swap their boards on the feature canvases for them.
argument-hint: [release, such as v1.5.0, or board names]
disable-model-invocation: true
---

Swap shipped boards for screenshots of the app: $ARGUMENTS

`docs/board-shots.md` says why and how. A board becomes a screenshot only once its screen is in a release on the App Store or Google Play (Caleb, Dec 12, 2026). A board still being built, or built but not shipped, stays a mock.

1. **Which boards.** From `docs/built-boards.json`, the boards whose screen is in the named release (or the boards named) and whose `canvas` is null. Then the ones already swapped that the release changed: their new pictures differ from the last release's. Check the release in `docs/releases/` and `docs/HANDOFF.md`: it reached a store, not just a tag. If it didn't, stop and say so.
2. **Branch.** Cut `board-shots/<release>` from `dev`, or use the branch the session was given.
3. **Screenshots, on the Mac.** Start a Remote Control session in Caleb's Rounds folder. It fetches this branch into a worktree of its own under the Rounds folder, never touching Caleb's checkout, runs `scripts/board_shots.sh` there, copies `build/board_shots/` to the Rounds folder's own `build/board_shots/`, and removes the worktree. Then end the session and bring the pictures into the thread with the folder tools. Look at each one: the whole screen drawn, the board's state, nothing cut off.
4. **Keep a copy** in the project files, under `board-shots/<release>/light/` and `dark/`.
5. **Find each board's canvas.** Each feature has its own canvas, "Rounds · <Feature>", and every board keeps its file name there. Find the canvas that holds the board. If a board isn't on any canvas yet, leave it and say so.
6. **Swap each board, one canvas at a time.** Whoever owns a canvas's layout owns its `project/canvas.json`; this command changes only the board's own file, its title and its page.
   - Upload the picture to that canvas (`upload_asset`) and note its `/_blob/` url.
   - Read the board's file, then write it again as the picture alone, keeping the file name and the frame's size (below). Publish only that file, from the live version.
   - Read `project/canvas.json` right before, and change only the board's `title`: add " · app" at its end. A board on the Planned page moves to In the app, light with its dark twin below. Use `edit_version` with the live version, so a clash is refused rather than overwritten.
7. **Record it.** In `docs/built-boards.json`, set each swapped board's `shipped` to the release and `canvas` to its canvas's name. Run `python3 scripts/check_all.py`.
8. **Pull request** into `dev` (`--base dev`), titled "Board shots · <release>": which boards became screenshots, on which canvases, and any left as mocks and why.

The board's file, as the picture alone (390 by 844, the boards' frame; the simulator's picture is the same shape):

```html
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>[the board's title] · app</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<style>
body{margin:0}
</style>
</helmet>
<div style="width: 390px; height: 844px; overflow: hidden">
<img src="/_blob/[id]" alt="[the board's title], as the app shows it in [release]" style="width: 390px; height: 844px; object-fit: cover; display: block">
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":390,"height":844}}'>
class Component extends DCLogic {
renderVals() {
return {};
}
}
</script>
</body>
</html>
```

The board's mock stays in `design/` and in the canvas's version history. Never edit `design/`. Motion boards and boards of the phone's own screens keep their mocks.
