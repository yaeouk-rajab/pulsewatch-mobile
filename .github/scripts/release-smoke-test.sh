#!/usr/bin/env bash
# Installs the signed release APK on the running emulator, launches it and
# fails if the app is not running and in the foreground, or has crashed.
#
# usage: release-smoke-test.sh <apk> <package> <version-name>
set -euo pipefail

apk=$1 pkg=$2 version=$3

adb install "$apk"
adb shell dumpsys package "$pkg" | grep -q "versionName=${version}\$"
# Granted here only so the notification prompt does not cover the app.
adb shell pm grant "$pkg" android.permission.POST_NOTIFICATIONS || true
adb logcat -c
adb shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1

focused=""
for _ in $(seq 1 30); do
  if adb shell dumpsys window | grep -m1 mCurrentFocus | grep -q "$pkg"; then
    focused=yes
    break
  fi
  sleep 1
done
sleep 6

if [ -z "$focused" ] || ! adb shell pidof "$pkg" >/dev/null ||
  adb logcat -d -b crash | grep -q "$pkg"; then
  echo "FAIL: $pkg did not start cleanly" >&2
  adb logcat -d -t 200 >&2
  exit 1
fi
echo "PASS: $pkg $version is installed, running and in the foreground"
