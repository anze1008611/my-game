extends SceneTree
## 把 Godot 引擎和它用到的开源部件的许可写进一个文本：godot --headless --path godot -s tools/licenses.gd -- 输出.txt
func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string("这个程序用 Godot 引擎制作，下面是引擎和它用到的开源部件的许可说明。\n画面、声音、台词都是为这个游戏做的。字体的许可在“字体许可.txt”。\n\n========== Godot Engine ==========\n\n" + Engine.get_license_text())
	for c: Dictionary in Engine.get_copyright_info():
		f.store_string("\n---- " + c.name + "\n")
		for p: Dictionary in c.parts: f.store_string("  Copyright: " + "; ".join(p.copyright) + "\n  License: " + p.license + "\n")
	var L := Engine.get_license_info()
	for k: String in L: f.store_string("\n========== " + k + " ==========\n\n" + L[k] + "\n")
	quit()
