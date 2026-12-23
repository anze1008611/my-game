extends SceneTree
## 截图：xvfb-run godot --path godot -s tests/shot.gd -- 输出前缀 名字…   名字见下面的 match
const Sim := preload("res://sim/sim.gd")
const Mover := preload("res://sim/mover.gd")
var stage; var sim
func key(n := "") -> Dictionary:
	var i := Mover.no_input()
	for k in n.split(" ", false): i[k] = true
	return i
func run(a: String, b: String, sec: float, snap := true) -> void:
	for k in int(sec * 60):
		sim.step([key(a), key(b)]); for e in sim.drain(): stage.fx.event(e)
		stage.sync(1.0 / 60.0)
	if snap: stage.look_cam(0.0, true)
func put(w: int, x: float, y := 0.0, f := 1) -> void: var p = sim.dolls[w]; p.x = x; p.px = x; p.y = y; p.facing = f; p.vx = 0.0
func _initialize() -> void:
	root.mode = Window.MODE_WINDOWED; root.size = Vector2i(960, 540) * int(OS.get_environment("K") if OS.get_environment("K") else "1"); go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var data: Dictionary = load("res://sim/data.gd").load_all(); stage = load("res://view/stage.gd").new(data.level); sim = Sim.new(data); stage.sim = sim; root.add_child(stage); await process_frame; stage.set_quality(int(OS.get_environment("Q")) if OS.get_environment("Q") else 2)
	for n in a.slice(1):
		sim = Sim.new(data, { "crate": 0, "launch": 0, "fire": 1, "dark": 1, "caught": 1, "basket": 1, "meow": 2, "hit": 2, "door": 3, "end": 3, "aim": 1 }.get(n, 0)); stage.sim = sim; sim.drain()
		match n:
			"crate": put(0, .55); put(1, 5.0, .06); run("right", "", 1.0)
			"launch": sim.crate.x = 2.42; put(0, 2.6, .75); put(1, 5.0, .06); run("", "", .3); run("right up", "", .35); run("up", "", .62)
			"fire": put(0, 9.0); put(1, 10.0); sim.dolls[1].sooted = true; run("", "down", .8)
			"aim": put(0, 9.1); sim.dolls[0].water = true; put(1, 10.0); sim.dolls[1].sooted = true; run("", "down", .4); run("ability", "down", .35); run("", "down", .62)
			"dark": put(0, 9.0); put(1, 11.2); sim.dolls[1].sooted = true; sim.splash(12.4, .2, false); run("", "down", .4); run("", "down right", 1.9)
			"caught": put(0, 9.0); put(1, 13.0); run("", "", 1.6)
			"basket": put(0, 9.0); put(1, 16.3); sim.fire_on = false; sim.bear.x = 13.6; sim.fire_left = 5.0; sim.dolls[1].sooted = true; run("", "act", 2.0)
			"meow": put(0, 13.0); sim.dolls[0].water = true; put(1, 20.2); sim.dolls[1].sooted = true; run("down", "down", 1.0); run("down", "act down", .3)
			"hit": put(0, 13.0); put(1, 20.2); sim.dolls[1].sooted = true; stage.wash = .66; run("down", "down", 1.2); sim.bear.task = "listen"; sim.bear.left = 5.0; sim.bear.to = 20.0; run("", "down", .3); sim.hits = 1; sim.splash(sim.bear.x - .3, 1.75, true); run("", "down", .2)
			"door": stage.wash = 1.0; put(0, 20.9); put(1, 21.7); run("act", "act", 1.0)
			"end": stage.wash = 1.0; put(0, 20.9); put(1, 21.7); run("act", "act", 1.5); run("", "", 2.2)
		stage.freeze = 0.0; for i in 3: stage.sync(0.0); await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s%s.png" % [a[0], n]); print(n)
	quit()
