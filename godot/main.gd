extends Node
## 总管：开场、游玩、暂停、结尾，把规则、画面、声音、字幕连起来
const Data := preload("res://sim/data.gd"); const Sim := preload("res://sim/sim.gd"); const Stage := preload("res://view/stage.gd"); const Keys := preload("res://ui/keys.gd"); const Sound := preload("res://ui/sound.gd"); const Teller := preload("res://ui/teller.gd"); const Hud := preload("res://ui/hud.gd"); const Menu := preload("res://ui/menu.gd"); const Text := preload("res://ui/text.gd")
const SAVE := "user://settings.cfg"
var data: Dictionary; var sim; var stage; var keys: Keys; var sound; var teller; var hud; var menu; var state := "load"; var paused := false; var acc := 0.0; var since := 0.0
var options := { "quality": -1, "bright": 2, "full": true, "sfx": 8, "music": 6, "scheme": 0, "pads": false, "shake": true, "lang": "zh" }
var picks := ["", ""]; var fps_label: Label; var slow := 0.0; var settle := 0.0; var warned := false; var end_stats := ""; var bear_px := 0.0; var bear_was := ""; var creak := 0.0; var log_ := []

func _ready() -> void:
	get_tree().auto_accept_quit = true; process_mode = Node.PROCESS_MODE_ALWAYS; load_options()
	data = Data.load_all(outside()); keys = Keys.new(data.controls); sound = Sound.new(); add_child(sound); sim = Sim.new(data); stage = Stage.new(data.level); stage.sim = sim; add_child(stage); move_child(stage, 0)
	var layer := CanvasLayer.new(); add_child(layer); hud = Hud.new(); hud.game = self; hud.font = load("res://fonts/buoukai.ttf"); layer.add_child(hud); menu = Menu.new(); menu.game = self; menu.hud = hud; layer.add_child(menu)
	fps_label = Label.new(); fps_label.visible = false; fps_label.position = Vector2(20, 1030); fps_label.add_theme_font_size_override("font_size", 24); layer.add_child(fps_label)
	teller = Teller.new(); teller.story = data.story; teller.sound = sound; teller.stage = stage; stage.fx.sound.connect(sound.play); stage.fx.rumble.connect(keys.rumble); keys.pads_changed.connect(on_pads); Input.joy_connection_changed.connect(keys.joy)
	for k: String in options: apply_options(k, false)
	to_title()
	for q: String in data.problems: print("[data] ", q)
	if data.problems.size() > 0: state = "problem"; menu.close()

func outside() -> String: return "" if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("data")
func load_options() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE) != OK: return
	for k: String in options: var v: Variant = c.get_value("options", k, options[k]); if typeof(v) == typeof(options[k]): options[k] = v
	options.quality = clampi(options.quality, -1, 2); options.bright = clampi(options.bright, 0, 4); options.sfx = clampi(options.sfx, 0, 10); options.music = clampi(options.music, 0, 10); options.scheme = clampi(options.scheme, 0, 2); options.lang = "en" if options.lang == "en" else "zh"
func apply_options(k: String, save := true) -> void:
	match k:
		"quality": stage.set_quality(options.quality if options.quality >= 0 else guess()); slow = 0.0; settle = 0.0
		"bright": stage.env.tonemap_exposure = 1.18 * [.72, .86, 1.0, 1.25, 1.55][options.bright]
		"full": if DisplayServer.get_name() != "headless" and not testing(): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if options.full else DisplayServer.WINDOW_MODE_WINDOWED)
		"sfx": sound.volume("Sfx", pow(options.sfx / 10.0, 1.6)); sound.volume("Voice", pow(options.sfx / 10.0, 1.6))
		"music": sound.volume("Music", pow(options.music / 10.0, 1.6))
		"scheme": keys.scheme = mini(options.scheme, data.controls.schemes.size() - 1); keys.release_all()
		"pads": keys.swap = options.pads
		"lang": Text.lang = options.lang
	if not save or testing(): return
	var c := ConfigFile.new()
	for q: String in options: c.set_value("options", q, options[q])
	c.save(SAVE)
func testing() -> bool: return OS.get_cmdline_user_args().has("--test")
## 自动画质：独立显卡从高开始，集成显卡从中开始，软件渲染用低
func guess() -> int:
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: return 2
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU: return 1
	return 0
## 连着几秒不到 45 帧就降一档，只在自动时
func watch_speed(dt: float, fps := Engine.get_frames_per_second(), focused := DisplayServer.window_is_focused()) -> void:
	settle += dt
	if options.quality >= 0 or settle < 4.0 or stage.quality == 0 or not focused: return
	slow = slow + dt if fps < 45.0 else maxf(0.0, slow - dt * 2.0)
	if slow > 3.0: stage.set_quality(stage.quality - 1); slow = 0.0; settle = 0.0; hud.say(Text.t("lower"))

# ------------------------------------------------------------ 换场
func fresh(beat := 0) -> void:
	sim = Sim.new(data, beat); stage.reset(sim); teller.clear(); teller.said.clear(); keys.release_all(); hud.hint_left = 0.0; hud.hits_was = 0; bear_was = ""; acc = 0.0; sim.drain()
func to_title() -> void:
	paused = false; fresh(); state = "title"; since = 0.0; stage.alive = [0.0, 0.0]; stage.cam_goal = [Vector3(-.35, 1.42, 0), 7.6]; stage.look_cam(0.0, true); menu.open("title"); hud.visible_play = false; sound.full_on = true; hud.iris = 0.0
func begin(solo: bool, beat := 0) -> void:
	menu.close(); fresh(beat); keys.solo = solo; keys.active = 0; since = 0.0; hud.moved = [0.0, 0.0]; hud.jumped = [false, false]
	if beat == 0: state = "wake"; stage.alive = [0.0, 0.0]; stage.cam_goal = [Vector3(-.2, 1.02, 0), 6.6]; teller.say("open1", .5); teller.say("open2", .5)
	else: stage.alive = [1.0, 1.0]; play(true)
	if beat == 3: stage.wash = 1.0
func play(first := false) -> void:
	state = "play"; stage.cam_goal = null; stage.alive = [1.0, 1.0]; hud.visible_play = true; hud.goal_big = 5.0; sound.full_on = false; stage.unthread(); teller.on_beat(sim.beat, true)
	if first: stage.look_cam(0.0, true)
	if keys.solo: hud.say(Text.t("solo_tip"), 6.0)
func pause() -> void:
	if state != "play" or paused: return
	paused = true; keys.release_all(); menu.open("pause"); sound.play("ui_move")
func resume() -> void: paused = false; menu.close(); keys.release_all()
func again() -> void: resume(); sim.restart(); events()
func quit() -> void: get_tree().quit()
func on_pads(lost: bool) -> void:
	hud.say(Text.t("lost_pad") if lost else Text.t("new_pad"))
	if lost: pause()
func keyed(s: String) -> String:   # 提示里的键名换成现在这套
	if keys.scheme == 0 and not keys.solo and not keys.by_pad[0] and not keys.by_pad[1]: return s
	for q: Array in [["F", 0, "act"], ["G", 0, "ability"], ["K", 1, "act"], ["L", 1, "ability"]]: s = s.replace(" %s " % q[0], " \u0001%s%s " % [q[1], q[2]]).replace(" %s，" % q[0], " \u0001%s%s，" % [q[1], q[2]]).replace(" %s。" % q[0], " \u0001%s%s。" % [q[1], q[2]])
	for w in 2: for k: String in ["act", "ability"]: s = s.replace("\u0001%d%s" % [w, k], keys.name_of(w if not keys.solo else keys.active, k))
	return s

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and keys: keys.release_all(); if not testing() or OS.get_cmdline_user_args().has("--focus"): pause()
func _input(e: InputEvent) -> void:
	var press: bool = (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventJoypadButton and e.pressed) or (e is InputEventMouseButton and e.pressed); var k: Key = (e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode) if e is InputEventKey else KEY_NONE
	keys.feed(e)
	if press and k == KEY_F3: fps_label.visible = not fps_label.visible; return
	if press and k == KEY_F11: options.full = not options.full; apply_options("full"); return
	if state == "problem":
		if press: state = "title"; menu.open("title"); keys.release_all()
	elif menu.page != "": menu.key(e)
	elif not press: return
	elif state == "wake" and since > .6: since = 99.0; teller.clear()
	elif k == KEY_ESCAPE or (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START): pause()
	elif state == "play" and k == KEY_H: hud.hint_left = 0.0 if hud.hint_left > 0.0 else 14.0
	elif state == "play" and keys.solo and k == KEY_TAB: keys.switch(); sound.play("stitch")

# ------------------------------------------------------------ 每一帧
func _process(dt: float) -> void:
	dt = minf(dt, .1); since += dt; hud.step(dt); menu.step(dt); stage.cam_shake = options.shake; sound.cam_x = stage.focus.x; sound.half = stage.dist * .42
	if fps_label.visible: fps_label.text = "%d fps  %s  %s" % [Engine.get_frames_per_second(), Text.t("q%d" % stage.quality), RenderingServer.get_video_adapter_name()]
	if paused: sound.mood(dt, .25, 0, 0, stage.fire_k * .4, stage.night); return
	teller.step(dt)
	match state:
		"wake": wake(dt)
		"play": tick(dt)
		"ending": ending(dt)
	stage.alpha = clampf(acc * 60.0, 0.0, 1.0) if state == "play" else 1.0; stage.sync(dt); watch_speed(dt)
	var m: float = stage.tension; var on := state in ["play"]; var talk: float = .75 if not teller.line.is_empty() else 1.0
	sound.mood(dt, (1.0 - .8 * smoothstep(.2, .7, m)) * talk * .9 if on else 0.0, clampf(m * 1.6, 0, 1) * (1.0 if m < .95 else .5) if on else 0.0, 1.0 if on and sim.mood() == "chase" else 0.0, stage.fire_k, stage.night)

func tick(dt: float) -> void:
	acc += dt; var n := 0
	while acc >= 1.0 / 60.0 - 1e-6 and n < 6:
		acc -= 1.0 / 60.0; n += 1; stage.bear_px = sim.bear.x if sim.bear else 0.0; sim.step(keys.read()); keys.tapped.clear(); events()
		if state != "play": break
	if n >= 6: acc = 0.0
	teller.watch(sim, dt); little(dt)
	if teller.idle > 50.0 and hud.hint_left <= 0.0: hud.hint_left = 16.0; teller.idle = 8.0
	var fail: bool = sim.phase == "failed"
	hud.iris = move_toward(hud.iris, 1.0 if fail else 0.0, dt * (1.5 if fail else 1.9)); if hud.iris < .02: hud.iris_at = hud.at(sim.dolls[0].x, .8)

## 规则里不管、但该有声音的小动静
func little(dt: float) -> void:
	var b = sim.bear; var task: String = b.task + b.why if b else ""
	if task != bear_was:
		if b and b.task == "go": sound.play("sniff", b.x, -4.0)
		elif b and b.task in ["listen", "chase"]: sound.play("huh" if b.task == "listen" else "bigroar", b.x, -3.0, 1.0 if b.task == "listen" else 1.25)
		bear_was = task
	creak -= dt
	for p in sim.dolls:
		if creak <= 0.0 and p.pushing != 0: creak = .42; sound.play("creak", p.x, -10.0, .9 if p.pushing > 0 else 1.05); keys.rumble(p.who, .12, .22, .14); stage.fx.dust(Vector3(p.x + p.facing * .5, 0, .1), 2, .5)
		elif creak <= 0.0 and p.target == "rope": creak = .34; sound.play("tug", p.x, -4.0); keys.rumble(p.who, .3, .2, .12)
		elif creak <= 0.0 and p.target in ["rescue", "ladle"]: creak = .30; sound.play("rustle", p.x, -7.0, .9)
	if creak <= 0.0 and sim.beat == 3 and sim.bar > 0.02: creak = .5; sound.play("creak", 21.2, -5.0, .7 + sim.bar * .5); keys.rumble(0, .3, .5, .2); keys.rumble(1, .3, .5, .2)

func events() -> void:
	for e: Dictionary in sim.drain():
		log_.append(e)
		if e.get("say", "") in ["suspicious", "search"]: sound.play("warn", sim.bear.x)
		if e.has("say"): teller.say(e.say)
		elif e.has("beat"): hud.goal_big = 5.0; hud.hint_left = 0.0; teller.on_beat(e.beat, sim.stats[e.beat].seconds == 0.0)
		elif e.has("phase"):
			if e.phase == "failed": sound.play("stitch", INF, 0.0, .6); hud.say(Text.t("failed"), 2.0)
			elif e.phase == "won": finish()
			elif e.phase == "play": stage.reborn()
		else: stage.fx.event(e)
		if not e.has("say"): teller.idle = 0.0 if e.has("beat") or e.has("done") or e.has("launch") or (e.has("splash") and (e.hit or e.doused)) else teller.idle

# ------------------------------------------------------------ 开场：线牵着，布偶活过来
func wake(_dt: float) -> void:
	var k := clampf((since - 2.6) / 1.6, 0, 1)
	for w in 2: var kk := smoothstep(0.0, 1.0, clampf(k * 1.5 - w * .5, 0, 1)); if stage.alive[w] < .02 and kk >= .02: sound.play("stitch", sim.dolls[w].x, 2.0, 1.0 + w * .2); stage.gst[w].sq_v = 4.0
	for w in 2: stage.alive[w] = smoothstep(0.0, 1.0, clampf(k * 1.5 - w * .5, 0, 1))
	stage.threads(clampf((since - .8) / 1.4, 0, 1), 1.0 - smoothstep(5.2, 6.4, since))
	if since > 6.6 and not teller.busy(): play()

# ------------------------------------------------------------ 结尾
var end_part := 0; var end_wait := 0.0
func finish() -> void:
	state = "ending"; end_part = 0; end_wait = 0.0; since = 0.0; picks = ["", ""]; hud.visible_play = false; sim.ladle = "floor"; sim.ladle_x = 19.75; sim.ladle_y = 0.0; for p in sim.dolls: p.target = ""; p.crouch = false; p.water = false; p.charge = -1.0
	teller.clear(); teller.say("end1", 1.6); teller.say("end2", .4); sound.play("dooropen", 21.2, 2.0); sound.full_on = true; keys.release_all(); stage.cam_goal = [Vector3(20.2, 1.30, 0), 8.2]
	var s := { "sec": 0.0, "catches": 0, "rescues": 0, "restarts": 0 }
	for b: Dictionary in sim.stats: s.sec += b.seconds; s.catches += b.catches; s.rescues += b.rescues; s.restarts += b.restarts
	end_stats = Text.t("time") % [int(s.sec) / 60, int(s.sec) % 60] + "\n" + Text.t("stat") % [s.catches, s.rescues, s.restarts]
func ending(dt: float) -> void:
	end_wait += dt; var go := [20.72, 21.42]
	if end_part == 0:
		for w in 2: var p = sim.dolls[w]; p.px = p.x; p.grounded = true; if since > 1.2: p.x = move_toward(p.x, go[w], dt * .9); p.facing = 1 if go[w] > p.px + .001 else -1 if go[w] < p.px - .001 else p.facing; if since > 2.4: stage.gst[w].face_yaw = [.55, -.55][w]; stage.gst[w].face_z = -.55
		if since > 3.0 and not teller.busy(): end_part = 1; end_wait = 0.0; keys.tapped.clear()
	elif end_part == 1:
		var r := [keys.raw(0), keys.raw(1)]; keys.tapped.clear()
		for w in 2:
			var p = sim.dolls[w]; p.px = p.x; var q: Dictionary = r[w] if not keys.solo else {} 
			if keys.solo: q = {}; for k: String in ["act", "ability"]: q[k] = r[0][k] or r[1][k] if (picks[0] == "") == (w == 0) and end_wait > .4 else false
			if picks[w] == "" and (q.act or q.ability): picks[w] = "h" if q.act else "f"; sound.play("stitch", p.x); if keys.solo: keys.release_all(); end_wait = 0.0
		if picks[0] != "" and picks[1] != "": end_part = 2; end_wait = 0.0; tableau()
	elif end_part == 2 and end_wait > 1.4: end_part = 3; end_wait = 0.0; var key: String = picks[0] + picks[1]; teller.queue.append({ "key": "choice_" + key, "wait": 0.0 })
	elif end_part == 3 and end_wait > .5 and not teller.busy(): end_part = 4; teller.say("end3", .6)
	elif end_part == 4 and not teller.busy(): end_part = 5; menu.open("end")
func tableau() -> void:
	for w in 2: var s: Dictionary = stage.gst[w]; s.face_yaw = [.22, -.22][w] if picks[0] == "f" or picks[1] == "f" else 0.0; s.face_z = -.35; s.end = ("reach" if w == 0 else "reach0") if picks[w] == "h" else "silly"; s.mood = "happy"
	if picks[0] == "h" and picks[1] == "h": sim.dolls[0].x += .05; sim.dolls[1].x -= .05   # 靠近一点，手才碰得到
	stage.cam_goal = [Vector3(20.75, 1.02, 0), 5.6]; sound.play("bowl4", INF, 0.0); sound.play("bowl2", INF, -3.0)
