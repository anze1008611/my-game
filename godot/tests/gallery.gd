extends SceneTree
## 看布偶长什么样：xvfb-run godot --path godot -s tests/gallery.gd -- 输出.png [clean]
func _initialize() -> void:
	var dolls := []; var a := OS.get_cmdline_user_args(); var w := Node3D.new(); root.add_child(w); var env := Environment.new(); var we := WorldEnvironment.new(); we.environment = env; w.add_child(we)
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("2a3040"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("8090c0"); env.ambient_light_energy = .5; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.ssao_enabled = true
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-.8, .5, 0); sun.light_energy = 1.3; sun.light_color = Color("ffe4c0"); sun.shadow_enabled = true; w.add_child(sun); var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(30, 30); w.add_child(f)
	var base := { "vx": 0.0, "vy": 0.0, "grounded": true, "crouch": false, "pushing": 0, "facing": 1, "launched": false, "water": false, "charge": -1.0, "mood": "calm", "do": "", "age": 0.0, "talk": 0.0, "look": null }
	var list: Array = [["xiu", {}], ["xiu", { "vx": 2.4, "ph": 1.2 }], ["xiu", { "do": "aim", "charge": .8, "water": true }], ["xiu", { "pushing": 1, "ph": 2.0 }], ["xiu", { "crouch": true }], ["mei", {}], ["mei", { "vx": 2.6, "ph": 1.0 }], ["mei", { "crouch": true, "vx": 1.0, "ph": 1.0 }], ["mei", { "mood": "hide" }], ["mei", { "do": "silly" }], ["mei", { "grounded": false, "launched": true }], ["xiu", { "mood": "cross" }], ["mei", { "sleep": 1.0 }], ["xiu", { "do": "throw" }], ["mei", { "do": "meow", "age": 1.0 }], ["xiu", { "mood": "scared" }]]
	if a.size() > 1 and a[1] == "bear": list = []
	for i in list.size():
		var d = load("res://view/girl.gd").new(); w.add_child(d); d.setup(load("res://assets/%s.res" % list[i][0]), list[i][0]); d.position = Vector3((i % 8 - 3.5) * 1.05, 0 if i < 8 else 1.75, 0 if i < 8 else -1.0); d.rotation.y = [.95, .3][i % 2]
		if i >= 8: var q := MeshInstance3D.new(); q.mesh = BoxMesh.new(); q.mesh.size = Vector3(.8, .06, .8); q.position = d.position - Vector3(0, .03, 0); w.add_child(q)
		var s := base.duplicate(); s.merge(list[i][1], true); d.walk = s.get("ph", 0.0); d.sleep = s.get("sleep", 0.0); d.t = 1.0; d.cur = {}; d.act(s, .05); dolls.append(d)
	if list.is_empty():
		var T := ["hum", "chase", "listen", "shield", "relight", "wipe"]
		for i in 6:
			var d = load("res://view/bear_doll.gd").new(); w.add_child(d); d.setup(load("res://assets/bear.res"), "bear"); d.position = Vector3((i % 3 - 1) * 2.3, 0 if i < 3 else 2.5, 0 if i < 3 else -1.5); d.rotation.y = [-1.0, -.7, .3][i % 3]; d.walk = 1.0; d.t = 1.0; d.cur = {}; d.act({ "speed": 2.9 if i == 1 else 0.0, "task": T[i], "talk": 0.0, "look": null }, .05); d.wash([0.0, 0.0, .35, 0.0, .7, 1.0][i])
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 26; cam.look_at_from_position(Vector3(0, 1.9, 9.2 if list.size() else 12.5), Vector3(0, 1.45 if list.size() else 2.2, 0))
	for i in 4:
		await process_frame
		for d in dolls: d.swing(.05)
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a[0]); print("ok"); quit()
