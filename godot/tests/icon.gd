extends SceneTree
## 画程序图标：熊家婆从红头巾底下看过来。godot --path godot -s tests/icon.gd -- 输出.png
func _initialize() -> void:
	root.mode = Window.MODE_WINDOWED; root.size = Vector2i(1024, 1024); root.transparent_bg = true; var w := Node3D.new(); root.add_child(w); var env := Environment.new(); var we := WorldEnvironment.new(); we.environment = env; w.add_child(we)
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0, 0, 0, 0); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("8aa0e0"); env.ambient_light_energy = .55; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	for q: Array in [[Vector3(-.5, .7, 0), "ffd9a8", 1.7], [Vector3(-.3, -2.4, 0), "7fa6ff", 1.6]]: var d := DirectionalLight3D.new(); d.rotation = q[0]; d.light_color = Color(q[1]); d.light_energy = q[2]; w.add_child(d)
	var b = load("res://view/bear_doll.gd").new(); w.add_child(b); b.setup(load("res://assets/bear.res"), "bear"); b.rotation.y = .28; b.cur = {}; b.act({ "speed": 0.0, "task": "hum", "talk": 0.0, "look": null }, .05)
	await process_frame
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 20; var h: Vector3 = b.head.global_position; cam.look_at_from_position(h + Vector3(0, .02, 3.6), h + Vector3(0, .06, 0))
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); print("ok"); quit()
