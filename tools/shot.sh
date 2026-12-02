#!/bin/bash
# tools/shot.sh <scene path> <out.png> [frames] [story_key]
# Runs its own Godot window and waits for it; never kills other Godot processes.
cd "$(dirname "$0")/.."
SHOT_SCENE="$1" SHOT_OUT="$2" SHOT_FRAMES="${3:-60}" SHOT_STORY="$4" \
  /Applications/Godot.app/Contents/MacOS/Godot --path . --quit-after 2000 -s tools/shot.gd >/dev/null 2>&1
