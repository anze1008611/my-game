#!/bin/bash
# 导出 Windows 程序并压成 zip：tools/build.sh [godot 程序]   需要 Godot 4.8 和它的导出模板
set -e
G=${1:-godot}; cd "$(dirname "$0")/../godot"; O=build/布偶灶下
rm -rf build && mkdir -p "$O/data"; touch build/.gdignore
$G --headless --path . --import > /dev/null 2>&1 || true
$G --headless --path . --export-release Windows "$O/布偶灶下.exe" 2>&1 | grep -iE "error|warn" || true
cp data/*.json "$O/data/"; cp fonts/OFL.txt "$O/字体许可.txt"
$G --headless --path . -s tools/licenses.gd -- "$PWD/$O/引擎许可.txt" > /dev/null
python3 - "$O" <<'P'
# 文本加 BOM 和 Windows 换行，记事本不会乱；zip 用 Python 打，中文文件名在 Windows 上才不是乱码
import sys,os,zipfile
o=sys.argv[1]; t=open('../docs/布偶灶下-怎么玩.txt',encoding='utf-8').read(); open(o+'/怎么玩.txt','w',encoding='utf-8-sig',newline='\r\n').write(t)
z=zipfile.ZipFile('build/buou-zaoxia-windows.zip','w',zipfile.ZIP_DEFLATED,compresslevel=9)
for d,_,fs in os.walk(o):
    for f in sorted(fs): p=os.path.join(d,f); z.write(p,os.path.relpath(p,'build'))
for i in z.infolist(): assert i.filename.isascii() or i.flag_bits & 0x800; print(i.filename, i.file_size)
P
ls -la build/*.zip
