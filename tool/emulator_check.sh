#!/usr/bin/env bash
# emulator_check.sh app.apk out-dir : installs and opens the app on the running emulator, and fails if it crashes.
set -uo pipefail
apk=$1 out=$2 id=com.rbc15.rbc bad=0
mkdir -p "$out"
shot() { adb exec-out screencap -p > "$out/$1.png"; }
open() { adb shell am start -W -n "$id/.HostActivity" | tee -a "$out/start.txt"; }
alive() {
  [ -n "$(adb shell pidof $id | tr -d '\r')" ] || { echo "::error::$1: the app is not running"; bad=1; }
}

adb logcat -G 8M; adb logcat -c
adb install -r "$apk" || { echo "::error::does not install"; exit 1; }
# one grant for what newer Android asks at start, so the pictures show the app itself
adb shell pm grant $id android.permission.POST_NOTIFICATIONS 2>/dev/null

open; sleep 25; shot 1-online; alive online
adb shell svc wifi disable; adb shell svc data disable
adb shell am force-stop $id; open; sleep 15; shot 2-offline; alive offline
adb shell monkey -p $id --throttle 150 --pct-syskeys 0 --pct-appswitch 2 --kill-process-after-error -s 7 1500 > "$out/monkey.txt" 2>&1
tail -3 "$out/monkey.txt"; shot 3-after-taps
# opened again after Android has thrown the process away
adb shell am kill $id; open; sleep 8; shot 4-again; alive again

adb logcat -d > "$out/log.txt"
adb logcat -b crash -d > "$out/crash.txt"
grep -E "^\*\* Monkey aborted|CRASH: $id|NOT RESPONDING: $id" "$out/monkey.txt" && bad=1
if grep -q "$id" "$out/crash.txt"; then echo "::error::crashed"; cat "$out/crash.txt"; bad=1; fi
echo "--- Dart errors"; grep "E/flutter\|E flutter" "$out/log.txt" | head -40
exit $bad
