#!/bin/bash
# Runs every tests/test_*.gd headless. Exit code = number of failing files.
cd "$(dirname "$0")/.."
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
bad=0
for t in tests/test_*.gd; do
  echo "== $t"
  "$GODOT" --headless --path . -s "$t" 2>&1 | grep -E "PASS|FAIL|ERROR|SCRIPT ERROR" 
  [ "${PIPESTATUS[0]}" -ne 0 ] && bad=$((bad+1))
done
echo "failing files: $bad"
exit $bad
