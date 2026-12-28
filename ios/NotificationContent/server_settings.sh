#!/bin/sh
# Writes the server's address and the app's publishable key into the
# notification extension, from the settings the app itself is built with
# (act-1, Decided 18): the values `--dart-define-from-file` passes, which
# Flutter hands Xcode as DART_DEFINES, each one base64 of NAME=value.
#
# The build fails when they are missing. A build of a test (board shots)
# is let through with none: its extension can only say an answer didn't
# go through.
set -eu

url=""
key=""
old_ifs=$IFS
IFS=','
for entry in ${DART_DEFINES:-}; do
  pair=$(printf '%s' "$entry" | base64 --decode 2>/dev/null || true)
  case "$pair" in
    SUPABASE_URL=*) url=${pair#SUPABASE_URL=} ;;
    SUPABASE_PUBLISHABLE_KEY=*) key=${pair#SUPABASE_PUBLISHABLE_KEY=} ;;
  esac
done
IFS=$old_ifs

if [ -z "$url" ] || [ -z "$key" ]; then
  case "${FLUTTER_TARGET:-}" in
    *integration_test/* | *test_driver/*)
      echo "warning: NotificationContent is built with no server settings, for a test."
      ;;
    *)
      echo "error: SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY are not set, so the notification's answers have no server. Build with --dart-define-from-file, as the app is." >&2
      exit 1
      ;;
  esac
fi

out="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/Server.plist"
mkdir -p "$(dirname "$out")"
rm -f "$out"
plutil -create xml1 "$out"
plutil -insert SupabaseUrl -string "$url" "$out"
plutil -insert SupabasePublishableKey -string "$key" "$out"
