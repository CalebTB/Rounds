#!/usr/bin/env bash
# Takes the canvas screenshots of every built board, light and dark, in the
# iPhone simulator. Mac only, with Xcode. The pictures land in
# build/board_shots/light/ and build/board_shots/dark/, named by board.
# /board-shots puts them on the design canvases (docs/board-shots.md).
#
# Usage: scripts/board_shots.sh
# BOARD_SHOTS_DEVICE names another simulator; the default, iPhone 16e, is
# 390x844 points, the boards' own frame.
set -euo pipefail

device="${BOARD_SHOTS_DEVICE:-iPhone 16e}"
udid=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
found = [d["udid"] for runtime in devices.values() for d in runtime if d["name"] == sys.argv[1]]
print(found[-1] if found else "")
' "$device")
if [ -z "$udid" ]; then
  echo "No \"$device\" simulator. Add one in Xcode, or set BOARD_SHOTS_DEVICE." >&2
  exit 1
fi

xcrun simctl boot "$udid" 2>/dev/null || true
xcrun simctl bootstatus "$udid" -b >/dev/null

rm -rf build/board_shots
flutter drive \
  --driver=test_driver/board_shots.dart \
  --target=integration_test/board_shots_test.dart \
  -d "$udid"

count=$(find build/board_shots -name '*.png' | wc -l | tr -d ' ')
echo "$count screenshots in build/board_shots/"
