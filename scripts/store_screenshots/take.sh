#!/usr/bin/env bash
# Takes the raw App Store screenshots in a 6.9-inch iPhone simulator, light,
# with the status bar at 9:41 and full bars. Mac only, with Xcode. The
# pictures land in build/store_shots/, 1320 x 2868.
#
# Usage: scripts/store_screenshots/take.sh
# STORE_SHOTS_DEVICE names another simulator.
set -euo pipefail

wanted="${STORE_SHOTS_DEVICE:-iPhone 17 Pro Max}"
udid=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
found = [d["udid"] for runtime in devices.values() for d in runtime if d["name"] == sys.argv[1]]
print(found[-1] if found else "")
' "$wanted")
if [ -z "$udid" ]; then
  echo "This simulator is not installed: $wanted. Add it in Xcode, or set STORE_SHOTS_DEVICE." >&2
  exit 1
fi

xcrun simctl boot "$udid" 2>/dev/null || true
xcrun simctl bootstatus "$udid" -b >/dev/null
# A simulator can start on 24-hour time, which the clock and the app's own
# times follow. It reads the setting as it starts, so it is started again.
if [ "$(xcrun simctl spawn "$udid" defaults read -g AppleICUForce24HourTime 2>/dev/null)" = 1 ]; then
  xcrun simctl spawn "$udid" defaults write -g AppleICUForce24HourTime -bool false
  xcrun simctl shutdown "$udid"
  xcrun simctl bootstatus "$udid" -b >/dev/null
fi
xcrun simctl ui "$udid" appearance light
xcrun simctl status_bar "$udid" override --time 9:41 --batteryState discharging \
  --batteryLevel 100 --wifiBars 3 --cellularMode active --cellularBars 4

out=build/store_shots
mkdir -p "$out"
# flutter drive does not print the app's own lines, so they are read from the
# simulator's log.
marks=$(mktemp -u)
mkfifo "$marks"
while IFS= read -r line; do
  case "$line" in
    *"flutter: STORE_SHOT "*)
      echo "$line"
      sleep 1
      xcrun simctl io "$udid" screenshot --type=png \
        "$out/$(echo "${line##*STORE_SHOT }" | tr -d '\r')".png
      ;;
  esac
done <"$marks" &
xcrun simctl spawn "$udid" log stream --style compact \
  --predicate 'process == "Runner" AND eventMessage CONTAINS "STORE_SHOT "' \
  >"$marks" 2>/dev/null &
stream=$!
trap 'kill "$stream" 2>/dev/null || true; rm -f "$marks"' EXIT

flutter drive \
  --driver=test_driver/board_shots.dart \
  --target=integration_test/store_shots_test.dart \
  -d "$udid"

xcrun simctl status_bar "$udid" clear
ls -1 "$out"
