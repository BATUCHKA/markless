#!/bin/bash
# Run one test: tests/run.sh tests/test_x.gd
# --quit-after stops Godot even if a script error prevents quit().
# Fails if any line says FAIL or ERROR.
cd "$(dirname "$0")/.."
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import >/dev/null 2>&1  # refresh class_name list
out=$(/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --quit-after 1200 -s "$1" 2>&1 | grep -E "PASS|FAIL|ERROR")
echo "$out"
! echo "$out" | grep -qE "FAIL|ERROR"
