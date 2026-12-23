#!/bin/bash
# gd.sh 宽x高 参数…   在虚拟显示器里带画面运行，出脚本错误马上停。T=秒数上限
. "$(dirname "$0")/env.sh"; R=$1; shift; L=$(mktemp)
timeout ${T:-75} xvfb-run -a -s "-screen 0 1920x1080x24" "$G" --path "$ROOT/godot" --resolution $R --windowed --audio-driver Dummy "$@" > $L 2>&1 & P=$!
while kill -0 $P 2>/dev/null; do if grep -q "SCRIPT ERROR\|Parse Error\|SHADER ERROR" $L; then sleep .7; pkill -P $P 2>/dev/null; kill $P 2>/dev/null; break; fi; sleep .3; done
wait $P 2>/dev/null; grep -vE "^$|^Godot Engine|^Vulkan|XDG|libdecor|Using Device|cursor|shader cache|renderer_compositor_rd|still in use|leaked|at: (cleanup|clear)" $L | head -${N:-40}; rm -f $L
