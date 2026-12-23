#!/bin/bash
# t.sh 组名…   同时跑几组规则测试（data rules coop tilt slow tab solo stuck）
. "$(dirname "$0")/env.sh"; cd "$ROOT/godot"; D=$(mktemp -d)
for t in "$@"; do (timeout 110 "$G" --headless --path . -s tests/run.gd -- ${t//:/ } 2>&1 | grep -vE '^$|^Godot Engine' | head -40 > "$D/$t") & done; wait
for t in "$@"; do echo "== $t"; cat "$D/$t"; done; rm -rf "$D"
