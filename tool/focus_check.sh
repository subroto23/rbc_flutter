#!/usr/bin/env bash
# focus_check.sh app.apk : opens the app again and again offline and says whether its window takes input, next to
# Android's own Settings app as the yardstick. Prints the app's main thread when it does not answer.
id=com.rbc15.rbc; adb root >/dev/null 2>&1; sleep 3; adb wait-for-device
adb install -r "$1" >/dev/null; adb logcat -G 8M
adb shell am start -W -n $id/.HostActivity >/dev/null; sleep 20
adb shell svc wifi disable; adb shell svc data disable; sleep 3
focus() { adb shell dumpsys window | grep -m1 mCurrentFocus | tr -d '\r'; }
try() { # name, package, activity, pause between stop and start
  for i in 1 2 3 4 5 6; do
    adb shell am force-stop $2; sleep $4; adb shell am start -W -n $3 > /tmp/s; sleep 8
    f=$(focus); echo "$1 pause=$4 #$i: $(grep -o 'TotalTime.*' /tmp/s | tr -d '\r') focus=$f"
    if [ $2 = $id ] && ! grep -q $id <<<"$f"; then
      p=$(adb shell pidof $id | tr -d '\r'); echo "pid $p"; adb shell kill -3 $p; sleep 3
      t=$(adb shell ls -t /data/anr | head -1 | tr -d '\r'); adb shell cat /data/anr/$t | grep -A25 '"main" prio' | cut -c1-160
      adb logcat -d | grep -E " $p |WindowManager|ActivityTaskManager" | tail -50 | cut -c1-200
    fi
  done
}
try app $id $id/.HostActivity 0
try app $id $id/.HostActivity 4
try settings com.android.settings com.android.settings/.Settings 0
try settings com.android.settings com.android.settings/.Settings 4
