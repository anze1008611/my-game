#!/bin/bash
# shots.sh 输出前缀 截图名,截图名[:从第几段开始] …   每组各开一个进程。Q=画质 0-2，X=别的参数（如 lang=en pick=hf）
. "$(dirname "$0")/env.sh"; p=$1; shift
for g in "$@"; do T=${T:-110} "$HERE/gd.sh" 1280x720 --fixed-fps 60 -s tests/play.gd -- --test q=${Q:-2} out=$p shots=${g%:*} $(echo $g | grep -q ":" && echo beat=${g#*:}) $X 2>&1 | grep -v "^过\|^这一局\|^全部" & done; wait
