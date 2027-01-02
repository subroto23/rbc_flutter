#!/usr/bin/env bash
# focus_check.sh app.apk : random taps offline on the app and, as the yardstick, on Android's own Settings app.
# When one stops answering, prints what its main thread is doing.
id=com.rbc15.rbc; adb root >/dev/null 2>&1; sleep 3; adb wait-for-device
adb install -r "$1" >/dev/null; adb logcat -G 8M
adb shell am start -W -n $id/.HostActivity >/dev/null; sleep 20
adb shell svc wifi disable; adb shell svc data disable
taps() { # name, package, activity, seed
  adb shell am force-stop $2; adb shell am start -W -n $3 >/dev/null; sleep 12
  echo "$1 seed $4: before $(adb shell dumpsys window | grep -m1 mCurrentFocus | tr -d '\r')"
  adb shell rm -f /data/anr/*; adb logcat -c
  timeout 70 adb shell monkey -p $2 --throttle 100 --pct-syskeys 0 --pct-appswitch 2 -s $4 400 > /tmp/m 2>&1; r=$?
  echo "$1 seed $4: exit $r, failed taps $(grep -c 'Injection Failed' /tmp/m), not responding $(grep -c 'NOT RESPONDING' /tmp/m), crash $(grep -c 'CRASH' /tmp/m), $(grep -E 'System appears|aborted|Events injected' /tmp/m | tr '\n' ' ')"
  if [ $r != 0 ]; then
    p=$(adb shell pidof $2 | awk '{print $1}' | tr -d '\r'); echo "pid $p, $(adb shell dumpsys window | grep -m1 mCurrentFocus | tr -d '\r')"
    [ -n "$p" ] && { adb shell kill -3 $p; sleep 4; t=$(adb shell ls -t /data/anr | head -1 | tr -d '\r'); adb shell cat /data/anr/$t | grep -A14 '"main" prio' | cut -c1-150; }
    adb logcat -d | grep -E "not responding|dispatching timed|Window|relaunch|ActivityTaskManager|low memory|lowmemory|Killing" | grep -v SurfaceFl | tail -14 | cut -c1-230
    adb shell pkill -f monkey
  fi
}
for s in 7 8 9; do taps app $id $id/.HostActivity $s; taps settings com.android.settings com.android.settings/.Settings $s; done
