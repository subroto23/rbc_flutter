#!/usr/bin/env bash
set -uo pipefail
mkdir -p out; adb logcat -G 8M; adb install -r app-release.apk || exit 1
adb shell pm grant com.rbc15.rbc android.permission.POST_NOTIFICATIONS 2>/dev/null
adb logcat -c; adb shell am start -W -n com.rbc15.rbc/.HostActivity
n=10
while read -r line; do
  echo "${line#*LOOK }"
  case "$line" in
    *"LOOK shot "*) name=${line#*LOOK shot }; adb shell screencap -p /data/local/tmp/s.png </dev/null; adb pull /data/local/tmp/s.png "out/$n-${name%% *}.png" </dev/null >/dev/null; n=$((n+1));;
    *"LOOK done"*) break;;
  esac
done < <(timeout 420 adb logcat -v raw flutter:I '*:S' | grep --line-buffered LOOK)
echo "--- crashes"; adb logcat -b crash -d | head -40
pip install -q pillow 2>/dev/null || pip install -q --break-system-packages pillow
python3 - <<'PY'
import base64, glob, io
from PIL import Image
p = sorted(glob.glob('out/*.png')); print(len(p), 'pictures', p)
shots = [Image.open(x).convert('RGB') for x in p]; shots = [i.resize((300, i.height * 300 // i.width)) for i in shots]
h = max(i.height for i in shots); cols = 6; rows = -(-len(shots) // cols)
sheet = Image.new('RGB', (310 * cols, (h + 10) * rows), '#888')
for n, i in enumerate(shots): sheet.paste(i, (310 * (n % cols), (h + 10) * (n // cols)))
b = io.BytesIO(); sheet.save(b, 'WEBP', quality=70); t = base64.b64encode(b.getvalue()).decode()
for n in range(0, len(t), 4000): print('PICTURE ' + t[n:n + 4000])
PY
