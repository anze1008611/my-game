extends SceneTree
## 找“坏像素”：镜头慢慢平移，看有没有纯黑紧挨纯白的闪斑。xvfb-run godot --path godot -s tests/flash.gd -- --test 段 起点 终点 帧数 画质
func _initialize() -> void: go()
func go() -> void:
	var a := Array(OS.get_cmdline_user_args()).filter(func(q): return q != "--test"); root.mode = Window.MODE_WINDOWED; root.size = Vector2i(960, 540)
	var main = load("res://main.tscn").instantiate(); root.add_child(main); await process_frame; main.stage.set_quality(int(a[4])); main.begin(false, int(a[0])); main.hud.visible = false; await process_frame; main.set_process(false); var bad := 0; var n := int(a[3])
	for k in n:
		main.stage.cam_goal = [Vector3(lerpf(float(a[1]), float(a[2]), k / float(n)), 1.5, 0), 9.0 - k * .01]; main.stage.look_cam(0.0, true); await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image(); im.convert(Image.FORMAT_L8); var d := im.get_data(); var w := im.get_width(); var hit := Vector2i(-1, -1)
		for i in range(w * 12, d.size() - w * 12):
			if d[i] < 4 and (d[i - w * 10] > 240 or d[i + w * 10] > 240) and (d[i - 10] > 240 or d[i + 10] > 240): hit = Vector2i(i % w, i / w); break
		if hit.x >= 0: bad += 1; print("闪斑 第 ", k, " 帧 ", hit); im.save_png("user://flash_%d.png" % k)
	print("共 %d 帧，闪斑 %d 帧" % [n, bad]); quit(1 if bad else 0)
