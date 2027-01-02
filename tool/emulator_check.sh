#!/usr/bin/env bash
# emulator_check.sh app.apk out-dir : installs and opens the app on the running emulator, and fails if it crashes.
set -uo pipefail
apk=$1 out=$2 id=com.rbc15.rbc bad=0
mkdir -p "$out"
shot() { adb shell screencap -p /data/local/tmp/shot.png 2>/dev/null; adb pull /data/local/tmp/shot.png "$out/$1.png" >/dev/null; }
open() { adb shell am start -W -n "$id/.HostActivity" | tee -a "$out/start.txt"; }
alive() {
  [ -n "$(adb shell pidof $id | tr -d '\r')" ] || { echo "::error::$1: the app is not running"; bad=1; }
}

adb logcat -G 8M; adb logcat -c
adb install -r "$apk" || { echo "::error::does not install"; exit 1; }
# one grant for what newer Android asks at start, so the pictures show the app itself
adb shell pm grant $id android.permission.POST_NOTIFICATIONS 2>/dev/null

[ -n "${FONT:-}" ] && adb shell settings put system font_scale "$FONT"

open; sleep 25; shot 1-online; alive online
adb shell svc wifi disable; adb shell svc data disable
adb shell am force-stop $id; open; sleep 15; shot 2-offline; alive offline
timeout 300 adb shell monkey -p $id --throttle 150 --pct-syskeys 0 --pct-appswitch 2 --kill-process-after-error -s 7 1500 > "$out/monkey.txt" 2>&1
[ $? = 124 ] && { echo "::error::the taps hang"; bad=1; adb shell dumpsys activity activities | grep -iE "resumed|topActivity" | head; adb logcat -d | grep -vE "^-" | tail -60 | cut -c1-220; }
tail -3 "$out/monkey.txt"; shot 3-after-taps
# the Menu key must not leave an empty window that takes the touches
adb shell input keyevent MENU; sleep 2
adb shell dumpsys window | grep mCurrentFocus | grep -q AtchDlg && { echo "::error::the Menu key opened an empty window"; bad=1; }
# opened again after Android has thrown the process away in the background
adb shell input keyevent HOME; sleep 3; adb shell am kill $id; sleep 1
[ -z "$(adb shell pidof $id | tr -d '\r')" ] && echo "process was thrown away" || echo "::warning::the process stayed"
open; sleep 8; shot 4-again; alive again

adb logcat -d > "$out/log.txt"
adb logcat -b crash -d > "$out/crash.txt"
grep -E "^\*\* Monkey aborted|CRASH: $id|NOT RESPONDING: $id" "$out/monkey.txt" && bad=1
if grep -q "$id" "$out/crash.txt"; then echo "::error::crashed"; cat "$out/crash.txt"; bad=1; fi
echo "--- Dart errors"; grep "E/flutter\|E flutter" "$out/log.txt" | head -40
# the pictures in small, so they can be seen from the job log alone
pip install -q pillow 2>/dev/null || pip install -q --break-system-packages pillow
python3 - "$out" <<'PY'
import base64, glob, io, sys
from PIL import Image
shots = [Image.open(p).convert('RGB') for p in sorted(glob.glob(sys.argv[1] + '/*.png'))]
shots = [i.resize((270, i.height * 270 // i.width)) for i in shots]
sheet = Image.new('RGB', (280 * len(shots), max(i.height for i in shots)), '#888')
for n, i in enumerate(shots): sheet.paste(i, (280 * n, 0))
data = io.BytesIO(); sheet.save(data, 'WEBP', quality=60)
text = base64.b64encode(data.getvalue()).decode()
for n in range(0, len(text), 4000): print('PICTURE ' + text[n:n + 4000])
PY
exit $bad
