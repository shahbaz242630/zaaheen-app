#!/bin/bash
# Starts an iPhone simulator and runs the flows in English and Arabic.
# Usage: run-ios.sh <device name> <iOS major version> <text size>
set -euo pipefail
device=$1 ios=$2 text_size=$3
app=$(find "$PWD/app" -maxdepth 1 -name '*.app' | head -1)
export MAESTRO_CLI_NO_ANALYTICS=1
# GitHub's Macs can take minutes to start Maestro's helper on an iPhone (milliseconds).
export MAESTRO_DRIVER_STARTUP_TIMEOUT=420000

udid=$(xcrun simctl list devices available --json | jq -r --arg name "$device" --arg ios "iOS-$ios-" '
  [.devices | to_entries[] | select(.key | contains($ios)) | .key as $runtime
   | .value[] | select(.name == $name) | {udid, $runtime}] | sort_by(.runtime) | last | .udid // empty')
[ -n "$udid" ] || { echo "No $device with iOS $ios on this machine." >&2; xcrun simctl list devices available >&2; exit 1; }

xcrun simctl boot "$udid"
xcrun simctl bootstatus "$udid" -b
xcrun simctl ui "$udid" content_size "$text_size"
xcrun simctl install "$udid" "$app"

set_language() {
  xcrun simctl spawn "$udid" defaults write 'Apple Global Domain' AppleLanguages -array "$1"
  xcrun simctl spawn "$udid" defaults write 'Apple Global Domain' AppleLocale -string "${1/-/_}"
  xcrun simctl shutdown "$udid"
  xcrun simctl boot "$udid"
  xcrun simctl bootstatus "$udid" -b
  local active
  active=$(xcrun simctl spawn "$udid" defaults read 'Apple Global Domain' AppleLanguages)
  echo "Wanted $1, iPhone uses: $(tr -d '\n' <<< "$active")"
  grep -q -- "$1" <<< "$active" || { echo "The iPhone did not switch to $1." >&2; exit 1; }
}

mkdir -p results
for language in en-US ar-AE; do
  set_language "$language"
  (cd results && maestro --device "$udid" test "../e2e/flows/home-${language%-*}.yaml")
  xcrun simctl io "$udid" screenshot "results/home-${language%-*}.png"
done
