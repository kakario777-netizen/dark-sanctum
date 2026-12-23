#!/bin/bash
# 가상폰에서 앱 실행 → 끝나거나 튕길 때까지 기다리고 기록·화면 저장
P=com.kakario.emberfall.gd; mkdir -p aout
adb install -r godot/build/t.apk
adb logcat -c; adb logcat -G 16M
adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 10
for i in $(seq 1 100); do
  [ $((i % 6)) = 1 ] && adb exec-out screencap -p > aout/s$(printf %03d $i).png
  adb logcat -d | grep -q "PT DONE" && { echo DONE; break; }
  [ -z "$(adb shell pidof $P)" ] && { echo "APP GONE at $i"; break; }
  sleep 8
done
adb logcat -d > /tmp/full.log
grep -E "PT |SCRIPT ERROR|ERROR:|USER " /tmp/full.log | tail -200 > aout/game.log
grep -iE -A45 "FATAL|\\*\\*\\* \\*\\*\\*|signal [0-9]+|lowmemorykiller|am_kill|has died|OutOfMemory" /tmp/full.log | tail -300 > aout/crash.log
adb shell dumpsys activity exit-info $P > aout/exit.log 2>&1
tail -5 aout/game.log; head -60 aout/crash.log | cut -c1-200; head -30 aout/exit.log
exit 0
