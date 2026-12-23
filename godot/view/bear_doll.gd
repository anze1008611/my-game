extends "res://view/puppet.gd"
## 熊家婆。sleeve 是用袖子挡脸，face 是脸洗干净了多少。
var pupils: Array[Node3D] = []; var lids: Array[Node3D] = []; var jaw: Node3D; var t := 0.0; var walk := 0.0; var clean := 0.0; var nose := Node3D.new()

func setup(p: Resource, name_: String) -> void:
	super(p, name_); U = 1.0; var f: Dictionary = pack.face.bear
	for i in 2:
		var sg := -1.0 if i == 0 else 1.0; var e := Node3D.new(); head.add_child(e); eyes.append(e); e.position = Vector3(f.eye[0] * sg, f.eye[1], f.eye[2]); e.basis = Basis.from_euler(Vector3(-f.eye_el, f.eye_az * sg, 0))
		var q := Node3D.new(); e.add_child(q); Look.add(q, pack, "bear_pupil", cache, who); pupils.append(q); q = Node3D.new(); e.add_child(q); Look.add(q, pack, "bear_lid", cache, who); lids.append(q)
	jaw = Node3D.new(); head.add_child(jaw); Look.add(jaw, pack, "bear_jaw", cache, who); jaw.position = Vector3(f.jaw[0], f.jaw[1], f.jaw[2]); head.add_child(nose); nose.position = Vector3(0, .02, .55); wash(0.0); pose(rest())
func wash(v: float) -> void:
	clean = v
	for n: String in ["bear_face", "bear_face_fz"]: if cache.has(n): cache[n].set_shader_parameter("soot", 1.02 - v * 1.02)
func set_face(look: Vector2, lid: float, angry: float, mouth: float) -> void:
	for i in 2: var sg := -1.0 if i == 0 else 1.0; pupils[i].position = Vector3(look.x * .018, look.y * .018, .0285); lids[i].rotation = Vector3(-1.15 + lid * 1.35, 0, sg * angry * .55)
	jaw.rotation.x = .06 + mouth * .62
func rest() -> Dictionary:
	var p := stand(); p.h0 = Vector3(-.60, .70, .18); p.h1 = Vector3(.60, .70, .18); return p

func act(s: Dictionary, dt: float) -> void:
	t += dt; var p := rest(); var sp: float = absf(s.speed); var ph := walk; var k := .5; var br := sin(t * 1.7); var look := Vector2(0, 0); var lid := .42; var angry := 0.0; var mouth := 0.0
	p.off = Vector3(0, .012 * br, 0); p.bend = Vector3(.05 + .015 * br, 0, 0); p.head = Vector3(.03 + br * .02, sin(t * .6) * .16, 0)
	if sp > .1:
		var r := clampf(sp / 1.4, .5, 1.6); p.roll = .075 * cos(ph) * minf(r, 1.2); p.twist = .13 * sin(ph); p.off.y += .035 * absf(sin(ph)); p.lean = .06 * r
		for i in 2: var q := ph + PI * i; var h := "h%d" % i; p["f%d" % i] = J["lh%d" % i] + Vector3(0, maxf(0.0, cos(q)) * .13, .19 * r * sin(q)); p["p%d" % i] = .3 * maxf(0.0, -sin(q)) - .2 * maxf(0.0, sin(q)); p[h] += Vector3(0, 0, -.14 * sin(q))
	match s.task:
		"shield": p.h0 = Vector3(-.20, 1.66, .62); p.h1 = Vector3(.16, 1.80, .60); p.elbow = Vector3(1.3, .2, .4); p.head += Vector3(.16, 0, 0); lid = .30; look = Vector2(0, .3)
		"hum": p.h0 = Vector3(-.34, .92, .46); p.h1 = Vector3(.34, .92, .46); p.roll += sin(t * 1.9) * .035; p.head += Vector3(0, 0, sin(t * 1.9) * .10); lid = .55; mouth = maxf(0.0, sin(t * 3.8)) * .15
		"listen": k = .6; p.h1 = Vector3(.50, 1.98, .06); p.h0 = Vector3(-.50, .86, .30); p.elbow = Vector3(1.2, .2, 0); p.head = Vector3(-.30, .20, -.22); lid = .10; mouth = .22; look = Vector2(.4, .8)
		"relight": k = .5; p.lean = .52; p.off += Vector3(0, -.16, 0); p.knee = .4; p.h0 = Vector3(-.40, .86, .62); p.h1 = Vector3(.40, .86, .62); p.head = Vector3(-.12, 0, 0); var a := maxf(0.0, sin(t * 3.2)); mouth = .12 + .1 * a; p.bend.x += .10 * a; lid = .5
		"sniff": p.lean = .34; p.head = Vector3(.16 + sin(t * 17.0) * .025, sin(t * 2.3) * .4, 0); p.h0 = Vector3(-.50, .86, .42); p.h1 = Vector3(.50, .86, .42); lid = .30; look = Vector2(0, -.7)
		"suspicious": p.lean = .16; p.head = Vector3(.05, sin(t * 1.5) * .25, .10); p.h0 = Vector3(-.36, 1.04, .46); lid = .12; angry = .4
		"chase": k = .8; p.lean = .24; p.h0 = Vector3(-.36, 1.42, .66); p.h1 = Vector3(.36, 1.42, .66); p.head = Vector3(-.16, sin(ph) * .08, 0); lid = .0; angry = .9; mouth = .75
		"gloat": p.h0 = Vector3(-.22, 1.0, .46); p.h1 = Vector3(.20, 1.0, .48); lid = .62; mouth = .15 + .15 * absf(sin(t * 6.0)); p.head += Vector3(0, 0, sin(t * 5.0) * .07)
		"wipe": k = .85; var a := sin(t * 15.0) * .13; p.h0 = Vector3(-.12 + a, 1.78, .60); p.h1 = Vector3(.12 + a, 1.86, .60); p.elbow = Vector3(1.2, .3, .3); p.head = Vector3(.22, a * 1.2, 0); lid = 1.0; mouth = .35
		"peek": p.lean = .20; p.h0 = Vector3(-.10, 1.72, .62); p.h1 = Vector3(.42, 1.10, .42); p.head = Vector3(.02, sin(t * 1.9) * .35, 0); lid = .05; angry = .3
		"flee": k = .8; p.lean = .30; p.h0 = Vector3(-.13, 1.80, .58); p.h1 = Vector3(.13, 1.80, .58); p.elbow = Vector3(1.2, .4, .2); p.head = Vector3(.28, 0, 0); lid = 1.0; mouth = .5
		"basket": p.h0 = Vector3(-.40, 1.3, .30); p.h1 = Vector3(.40, 1.3, .30); lid = .0; mouth = .4
	if s.talk > 0.0: mouth = maxf(mouth, .12 + .38 * absf(sin(t * 10.0)) * (.4 + .6 * absf(sin(t * 3.1)))); p.head += Vector3(sin(t * 7.0) * .04, 0, 0)
	if fmod(t, 4.3) < .14 and lid < .9: lid = 1.0
	if s.look != null: look = s.look
	set_face(look, lid, angry, mouth); pose(p, k)
