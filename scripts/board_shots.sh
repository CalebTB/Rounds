#!/usr/bin/env bash
# Takes the canvas screenshots of every built board, light and dark, in the
# iPhone simulator. Mac only, with Xcode. The pictures land in
# build/board_shots/light/ and build/board_shots/dark/, named by board.
# /board-shots puts them on the design canvases (docs/board-shots.md).
#
# Usage: scripts/board_shots.sh
# It uses the first of these simulators the Mac has, each 390x844 points,
# the boards' own frame: iPhone 17e, 16e, 14, 13. BOARD_SHOTS_DEVICE names
# another, such as an iPhone SE for V2TourLarge's small phone.
# BOARD_SHOTS_ONLY takes only the boards it names, comma-separated, light
# and dark by their own names. WEB_BASE is the website a release is built
# with, so the links and Settings' Privacy policy and Terms rows show as
# they do on a phone; the goldens are made without it.
set -euo pipefail

wanted="${BOARD_SHOTS_DEVICE:-iPhone 17e,iPhone 16e,iPhone 14,iPhone 13}"
udid=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
for name in sys.argv[1].split(","):
    found = [d["udid"] for runtime in devices.values() for d in runtime if d["name"] == name]
    if found:
        print(found[-1])
        break
' "$wanted")
if [ -z "$udid" ]; then
  echo "None of these simulators is installed: $wanted. Add one in Xcode, or set BOARD_SHOTS_DEVICE." >&2
  exit 1
fi

xcrun simctl boot "$udid" 2>/dev/null || true
xcrun simctl bootstatus "$udid" -b >/dev/null

rm -rf build/board_shots
flutter drive \
  --driver=test_driver/board_shots.dart \
  --target=integration_test/board_shots_test.dart \
  --dart-define=WEB_BASE="${WEB_BASE:-https://roundsapp.net}" \
  --dart-define=BOARD_SHOTS_ONLY="${BOARD_SHOTS_ONLY:-}" \
  -d "$udid"

count=$(find build/board_shots -name '*.png' | wc -l | tr -d ' ')
echo "$count screenshots in build/board_shots/"
