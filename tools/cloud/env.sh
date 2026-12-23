# 各脚本共用的位置。工具装在仓库外面，默认 ~/buou-tools
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"; K="${BUOU_TOOLS:-$HOME/buou-tools}"; G="$K/godot"; PY="$K/venv/bin/python"; HERE="$ROOT/tools/cloud"
