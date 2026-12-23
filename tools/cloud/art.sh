#!/bin/bash
# art.sh room xiu mei bear   重新生成模型，约 10 秒
. "$(dirname "$0")/env.sh"; mkdir -p "$K/pack"; cd "$ROOT/tools/art"
one(){ case $1 in xiu|mei) "$PY" girl.py $1 "$K/pack/$1.bin";; *) "$PY" $1.py "$K/pack/$1.bin";; esac 2>&1 | tail -4; cd "$ROOT/godot"; "$G" --headless --path . -s tools/pack.gd -- "$K/pack/$1.bin" 2>&1 | grep -v "^$\|Engine"; }
for t in "$@"; do one $t & done; wait
