extends "res://view/puppet.gd"
## 阿秀、细妹。look 是眼睛看哪里；mood 决定眉毛和嘴。
var irises: Array[Node3D] = []; var shuts: Array[Node3D] = []; var joys: Array[Node3D] = []; var brows: Array[Node3D] = []; var mouths := {}
var braids := []; var t := 0.0; var walk := 0.0; var blink := 1.5; var mouth := "smile"; var sleep := 0.0
var grip := Node3D.new()

func setup(p: Resource, name_: String) -> void:
	super(p, name_); U = J.body.y / .40; var f: Dictionary = pack.face[who]
	for i in 2:
		var sg := -1.0 if i == 0 else 1.0; var e := Node3D.new(); head.add_child(e); eyes.append(e); e.position = Vector3(f.eye[0] * sg, f.eye[2], -f.eye[1]); e.basis = Basis.from_euler(Vector3(-f.eye_el, f.eye_az * sg, 0))
		for q: Array in [["_iris", irises], ["_shut", shuts], ["_joy", joys], ["_brow", brows]]: var h := Node3D.new(); e.add_child(h); Look.add(h, pack, who + q[0], cache, who); q[1].append(h)
	for m: String in ["o", "smile", "flat", "sad", "wow", "grin", "tongue"]: var h := Node3D.new(); head.add_child(h); Look.add(h, pack, who + "_m_" + m, cache, who); h.position = Vector3(f.mouth[0], f.mouth[2], -f.mouth[1] - .002); h.basis = Basis.from_euler(Vector3(-f.mouth_el * .8, 0, 0)); mouths[m] = h
	if who == "xiu":
		for i in 2:
			var c := { "at": Vector3(.232 * (-1 if i == 0 else 1), -.055, -.02), "n": [], "p": PackedVector3Array(), "v": PackedVector3Array() }
			for k in 3: var h := Node3D.new(); add_child(h); h.top_level = true; Look.add(h, pack, "xiu_braid%d" % k, cache, who); c.n.append(h)
			braids.append(c)
	add_child(grip); set_face("flat"); pose(stand())

func set_face(m: String, look := Vector2.ZERO, eye := "open", brow := Vector2.ZERO) -> void:
	mouth = m
	for k: String in mouths: mouths[k].visible = k == m
	for i in 2:
		var sg := -1.0 if i == 0 else 1.0; irises[i].position = Vector3(look.x * .020, look.y * .020, 0) * U; irises[i].visible = eye == "open"; shuts[i].visible = eye == "shut"; joys[i].visible = eye == "joy"
		brows[i].position = Vector3(0, .135 + brow.x * .022, .012) * (1.0 if who == "xiu" else .92); brows[i].rotation.z = sg * brow.y * .5

## s: 从规则里抄来的状态；dt: 这一格多久
func act(s: Dictionary, dt: float) -> void:
	t += dt; var p := stand(); var sp: float = absf(s.vx); var k := .55; var br := sin(t * 2.2); var face := Vector2(.5, 0); var m := "smile" if s.mood == "calm" else "flat"; var eye := "open"; var brow := Vector2.ZERO
	var top := 2.5; var ph := walk
	p.off = Vector3(0, br * .004 * U, 0); p.h0 += Vector3(0, br * .006, 0) * U; p.h1 += Vector3(0, br * .006, 0) * U; p.head = Vector3(br * .02, sin(t * .7) * .10, sin(t * .9) * .03)
	match s.mood:
		"cross": m = "flat"; brow = Vector2(-.4, -.55); p.h0 = Vector3(.07, .60, .17) * U; p.h1 = Vector3(-.07, .57, .19) * U; p.elbow = Vector3(1.0, .3, .3)
		"scared": m = "wow"; brow = Vector2(.8, .7); p.h0 = Vector3(-.13, .80, .20) * U; p.h1 = Vector3(.13, .80, .20) * U; p.bend = Vector3(-.10, 0, 0); p.head += Vector3(0, 0, sin(t * 31.0) * .04)
		"happy": m = "grin"; brow = Vector2(.5, .1); eye = "joy" if fmod(t, 3.0) < 1.6 else "open"
		"hide": m = "flat"; brow = Vector2(.5, .8); p.h0 = Vector3(-.035, .80, .235) * U; p.h1 = Vector3(.035, .79, .24) * U; p.bend = Vector3(.18, 0, 0); face = Vector2(sin(t * 1.3) * .8, .2)
	if s.grounded and s.crouch:
		if who == "mei": # 四脚着地爬
			var a := .13 * clampf(sp, 0.0, 1.0); p.off = Vector3(0, -.165 + .012 * absf(sin(ph)), -.12) * U; p.lean = 1.12; p.bend = Vector3(.12, sin(ph) * .12 * clampf(sp, 0, 1), 0); p.head = Vector3(-1.02 + br * .02, sin(ph) * .05, 0); p.elbow = Vector3(.6, 0, .8)
			var inv := (Basis.from_euler(Vector3(1.12, 0, 0))).inverse(); var piv: Vector3 = J.body
			for i in 2: var q := ph + PI * i; var g := Vector3((-.12 if i == 0 else .12), .085 + maxf(0.0, cos(q)) * .05 * clampf(sp, 0, 1), .36 + a * sin(q)) * U; p["h%d" % i] = piv + inv * (g - piv - p.off)
			for i in 2: var q := ph + PI * (1 - i); p["f%d" % i] = Vector3((-.10 if i == 0 else .10), .075 + maxf(0.0, cos(q)) * .04 * clampf(sp, 0, 1), -.20 + a * sin(q)) * U; p["p%d" % i] = .75
			p.knee = .5; p.hem = Vector3(-.75, 0, 0); m = "flat" if s.mood != "scared" else "wow"
		else:
			p.off = Vector3(0, -.205 + .02 * absf(sin(ph)) * minf(sp, 1), -.05); p.lean = .38; p.bend = Vector3(.16, 0, 0); p.head = Vector3(-.38 + br * .02, 0, 0); p.knee = .55; p.hem = Vector3(-.3, 0, 0); p.flare = .16; p.h0 = Vector3(-.17, .55, .22); p.h1 = Vector3(.17, .55, .22)
			for i in 2: var q := ph + PI * i; p["f%d" % i] = J["lh%d" % i] + Vector3((-.03 if i == 0 else .03), maxf(0.0, cos(q)) * .05 * minf(sp, 1), .02 + .11 * sin(q) * minf(sp, 1))
	elif s.grounded and s.pushing != 0:
		var a := .13; p.lean = .42 if s.pushing * s.facing > 0 else -.22; p.off = Vector3(0, -.05 + .015 * absf(sin(ph)), 0); p.h0 = Vector3(-.13, .70, .30); p.h1 = Vector3(.13, .70, .30); p.head = Vector3(-.25, 0, 0); m = "flat"; brow = Vector2(-.5, -.6); eye = "open"; p.flare = .1
		for i in 2: var q := ph + PI * i; p["f%d" % i] = J["lh%d" % i] + Vector3(0, maxf(0.0, cos(q)) * .06, -.06 + a * sin(q)); p["p%d" % i] = .25 * maxf(0.0, -sin(q))
	elif s.grounded and sp > .15:
		var r := clampf(sp / top, .25, 1.0); var a := .185 * r; p.off = Vector3(0, (-.02 + .035 * absf(cos(ph))) * U, 0); p.lean = .16 * r; p.twist = .16 * sin(ph) * r; p.roll = .05 * cos(ph) * r; p.head = Vector3(-.10 * r, -.12 * sin(ph) * r, .04 * cos(ph)); p.flare = .12 * r; p.hem = Vector3(-.10 * r, 0, .05 * sin(ph))
		for i in 2:
			var q := ph + PI * i; p["f%d" % i] = J["lh%d" % i] + Vector3(0, maxf(0.0, cos(q)) * .13 * r, a * sin(q)) * U; p["p%d" % i] = (.55 * maxf(0.0, -sin(q)) - .3 * maxf(0.0, sin(q))) * r
			if s.mood != "scared" and s.mood != "hide": p["h%d" % i] = Vector3((-.25 if i == 0 else .25), .52, .03 - .17 * r * sin(q)) * U
		if s.mood == "calm": m = "smile"
	elif not s.grounded:
		k = .7; p.flare = .22; p.knee = .3
		if s.launched: m = "wow"; brow = Vector2(1, .3); p.h0 = Vector3(-.33, .86, .02) * U; p.h1 = Vector3(.33, .86, .02) * U; p.f0 = Vector3(-.19, .14, .06) * U; p.f1 = Vector3(.19, .14, -.02) * U; p.hem = Vector3(.12 * sin(t * 20.0), 0, 0)
		elif s.vy > .5: m = "o"; p.lean = .10; p.h0 = Vector3(-.27, .80, .10) * U; p.h1 = Vector3(.27, .84, .06) * U; p.f0 = Vector3(-.085, .17, .10) * U; p.f1 = Vector3(.085, .10, -.10) * U; p.head = Vector3(-.12, 0, 0)
		else: m = "o"; brow = Vector2(.6, .2); p.h0 = Vector3(-.31, .90, .03) * U; p.h1 = Vector3(.31, .90, .03) * U; p.f0 = Vector3(-.10, .10, .09) * U; p.f1 = Vector3(.10, .14, -.05) * U; p.head = Vector3(.12, 0, 0); p.hem = Vector3(-.1, 0, 0)
	if s.water and s.charge < 0.0 and s.grounded: p.h1 = Vector3(.17, .60, .27) # 端着水，走得小心
	match s.do:
		"aim": k = .6; var c: float = s.charge; p.lean = -.10 - .16 * c; p.twist = -.25 - .45 * c; p.h1 = Vector3(.24 + .06 * c, .62 + .08 * c, .10 - .34 * c); p.h0 = Vector3(-.16, .76, .24); p.f0 = J.lh0 + Vector3(0, 0, .12); p.f1 = J.lh1 + Vector3(0, 0, -.10); p.head = Vector3(-.08, .25 + .40 * c, 0); brow = Vector2(-.6, -.7); m = "flat"
		"throw": k = .95; p.lean = .26; p.twist = .5; p.h1 = Vector3(.06, .98, .30); p.h0 = Vector3(-.26, .55, -.14); p.f0 = J.lh0 + Vector3(0, 0, .15); p.f1 = J.lh1 + Vector3(0, .03, -.15); p.p1 = .5; p.head = Vector3(-.14, -.40, 0); m = "wow"; brow = Vector2(.2, -.4)
		"scoop": k = .8; p.lean = .75; p.off = Vector3(0, -.06, 0); p.h1 = Vector3(.10, .50, .33); p.h0 = Vector3(-.16, .56, .24); p.head = Vector3(.15, 0, 0); m = "o"
		"meow": k = .85; p.lean = -.05; p.h0 = Vector3(-.075, .86, .24) * U; p.h1 = Vector3(.075, .86, .24) * U; p.head = Vector3(-.22, 0, .10); m = "wow" if s.age > .08 else "o"; eye = "joy"; brow = Vector2(.6, .1)
		"soot": k = .8; var a := sin(t * 22.0) * .07; p.h0 = Vector3(-.12 + a, .92, .20) * U; p.h1 = Vector3(.12 + a, .88, .22) * U; eye = "shut"; m = "smile"
		"untie": k = .7; var a := sin(t * 16.0) * .05; p.lean = .30; p.h0 = Vector3(-.08, .62 + a, .30) * U; p.h1 = Vector3(.08, .62 - a, .30) * U; m = "flat"; brow = Vector2(-.2, .5)
		"rope": k = .7; var a := sin(t * 9.0); p.lean = -.18 - .10 * a; p.off = Vector3(0, -.08 - .04 * a, 0) * U; p.h0 = Vector3(.0, 1.02 + .07 * a, .20) * U; p.h1 = Vector3(.02, .88 - .07 * a, .22) * U; p.knee = .4; m = "flat"; brow = Vector2(-.3, -.6)
		"ladle": k = .7; p.h1 = Vector3(.06, 1.02, .22) * U; p.h0 = Vector3(-.10, .86, .22) * U; p.head = Vector3(-.4, 0, 0); m = "o"
		"door": k = .7; var a := sin(t * 19.0) * .008; var b: float = s.age; p.lean = .10; p.off = Vector3(0, -.13 + .10 * b, 0) * U; p.knee = .5; p.h0 = Vector3(-.17, .70 + .22 * b + a, .28) * U; p.h1 = Vector3(.17, .70 + .22 * b - a, .28) * U; p.head = Vector3(-.2, 0, 0); m = "flat" if b < .5 else "o"; brow = Vector2(-.4, -.7); eye = "shut" if fmod(t, .9) < .25 else "open"
		"pet": k = .7; p.lean = .55; p.off = Vector3(0, -.12, 0) * U; p.knee = .4; p.h1 = Vector3(.05 + .06 * sin(t * 6.0), .42, .34) * U; m = "smile"; eye = "joy"; p.head = Vector3(-.1, 0, .1)
		"tap": k = .95; p.lean = .30; p.h1 = Vector3(.05, .50 if s.age < .12 else .62, .33) * U; m = "smile"
		"land": k = .95; var a: float = 1.0 - s.age * 4.0; p.off = Vector3(0, -.14 * a, 0) * U; p.lean += .22 * a; p.knee = .6; p.flare = .30 * a; p.h0 = Vector3(-.34, .55, .04) * U; p.h1 = Vector3(.34, .55, .04) * U
		"shake": k = .9; p.head = Vector3(.1, sin(t * 40.0) * .5, 0); p.twist = sin(t * 40.0 + 1.0) * .22; p.h0 = Vector3(-.30, .50, .05) * U; p.h1 = Vector3(.30, .50, .05) * U; eye = "shut"; m = "sad"
		"reach": k = .5; p.h1 = Vector3(.32, .47, .16) * U; m = "smile"; eye = "open"; face = Vector2(.9, 0)
		"reach0": k = .5; p.h0 = Vector3(-.32, .60, .16) * U; m = "smile"; face = Vector2(-.9, 0)
		"silly": k = .7; var a := sin(t * 14.0) * .03; p.h0 = Vector3(-.23, .96 + a, .14) * U; p.h1 = Vector3(.23, .96 - a, .14) * U; p.elbow = Vector3(1.2, .4, .2); p.head = Vector3(0, 0, sin(t * 5.0) * .22); m = "tongue"; eye = "joy" if fmod(t, 1.4) < .7 else "open"
		"wave": k = .7; p.h1 = Vector3(.27, .98 + .02 * sin(t * 12.0), .10) * U; p.h1.x += sin(t * 12.0) * .07; m = "grin"
	if s.look != null: face = s.look
	if s.talk > 0.0: m = ["o", "flat", "wow", "smile"][int(t * 9.0) % 4] if fmod(t, 1.1) < .95 else "flat"; p.head += Vector3(sin(t * 11.0) * .05, 0, sin(t * 6.3) * .05)
	if sleep > 0.0: # 还没活过来：垮着
		k = 1.0 if sleep >= 1.0 else .8; var q := stand(); q.off = Vector3(0, -.255, -.02) * U; q.lean = .20; q.bend = Vector3(.30, 0, .06); q.head = Vector3(.38, .10, .30); q.h0 = Vector3(-.23, .36, .10) * U; q.h1 = Vector3(.23, .36, .10) * U; q.f0 = Vector3(-.12, .06, .30) * U; q.f1 = Vector3(.13, .06, .28) * U; q.p0 = -.9; q.p1 = -.7; q.knee = .5; q.flare = .2; q.hem = Vector3(-.35, 0, 0)
		for n: String in q: p[n] = lerp(p[n], q[n], sleep)
		m = "flat"; eye = "shut" if sleep > .35 else "open"
	blink -= dt
	if blink < 0.0 and eye == "open": eye = "shut"; if blink < -.12: blink = 1.6 + fmod(t * 7.13, 2.4)
	set_face(m, face, eye, brow); pose(p, k); grip.transform = hand[1]

## 辫子：每根三节，挂在头上晃
func swing(dt: float) -> void:
	for c: Dictionary in braids:
		var a: Vector3 = head.global_transform * (c.at as Vector3); var L := [.125, .125, .17]
		if c.p.size() == 0 or c.p[0].distance_to(a) > 1.5: c.p = PackedVector3Array([a, a + Vector3(0, -.125, 0), a + Vector3(0, -.25, 0), a + Vector3(0, -.42, 0)]); c.v = c.p.duplicate()
		var out: Vector3 = head.global_basis * Vector3(signf(c.at.x) * .5, 0, .12)
		for n in 2:
			var h := dt / 2.0; c.v[0] = c.p[0]; c.p[0] = c.p[0].lerp(a, .5 * (n + 1))
			for i in range(1, 4):
				var q: Vector3 = c.p[i]; var vel: Vector3 = (q - c.v[i]) * .86; c.v[i] = q; q += vel.limit_length(.25) + (Vector3(0, -14, 0) + out * 3.0) * h * h
				var d: Vector3 = q - c.p[i - 1]; c.p[i] = c.p[i - 1] + (d.normalized() if d.length() > 1e-4 else Vector3.DOWN) * L[i - 1]
		for i in 3:
			var d: Vector3 = (c.p[i + 1] - c.p[i]).normalized(); var b := aim(Vector3.DOWN, d, head.global_basis.orthonormalized()); c.n[i].global_transform = Transform3D(b.scaled_local(Vector3.ONE * scale.x), c.p[i]); c.n[i].visible = is_visible_in_tree()
