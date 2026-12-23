#!/bin/bash
# 新的云端机器先跑一次：装 Godot 4.8、导出模板、软件显卡驱动、生成模型用的 Python 环境。约一两分钟，可重复运行
. "$(dirname "$0")/env.sh"; mkdir -p "$K"; cd "$K" || exit 1
U=https://godot-releases.nbg1.your-objectstorage.com/4.8-stable
( [ -x godot ] || { curl -sfL -o godot.zip $U/Godot_v4.8-stable_linux.x86_64.zip && python3 -m zipfile -e godot.zip dl && mv dl/Godot_v4.8* godot && chmod +x godot && rm -rf godot.zip dl; }; echo "Godot：$(./godot --version 2>&1 | tail -1)" ) &
( python3 "$HERE/templates.py" ) &
( dpkg -s mesa-vulkan-drivers xvfb > /dev/null 2>&1 || { apt-get update && apt-get install -y mesa-vulkan-drivers xvfb; } > apt.log 2>&1; dpkg -s mesa-vulkan-drivers xvfb > /dev/null 2>&1 && echo "显示环境：好" || echo "显示环境：没装上，看 $K/apt.log" ) &
( [ -x venv/bin/python ] && venv/bin/python -c "import bpy, PIL, fontTools, pefile" 2> /dev/null || { python3 -m venv venv && venv/bin/pip -q install bpy==5.3.1 numpy pillow fonttools brotli pefile; } > pip.log 2>&1; venv/bin/python -c "import bpy, PIL, fontTools, pefile; print('Python 环境：好')" 2> /dev/null || echo "Python 环境：没装上，看 $K/pip.log" ) &
wait; [ -x godot ] && ./godot --headless --path "$ROOT/godot" --import > /dev/null 2>&1; echo 装完
