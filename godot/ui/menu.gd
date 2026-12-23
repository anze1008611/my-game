extends Control
## 菜单：键盘、手柄、鼠标都能用
const Text := preload("res://ui/text.gd")
const INK := Color("3a2a1e"); const CLOTH := Color("f1e4c8")
var game; var hud; var page := ""; var items: Array = []; var at := 0; var stack: Array = []; var t := 0.0; var rects: Array[Rect2] = []; var fade := 0.0
func _ready() -> void: set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; process_mode = Node.PROCESS_MODE_ALWAYS

func open(p: String, push := false) -> void:
	if push: stack.append([page, at])
	else: stack.clear()
	page = p; at = 0; build(); fade = 0.0
func close() -> void: page = ""; items = []; stack.clear()
func back() -> void:
	if stack.size() > 0: var s: Array = stack.pop_back(); page = s[0]; build(); at = mini(s[1], items.size() - 1); game.sound.play("ui_move")
	elif page == "pause": game.resume()
func build() -> void:
	items = []
	match page:
		"title": for k: String in ["start", "solo", "pick", "settings", "quit"]: items.append({ "k": k })
		"pause": for k: String in ["resume", "again", "settings", "title", "quit"]: items.append({ "k": k })
		"pick": for i in 4: items.append({ "k": "beat%d" % i })
		"settings": for k: String in ["quality", "bright", "full", "sfx", "music", "scheme", "test", "pads", "shake", "lang", "back"]: items.append({ "k": k })
		"end": for k: String in ["replay", "title", "quit"]: items.append({ "k": k })
	at = clampi(at, 0, maxi(0, items.size() - 1))
func value(k: String) -> String:
	var o: Dictionary = game.options
	match k:
		"quality": return Text.t("q-1") % Text.t("q%d" % game.stage.quality) if o.quality < 0 else Text.t("q%d" % o.quality)
		"full": return Text.t("full%d" % int(o.full))
		"bright": return "●".repeat(int(o.bright) + 1) + "○".repeat(4 - int(o.bright))
		"sfx", "music": return "●".repeat(int(o[k])) + "○".repeat(10 - int(o[k]))
		"scheme": return game.data.controls.schemes[o.scheme].name if Text.lang == "zh" else "%d / 3" % (o.scheme + 1)
		"pads": return Text.t("pads%d" % int(o.pads))
		"shake": return Text.t("on") if o.shake else Text.t("off")
		"lang": return Text.t("lang0") if o.lang == "zh" else Text.t("lang1")
	return ""
func change(k: String, d: int) -> void:
	var o: Dictionary = game.options
	match k:
		"quality": o.quality = wrapi(o.quality + d, -1, 3)
		"full": o.full = not o.full
		"bright": o.bright = clampi(int(o.bright) + d, 0, 4)
		"sfx", "music": o[k] = clampi(int(o[k]) + d, 0, 10)
		"scheme": o.scheme = wrapi(int(o.scheme) + d, 0, game.data.controls.schemes.size())
		"pads": o.pads = not o.pads
		"shake": o.shake = not o.shake
		"lang": o.lang = "en" if o.lang == "zh" else "zh"
		_: return
	game.apply_options(k); game.sound.play("ui_move")
func choose() -> void:
	if items.is_empty(): return
	var k: String = items[at].k; game.sound.play("ui_ok")
	match k:
		"start": game.begin(false)
		"replay": game.begin(game.keys.solo)
		"solo": game.begin(true)
		"pick": open("pick", true)
		"beat0", "beat1", "beat2", "beat3": game.begin(false, int(k[4]))
		"settings": open("settings", true)
		"test": open("test", true)
		"back": back()
		"resume": game.resume()
		"again": game.again()
		"title": game.to_title()
		"quit": game.quit()
		_: change(k, 1)

func key(e: InputEvent) -> bool:
	if page == "": return false
	if e is InputEventMouseMotion:
		for i in rects.size(): if rects[i].has_point(e.position) and at != i: at = i; game.sound.play("ui_move")
		return true
	if e is InputEventMouseButton and e.pressed:
		for i in rects.size():
			if rects[i].has_point(e.position):
				at = i
				if e.button_index == MOUSE_BUTTON_LEFT: choose()
				elif e.button_index == MOUSE_BUTTON_RIGHT: change(items[i].k, -1)
		return true
	var d := ""
	if e is InputEventKey and e.pressed:
		var k: Key = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
		if page == "test": if k == KEY_ESCAPE: back(); 
		if page == "test": return true
		match k:
			KEY_UP, KEY_W: d = "up"
			KEY_DOWN, KEY_S: d = "down"
			KEY_LEFT, KEY_A: d = "left"
			KEY_RIGHT, KEY_D: d = "right"
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F, KEY_K: d = "ok" if not e.echo else ""
			KEY_ESCAPE: d = "back" if not e.echo else ""
	elif e is InputEventJoypadButton and e.pressed:
		if page == "test": if e.button_index == JOY_BUTTON_START or e.button_index == JOY_BUTTON_BACK: back()
		if page == "test": return true
		d = { JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down", JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right", JOY_BUTTON_A: "ok", JOY_BUTTON_X: "ok", JOY_BUTTON_B: "back", JOY_BUTTON_START: "back" }.get(e.button_index, "")
	match d:
		"up": at = wrapi(at - 1, 0, items.size()); game.sound.play("ui_move")
		"down": at = wrapi(at + 1, 0, items.size()); game.sound.play("ui_move")
		"left": change(items[at].k, -1)
		"right": change(items[at].k, 1)
		"ok": choose()
		"back": back()
	return true

func step(dt: float) -> void: t += dt; fade = minf(1.0, fade + dt * 5.0); queue_redraw()
func label(k: String) -> String: return Text.t(k)
func _draw() -> void:
	rects.clear(); if page == "": return
	var v := get_viewport_rect().size; var f: Font = hud.font
	if page != "title" and page != "end": draw_rect(Rect2(Vector2.ZERO, v), Color(.05, .05, .10, .55 * fade))
	if page == "test": keytest(v); return
	var fs := 40; var gap := 66.0; var wide := 460.0
	for q: Dictionary in items: wide = maxf(wide, f.get_string_size(label(q.k), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + (f.get_string_size(value(q.k), HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 130 if value(q.k) != "" else 90.0))
	var h := gap * items.size() + 56; var x := 120.0 if page == "title" or (stack.size() > 0 and stack[0][0] == "title") else v.x / 2 - wide / 2; var y := v.y - h - 130 if page == "title" else (v.y - h) / 2 + 30
	if page == "end": x = v.x - wide - 130; y = v.y / 2 - 20
	if page == "pause": title_line(Text.t("paused"), Vector2(x + wide / 2, y - 34), 48, true)
	patch(Rect2(x, y, wide, h))
	for i in items.size():
		var r := Rect2(x + 22, y + 28 + i * gap, wide - 44, gap - 6); rects.append(r); var on := i == at
		if on: var b := StyleBoxFlat.new(); b.bg_color = Color("2b86bd"); b.set_corner_radius_all(14); draw_style_box(b, r); draw_dashed_line(r.position + Vector2(12, 7), Vector2(r.end.x - 12, r.position.y + 7), Color(1, 1, 1, .6), 2.0, 9.0); draw_dashed_line(Vector2(r.position.x + 12, r.end.y - 7), r.end - Vector2(12, 7), Color(1, 1, 1, .6), 2.0, 9.0)
		draw_string(f, Vector2(r.position.x + 24 + (6 * sin(t * 5) if on else 0.0), r.position.y + 45), label(items[i].k), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("fff8e8") if on else INK)
		var s := value(items[i].k)
		if s != "": var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x; draw_string(f, Vector2(r.end.x - w - 24, r.position.y + 43), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("fff0c0") if on else Color("7a5c3c"))
	if page == "end": return
	var tip: String = Text.t("tip_menu") % "F / K"; hud_text(tip, Vector2(x + 6, v.y - 40 if page == "title" else y + h + 44), 24)
func hud_text(s: String, p: Vector2, size_: int) -> void: draw_string_outline(hud.font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 8, Color(.05, .04, .07, .8)); draw_string(hud.font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, Color(1, .96, .87, .9))
func title_line(s: String, p: Vector2, size_: int, mid := false) -> void:
	if mid: p.x -= hud.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x / 2
	draw_string_outline(hud.font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 14, Color(.10, .06, .07, .9)); draw_string(hud.font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, Color("fff0cf"))
func patch(r: Rect2) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = Color(CLOTH, .97); s.set_corner_radius_all(26); s.shadow_color = Color(0, 0, 0, .45); s.shadow_size = 12; s.shadow_offset = Vector2(0, 6); draw_style_box(s, r); var i := r.grow(-10); var e := Color("8a6a3c", .8)
	for q: Array in [[i.position + Vector2(18, 0), Vector2(i.end.x - 18, i.position.y)], [Vector2(i.position.x + 18, i.end.y), i.end - Vector2(18, 0)], [i.position + Vector2(0, 18), Vector2(i.position.x, i.end.y - 18)], [Vector2(i.end.x, i.position.y + 18), i.end - Vector2(0, 18)]]: draw_dashed_line(q[0], q[1], e, 2.5, 10.0)
func keytest(v: Vector2) -> void:
	title_line(Text.t("test"), Vector2(v.x / 2, v.y * .22), 54, true)
	for w in 2:
		var c := Vector2(v.x * (.30 if w == 0 else .70), v.y * .5); patch(Rect2(c - Vector2(300, 190), Vector2(600, 380))); var on: Dictionary = game.keys.raw(w); var nm: String = Text.pick(game.data.story.names[["xiu", "mei"][w]]); draw_string(hud.font, c + Vector2(-hud.font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x / 2, -118), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, hud.WHO[["xiu", "mei"][w]])
		for q: Array in [["up", -140, -30], ["left", -220, 60], ["down", -140, 60], ["right", -60, 60], ["act", 90, 20], ["ability", 180, 20]]: draw_key(c + Vector2(q[1], q[2]), game.keys.name_of(w, q[0]), on[q[0]])
	var tip: String = Text.t("tip_test"); hud_text(tip, Vector2(v.x / 2 - hud.font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x / 2, v.y * .82), 28)
func draw_key(c: Vector2, s: String, on: bool) -> void:
	var b := StyleBoxFlat.new(); b.bg_color = Color("f2c94c") if on else Color("3a2f3a"); b.set_corner_radius_all(14); b.border_width_bottom = 2 if on else 7; b.border_color = Color("b78a22") if on else Color("1d161d"); draw_style_box(b, Rect2(c - Vector2(36, 36), Vector2(72, 72))); var w: float = hud.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x; draw_string(hud.font, c + Vector2(-w / 2, 11), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, INK if on else Color("fff3d8"))
