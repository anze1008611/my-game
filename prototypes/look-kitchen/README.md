# 画面试验：灶下（2026-12-23）

一次性的试验，用来回答“换成 Godot 能做到什么画面”。不是正式游戏代码，也还没有定下用它。

- 模型：Blender 5.3 的 Python 模块（`pip install bpy==5.3.1`，要 Python 3.13）。运行 `python build.py`，生成 `game/scene.glb`，约 9 秒。
- 画面：Godot 4.8，Forward+。用 `godot --path game` 打开，会存一张截图后退出；加 `-- --out` 是灶火熄灭的样子。
- 三张图都是同一个场景由 Godot 实时渲染的截图，没有后期修图。“网页版对比”是导出成网页后的效果，少了雾、光束和柔和的光。
- 云端下载 Godot：官网下载地址 `downloads.godotengine.org` 可用。没有显卡时要先装 `mesa-vulkan-drivers`，再用 `xvfb-run` 启动，1080p 出一张图约一分钟。
