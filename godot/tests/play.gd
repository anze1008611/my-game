class_name PlayTest extends SceneTree
## 真的按键，从标题玩到结尾。用法：godot --path godot --fixed-fps 60 -s tests/play.gd -- --test 选项…
##   out=前缀 shots=a,b,c   到这些地方截图（要有画面）；不写就只跑一遍检查
##   pick=hf  结尾两个人各选什么；beat=2 从第几段开始；lang=en
const Bot := preload("res://tests/bot.gd")
var main; var bot; var held := {}; var frame := 0; var opt := {}; var marks := {}; var shots := []; var fails := 0; var started := false; var done := false; var seen := 0; var limit := 60 * 240
func ok(name_: String, v: bool, note := "") -> void: fails += 0 if v else 1; print(("过  " if v else "没过  ") + name_ + ("  " + note if note != "" else ""))
func press(code: Key, on: bool) -> void:
	if held.get(code, false) == on: return
	held[code] = on; var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = on; Input.parse_input_event(e)
func tap(code: Key) -> void: press(code, true); await frames(3); press(code, false); await frames(2)
func frames(n: int) -> void: for i in n: await process_frame
func mark(k: String, delay := 0.0) -> void: if not marks.has(k): marks[k] = main.since if main else 0.0; if k in shots: shoot(k, delay)
## 不截图的时候什么都不画，跑得快
func blind(on: bool) -> void:
	if shots.is_empty() and not opt.has("shots"): return
	if on: root.disable_3d = true
	root.size = Vector2i(320, 180) if on else (Vector2i(1280, 720) if opt.get("big", "") == "" else Vector2i(1920, 1080))
	if main and main.hud: main.hud.visible = not on; main.menu.visible = not on
func shoot(k: String, delay: float) -> void:
	var n := int(delay * 60.0)
	if n > 0: await frames(n)
	blind(false); await process_frame; await RenderingServer.frame_post_draw; root.disable_3d = false
	for i in 6: await process_frame   # 雾要画几帧才稳
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(opt.out + k + ".png"); blind(true); print("图 ", k); shots.erase(k)
	if shots.is_empty(): quit(0)
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.split("=", true, 1)
		if q.size() == 2: opt[q[0]] = q[1]
	shots = Array(opt.get("shots", "").split(",", false)); root.mode = Window.MODE_WINDOWED; root.size = Vector2i(1280, 720) if opt.get("big", "") == "" else Vector2i(1920, 1080); if opt.has("wide"): root.size = Vector2i(int(opt.wide), int(opt.wide) * 9 / 16)
	blind(true); run()
func run() -> void:
	await frames(3); main = current_scene   # 导出版里主场景已经自己开了
	if main == null: main = load("res://main.tscn").instantiate(); root.add_child(main)
	blind(true); await frames(3)
	if opt.has("q"): main.options.quality = int(opt.q); main.apply_options("quality")
	if opt.has("lang"): main.options.lang = opt.lang; main.apply_options("lang")
	main.watch_speed(0.0); await frames(40); ok("标题出来了", main.state == "title" and main.menu.page == "title"); mark("title")
	if "title" in shots: await frames(4)
	if opt.has("beat"):
		main.begin(false, int(opt.beat)); await frames(2)
	else:
		if "settings" in shots: main.menu.at = 0; await tap(KEY_DOWN); await tap(KEY_DOWN); await tap(KEY_DOWN); await tap(KEY_ENTER); await frames(20); mark("settings"); await frames(16); await tap(KEY_ESCAPE); await tap(KEY_UP); await tap(KEY_UP); await tap(KEY_UP)
		await tap(KEY_ENTER); ok("开场", main.state == "wake")
		while main.state == "wake" and frame < 60 * 40:
			frame += 1; await process_frame
			if main.since > 3.7: mark("wake")
	ok("开始玩", main.state == "play", "用了 %.1f 秒" % main.since); bot = Bot.new(); var t0 := frame
	while main.state == "play" and frame < limit:
		frame += 1; var inp: Array = bot.next(main.sim)
		if opt.has("idle"): inp = [{}, {"right": true}]   # 故意让熊抓到
		for w in 2: for k: String in inp[w]: press(main.keys.code(w, k), inp[w][k])
		look(); await process_frame
	for c in held: press(c, false)
	ok("玩到门开", main.state == "ending", "%.0f 秒，被兜 %d 次" % [(frame - t0) / 60.0, main.sim.stats.reduce(func(a, s): return a + s.catches, 0)]); mark("doors", 1.6)
	var n := 0
	while main.end_part < 1 and n < 60 * 20: n += 1; await process_frame
	mark("choice"); await frames(30); var p: String = opt.get("pick", "hh")
	await tap(main.keys.code(0, "act" if p[0] == "h" else "ability")); await tap(main.keys.code(1, "act" if p[1] == "h" else "ability")); ok("各选各的", main.picks == [p[0], p[1]], str(main.picks)); mark("tableau", 2.2)
	n = 0
	while main.end_part < 5 and n < 60 * 30: n += 1; await process_frame
	ok("结尾和统计", main.end_part == 5 and main.menu.page == "end", main.end_stats.replace("\n", "　")); mark("stats", .4); await frames(40)
	await tap(KEY_DOWN); await tap(KEY_ENTER); await frames(4); ok("能回到标题", main.state == "title")
	var quiet := main.sound.cache.keys().filter(func(q): return not main.sound.count.has(q) and not q.begins_with("music") and not q.begins_with("loop") and not q.begins_with("voice")) as Array
	print("这一局没响过的声音：", " ".join(quiet)); print("有 %d 项没过" % fails if fails else "全部通过"); quit(1 if fails else 0)
func look() -> void:
	var L: Array = main.log_; var s = main.sim
	if main.since > 1.6 and s.beat == 0: mark("play0")
	while seen < L.size():
		var e: Dictionary = L[seen]; seen += 1
		if e.has("launch") and e.launch == 1: mark("launch", .40)
		if e.has("soot"): mark("soot", .22)
		if e.has("throw"): mark("throw", .36)
		if e.has("splash") and e.doused: mark("doused", .30); mark("dark", 1.5)
		if e.has("done") and e.done == "rope": mark("basket", .75)
		if e.has("meow"): mark("meow", .35)
		if e.has("splash") and e.hit: mark("hit%d" % s.hits, .14)
		if e.has("unmasked"): mark("truth", 1.0)
		if e.has("hid"): mark("bin", .5)
		if e.has("caught"): mark("caught", .5)
	if s.dolls[0].charge > .25: mark("aim")
	if s.dolls[1].crouch and absf(s.dolls[1].x - s.L.fence.x) < .5: mark("crawl")
	if s.beat == 3 and s.bar > .5: mark("bar")
