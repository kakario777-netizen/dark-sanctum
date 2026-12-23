#!/bin/bash
# 가상폰: 실행 → 게임 여는 순간 강제 충돌(SIGSEGV) → 다시 켜서 오류 기록 확인
P=com.kakario.emberfall.gd; mkdir -p aout
adb root; sleep 3; adb wait-for-device
adb install -r godot/build/t.apk
adb logcat -c; adb logcat -G 16M
go() { adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null; }
until_log() { for i in $(seq 1 $2); do adb logcat -d | grep -q "$1" && return 0; sleep 1; done; echo "TIMEOUT $1"; return 1; }
go; until_log "PT TOAST" 240
PID=$(adb shell pidof $P); echo "kill $PID"; adb shell kill -11 $PID; sleep 8
adb shell pidof $P && adb shell kill -9 $PID; sleep 2
adb logcat -c; go; until_log "LASTERR" 120; sleep 5
adb shell pidof $P > /dev/null && echo "ALIVE after relaunch" | tee aout/alive.txt
adb logcat -d | grep -E " godot " | cut -c1-3500 | tail -80 > aout/game.log
adb shell dumpsys activity exit-info $P > aout/exit.log 2>&1
exit 0
