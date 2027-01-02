#!/usr/bin/env bash
# tour.sh app.apk : every screen of the app, signed in, without network or permissions; fails if the app stops
set -uo pipefail
id=com.rbc15.rbc; bad=1
adb logcat -G 16M; adb logcat -c
adb shell getprop ro.product.cpu.abilist
adb shell svc wifi disable; adb shell svc data disable
adb install -r ${ABI:+--abi $ABI} "$1" || { echo "::error::does not install"; exit 1; }
adb shell dumpsys package $id | grep -i primaryCpuAbi
adb shell am start -W -n $id/.HostActivity
n=0
for i in $(seq 200); do
  sleep 5
  [ $((i % 20)) = 0 ] && [ $n -lt 7 ] && { adb exec-out screencap -p > s$n.png; n=$((n+1)); }
  [ -n "$(adb shell pidof $id | tr -d '\r')" ] || { echo "::error::the app stopped"; break; }
  adb logcat -d -s flutter | grep -q "TOUR END" && { bad=0; break; }
done
adb logcat -d -s flutter | grep "TOUR" | sed 's/.*TOUR/TOUR/' | sort | uniq -c | sort -rn | cut -c1-240 | grep -E "FLUTTER|UNCAUGHT|FAIL|step|memory" | head -40
adb logcat -d -s flutter | grep "TOUR [0-9]* \|TOUR END\|TOUR skip" | sed 's/.*TOUR/TOUR/' | tail -6
adb logcat -b crash -d | head -60
pip install -q pillow 2>/dev/null || pip install -q --break-system-packages pillow
python3 - <<'PY'
import base64, glob, io
from PIL import Image
s=[Image.open(p).convert('RGB') for p in sorted(glob.glob('s*.png'))]; s=[i.resize((270,i.height*270//i.width)) for i in s]
o=Image.new('RGB',(280*len(s),max(i.height for i in s)),'#888')
for n,i in enumerate(s): o.paste(i,(280*n,0))
d=io.BytesIO(); o.save(d,'WEBP',quality=60); t=base64.b64encode(d.getvalue()).decode()
for n in range(0,len(t),4000): print('PICTURE '+t[n:n+4000])
PY
exit $bad
