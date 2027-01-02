#!/usr/bin/env bash
# update_check.sh old.apk out-dir [abi-to-force] : opens an older signed build on the running emulator and lets the app
# update itself to the release that is live, tapping through Android's own dialogs. Then tries both live files directly.
set -uo pipefail
old=$1 out=$2 id=com.rbc15.rbc; mkdir -p "$out"
n=0
shot() { n=$((n+1)); adb shell screencap -p /data/local/tmp/s.png; adb pull /data/local/tmp/s.png "$out/$(printf %02d $n)-$1.png" >/dev/null; }
code() { adb shell dumpsys package $id | grep -m1 -o 'versionCode=[0-9]*'; }
tap_text() { # the first system button whose text matches
  adb shell uiautomator dump /data/local/tmp/u.xml >/dev/null 2>&1; adb pull /data/local/tmp/u.xml "$out/u.xml" >/dev/null 2>&1
  python3 - "$out/u.xml" "$1" <<'PY'
import re, subprocess, sys
try: x = open(sys.argv[1]).read()
except OSError: sys.exit(1)
print('on screen:', [t for t in re.findall(r' text="([^"]+)"', x)][:14])
for node in re.findall(r'<node [^>]*>', x):
    t = re.search(r' text="([^"]*)"', node)[1]
    if re.fullmatch(sys.argv[2], t, re.I):
        a, b, c, d = map(int, re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', node).groups())
        print('tap', t); subprocess.run(['adb', 'shell', 'input', 'tap', str((a + c) // 2), str((b + d) // 2)]); sys.exit(0)
sys.exit(1)
PY
}
tap_gold() { # the app's own gold button
  adb exec-out screencap -p > /tmp/g.png 2>/dev/null
  python3 - <<'PY'
import subprocess
from PIL import Image
i = Image.open('/tmp/g.png').convert('RGB'); w, h = i.size; GOLD = (0xF4, 0xB4, 0x00)
ys = [y for y in range(0, h, 4) if all(abs(p - q) < 12 for p, q in zip(i.getpixel((w // 6, y)), GOLD))]
print('gold rows', len(ys))
if ys: subprocess.run(['adb', 'shell', 'input', 'tap', str(w // 2), str(ys[len(ys) // 2])])
PY
}
pip install -q pillow 2>/dev/null || pip install -q --break-system-packages pillow
adb logcat -G 8M; adb install "$old" || exit 1
echo "before: $(code)"
adb shell pm grant $id android.permission.POST_NOTIFICATIONS 2>/dev/null
adb shell am start -W -n $id/.HostActivity >/dev/null; sleep 30; shot open
tap_gold; sleep 100; shot downloaded
tap_gold; sleep 5; shot permission
tap_text 'Allow from this source' || tap_text '.*unknown.*'; sleep 2; adb shell input keyevent BACK; sleep 6; shot back
if [ -n "${CANCEL_FIRST:-}" ]; then # say no to Android's installer, then use the app's second way
  tap_text 'Cancel' || adb shell input keyevent BACK; sleep 4; shot cancelled
  tap_gold; sleep 12; shot second-way
fi
for i in 1 2 3 4 5; do
  tap_text 'Update|Install|Update anyway|Install anyway|More details|Continue' && { sleep 10; shot dialog; } || { sleep 4; }
done
sleep 10; shot end
echo "after the app's own update: $(code)"
adb logcat -d | grep -iE "PackageInstaller|INSTALL_|PackageManager.*$id|Verif|ActivityTaskManager.*(package-archive|packageinstaller)" | tail -40 | cut -c1-260
for abi in armeabi-v7a arm64-v8a; do
  curl -fsSL -o /tmp/$abi.apk https://github.com/subroto23/rbc_flutter/releases/latest/download/rbc-app-$abi.apk
  adb uninstall $id >/dev/null; adb install "$old" >/dev/null; echo "live $abi over old: $(adb install -r /tmp/$abi.apk 2>&1 | tail -1) $(code)"
done
python3 - "$out" <<'PY'
import base64, glob, io, sys
from PIL import Image
shots = [Image.open(p).convert('RGB') for p in sorted(glob.glob(sys.argv[1] + '/*.png'))]
shots = [i.resize((240, i.height * 240 // i.width)) for i in shots]
sheet = Image.new('RGB', (250 * len(shots), max(i.height for i in shots)), '#888')
for n, i in enumerate(shots): sheet.paste(i, (250 * n, 0))
d = io.BytesIO(); sheet.save(d, 'WEBP', quality=60); t = base64.b64encode(d.getvalue()).decode()
for n in range(0, len(t), 4000): print('PICTURE ' + t[n:n + 4000])
PY
