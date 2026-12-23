#!/bin/bash
# go.sh 组名…   先查语法，没错才跑规则测试和整局按键测试。NOPLAY=1 不跑整局
. "$(dirname "$0")/env.sh"; c=$("$HERE/chk.sh" | grep -v "at:"); [ "$c" != "语法检查完" ] && { echo "$c" | sort -u | head -12; exit 1; }
cd "$ROOT/godot"; [ $# -gt 0 ] && "$HERE/t.sh" "$@" 2>&1 | grep -v "^通过" &
[ -z "$NOPLAY" ] && timeout 70 "$G" --headless --path . --fixed-fps 60 -s tests/play.gd -- --test $PLAY 2>&1 | grep -vE "^$|^Godot Eng|leaked|still in use|at: (cleanup|clear)" | head -30; wait
