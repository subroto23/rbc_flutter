#!/usr/bin/env bash
# Temporary: runs the made-up fund tour and prints the pictures into the log (not for main)
set -uo pipefail
id=com.rbc15.rbc; bad=1
adb logcat -G 16M; adb logcat -c
adb shell settings put secure show_ime_with_hard_keyboard 1
adb install -r "$1" || { echo "::error::does not install"; exit 1; }
adb shell am start -W -n $id/.HostActivity
for i in $(seq 150); do
  sleep 1
  log=$(adb logcat -d -s flutter | grep TOUR)
  for s in $(grep -o "SHOT [0-9]*" <<< "$log" | cut -d' ' -f2); do [ -f s$s.png ] || { sleep 1; adb exec-out screencap -p > s$s.png; }; done
  grep -q "TOUR END" <<< "$log" && { bad=0; break; }
done
sed 's/.*TOUR/TOUR/' <<< "$log"
grep -qE "FAIL|FLUTTER|UNCAUGHT" <<< "$log" && bad=1
adb logcat -b crash -d | head -40
[ -f s1.png ] || adb exec-out screencap -p > s1.png
pip install -q pillow 2>/dev/null || pip install -q --break-system-packages pillow
python3 - <<'PY'
import base64, glob, io
from PIL import Image
s=[Image.open(p).convert('RGB') for p in sorted(glob.glob('s*.png'))]; s=[i.resize((400,i.height*400//i.width)) for i in s]
o=Image.new('RGB',(410*len(s),max(i.height for i in s)),'#888')
for n,i in enumerate(s): o.paste(i,(410*n,0))
d=io.BytesIO(); o.save(d,'WEBP',quality=70); t=base64.b64encode(d.getvalue()).decode()
for n in range(0,len(t),4000): print('PICTURE '+t[n:n+4000])
PY
exit $bad
