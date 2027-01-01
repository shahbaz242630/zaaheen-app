#!/bin/bash
# Opens the app on one iPhone simulator in one language.
# Usage: run-ios.sh <device name> <iOS major version> <text size> <language>
set -euo pipefail
device=$1 ios=$2 text_size=$3 language=$4
app=$(find "$PWD/app" -maxdepth 1 -name '*.app' | head -1)
export MAESTRO_CLI_NO_ANALYTICS=1
# Longer than the limit below, so a helper that never starts counts as a hang.
export MAESTRO_DRIVER_STARTUP_TIMEOUT=900000
readonly HUNG=142

# Runs a command with a time limit in seconds; a hang ends with status 142.
limiter="$PWD/e2e/limit.pl"
limit() { perl "$limiter" "$@"; }

udid=$(xcrun simctl list devices available --json | jq -r --arg name "$device" --arg ios "iOS-$ios-" '
  [.devices | to_entries[] | select(.key | contains($ios)) | .key as $runtime
   | .value[] | select(.name == $name) | {udid, $runtime}] | sort_by(.runtime) | last | .udid // empty')
[ -n "$udid" ] || { echo "No $device with iOS $ios on this machine." >&2; xcrun simctl list devices available >&2; exit 1; }

start() { limit 60 xcrun simctl boot "$udid" && limit 360 xcrun simctl bootstatus "$udid" -b > /dev/null; }

prepare() {
  # Still running if the other language has just been tested.
  limit 60 xcrun simctl shutdown "$udid" 2> /dev/null || true
  start || return
  limit 60 xcrun simctl spawn "$udid" defaults write 'Apple Global Domain' AppleLanguages -array "$language" || return
  limit 60 xcrun simctl spawn "$udid" defaults write 'Apple Global Domain' AppleLocale -string "${language/-/_}" || return
  limit 60 xcrun simctl shutdown "$udid" || return
  start || return
  limit 60 xcrun simctl ui "$udid" content_size "$text_size" || return
  limit 120 xcrun simctl install "$udid" "$app"
}

# A failed check is final. Only a hang, which is the machine and not the app,
# gets a second try, on a wiped simulator.
mkdir -p results
for attempt in 1 2; do
  echo "Attempt $attempt: $device, $language, started $(date -u +%T)"
  status=0
  prepare || status=$?
  if [ "$status" = 0 ]; then
    echo "iPhone ready $(date -u +%T)"
    (cd results && limit 480 maestro --device "$udid" test "../e2e/flows/home-${language%-*}.yaml") || status=$?
  fi
  limit 60 xcrun simctl io "$udid" screenshot "results/home-${language%-*}.png" || true
  [ "$status" = "$HUNG" ] || exit "$status"
  echo "The simulator hung at $(date -u +%T)." >&2
  limit 60 xcrun simctl shutdown "$udid" || true
  limit 60 xcrun simctl erase "$udid" || true
done
exit 1
