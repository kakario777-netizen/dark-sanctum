#!/bin/bash
# Fast sample capture: one Godot launch renders every key screen. Usage: tools/samples.sh OUT_DIR [WxH]
OUT=${1:-/tmp/samples}; RES=${2:-2228x1028}; W=${RES%x*}; H=${RES#*x}
cd "$(dirname "$0")/../godot"
GD=${GODOT:-/tmp/claude-0/godot/Godot_v4.4.1-stable_linux.x86_64}
timeout 170 xvfb-run -a -s "-screen 0 $((W+64))x$((H+64))x24" $GD --rendering-driver opengl3 --path . --resolution $RES -- --samples=$OUT 2>&1 | grep -E "SCRIPT ERROR" -A3
ls $OUT
