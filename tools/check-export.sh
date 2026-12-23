#!/bin/bash
# 导出 Linux 版（代码和资源同 Windows 版，另带测试脚本），检查三种情况：正常 data 玩整局、改坏的 data、没有 data
# 用法：tools/check-export.sh [godot 程序]。很要紧：有些毛病只在导出版里才有
G=${1:-godot}; cd "$(dirname "$0")/../godot"; O=$PWD/build/linux; rm -rf "$O"; mkdir -p "$O/ok"; touch build/.gdignore
$G --headless --path . --export-release Linux-test "$O/game" 2>&1 | grep -E "^(SCRIPT )?ERROR"
for k in ok bad none; do mkdir -p "$O/$k"; cp "$O/game" "$O/$k/"; done; cp -r data "$O/ok/"; cp -r data "$O/bad/"
printf '[application]\n\nrun/main_loop_type="PlayTest"\n' > "$O/ok/override.cfg"
sed -i '0,/,/s/,//' "$O/bad/data/story.json"; printf '{"hitsToWin": "三"}' > "$O/bad/data/tuning.json"
F='grep -vE "^$|^Godot|leaked|still in use|at: (cleanup|clear)"'
(timeout 55 "$O/ok/game" --headless --fixed-fps 60 -- --test 2>&1 | eval $F | sed 's/^/[整局] /') &
for k in bad none; do (timeout 30 "$O/$k/game" --headless --fixed-fps 60 --quit-after 200 -- --test 2>&1 | eval $F | sed "s/^/[$k] /"; echo "[$k] 退出码 ${PIPESTATUS[0]}") & done; wait
