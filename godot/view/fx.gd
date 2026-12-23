extends Node3D
## 水、汽、灰尘、火星、脚印手印。自己算的小粒子，数量少，什么显卡都能跑。
const Look := preload("res://view/look.gd")
signal sound(name: String, x: float, volume: float, pitch: float)
signal rumble(who: int, weak: float, strong: float, seconds: float)
var stage: Node3D; var sets := {}; var t := 0.0; var prints: Array[Decal] = []; var next := 0; var tex := {}; var blobs: MultiMeshInstance3D; var rng := RandomNumberGenerator.new(); var drip_wait := 0.0; var steam_left := 0.0; var strings: Array[Node3D] = []

func _ready() -> void:
	rng.seed = 5; var ball := SphereMesh.new(); ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 12; ball.rings = 6; var quad := QuadMesh.new(); quad.size = Vector2(2, 2); var fine := SphereMesh.new(); fine.radius = 1.0; fine.height = 2.0; fine.radial_segments = 20; fine.rings = 10
	var water := ShaderMaterial.new(); water.shader = Shader.new(); water.shader.code = "shader_type spatial; render_mode depth_draw_always, cull_back, specular_schlick_ggx; uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap; void fragment(){ vec3 n = normalize(NORMAL); float f = pow(1. - clamp(dot(n, VIEW), 0., 1.), 2.2); vec3 s = textureLod(scr, SCREEN_UV - n.xy * .035, 1.).rgb; ALBEDO = vec3(.02,.05,.08); EMISSION = s * mix(vec3(.72,.90,1.), vec3(.9), .2) * (1. - f * .5) + vec3(.16,.34,.55) * f * .55 + vec3(.008,.02,.035); ROUGHNESS = .06; METALLIC = 0.; SPECULAR = .9; }"
	add_set("drop", ball, water, 260); blobs = MultiMeshInstance3D.new(); blobs.multimesh = mm(fine, 64, false); blobs.material_override = water; blobs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(blobs)
	var puff := ShaderMaterial.new(); puff.shader = Shader.new(); puff.set_shader_parameter("noise", Look.noise()); puff.shader.code = "shader_type spatial; render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled; uniform sampler3D noise : filter_linear_mipmap, repeat_enable; varying vec4 c; varying float sd; varying float wy; void vertex(){ c = COLOR; mat4 m = MODEL_MATRIX; sd = float(INSTANCE_ID) * .137; float s = length(m[0].xyz); float r = atan(m[0].y, m[0].x); vec2 q = mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * VERTEX.xy * s; MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1,0,0,0), vec4(0,1,0,0), vec4(0,0,1,0), m[3]); VERTEX = vec3(q, 0.); wy = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.)).y; } void fragment(){ vec2 p = UV * 2. - 1.; float n = texture(noise, vec3(UV * .22, fract(sd))).a; float n2 = texture(noise, vec3(UV * .55 + .3, fract(sd * 1.7))).a; float d = length(p) + (n - .5) * 1.5 + (n2 - .5) * .7; ALBEDO = c.rgb * (.72 + .75 * n * (1.2 - UV.y * .7)); ALPHA = c.a * (1. - smoothstep(.25, .95, d)) * (1. - smoothstep(.75, 1., length(p))) * smoothstep(-.02, .35, wy); }"
	add_set("puff", quad, puff, 150)
	var spark := StandardMaterial3D.new(); spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; spark.vertex_color_use_as_albedo = true; spark.albedo_color = Color(3, 3, 3); add_set("spark", ball, spark, 90)
	var fuzz := StandardMaterial3D.new(); fuzz.vertex_color_use_as_albedo = true; fuzz.roughness = 1.0; add_set("bit", ball, fuzz, 90)
	tex = { "shoe": img(func(p): return smoothstep(1.0, .75, Vector2(p.x * 1.7, p.y).length())), "paw": img(func(p): return maxf(smoothstep(1.0, .8, (p - Vector2(0, .25)).length() * 1.9), maxf(smoothstep(1., .7, (p - Vector2(-.42, -.45)).length() * 5.), maxf(smoothstep(1., .7, (p - Vector2(0, -.6)).length() * 5.), smoothstep(1., .7, (p - Vector2(.42, -.45)).length() * 5.))))), "hand": img(func(p): return maxf(smoothstep(1., .75, (p - Vector2(0, .2)).length() * 2.0), maxf(fing(p, -.35, -.35), maxf(fing(p, -.12, -.55), maxf(fing(p, .13, -.52), fing(p, .62, .05)))))), "pool": img(func(p): return smoothstep(1.0, .86, p.length() * (1.22 + .16 * sin(atan2(p.y, p.x) * 3.0 + 1.0) + .09 * sin(atan2(p.y, p.x) * 7.0)))), "spat": img(func(p): return splat(p)) }
	tex.wet = ImageTexture.create_from_image(flat(Color(1, .06, 0))); tex.dry = ImageTexture.create_from_image(flat(Color(1, 1, 0)))
	for i in 64: var d := Decal.new(); d.visible = false; d.size = Vector3(.2, .5, .2); d.upper_fade = .3; d.lower_fade = .3; add_child(d); d.set_meta("life", 0.0); prints.append(d)
	for i in 6: var s := Node3D.new(); add_child(s); var m := MeshInstance3D.new(); m.mesh = CylinderMesh.new(); m.mesh.top_radius = .006; m.mesh.bottom_radius = .006; m.mesh.height = 1.0; m.mesh.radial_segments = 6; m.position.y = .5; var q := StandardMaterial3D.new(); q.albedo_color = Color("f4d9a0"); q.emission_enabled = true; q.emission = Color("ffcf80"); q.emission_energy_multiplier = 1.4; m.material_override = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.add_child(m); s.visible = false; strings.append(s)
static func fing(p: Vector2, x: float, y: float) -> float: return smoothstep(1., .7, Vector2((p.x - x) * 7.0, (p.y - y) * 3.6).length())
func splat(p: Vector2) -> float:
	var v := smoothstep(1., .8, p.length() * 2.4)
	for i in 14: var a := i * 2.4; var r := .35 + .55 * fmod(i * .618, 1.0); v = maxf(v, smoothstep(1., .7, (p - Vector2(cos(a), sin(a)) * r).length() * (9.0 + 7.0 * fmod(i * .37, 1.0))))
	return v
func flat(c: Color) -> Image: var i := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8); i.fill(c); return i
func img(f: Callable) -> ImageTexture:
	var n := 64; var i := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n: for x in n: i.set_pixel(x, y, Color(1, 1, 1, f.call(Vector2((x + .5) / n * 2 - 1, (y + .5) / n * 2 - 1))))
	i.generate_mipmaps(); return ImageTexture.create_from_image(i)
func mm(mesh: Mesh, n: int, colors := true) -> MultiMesh: var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = colors; m.mesh = mesh; m.instance_count = n; m.visible_instance_count = 0; m.custom_aabb = AABB(Vector3(-6, -2, -8), Vector3(34, 14, 16)); return m
func add_set(name_: String, mesh: Mesh, mat: Material, n: int) -> void: var i := MultiMeshInstance3D.new(); i.multimesh = mm(mesh, n); i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); sets[name_] = { "m": i.multimesh, "list": [], "max": n }
func r(a: float, b: float) -> float: return rng.randf_range(a, b)

## 放一粒：p 位置 v 速度 s 大小 life 秒 g 重力 c 颜色 grow 每秒变大
func emit(set_: String, p: Vector3, v: Vector3, s: float, life: float, g := 0.0, c := Color.WHITE, grow := 0.0, drag := 0.0) -> void:
	var q: Dictionary = sets[set_]; if q.list.size() >= q.max: q.list.pop_front()
	q.list.append({ "p": p, "v": v, "s": s, "life": life, "age": 0.0, "g": g, "c": c, "grow": grow, "drag": drag, "r": r(0, 6.3) })

func step(dt: float) -> void:
	t += dt
	for k: String in sets:
		var q: Dictionary = sets[k]; var i := 0; var keep := []
		for a: Dictionary in q.list:
			a.age += dt; if a.age >= a.life: continue
			a.v.y -= a.g * dt; a.v *= exp(-a.drag * dt); a.p += a.v * dt; a.s += a.grow * dt
			if k != "puff" and a.p.y < .012 and a.v.y < 0.0:
				if k == "drop": continue
				a.p.y = .012; a.v = Vector3(a.v.x * .4, -a.v.y * .25, a.v.z * .4)
			keep.append(a); var f: float = a.age / a.life; var b := Basis.from_scale(Vector3.ONE * a.s * (1.0 if k == "puff" else 1.0 - f * f * .8))
			if k == "drop" and a.v.length() > .8: b = Basis.looking_at(a.v.normalized(), Vector3.RIGHT if absf(a.v.normalized().y) > .9 else Vector3.UP).scaled_local(Vector3(a.s, a.s, a.s * (1.0 + minf(1.6, a.v.length() * .22))))
			elif k == "puff": b = Basis(Vector3(0, 0, 1), a.r + f * .8).scaled(Vector3.ONE * a.s)
			q.m.set_instance_transform(i, Transform3D(b, a.p)); var c: Color = a.c; if k == "puff": c.a *= minf(1.0, a.age * 9.0) * (1.0 - f)
			q.m.set_instance_color(i, c); i += 1
		q.list = keep; q.m.visible_instance_count = i
	stream(); drip_wait -= dt
	if steam_left > 0.0: steam_left -= dt; if rng.randf() < dt * 26.0: emit("puff", Vector3(12.4 + r(-.3, .3), .25, -.45), Vector3(r(-.25, .25), r(.9, 1.6), r(.1, .5)), r(.14, .24), r(1.2, 2.2), 0.0, Color(.62, .72, .95, .20), .42, .5)
	if stage.fire_k > .5 and rng.randf() < dt * 3.5: emit("spark", Vector3(12.4 + r(-.2, .2), .35, -.6), Vector3(r(-.3, .3), r(.8, 1.7), r(0, .5)), r(.005, .010), r(.5, 1.1), -.3, Color(1, .5, .12), 0, .6)
	if stage.fire_k > .5 and rng.randf() < dt * 2.0: emit("puff", Vector3(12.0 + r(-.1, .5), 1.32, -1.0), Vector3(r(-.1, .1), .35, .05), .07, 2.2, 0.0, Color(.85, .8, .75, .10), .14, .2)
	if rng.randf() < dt * 5.0: var m: float = [2.6, 14.6][rng.randi() % 2]; emit("puff", Vector3(m + r(-1.0, .9), r(.4, 2.5), r(-1.0, .8)), Vector3(r(-.05, .05), r(-.03, .05), 0), .008, 6.0, 0.0, Color(.7, .8, 1.0, .55))
	for d in prints:
		if not d.visible: continue
		var life: float = d.get_meta("life") - dt; d.set_meta("life", life); d.modulate.a = clampf(life / 3.0, 0, 1) * d.get_meta("a"); d.visible = life > 0.0

## 飞在空中的那一瓢水：一串连着的水团
func stream() -> void:
	var i := 0; var m := blobs.multimesh; var g: float = stage.sim.T.water.gravity
	for d: Dictionary in stage.sim.drops:
		var age: float = stage.sim.time - d.id
		for k in 18:
			var a := age - k * .014; if a < 0.0 or i >= 64: break
			var back := k * .014; var p := Vector3(d.x - d.vx * back, d.y - d.vy * back - g * back * back / 2.0, -.02); var v := Vector3(d.vx, d.vy + g * back, 0); var s := .040 + .062 * sin(PI * minf(1.0, (k + 1.0) / 17.0)) * (1.0 + .25 * sin(k * 2.3 + t * 30.0)); p += Vector3(0, sin(k * 1.7 + t * 24.0), cos(k * 2.1 + t * 21.0)) * .018
			m.set_instance_transform(i, Transform3D(Basis.looking_at(v.normalized(), Vector3.UP if absf(v.normalized().y) < .95 else Vector3.RIGHT).scaled_local(Vector3(s, s, s * 1.5)), p)); i += 1
		if rng.randf() < .7: emit("drop", Vector3(d.x, d.y, 0) + Vector3(r(-.1, .1), r(-.1, .1), r(-.1, .1)), Vector3(d.vx * .7, d.vy * .7, r(-.4, .4)), r(.008, .024), .7, 12.0)
	m.visible_instance_count = i

func mark(kind: String, p: Vector3, size: float, c: Color, life: float, turn := 0.0, wet := false, a := 1.0, wall := false) -> void:
	var d := prints[next]; next = (next + 1) % prints.size(); d.texture_albedo = tex[kind]; d.texture_orm = tex.wet if wet else null; d.position = p; d.size = Vector3(size, .5, size); d.rotation = Vector3(PI / 2 if wall else 0.0, 0, 0) if wall else Vector3(0, turn, 0); d.modulate = c; d.albedo_mix = .9 if not wet else .72; d.set_meta("life", life); d.set_meta("a", a); d.modulate.a = a; d.visible = stage.quality >= 1

# ------------------------------------------------------------ 各种反应
func footstep(w: int, p, vx: float) -> void:
	var s: Dictionary = stage.gst[w]; var hard := absf(vx) > 1.5; var side := .06 if int(s.step) % 2 == 0 else -.06; var at := Vector3(p.x, p.y, s.z + side)
	sound.emit(("step_wood" if p.on_top != "floor" else "step") if hard else "step_soft", p.x, (-13.0 if hard else -23.0), r(.92, 1.08) * (1.0 if w == 0 else 1.22))
	if p.on_top == "floor":
		if s.wet > .25: mark("shoe", at, .19, Color(.05, .05, .07), 9.0, PI / 2, true, .75 * s.wet)
		elif s.soot > .15: mark("shoe" if not p.crouch else "hand", at, .17, Color(.02, .02, .02), 14.0, -PI / 2 * p.facing, false, .7)
		if hard: for i in 2: emit("puff", at + Vector3(0, .03, 0), Vector3(-vx * .10 + r(-.2, .2), r(.1, .3), r(-.1, .2)), .04, .5, 0.0, Color(.55, .48, .40, .16), .22, 2.0)
func stomp(x: float, sp: float) -> void:
	sound.emit("stomp", x, -9.0 if sp < 2.0 else -4.0, r(.9, 1.05)); stage.shake = maxf(stage.shake, .10 if sp < 2.0 else .32)
	for i in 3: emit("puff", Vector3(x + r(-.2, .2), .03, -.2 + r(-.1, .3)), Vector3(r(-.5, .5), r(.1, .3), r(0, .3)), .06, .6, 0.0, Color(.55, .48, .40, .16), .3, 2.0)
	if sp > 2.0: rumble.emit(0, .15, .1, .08); rumble.emit(1, .15, .1, .08)
func thud(x: float) -> void:
	sound.emit("thud", x, 0.0, 1.0); stage.shake = maxf(stage.shake, .8); rumble.emit(0, .4, .7, .25); rumble.emit(1, .4, .7, .25)
	for i in 18: var a := i * TAU / 18.0; emit("puff", Vector3(x + cos(a) * .7, .05, -.3 + sin(a) * .7), Vector3(cos(a) * 1.6, r(.1, .5), sin(a) * 1.2), .10, .9, 0.0, Color(.6, .52, .42, .30), .45, 2.4)
func dust(p: Vector3, n: int, k := 1.0) -> void: for i in n: var a := r(0, TAU); emit("puff", p + Vector3(cos(a) * .1, .03, sin(a) * .1), Vector3(cos(a) * k, r(.1, .4) * k, sin(a) * .6 * k), .05, .55, 0.0, Color(.6, .52, .42, .22), .25, 2.5)
func drip(p: Vector3, k: float) -> void: if drip_wait <= 0.0 and rng.randf() < k * 22.0: drip_wait = .03; emit("drop", p + Vector3(r(-.14, .14), r(-.2, .2), r(-.05, .14)), Vector3(r(-.1, .1), 0, 0), r(.006, .012), .6, 11.0)
func rustle(kind: String, p: Vector3) -> void:
	sound.emit("rustle" if kind != "lamp" else "clink", p.x, -14.0, r(.9, 1.15) * (1.25 if kind == "chilis" else 1.0))
	if kind != "lamp": for i in 2: emit("bit", p, Vector3(r(-.4, .4), r(0, .5), r(0, .4)), r(.006, .012), 1.4, 4.0, { "corn": Color("cdb77e"), "chilis": Color("7a1c14"), "garlic": Color("e8dcc0"), "hbasket": Color("4e6a34") }.get(kind, Color("cdb77e")), 0, 1.0)

func splash(e: Dictionary) -> void:
	var p := Vector3(e.splash.x, e.splash.y, 0); var face: bool = e.bear and e.splash.y > 1.2; if e.bear: p.z = .15
	for i in (34 if face else 26): var a := r(.05, PI - .05); var v := r(1.0, 3.4); emit("drop", p + Vector3(r(-.1, .1), r(0, .1), r(-.1, .1)), Vector3(cos(a) * v * .8, sin(a) * v, r(-.8, 1.6)), r(.010, .034), r(.5, .9), 11.0)
	for i in 5: emit("puff", p, Vector3(r(-.8, .8), r(.3, 1.0), r(0, .5)), .10, .45, 0.0, Color(.65, .8, 1.0, .20), .6, 2.0)
	mark("pool", Vector3(p.x, 0, .05), r(1.0, 1.3), Color(.03, .035, .05), 16.0, r(0, 6), true, .62); mark("spat", Vector3(p.x + r(-.3, .3), 0, .35), 1.7, Color(.03, .035, .05), 11.0, r(0, 6), true, .5)
	sound.emit("splash", p.x, -2.0, r(.94, 1.06)); stage.shake = maxf(stage.shake, .22)
	if e.doused:
		steam_left = 2.6; sound.emit("hiss", 12.4, 1.0, 1.0); stage.lid_hop = 1.0; stage.shake = .5; rumble.emit(0, .3, .5, .35); rumble.emit(1, .2, .3, .35)
		for i in 26: emit("puff", Vector3(12.4 + r(-.35, .35), r(.15, .6), -.5 + r(0, .3)), Vector3(r(-1.0, 1.0), r(.8, 2.4), r(.2, 1.3)), r(.14, .30), r(1.0, 2.2), 0.0, Color(.62, .70, .92, .42), .85, 1.3)
		for i in 22: emit("spark", Vector3(12.4 + r(-.3, .3), .25, -.5), Vector3(r(-1.8, 1.8), r(1.0, 3.2), r(.2, 1.4)), r(.006, .014), r(.4, 1.1), 5.0, Color(1, .42, .10), 0, .8)
	if e.hit:
		stage.freeze = .10; stage.shake = .85; sound.emit("smack", p.x, 2.0, 1.0); rumble.emit(0, .5, 1.0, .3); rumble.emit(1, .3, .5, .2)
		for i in 26: emit("drop" if i % 2 else "bit", Vector3(e.splash.x, 1.7, .25), Vector3(r(-1.6, 1.6), r(-.4, 1.6), r(0, 1.4)), r(.010, .026), r(.6, 1.1), 9.0, Color(.03, .026, .03))
		mark("spat", Vector3(e.splash.x, 0, .2), 1.3, Color(.015, .013, .015), 22.0, r(0, 6), true, .85)
	elif e.blocked: sound.emit("flop", p.x, -2.0, 1.0)
func soot(p: Vector3) -> void:
	for i in 16: var a := r(0, TAU); emit("puff", p + Vector3(cos(a) * .15, r(-.2, .3), sin(a) * .15), Vector3(cos(a) * .7, r(.0, .5), sin(a) * .5), r(.05, .10), r(.6, 1.1), 0.0, Color(.03, .028, .03, .55), .22, 2.2)
	sound.emit("soot", p.x, -5.0, 1.0)
func hands(x: float, y: float) -> void: for i in 2: mark("hand", Vector3(x + (i - .5) * .24, y, -1.66), .17, Color(.02, .02, .02), 40.0, 0, false, .85, true)

## 缝衣线：从天上牵着手腕和头
func thread(i: int, from: Vector3, to: Vector3, k: float) -> void:
	var s := strings[i]; s.visible = k > .01; if not s.visible: return
	var d := to - from; var len_ := d.length() * minf(1.0, k); s.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, len_, 1)), from)

func event(e: Dictionary) -> void:
	var sim = stage.sim
	if e.has("jump"): var p = sim.dolls[e.jump]; sound.emit("jump", p.x, -13.0, 1.0 if e.jump == 0 else 1.3); dust(Vector3(p.x, p.y, stage.gst[e.jump].z), 4, .6); stage.gst[e.jump].sq_v = 5.0
	elif e.has("land"):
		var w: int = e.land; var s: Dictionary = stage.gst[w]; var k := clampf(e.v / 7.0, .2, 1.4); s.sq_v = -5.5 * k; if e.v > 4.0: stage.start_do(w, "land")
		sound.emit("land_wood" if e.on != "floor" else "land", e.x, -10.0 + 7.0 * (k - .5), 1.0 if w == 0 else 1.25); dust(Vector3(e.x, e.y, s.z), int(4 + 6 * k), k); rumble.emit(w, .15 * k, .25 * k, .1)
		if e.v > 5.5: stage.shake = maxf(stage.shake, .18 * k); for b in stage.balls: if absf(b.position.x - e.x) < 1.2: b.apply_central_impulse(Vector3(signf(b.position.x - e.x) * .15, .45, 0))
	elif e.has("clack"): sound.emit("clack", stage.L.tilt.x, -3.0, r(.95, 1.05)); stage.shake = maxf(stage.shake, .25); dust(Vector3(stage.L.tilt.x + e.clack * 1.15, .03, 0), 6, .9)
	elif e.has("launch"): stage.start_do(e.launch, ""); stage.gst[e.launch].spin = .2; stage.gst[e.launch].sq_v = 9.0; sound.emit("boing", sim.dolls[e.launch].x, 1.0, 1.0 if e.apex > 2.7 else .82); stage.shake = maxf(stage.shake, .45); rumble.emit(0, .3, .8, .22); rumble.emit(1, .6, .6, .35)
	elif e.has("scoop"): stage.start_do(0, "scoop"); sound.emit("scoop", e.scoop, -4.0, r(.95, 1.05)); for i in 8: emit("drop", Vector3(e.scoop + r(-.1, .1), .75, -.4), Vector3(r(-.6, .6), r(.8, 1.8), r(-.2, .5)), r(.008, .018), .6, 10.0)
	elif e.has("throw"): stage.start_do(0, "throw"); sound.emit("whoosh", sim.dolls[0].x, -4.0, 1.15 - .3 * e.throw); rumble.emit(0, .35, .15, .14)
	elif e.has("meow"): stage.start_do(1, "meow"); sound.emit("meow", e.meow, 0.0, r(.97, 1.05)); var p = sim.dolls[1]; for i in 3: emit("puff", Vector3(p.x + p.facing * .3, .85, .3), Vector3(p.facing * (.8 + i * .5), .15, .1), .05 + i * .03, .5, 0.0, Color(1, .9, .6, .22), .55, 1.5)
	elif e.has("bowl"): stage.start_do(e.who, "tap"); var n: Node3D = stage.bowls[e.bowl]; n.set_meta("v", 5.0); sound.emit("bowl%d" % e.bowl, n.position.x, -3.0, 1.0); for i in 5: emit("spark", n.position + Vector3(0, .16, 0), Vector3(r(-.4, .4), r(.4, 1.1), r(0, .4)), .007, .6, 1.5, Color(.9, .85, .6), 0, 1.0)
	elif e.has("cat"): stage.start_do(e.cat, "pet"); stage.cat.pet = 3.0; sound.emit("purr", stage.L.cat, -4.0, 1.0)
	elif e.has("soot"):
		if e.soot == "mei": stage.start_do(1, "soot"); soot(Vector3(sim.dolls[1].x, .6, .2)); hands(sim.dolls[1].x + .55, .92)
		else: soot(Vector3(sim.barrel.x, .5, .3)); stage.start_do(1, "soot")
	elif e.has("clatter"): sound.emit("clatter", e.clatter, -3.0, 1.0)
	elif e.has("soaked"): stage.start_do(e.soaked, "shake"); rumble.emit(e.soaked, .4, .2, .3)
	elif e.has("splash"): splash(e)
	elif e.has("relit"): sound.emit("ignite", 12.4, 0.0, 1.0); for i in 26: emit("spark", Vector3(12.4 + r(-.3, .3), .3, -.5), Vector3(r(-.7, .7), r(.8, 2.6), r(0, .9)), r(.006, .014), r(.5, 1.2), 1.0, Color(1, .55, .14), 0, .8)
	elif e.has("caught"): sound.emit("caught", sim.dolls[e.caught].x, 1.0, 1.0); stage.shake = 1.0; stage.freeze = .08; rumble.emit(e.caught, .8, 1.0, .45); dust(Vector3(sim.dolls[e.caught].x, .1, 0), 14, 1.5)
	elif e.has("done"):
		if e.done == "rescue": sound.emit("untie", sim.dolls[e.who].x, 0.0, 1.0); var o = sim.dolls[1 - e.who]; for i in 16: emit("bit", Vector3(o.x, .5, .2), Vector3(r(-1.6, 1.6), r(.6, 2.4), r(0, 1)), r(.012, .022), 1.2, 6.0, Color("e8dcc8") if i % 2 else Color("2d4f86"), 0, 1.0); stage.gst[1 - e.who].sq_v = 6.0
		elif e.done == "rope": sound.emit("rope", stage.L.rope.x, 0.0, 1.0)
		elif e.done == "ladle": sound.emit("pop", stage.L.ladle.x, -4.0, 1.0)
	elif e.has("unmasked"): stage.wash = 1.0; sound.emit("bigroar", sim.bear.x, 2.0, 1.0); stage.shake = 1.0
	elif e.has("hid"): sound.emit("bin", stage.L.bin, 2.0, 1.0); stage.shake = .8; for i in 26: emit("bit", Vector3(stage.L.bin + r(-.3, .3), .95, -1.0), Vector3(r(-1.6, 1.6), r(1.0, 3.0), r(.2, 1.4)), r(.010, .018), 1.3, 8.0, Color("e8a92a"), 0, .5)
	elif e.has("basket_off"): sound.emit("whoosh", e.basket_off, 0.0, .7)
