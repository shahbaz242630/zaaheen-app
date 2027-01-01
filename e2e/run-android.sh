#!/bin/bash
# Starts an emulator and runs the flows in English and Arabic.
# Usage: run-android.sh <api level> <image type> <WIDTHxHEIGHT> <density> <font scale> <memory in MB>
set -euo pipefail
api=$1 image_type=$2 size=$3 density=$4 font_scale=$5 memory=$6
apk=apk/app-release.apk
sdk="$ANDROID_HOME/cmdline-tools/latest/bin"
image="system-images;android-${api};${image_type};x86_64"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
export MAESTRO_CLI_NO_ANALYTICS=1
# avdmanager and the emulator look in different default folders, so name one.
export ANDROID_AVD_HOME="$PWD/.avd"
mkdir -p "$ANDROID_AVD_HOME"

(yes 2> /dev/null || true) | "$sdk/sdkmanager" --install emulator "$image" > /dev/null
echo no | "$sdk/avdmanager" create avd --force --name e2e --package "$image"
# The screen is part of the phone itself: `wm size` silently caps a larger one.
cat >> "$ANDROID_AVD_HOME/e2e.avd/config.ini" << CONFIG
hw.lcd.width=${size%x*}
hw.lcd.height=${size#*x}
hw.lcd.density=$density
CONFIG
emulator -avd e2e -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect -memory "$memory" > emulator.log 2>&1 &
emulator_pid=$!

wait_for_boot() {
  local deadline=$((SECONDS + 300))
  until [ "$(timeout 10 adb shell getprop sys.boot_completed 2> /dev/null | tr -d '\r')" = 1 ]; do
    kill -0 "$emulator_pid" 2> /dev/null || { echo 'The emulator stopped:' >&2; tail -20 emulator.log >&2; exit 1; }
    [ "$SECONDS" -lt "$deadline" ] || { echo 'The emulator did not boot in 5 minutes.' >&2; exit 1; }
    sleep 2
  done
}

# The connection can drop for a moment after start-up, so ask more than once.
become_root() {
  local attempt
  for attempt in 1 2 3 4 5 6 7 8 9 10; do
    if timeout 20 adb root && timeout 30 adb wait-for-device && [ "$(timeout 10 adb shell id -u | tr -d '\r')" = 0 ]; then return; fi
    echo "Admin access not ready (try $attempt)."
    sleep 3
  done
  echo 'The phone never gave admin access.' >&2
  exit 1
}

# Prints the language the phone is really using, such as ar-rAE.
active_language() {
  local config
  config=$(adb shell am get-config | tr -d '\r')
  grep '^config:' <<< "$config" | grep -oE '[a-z]{2}-r[A-Z]{2}' | head -1 || true
}

set_language() {
  local wanted="${1%-*}-r${1#*-}" active attempt
  for attempt in 1 2 3; do
    become_root
    adb shell "settings put system system_locales $1; setprop persist.sys.locale $1"
    # Android writes settings to disk a moment later; restarting sooner loses them.
    sleep 5
    adb shell "sync; setprop sys.boot_completed 0; stop; sleep 2; start"
    wait_for_boot
    # The language can still change just after start-up, so let it settle.
    sleep 10
    active=$(active_language)
    echo "Attempt $attempt: wanted $wanted, phone uses ${active:-unknown}, saved $(adb shell settings get system system_locales | tr -d '\r')"
    if [ "$active" = "$wanted" ]; then
      adb shell input keyevent 82
      return
    fi
  done
  echo "The phone did not switch to $1." >&2
  exit 1
}

wait_for_boot
adb shell wm size | tr -d '\r' | grep -qx "Physical size: $size" || { adb shell wm size; echo "The screen is not $size." >&2; exit 1; }
# Hides "not responding" pop-ups from the phone's own apps, which can cover
# ours. If our app crashes, its screen is missing and the flow still fails.
adb shell settings put global hide_error_dialogs 1
adb shell settings put system font_scale "$font_scale"
adb install "$apk"

mkdir -p results
for language in en-US ar-AE; do
  set_language "$language"
  (cd results && maestro test "../e2e/flows/home-${language%-*}.yaml")
  # Maestro cannot take a screenshot on Android 7, so Android takes it.
  adb exec-out screencap -p > "results/home-${language%-*}.png"
done
