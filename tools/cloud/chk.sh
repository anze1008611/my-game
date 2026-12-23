#!/bin/bash
# 检查全部脚本的语法，几秒
. "$(dirname "$0")/env.sh"; cd "$ROOT/godot"
ls sim/*.gd view/*.gd ui/*.gd tests/*.gd *.gd | xargs -P4 -I{} sh -c "'$G' --headless --path . --check-only -s {} 2>&1 | grep -A3 'SCRIPT ERROR\|Parse Error' | sed 's#^#{}: #'" | grep -v "^--" | sort -u | head -40; echo 语法检查完
