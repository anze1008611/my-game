extends SceneTree
## 输入出岔子时：切出窗口、拔手柄、极快的一下、按坏的 data、单人练习整局。用法：godot --headless --path godot --fixed-fps 60 -s tests/input.gd -- --test --focus
var main; var fails := 0
func ok(n: String, v: bool, note := "") -> void: fails += 0 if v else 1; print(("过  " if v else "没过  ") + n + ("  " + note if note != "" else ""))
func frames(n: int) -> void: for i in n: await process_frame
func key(c: Key, on: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = c; e.keycode = c; e.pressed = on; Input.parse_input_event(e)
func pad(d: int, b: JoyButton, on: bool) -> void: var e := InputEventJoypadButton.new(); e.device = d; e.button_index = b; e.pressed = on; Input.parse_input_event(e)
func stick(d: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.device = d; e.axis = JOY_AXIS_LEFT_X; e.axis_value = v; Input.parse_input_event(e)
func _initialize() -> void: go()
func go() -> void:
	main = load("res://main.tscn").instantiate(); root.add_child(main); await frames(3); main.begin(false, 1); await frames(5)
	# 切出窗口
	key(KEY_D, true); await frames(20); var x: float = main.sim.dolls[0].x; ok("按住 D 会走", x > 7.9, "%.2f" % x)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT); await frames(2); ok("切出窗口：自动暂停，按键全放开", main.paused and main.keys.down.is_empty() and main.menu.page == "pause")
	x = main.sim.dolls[0].x; await frames(30); ok("暂停时不动", main.sim.dolls[0].x == x)
	key(KEY_D, false); key(KEY_ESCAPE, true); await frames(2); key(KEY_ESCAPE, false); await frames(12); x = main.sim.dolls[0].x; await frames(20); ok("回来以后不会自己走", not main.paused and absf(main.sim.dolls[0].x - x) < .01, "%.3f" % (main.sim.dolls[0].x - x))
	# 一帧之内按下又松开
	key(KEY_W, true); key(KEY_W, false); await frames(3); ok("极快地点一下跳，也会跳", not main.sim.dolls[0].grounded); await frames(60)
	# 手柄
	main.keys.joy(3, true); await frames(2); x = main.sim.dolls[1].x; stick(3, 1.0); await frames(20); ok("一个手柄：归细妹", main.sim.dolls[1].x > x + .3 and main.keys.name_of(1, "act") == "X"); var mx: float = main.sim.dolls[1].x
	main.keys.joy(3, false); await frames(3); ok("走着走着拔掉手柄：暂停并提示，不报错", main.paused and main.hud.toast != "" and main.keys.name_of(1, "act") == "K")
	main.resume(); await frames(20); ok("拔掉以后细妹停下", absf(main.sim.dolls[1].x - mx) < .4); mx = main.sim.dolls[1].x; key(KEY_LEFT, true); await frames(20); key(KEY_LEFT, false); ok("键盘接着能用", main.sim.dolls[1].x < mx - .3); await frames(10)
	main.keys.joy(0, true); main.keys.joy(1, true); x = main.sim.dolls[0].x; mx = main.sim.dolls[1].x; stick(0, -1.0); stick(1, 1.0); await frames(15); ok("两个手柄：各管一个", main.sim.dolls[0].x < x - .2 and main.sim.dolls[1].x > mx + .2); stick(0, 0.0); stick(1, 0.0); main.keys.joy(0, false); main.keys.joy(1, false); main.resume()
	# 换键位
	main.options.scheme = 1; main.apply_options("scheme"); ok("换键位后提示也跟着换", main.keyed("按 K 学猫叫。") == "按 。 学猫叫。", main.keyed("按 K 学猫叫。")); main.options.scheme = 0; main.apply_options("scheme")
	var was: float = main.stage.env.tonemap_exposure; main.menu.change("bright", 1); ok("亮度能调", main.stage.env.tonemap_exposure > was * 1.2 and main.menu.value("bright") == "●●●●○"); main.menu.change("bright", -1)
	# 自动画质
	main.options.quality = -1; main.stage.set_quality(2); main.settle = 0.0; main.slow = 0.0; for i in 100: main.watch_speed(.1, 60.0, true)
	ok("不卡就不降画质", main.stage.quality == 2)
	for i in 34: main.watch_speed(.1, 30.0, true)
	ok("卡三秒：自动降一档，并提示", main.stage.quality == 1 and main.hud.toast != "")
	for i in 400: main.watch_speed(.1, 30.0, true)
	ok("还卡就再降，到最低为止", main.stage.quality == 0); main.options.quality = 2; main.stage.set_quality(2); for i in 100: main.watch_speed(.1, 30.0, true)
	ok("自己选了画质就不乱动", main.stage.quality == 2); main.options.quality = -1; main.stage.set_quality(0)
	# 单人练习从头到尾
	await solo()
	print("有 %d 项没过" % fails if fails else "全部通过"); quit(1 if fails else 0)

## 单人练习：只用一套键和 Tab，照着提示做完四段
var who := 0; var t0 := 0
func only(w: int, names: String, sec: float) -> void:
	if who != w: key(KEY_TAB, true); await frames(1); key(KEY_TAB, false); await frames(2); who = w; on = {}
	await set_keys(names); await frames(int(sec * 60))
var on := {}
const MAP := { "left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S, "act": KEY_F, "ability": KEY_G }
func set_keys(names: String) -> void:
	var want := {}; for n in names.split(" ", false): want[MAP[n]] = true
	for c: Key in MAP.values(): if on.has(c) != want.has(c): key(c, want.has(c))
	on = want; await frames(1)
func go_to(w: int, x: float, tol := .08, extra := "") -> void:
	var n := 0
	await only(w, extra, .02)
	while absf(main.sim.dolls[w].x - x) > tol and n < 600: n += 1; await set_keys(("right " if main.sim.dolls[w].x < x else "left ") + extra)
	await set_keys(extra)
func solo() -> void:
	main.begin(true, 0); await frames(5); who = 0; var s = main.sim
	# 一、踏碓：细妹站到右头，阿秀推箱、爬上去、跳
	await go_to(0, .60, .1); await only(0, "right", 2.2); await only(0, "", .2); var cx: float = s.crate.x; ok("单人：箱子推到位", cx > 2.0, "%.2f" % cx)
	await only(1, "right up", .1); var n := 0
	while s.dolls[1].x < 4.9 and n < 900 and s.beat == 0: n += 1; await set_keys("right up" if n % 40 < 25 else "right")
	await go_to(1, 5.0, .12); await only(1, "", .4)
	await go_to(0, cx - .9, .1); await only(0, "", .3); await only(0, "up", .15); await only(0, "up right", .35); await go_to(0, cx + .1, .15); await only(0, "", .4); await only(0, "right up", .3); await only(0, "up", .12)
	n = 0
	while main.sim.dolls[1].y < 1.0 and n < 90: n += 1; await frames(1)
	ok("单人：细妹弹起来了", main.sim.dolls[1].y > 1.0 or main.sim.dolls[1].vy > 3.0, "%.2f" % main.sim.dolls[1].y)
	main.keys.solo = false; main.begin(true, 3); await frames(5); who = 0; await go_to(0, 20.9, .1); await only(0, "act", .3); await only(1, "", .05); await go_to(1, 21.7, .1); await only(1, "act", 2.2); ok("单人：换人以后，另一个保持按住，门杠能抬起来", main.state == "ending", main.state)
	await set_keys("")
