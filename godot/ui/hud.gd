extends Control
## 游戏里的字和提示：都画成缝在布片上的样子
const Text := preload("res://ui/text.gd")
const INK := Color("3a2a1e"); const CLOTH := Color("f1e4c8"); const RED := Color("d23a26")
const WHO := { "xiu": Color("2b86bd"), "mei": Color("d1607c"), "gran": Color("8a6a3c"), "bear": Color("5a4636") }
var font: Font; var game; var t := 0.0; var goal_big := 0.0; var hint_left := 0.0; var toast := ""; var toast_left := 0.0; var iris := 0.0; var iris_at := Vector2.ZERO; var cover: ColorRect; var red := 0.0; var pop := {}; var moved := [0.0, 0.0]; var jumped := [false, false]; var crouched := [false, false]; var visible_play := false; var hits_pop := 0.0; var hits_was := 0
func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	cover = ColorRect.new(); cover.set_anchors_preset(PRESET_FULL_RECT); cover.mouse_filter = MOUSE_FILTER_IGNORE; cover.show_behind_parent = true; var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = """shader_type canvas_item; uniform vec2 at = vec2(.5); uniform float open = 1.; uniform float aspect = 1.78; uniform float red = 0.; uniform float t = 0.;
void fragment(){ vec2 p = UV - at; p.x *= aspect; float a = atan(p.y, p.x); float r = length(p) + .010 * sin(a * 22.); float R = open * 1.9; float hole = smoothstep(R, R + .006, r);
 vec2 q = UV * 2. - 1.; float v = pow(clamp(max(abs(q.x), abs(q.y)), 0., 1.), 5.) * red * (.75 + .25 * sin(t * 9.));
 float dash = step(.45, fract(a * 11.46)) * smoothstep(.010, .004, abs(r - R - .030)) * step(open, .99); vec3 c = mix(vec3(.72,.10,.05), vec3(.055,.045,.060) + dash * vec3(.75,.66,.48), hole); COLOR = vec4(c, max(hole, v * .75)); }"""
	cover.material = m; add_child(cover)

func patch(r: Rect2, c: Color, edge: Color, a := 1.0, round_ := 16) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = Color(c, a); s.set_corner_radius_all(round_); s.shadow_color = Color(0, 0, 0, .35 * a); s.shadow_size = 7; s.shadow_offset = Vector2(0, 4); draw_style_box(s, r)
	var i := r.grow(-8); var e := Color(edge, .8 * a); var k := maxf(4.0, round_ - 8.0)
	for q: Array in [[i.position + Vector2(k, 0), Vector2(i.end.x - k, i.position.y)], [Vector2(i.position.x + k, i.end.y), i.end - Vector2(k, 0)], [i.position + Vector2(0, k), Vector2(i.position.x, i.end.y - k)], [Vector2(i.end.x, i.position.y + k), i.end - Vector2(0, k)]]: draw_dashed_line(q[0], q[1], e, 2.5, 9.0)
func width(s: String, size_: int) -> float: return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
func put(s: String, at: Vector2, size_: int, c: Color, mid := false, outline := 0) -> void:
	if mid: at.x -= width(s, size_) / 2
	if outline: draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, outline, Color(.06, .04, .05, c.a * .85))
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)
func cap(at: Vector2, s: String, size_ := 30, on := false, a := 1.0) -> float:   # 一粒纽扣样的键帽，返回宽度
	var w := maxf(width(s, size_) + 22, size_ + 18.0); var r := Rect2(at - Vector2(0, (size_ + 18) / 2.0), Vector2(w, size_ + 18)); var b := StyleBoxFlat.new(); b.bg_color = Color(Color("f2c94c") if on else Color("3a2f3a"), a); b.set_corner_radius_all(12); b.border_width_bottom = 5; b.border_color = Color(Color("b78a22") if on else Color("1d161d"), a); draw_style_box(b, r)
	put(s, Vector2(r.position.x + w / 2, at.y + size_ * .33 - 1), size_, Color(INK if on else Color("fff3d8"), a), true); return w
func fold(s: String, size_: int, w: float) -> Array[String]:
	var out: Array[String] = []; var cur := ""; var words := s.split(" ") if Text.lang == "en" else s.split("")
	for x in words:
		var add := (cur + " " + x if cur != "" else x) if Text.lang == "en" else cur + x
		if width(add, size_) > w and cur != "" and not x in "，。！？、；：～…”）": out.append(cur); cur = x
		else: cur = add
	if cur != "": out.append(cur)
	return out
func say(s: String, sec := 3.5) -> void: toast = s; toast_left = sec
func at(x: float, y: float, z := 0.0) -> Vector2: return game.stage.cam.unproject_position(Vector3(x, y, z))

func step(dt: float) -> void:
	t += dt; goal_big = maxf(0.0, goal_big - dt); hint_left = maxf(0.0, hint_left - dt); toast_left = maxf(0.0, toast_left - dt); hits_pop = maxf(0.0, hits_pop - dt * 1.6); var sim = game.sim
	if sim.hits != hits_was: hits_was = sim.hits; hits_pop = 1.0 if sim.hits > 0 else 0.0
	red = move_toward(red, 1.0 if visible_play and sim.phase == "play" and sim.mood() == "chase" else 0.0, dt * 3.0)
	var m: ShaderMaterial = cover.material; var v := get_viewport_rect().size; m.set_shader_parameter("open", 1.0 - iris); m.set_shader_parameter("at", iris_at / v); m.set_shader_parameter("aspect", v.x / v.y); m.set_shader_parameter("red", red); m.set_shader_parameter("t", t)
	for w in 2: var p = sim.dolls[w]; if game.state == "play": moved[w] += absf(p.x - p.px); jumped[w] = jumped[w] or (not p.grounded and p.vy > 1.0); crouched[w] = crouched[w] or p.crouch
	queue_redraw()

func _draw() -> void:
	var v := get_viewport_rect().size
	if visible_play: play(v)
	match game.state:
		"title": if game.menu.page == "title": banner(v)
		"ending": final(v)
		"wake": put(Text.t("skip"), Vector2(v.x - width(Text.t("skip"), 24) - 40, v.y - 30), 24, Color(1, .95, .85, .6), false, 6)
		"problem": problem(v)
	subtitle(v)
	if toast_left > 0.0: var w := width(toast, 30) + 60; var a := minf(1.0, toast_left * 2.0); patch(Rect2(v.x / 2 - w / 2, 34, w, 64), CLOTH, INK, a); put(toast, Vector2(v.x / 2, 77), 30, Color(INK, a), true)

func subtitle(v: Vector2) -> void:
	var l: Dictionary = game.teller.line
	if l.is_empty(): return
	var name_: String = Text.pick(game.data.story.names[l.who]); var ls: Array[String] = fold(l.text, 42, minf(1300, v.x - 300)); var w := 0.0
	for s in ls: w = maxf(w, width(s, 42))
	var h: float = 58.0 * ls.size() + 34; var a := clampf(game.teller.left * 5.0, 0, 1); var r: Rect2 = Rect2(v.x / 2 - w / 2 - 48, v.y - 40 - h, w + 96, h); patch(r, CLOTH, WHO[l.who], a * .96, 22)
	for i in ls.size(): put(ls[i], Vector2(v.x / 2, r.position.y + 60 + i * 58), 42, Color(INK, a), true)
	var nw := width(name_, 30) + 36; var tag := Rect2(r.position.x + 26, r.position.y - 30, nw, 46); var b := StyleBoxFlat.new(); b.bg_color = Color(WHO[l.who], a); b.set_corner_radius_all(14); draw_style_box(b, tag); put(name_, Vector2(tag.position.x + nw / 2, tag.position.y + 34), 30, Color(1, .97, .90, a), true)

func play(v: Vector2) -> void:
	var sim = game.sim; var beat: Dictionary = game.data.story.beats[sim.L.beats[sim.beat].id]; var goal: String = Text.pick(beat.goal)
	# 目标：左上角一张布条；刚开始时大一些
	var big := smoothstep(0.0, 1.0, goal_big); var fs := int(lerpf(30, 40, big)); var w := width(goal, fs) + 64
	patch(Rect2(36, 34, w, fs + 36), CLOTH, INK, .94, 18); put(goal, Vector2(68, 34 + fs + 10), fs, INK)
	if hint_left <= 0.0: put(Text.t("hint_key"), Vector2(56, 34 + fs + 74), 24, Color(1, .95, .85, .75), false, 6)
	else:
		var ls: Array[String] = fold(game.keyed(Text.pick(beat.hint)), 30, minf(980, v.x - 160)); var a := minf(1.0, hint_left * 2.0); patch(Rect2(36, 34 + fs + 48, 1050, ls.size() * 44 + 40), Color("fbf3df"), Color("8a6a3c"), a * .97, 18)
		for i in ls.size(): put(ls[i], Vector2(72, 34 + fs + 104 + i * 44), 30, Color(INK, a))
	if sim.beat == 2:   # 三滴水：洗掉几块了
		for i in 3: var c := Vector2(v.x / 2 - 70 + i * 70, 74); var on: bool = i < sim.hits; var k := 1.0 + (hits_pop * .7 if i == sim.hits - 1 else 0.0); drop(c, 22 * k, Color("7fc4f0") if on else Color(.1, .12, .2, .55)); 
	# 熊的心思
	if sim.bear and sim.phase == "play" and not sim.bear.blind(): bear_mood(sim)
	for who in 2: doll(who, sim)

func drop(c: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 24: var a := i * TAU / 24.0; var q := Vector2(sin(a), -cos(a)); if q.y < 0.0: q.x *= 1.0 + q.y * .55; q.y *= 1.35; 
	for i in 24: var a := i * TAU / 24.0; var q := Vector2(sin(a), -cos(a)); q = Vector2(q.x * (1.0 + minf(0.0, q.y) * .75), q.y * (1.45 if q.y < 0 else 1.0)); p.append(c + q * r)
	draw_colored_polygon(p, col); p.append(p[0]); draw_polyline(p, Color(1, .97, .88, .9), 3.0, true)

func bear_mood(sim) -> void:
	var b = sim.bear; var m: String = sim.mood(); if b.suspicion < 4.0 and m != "chase": return
	var c := at(b.x, 2.55, -.2); var k := clampf(b.suspicion / 100.0, 0, 1); var hot := m == "chase"; var col := Color("ffc04a").lerp(RED, clampf((k - .45) * 2.2, 0, 1)) if not hot else RED; var r := 30.0 + (4.0 * sin(t * 14.0) if hot else 0.0)
	draw_circle(c, r + 5, Color(.08, .05, .06, .75)); draw_arc(c, r, -PI / 2, -PI / 2 + TAU * (1.0 if hot else k), 40, col, 7.0, true); put("！" if hot else "？", c + Vector2(0, 15), 44, col, true)

func doll(who: int, sim) -> void:
	var p = sim.dolls[who]; var top: float = p.y + (1.28 if who == 0 else 1.06) * (.72 if p.crouch else 1.0); var c := at(p.x, top + .22); var tint: Color = WHO[["xiu", "mei"][who]]
	if game.keys.solo and game.keys.active == who: draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -52), c + Vector2(13, -52), c + Vector2(0, -34)]), tint.lightened(.35))
	if p.hidden: eye(c + Vector2(0, -2)); c.y -= 40
	if sim.phase != "play": return
	if p.bundled:
		var o = sim.dolls[1 - who]; var q: Dictionary = sim.prompt(o); if q.is_empty() or o.target != "rescue": var j := sin(t * 9.0) * 4.0; put("！", c + Vector2(j, 0), 54, RED, true, 10)
		return
	if p.charge >= 0.0: aim(sim, p)
	if sim.beat == 0 and (moved[who] < 1.2 or not jumped[who]) and not (game.keys.solo and game.keys.active != who):   # 头一回：告诉你键在哪
		var other: float = sim.dolls[1 - who].x; var side := 0.0 if absf(other - p.x) > 3.2 else 128.0 * (1.0 if p.x > other else -1.0); var x := c.x - 150.0 + side; var y := c.y - 34.0; var K = game.keys
		var gp := 26.0 if Text.lang == "zh" else 52.0; patch(Rect2(x - 18, y - 74, 284 + gp * 2, 108), CLOTH, tint, .93, 18); var a := cap(Vector2(x, y - 34), K.name_of(who, "left"), 26, false); a += cap(Vector2(x + a + 6, y - 34), K.name_of(who, "right"), 26, false) + 6; put(Text.t("move"), Vector2(x + a / 2, y + 20), 24, INK, true); a += gp; var b := cap(Vector2(x + a, y - 34), K.name_of(who, "up"), 26); put(Text.t("jump"), Vector2(x + a + b / 2, y + 20), 24, INK, true); a += b + gp; b = cap(Vector2(x + a, y - 34), K.name_of(who, "down"), 26); put(Text.t("crouch"), Vector2(x + a + b / 2, y + 20), 24, INK, true); return
	var q: Dictionary = sim.prompt(p)
	if q.is_empty() or p.charge >= 0.0: pop[who] = 0.0; return
	pop[who] = minf(1.0, pop.get(who, 0.0) + .12); var e: float = pop[who]; var s: String = q[Text.lang]; var key: String = game.keys.name_of(who, q.key); var kw := maxf(width(key, 30) + 22, 48.0); var w := kw + width(s, 28) + 44; var r := Rect2(c.x - w / 2, c.y - 66 + (1.0 - e) * 18, w, 62)
	patch(r, CLOTH, tint, .95 * e, 18); cap(Vector2(r.position.x + 14, r.position.y + 31), key, 30, q.progress > 0.0, e); put(s, Vector2(r.position.x + 24 + kw, r.position.y + 41), 28, Color(INK, e))
	if q.progress > 0.0: var bar := Rect2(r.position.x + 12, r.end.y + 6, (w - 24), 10); draw_rect(bar, Color(.1, .07, .08, .7)); bar.size.x *= q.progress; draw_rect(bar, Color("f2c94c"))

func eye(c: Vector2) -> void:   # 闭着的眼睛：熊看不见
	draw_circle(c, 25, Color(.07, .06, .12, .7)); draw_arc(c + Vector2(0, -7), 14, .35, PI - .35, 18, Color("bcd0ff"), 4.0, true)
	for i in 3: var a := .75 + i * .82; draw_line(c + Vector2(0, -7) + Vector2.from_angle(a) * 15, c + Vector2(0, -7) + Vector2.from_angle(a) * 21, Color("bcd0ff"), 3.5, true)
func aim(sim, p) -> void:   # 泼水的虚线
	var a: Dictionary = sim.aim_path(p); var n := 0
	for q: Vector2 in a.points: n += 1; if n % 2 == 0: draw_circle(at(q.x, q.y), 5.5 - n * .03, Color(.62, .86, 1.0, .9))
	if a.points.size() > 0: var e: Vector2 = a.points[-1]; var good: bool = a.hit in ["fire", "bear"]; draw_arc(at(e.x, e.y), 17 + 2 * sin(t * 8), 0, TAU, 28, Color("ffd76a") if good else Color(.62, .86, 1.0), 4.0, true)

func banner(v: Vector2) -> void:
	var s: String = Text.pick(game.data.story.title); var fs := 150 if Text.lang == "zh" else 92; put(s, Vector2(112, 240 + 5), fs, Color(.08, .05, .06, .6), false, 26); put(s, Vector2(112, 240), fs, Color("ffeccb"), false, 18); var w := width(s, fs); draw_dashed_line(Vector2(118, 282), Vector2(112 + w, 282), Color("f2c94c"), 5.0, 20.0); put(Text.pick(game.data.story.subtitle), Vector2(118, 340), 40, Color("ffeccb"), false, 10)
func problem(v: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, v), Color(.05, .05, .10, .6)); var out: Array[String] = [Text.t("data_bad")]
	for q: String in game.data.problems: out.append_array(fold(q, 32, 1200))
	out.append(""); out.append(Text.t("any")); patch(Rect2(v.x / 2 - 670, v.y / 2 - out.size() * 25 - 40, 1340, out.size() * 50 + 70), CLOTH, INK)
	for i in out.size(): put(out[i], Vector2(v.x / 2 - 620, v.y / 2 - out.size() * 25 + 24 + i * 50), 32, INK)
func final(v: Vector2) -> void:
	var g = game
	if g.end_part >= 2:   # 定格：四边缝上一圈线
		var k := clampf((g.end_wait if g.end_part == 2 else 9.0) * 1.6, 0, 1); var c := Color(1, .93, .78, .9 * k); var m := lerpf(0.0, 26.0, k)
		for q: Array in [[Vector2(m, m), Vector2(v.x - m, m)], [Vector2(m, v.y - m), Vector2(v.x - m, v.y - m)], [Vector2(m, m), Vector2(m, v.y - m)], [Vector2(v.x - m, m), Vector2(v.x - m, v.y - m)]]: draw_dashed_line(q[0], q[1], c, 7.0, 26.0)
	if g.end_part == 1:
		var C: Dictionary = g.data.story.choice; var s: String = Text.pick(C.ask); put(s, Vector2(v.x / 2, 120), 58, Color("ffeccb"), true, 16)
		for w in 2:
			var who: String = ["xiu", "mei"][w]; var x := v.x * (.24 if w == 0 else .76); var r := Rect2(x - 230, v.y - 330, 460, 230); patch(r, CLOTH, WHO[who], 1.0, 24); put(Text.pick(g.data.story.names[who]), Vector2(x, r.position.y + 58), 40, WHO[who], true)
			if g.picks[w] != "": put("✓", Vector2(x, r.position.y + 164), 90, WHO[who], true); continue
			if g.keys.solo and w == 1 and g.picks[0] == "": continue
			for i in 2: var kw := cap(Vector2(x - 180, r.position.y + 110 + i * 66), g.keys.name_of(w if not g.keys.solo else g.keys.active, ["act", "ability"][i]), 32); put(Text.pick(C[["hand", "face"][i]]), Vector2(x - 160 + kw, r.position.y + 122 + i * 66), 38, INK)
	if g.end_part == 5:
		var ls: PackedStringArray = g.end_stats.split("\n"); var w := maxf(width(ls[0], 44), width(ls[1], 30)) + 110; var cx := maxf(v.x - 390.0, 0.0); var y0 := v.y / 2 - 250; cx = minf(cx, v.x - w / 2 - 50); patch(Rect2(cx - w / 2, y0, w, 170), CLOTH, INK, .96, 24); put(ls[0], Vector2(cx, y0 + 70), 44, INK, true); put(ls[1], Vector2(cx, y0 + 128), 30, Color("7a5c3c"), true)
