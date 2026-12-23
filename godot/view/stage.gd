extends Node3D
## 舞台：把规则里的状态画出来。这里不改规则，只负责好看、好摸。
const Look := preload("res://view/look.gd")
const Girl := preload("res://view/girl.gd")
const BearDoll := preload("res://view/bear_doll.gd")
const Fx := preload("res://view/fx.gd")
const TICK := 1.0 / 14.0          # 布偶每秒换 14 个姿势，像定格动画
var room: Resource; var L := {}; var sim; var fx: Fx
var girls: Array[Girl] = []; var bear: BearDoll; var sacks: Array[Node3D] = []
var env := Environment.new(); var cam := Camera3D.new(); var focus := Vector3(0, 1.7, 0); var dist := 9.0; var shake := 0.0; var cam_goal = null
var moons: Array[SpotLight3D] = []; var shafts: Array[MeshInstance3D] = []; var fire: OmniLight3D; var fire_front: OmniLight3D; var lamp: OmniLight3D; var gaze: SpotLight3D; var rims: Array[DirectionalLight3D] = []; var door_light: SpotLight3D; var bounce: OmniLight3D; var face_fill: DirectionalLight3D; var yard: OmniLight3D
var props := {}; var flames := []; var hangs := []; var bowls: Array[Node3D] = []; var balls: Array[RigidBody3D] = []; var pushers := []; var embers: Node3D
var fire_k := 1.0; var night := 0.0; var t := 0.0; var tick := 0.0; var door_open := 0.0; var bar_pos := 0.0; var basket := { "y": 3.15, "x": 14.9, "vy": 0.0, "state": "up", "spin": 0.0 }; var rope_y := 0.0; var rope_v := 0.0; var fence_y := 0.0; var fence_v := 0.0
var gst := [{}, {}]; var bst := { "yaw": -1.0, "z": -.3, "dive": 0.0 }; var talk := { "xiu": 0.0, "mei": 0.0, "bear": 0.0 }; var tension := 0.0; var wash := 0.0; var strings := []; var ending := ""; var tableau := -1.0
var cat := {}; var lid_hop := 0.0; var quality := 2; var alive := [1.0, 1.0]; var lamp_on := 1.0; var freeze := 0.0; var alpha := 1.0; var bear_px := INF; var cam_shake := true

func _init(level: Dictionary) -> void: L = level

func _ready() -> void:
	room = load("res://assets/room.res"); lights(); set_room(); fx = Fx.new(); fx.stage = self; add_child(fx)
	for w in 2:
		var g := Girl.new(); add_child(g); g.setup(load("res://assets/%s.res" % ["xiu", "mei"][w]), ["xiu", "mei"][w]); girls.append(g); only(g)
		gst[w] = { "yaw": 1.0, "z": [-.14, .16][w], "do": "", "age": 9.0, "hold": 0.0, "squash": 0.0, "sq_v": 0.0, "spin": 0.0, "wet": 0.0, "soot": 0.0, "walk": 0.0, "step": 0.0, "mood": "calm", "last_hold": "" }
		var k := Node3D.new(); add_child(k); Look.add(k, load("res://assets/bear.res"), "bear_sack"); k.visible = false; sacks.append(k); only(k)
	bear = BearDoll.new(); add_child(bear); bear.setup(load("res://assets/bear.res"), "bear"); bear.scale = Vector3.ONE * .95; only(bear)
	bear.nose.add_child(gaze); gaze.position = Vector3(0, .15, -.2); gaze.rotation = Vector3(0, PI, 0)
	pushers = [pusher(.20, .9), pusher(.17, .75), pusher(.42, 1.6)]; body_box("crate", Vector3(.80, .75, .62)); body_box("barrel", Vector3(.76, .92, .70))
	add_child(cam); cam.fov = 26; cam.far = 60; cam.current = true

## 人物另放一层，轮廓光只照他们
func only(n: Node) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false): m.layers = 3

# ------------------------------------------------------------ 灯
func spot(p: Vector3, to: Vector3, c: String, e: float, r: float, a: float, sh := true) -> SpotLight3D:
	var l := SpotLight3D.new(); l.position = p; add_child(l); l.look_at_from_position(p, to); l.light_color = Color(c); l.light_energy = e; l.spot_range = r; l.spot_angle = a; l.shadow_enabled = sh; return l
func omni(p: Vector3, c: String, e: float, r: float, sh := true) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = p; l.light_color = Color(c); l.light_energy = e; l.omni_range = r; l.shadow_enabled = sh; add_child(l); return l

func lights() -> void:
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("14234a"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("4a5fa8"); env.ambient_light_energy = .2
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.18; env.ssao_radius = .5; env.ssao_intensity = 2.6; env.ssil_intensity = 1.0
	env.glow_enabled = true; env.glow_intensity = .45; env.glow_bloom = .04; env.glow_hdr_threshold = 1.1
	env.volumetric_fog_density = .020; env.volumetric_fog_albedo = Color("b8c4e8"); env.volumetric_fog_length = 26; env.volumetric_fog_ambient_inject = .04; env.volumetric_fog_anisotropy = .35
	env.adjustment_enabled = true; env.adjustment_saturation = 1.14; env.adjustment_contrast = 1.06
	for x: float in [2.8, 15.2]:
		var m := spot(Vector3(x + 1.9, 6.3, -6.6), Vector3(x - .55, .35, .45), "8fb2ff", 120, 20, 10.5); m.spot_attenuation = 1.0; m.light_volumetric_fog_energy = 1.0; m.shadow_blur = .6; m.shadow_bias = .03; moons.append(m); shafts.append(shaft(x))
	fire = omni(Vector3(12.4, .42, -.52), "ff9a52", 6.0, 7.5); fire.omni_attenuation = 1.15; fire.light_size = .10; fire.light_volumetric_fog_energy = .45; fire.shadow_bias = .04
	fire_front = omni(Vector3(12.4, .8, 1.5), "ffb070", 1.8, 5.5, false)
	lamp = omni(Vector3(-.2, 2.55, .1), "ffb566", 3.4, 6.5); lamp.omni_attenuation = 1.1; lamp.light_size = .06; lamp.light_volumetric_fog_energy = .5
	for q: Array in [[Vector3(-.35, 2.75, 0), "7f9fff", 1.0], [Vector3(-.25, -2.6, 0), "93acff", .8], [Vector3(-.55, .35, 0), "8ea0e0", .35]]:
		var d := DirectionalLight3D.new(); d.rotation = q[0]; d.light_color = Color(q[1]); d.light_energy = q[2]; d.light_cull_mask = 2; d.light_volumetric_fog_energy = 0.0; d.light_specular = .3; add_child(d); rims.append(d)
	yard = omni(Vector3(21.6, 4.6, -5.2), "a8c4ff", 0, 11, false); yard.light_volumetric_fog_energy = .2; yard.omni_attenuation = .8
	bounce = omni(Vector3(9, 2.9, 1.7), "6f8fe0", 0, 9.5, false); bounce.omni_attenuation = .7; bounce.light_volumetric_fog_energy = 0.0; bounce.light_specular = .25
	face_fill = DirectionalLight3D.new(); face_fill.rotation = Vector3(-.35, .5, 0); face_fill.light_color = Color("ffe2c0"); face_fill.light_cull_mask = 2; face_fill.light_specular = .2; face_fill.light_volumetric_fog_energy = 0.0; add_child(face_fill)
	gaze = SpotLight3D.new(); gaze.light_color = Color("ffb52e"); gaze.spot_range = 5.6; gaze.spot_angle = 15; gaze.light_energy = 4; gaze.light_volumetric_fog_energy = 3.0; gaze.shadow_enabled = true; gaze.spot_attenuation = .8; gaze.light_cull_mask = 1 | 2
	door_light = spot(Vector3(22.6, 5.2, -8.0), Vector3(20.6, .2, 1.2), "a8c4ff", 0, 22, 15); door_light.light_volumetric_fog_energy = .45; door_light.spot_attenuation = .8

## 没有体积雾的画质下，用一块渐隐的面代替月光光柱
func shaft(x: float) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var a := [Vector3(x - .85, 1.62, -1.7), Vector3(x + .85, 1.62, -1.7), Vector3(x + .85, 2.8, -1.7), Vector3(x - .85, 2.8, -1.7)]; var d := Vector3(-1.05, -2.35, 2.6)
	for k in 4:
		var p: Vector3 = a[k]; var q: Vector3 = a[(k + 1) % 4]
		for v: Array in [[p, 0.0], [q, 0.0], [q + d, 1.0], [p, 0.0], [q + d, 1.0], [p + d, 1.0]]: st.set_uv(Vector2(0, v[1])); st.add_vertex(v[0])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var s := ShaderMaterial.new(); s.shader = Shader.new(); s.shader.code = "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled; uniform float power = 1.; void fragment(){ ALBEDO = vec3(.30,.42,.80) * pow(clamp(1. - UV.y, 0., 1.), 1.6) * .22 * power; }"
	m.material_override = s; m.visible = false; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); return m

func set_quality(q: int) -> void:
	quality = q; env.volumetric_fog_enabled = q >= 2; env.ssao_enabled = q >= 1; env.ssil_enabled = q >= 2
	var vp := get_viewport(); vp.msaa_3d = Viewport.MSAA_4X if q >= 2 else Viewport.MSAA_2X if q == 1 else Viewport.MSAA_DISABLED; vp.scaling_3d_scale = [.62, .85, 1.0][q]; vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q < 2 else Viewport.SCALING_3D_MODE_BILINEAR
	for h in 2: for m in get_tree().get_nodes_in_group("fuzz%d" % h): m.visible = q >= 2 or (q == 1 and h == 0)
	for s in shafts: s.visible = q < 2
	vp.mesh_lod_threshold = [4.0, 2.5, 1.0][q]; fire.omni_shadow_mode = OmniLight3D.SHADOW_CUBE if q >= 2 else OmniLight3D.SHADOW_DUAL_PARABOLOID   # 中、低档：简模换得早一点，灶火的影子省一半
	for m in moons: m.shadow_enabled = q >= 1
	lamp.shadow_enabled = q >= 1; gaze.shadow_enabled = q >= 1; RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	var at := CameraAttributesPractical.new(); at.dof_blur_far_enabled = q >= 1; at.dof_blur_near_enabled = q >= 1; at.dof_blur_amount = .06; cam.attributes = at

# ------------------------------------------------------------ 摆东西
func put(name_: String, at := Vector3.ZERO, key := "") -> Node3D:
	var n := Node3D.new(); add_child(n); n.position = at; Look.add(n, room, name_); props[key if key != "" else name_] = n; return n
func set_room() -> void:
	for i in 4: put("room%d" % i)
	put("outside"); put("lid", Vector3(12.35, 1.07, -1.15)); embers = put("embers", Vector3(12.4, 0, -.82))
	for i in 16: var n := Node3D.new(); add_child(n); var m := Look.add(n, room, ["flame3", "flame", "flame2"][i % 3]); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var a := sin(i * 12.9898) * 43758.5; a -= floorf(a); n.position = Vector3(12.4 + (a - .5) * .42, .10, -.72 - fmod(a * 7.0, 1.0) * .26); flames.append({ "n": n, "h": lerpf(.26, .50, fmod(a * 13.0, 1.0)) * (1.0 - absf(a - .5) * 1.1), "p": a * 40.0 })
	put("barrel", Vector3(L.barrel.x, 0, 0)); put("crate", Vector3(L.crate.x, 0, 0)); put("plank", Vector3(L.tilt.x, L.tilt.mid, 0)); put("fence", Vector3(L.fence.x + .08, 0, 0)); put("spool", Vector3(.55, 0, -1.25)); put("needle", Vector3(-.35, .02, -1.35)); props.needle.rotation = Vector3(-.13, .5, -.22)
	for i in 5: var n := put("bowl%d" % i, Vector3(L.bowls[i], .50, -.52)); bowls.append(n); n.set_meta("v", 0.0); n.set_meta("a", 0.0)
	put("bigbasket", Vector3(14.9, 3.15, -.3)); put("handle", Vector3(L.rope.x, 1.42, -.05)); put("pulley", Vector3(L.rope.x, 4.25, -.05)); put("binlid", Vector3(15.95, .02, -1.0)); props.binlid.rotation = Vector3(0, 0, 1.15); props.binlid.position = Vector3(15.98, .45, -1.02)
	put("cord", Vector3(L.rope.x, 4.2, -.05), "ropecord").scale.y = 2.8; put("cord", Vector3(14.9, 4.9, -.3), "basketcord")
	put("leaf0", Vector3(20.55, 0, -1.72)); put("leaf1", Vector3(21.95, 0, -1.72)); put("bar", Vector3(21.25, 1.10, -1.60)); put("ladle"); put("ladlewater"); props.ladlewater.reparent(props.ladle, false)
	put("cat", Vector3(L.cat + .02, 0, -.62)); put("cat_head"); put("cat_tail"); props.cat_head.reparent(props.cat, false); props.cat_tail.reparent(props.cat, false); props.cat_head.position = Vector3(-.20, .20, .14); props.cat_head.rotation = Vector3(.25, -.25, .1); props.cat_tail.position = Vector3(.22, .12, .06); props.cat_tail.rotation = Vector3(.1, 2.6, 0); cat = { "pet": 0.0, "nod": 0.0 }
	for q: Array in [["corn", .62, 3.0, .12], ["corn", 5.62, 2.55, .25], ["chilis", 8.35, 3.05, .10], ["garlic", 9.35, 2.6, .3], ["corn", 11.35, 2.75, .1], ["chilis", 14.0, 2.8, .2], ["chilis", 17.9, 2.7, .10], ["hbasket", 19.45, 2.55, .1], ["garlic", 18.6, 2.85, .3], ["corn", -1.2, 2.55, .15], ["lamp", -.2, 1.95, -.1]]:
		var h := Node3D.new(); add_child(h); h.position = Vector3(q[1], 4.75, -q[3]); var len_: float = q[2]; var c := Node3D.new(); h.add_child(c); Look.add(c, room, "cord"); c.scale.y = 4.75 - len_; var n := Node3D.new(); h.add_child(n); n.position.y = -(4.75 - len_); Look.add(n, room, q[0]); hangs.append({ "n": h, "kind": q[0], "x": q[1], "y": len_, "low": len_ - { "corn": .85, "chilis": .8, "garlic": .7, "hbasket": .56, "lamp": .4 }[q[0]], "a": 0.0, "v": 0.0, "z": 0.0, "zv": 0.0, "len": 4.75 - len_ + .4, "quiet": 0.0 })
		if q[0] == "lamp": props.lamp = n; var fl := Node3D.new(); n.add_child(fl); fl.position.y = -.285; Look.add(fl, room, "lampfire").cast_shadow = 0; props.lampfire = fl
	var moon := MeshInstance3D.new(); moon.mesh = SphereMesh.new(); moon.mesh.radius = .85; moon.mesh.height = 1.7; moon.material_override = Look.mat("moon"); moon.position = Vector3(22.9, 3.9, -15); add_child(moon)
	for q: Array in [[Vector3(6.0, .15, .75), "yarnball"], [Vector3(-2.2, .15, .55), "yarnball2"], [Vector3(18.7, .15, .7), "yarnball"]]:
		var b := RigidBody3D.new(); var s := CollisionShape3D.new(); s.shape = SphereShape3D.new(); s.shape.radius = .15; b.add_child(s); b.mass = .25; b.linear_damp = .5; b.angular_damp = .7; b.position = q[0]; b.physics_material_override = PhysicsMaterial.new(); b.physics_material_override.bounce = .45; add_child(b); Look.add(b, room, q[1]); balls.append(b)
	var st := StaticBody3D.new(); add_child(st)
	for q: Array in [[Vector3(9.6, -.5, 0), Vector3(30, 1, 8)], [Vector3(-3.5, 2, 0), Vector3(1, 6, 8)], [Vector3(22.7, 2, 0), Vector3(1, 6, 8)], [Vector3(9.6, 2, -1.9), Vector3(30, 6, .5)], [Vector3(9.6, 2, 1.9), Vector3(30, 6, .5)], [Vector3(12.4, .45, -1.17), Vector3(2, .9, 1.1)]]:
		var s := CollisionShape3D.new(); s.shape = BoxShape3D.new(); s.shape.size = q[1]; s.position = q[0]; st.add_child(s)
func pusher(r: float, h: float) -> AnimatableBody3D:
	var b := AnimatableBody3D.new(); var s := CollisionShape3D.new(); s.shape = CapsuleShape3D.new(); s.shape.radius = r; s.shape.height = maxf(h, r * 2.01); s.position.y = h / 2.0 + .03; b.add_child(s); add_child(b); return b
func body_box(name_: String, size: Vector3) -> void:
	var b := AnimatableBody3D.new(); var s := CollisionShape3D.new(); s.shape = BoxShape3D.new(); s.shape.size = size; s.position.y = size.y / 2; b.add_child(s); props[name_].add_child(b)

# ------------------------------------------------------------ 每一帧
func sync(dt: float) -> void:
	t += dt
	if freeze > 0.0: freeze -= dt; look_cam(dt); return
	var on: bool = sim.fire_on; fire_k = move_toward(fire_k, 1.0 if on else 0.0, dt * (2.2 if on else 6.0)); night = move_toward(night, 0.0 if on else 1.0, dt * 1.6)
	tick += dt; var beat_ := false
	if tick >= TICK: tick = fmod(tick, TICK); beat_ = true
	for w in 2: girl(w, dt, beat_)
	do_bear(dt, beat_); light(dt, beat_); things(dt); fx.step(dt); look_cam(dt)
	for k: String in talk: talk[k] = maxf(0.0, talk[k] - dt)

## 换一局：把画面这边记着的东西清掉
func reset(new_sim) -> void:
	sim = new_sim; wash = 0.0; tension = 0.0; freeze = 0.0; shake = 0.0; cam_goal = null; bear_px = INF; door_open = 0.0; props.bar.rotation = Vector3.ZERO; bst.dive = 1.0 if sim.beat == 3 else 0.0; basket = { "y": 3.15, "x": 14.9, "vy": 0.0, "state": "up", "spin": 0.0 }; fence_y = 1.95 * sim.fence_lift; fence_v = 0.0; night = 0.0 if sim.fire_on else 1.0; fire_k = 1.0 - night
	for w in 2: gst[w].merge({ "yaw": 1.0, "z": [-.14, .16][w], "do": "", "age": 9.0, "squash": 0.0, "sq_v": 0.0, "spin": 0.0, "wet": 0.0, "soot": 0.0, "mood": "calm" }, true); for k in ["face_yaw", "face_z", "end"]: gst[w].erase(k)
	for d in fx.prints: d.visible = false
	unthread(); reborn()
func reborn() -> void:
	bear_px = INF; if sim.beat < 2: wash = 0.0
	for w in 2: gst[w].do = ""; gst[w].age = 9.0; gst[w].yaw = sim.dolls[w].facing * .8
	if cam_goal == null: look_cam(0.0, true)
func threads(k: float, hold: float) -> void:
	for w in 2:
		var g := girls[w]; var top := Vector3(sim.dolls[w].x, 5.2, .1); var i := w * 3; var a := clampf(k * 1.4 - w * .3, 0, 1) if hold >= 1.0 else hold
		for q: Array in [[0, g.global_transform * g.hand[0].origin, -.35], [1, g.global_transform * g.hand[1].origin, .35], [2, g.head.global_position + Vector3(0, .25 if w == 0 else .2, 0), 0.0]]: fx.thread(i + q[0], top + Vector3(q[2], 0, 0), q[1], a)
func unthread() -> void: for s in fx.strings: s.visible = false

func start_do(w: int, what: String) -> void: gst[w].do = what; gst[w].age = 0.0; tick = TICK

func girl(w: int, dt: float, beat_: bool) -> void:
	var p = sim.dolls[w]; var g := girls[w]; var s: Dictionary = gst[w]; s.age += dt; var vx: float = (p.x - p.px) * 60.0; var px := lerpf(p.px, p.x, alpha); var py := lerpf(p.py, p.y, alpha)
	var hold: String = p.target; var do_: String = s.do
	if s.age > { "throw": .34, "scoop": .42, "meow": .75, "soot": .65, "land": .22, "shake": .55, "tap": .26, "pet": 1.5, "wave": 1.2 }.get(do_, 0.0): do_ = ""; s.do = ""
	if do_ == "land" and absf(vx) > .3: do_ = ""
	if hold != "": do_ = { "rescue": "untie", "rope": "rope", "ladle": "ladle", "door": "door" }[hold]
	elif p.charge >= 0.0: do_ = "aim"
	var near := 99.0
	if sim.bear and sim.bear.task == "chase": near = absf(sim.bear.x - p.x)
	var mood: String = "scared" if near < 4.5 else "hide" if p.hidden and p.grounded else "cross" if s.mood == "cross" else "happy" if s.mood == "happy" else "calm"
	if s.has("end"): do_ = s.end
	# 朝向和前后：走路斜着对镜头，做事就转向东西
	var yaw: float = p.facing * (1.02 if absf(vx) > .3 or not p.grounded else .78); var z: float = [-.14, .16][w]
	if do_ in ["rope", "ladle"]: yaw = 2.5; z = -.02 if do_ == "rope" else .02
	elif do_ == "door": yaw = 2.75 if w == 0 else -2.75; z = -1.02
	elif do_ in ["scoop", "tap", "pet"]: yaw = p.facing * 2.2; z = -.16
	elif do_ == "untie": var o: float = sim.dolls[1 - w].x - p.x; yaw = signf(o) * 1.25 if absf(o) > .05 else 1.25
	elif do_ == "meow": yaw = p.facing * .55
	if s.has("face_yaw"): yaw = s.face_yaw; z = s.get("face_z", z)
	s.yaw = lerp_angle(s.yaw, yaw, 1.0 - exp(-dt * 13.0)); s.z = lerpf(s.z, z, 1.0 - exp(-dt * 8.0))
	# 压扁、拉长
	var goal := 0.0
	if not p.grounded: goal = clampf(p.vy * .022, -.10, .16)
	s.sq_v += (goal - s.squash) * 420.0 * dt - s.sq_v * 22.0 * dt; s.squash = clampf(s.squash + s.sq_v * dt, -.32, .30)
	if p.launched: s.spin += dt * 9.5
	else: s.spin = 0.0 if absf(s.spin) < .1 else move_toward(s.spin, TAU * roundf(s.spin / TAU), dt * 22.0)
	if absf(s.spin - TAU * roundf(s.spin / TAU)) < .01 and not p.launched: s.spin = 0.0
	var tilt_ := 0.0; if p.on_tilt: tilt_ = -atan(sim.tilt * L.tilt.swing / L.tilt.half)
	g.position = Vector3(px, py, s.z); g.basis = Basis(Vector3(0, 0, 1), tilt_) * Basis(Vector3.UP, s.yaw + s.spin) * Basis.from_scale(Vector3(1.0 - s.squash * .5, 1.0 + s.squash, 1.0 - s.squash * .5)); g.visible = true
	# 湿和灰
	s.wet = move_toward(s.wet, p.wet, dt * (6.0 if p.wet > s.wet else 1.0)); s.soot = move_toward(s.soot, (.40 if p.sooted else 0.0), dt * 1.4)
	if absf(s.wet - s.get("w0", -1.0)) > .01: s.w0 = s.wet; g.shade("wet", s.wet)
	if absf(s.soot - s.get("s0", -1.0)) > .004: s.s0 = s.soot; g.shade("soot", s.soot)
	# 走路的节拍，脚着地时留声音和尘土
	if p.grounded and absf(vx) > .15:
		var k := 5.4 if w == 0 else 7.0; if p.crouch: k = 6.0 if w == 0 else 9.0
		s.walk += absf(vx) * dt * k; g.walk = s.walk
		if int(s.walk / PI) != int(s.step): s.step = int(s.walk / PI); fx.footstep(w, p, vx)
	if s.wet > .3: fx.drip(g.position + Vector3(0, .5, 0), dt * s.wet)
	var sack := sacks[w]
	if p.bundled:
		var j := sin(t * 17.0) * .05 * (1.0 + sin(t * 2.7)); sack.visible = true; sack.position = Vector3(p.x, 0, s.z + .05); sack.rotation = Vector3(j * .6, s.yaw * .4, j * 1.6); sack.scale = Vector3.ONE * (1.12 if w == 0 else 1.0) * Vector3(1.0 + j, 1.0 - j, 1.0 + j); g.position.y = (.60 - .80 if w == 0 else .54 - .592) - j * .2; g.sk.visible = false; g.grip.visible = false; do_ = "shake"; s.yaw = .35
	else: sack.visible = false; g.sk.visible = true; g.grip.visible = true
	if beat_: # 换姿势
		var look = null; var other = sim.dolls[1 - w]
		if p.hidden and sim.bear: look = Vector2(clampf((sim.bear.x - p.x) * .4, -1, 1) * signf(p.facing), .35)
		elif do_ == "" and absf(vx) < .1 and fmod(t + w * 2.1, 5.0) < 1.6: look = Vector2(clampf((other.x - p.x) * p.facing, -1, 1), clampf(other.y - p.y, -.6, .8))
		g.sleep = 1.0 - alive[w]; g.act({ "vx": vx, "vy": p.vy, "grounded": p.grounded, "crouch": p.crouch, "pushing": p.pushing, "facing": p.facing, "launched": p.launched, "water": p.water, "charge": p.charge, "mood": mood, "do": do_, "age": sim.bar if do_ == "door" else s.age, "talk": talk[g.who], "look": look }, TICK)
	g.swing(dt)

func do_bear(dt: float, beat_: bool) -> void:
	var b = sim.bear; bear.visible = b != null and (b.task != "gone" or bst.dive > 0.0) or (sim.beat == 3 and bst.dive > 0.0)
	if b == null: gaze.light_energy = 0.0; if bst.dive <= 0.0: return
	var task: String = b.task if b else "gone"; var x: float = (lerpf(bear_px, b.x, alpha) if absf(bear_px - b.x) < .5 else b.x) if b else L.bin; var sp: float = b.speed if b else 0.0; var pose := ""; var yaw: float = (b.facing if b else 1) * 1.0; var z := -.30; var calm: bool = b != null and b.suspicion < 25.0
	match task:
		"post": pose = "shield" if sim.beat == 2 else "hum" if calm else "suspicious"
		"listen": pose = "listen"; yaw = b.facing * .75
		"go": pose = ("peek" if b.why == "peek" else "shield" if sim.beat == 2 and absf(sp) > .1 else "sniff")
		"relight": pose = "relight" if absf(sp) < .1 else ""; yaw = -2.0 if absf(sp) < .1 else yaw; z = -.10 if absf(sp) < .1 else z
		"chase": pose = "chase"
		"gloat": pose = "gloat"
		"wipe": pose = "wipe"; yaw = b.facing * .5
		"retreat": pose = "suspicious"
		"basket": pose = "basket"
		"flee": pose = "flee"
	if absf(sp) > .1: bear.walk += absf(sp) * dt * 4.6; if int(bear.walk / PI) != int(bst.get("step", 0)): bst.step = int(bear.walk / PI); fx.stomp(x, absf(sp))
	if task == "gone" or (b and b.task == "flee" and absf(b.x - L.bin) < .05): bst.dive = minf(1.0, bst.dive + dt * 2.2)
	elif b: bst.dive = 0.0
	bst.yaw = lerp_angle(bst.yaw, yaw, 1.0 - exp(-dt * 6.0)); bst.z = lerpf(bst.z, z, 1.0 - exp(-dt * 5.0))
	bear.position = Vector3(x, 0, bst.z); bear.basis = Basis(Vector3.UP, bst.yaw).scaled(Vector3.ONE * .95)
	if bst.dive > 0.0: # 一头扎进谷桶，两条腿在外面蹬
		var k: float = bst.dive; var e := k * k * (3 - 2 * k); bear.position = Vector3(L.bin, 1.5 * sin(PI * k) * .7 + 2.02 * e, lerpf(-.3, -1.02, e)); bear.basis = (Basis(Vector3.UP, .5) * Basis(Vector3.RIGHT, PI * e) * Basis(Vector3(0, 0, 1), sin(t * 6.0) * .05 * e)).scaled(Vector3.ONE * .95); pose = "flee"; sp = 1.8 * e; bear.walk += dt * 13.0 * e
	if absf(wash - bear.clean) > .002: bear.wash(move_toward(bear.clean, wash, dt * .9))
	tension = move_toward(tension, 1.0 if task == "chase" else clampf((b.suspicion if b else 0.0) / 100.0, 0, .8), dt * 1.5)
	var blind: bool = b == null or b.blind(); var g_on := 0.0 if blind or pose in ["shield"] and false else 1.0
	gaze.light_energy = lerpf(gaze.light_energy, g_on * (9.0 + 14.0 * tension) * lerpf(.6, 1.0, night), 1.0 - exp(-dt * 8.0)); gaze.light_color = Color("ffc04a").lerp(Color("ff4a22"), clampf(tension * 1.3 - .25, 0, 1)); gaze.spot_range = T_sight() + .9
	if beat_: bear.act({ "speed": sp, "task": pose, "talk": talk.bear, "look": null }, TICK)
	# 目光总是朝它看的方向
	if gaze.is_inside_tree() and b: gaze.global_position = bear.nose.global_position + Vector3(b.facing * .30, .16, .12); gaze.global_basis = Basis.looking_at(Vector3(b.facing, -.20 + sin(t * .9) * .05, .06), Vector3.UP)
func T_sight() -> float: return sim.T.bear.sightDark

func light(_dt: float, beat_: bool) -> void:
	var f := .88 + .10 * sin(t * 11.0) + .07 * sin(t * 23.7 + 1.0) + .05 * sin(t * 5.3)
	fire.light_energy = 6.2 * fire_k * f; fire_front.light_energy = 1.9 * fire_k * f; fire.position.x = 12.4 + sin(t * 9.0) * .03; fire.visible = fire_k > .01; fire_front.visible = fire.visible
	lamp.light_energy = 3.4 * lamp_on * (.95 + .05 * sin(t * 7.0 + sin(t * 3.1))); lamp.global_position = props.lamp.global_position + Vector3(0, -.22, 0); props.lampfire.scale = Vector3.ONE * (.9 + .15 * sin(t * 13.0)) * lamp_on
	for m in moons: m.light_energy = lerpf(62.0, 140.0, night); m.light_volumetric_fog_energy = lerpf(.55, .42, night)
	for s in shafts: s.material_override.set_shader_parameter("power", lerpf(.8, 1.5, night))
	bounce.position = Vector3(focus.x, 2.9, 1.7); bounce.light_energy = lerpf(.35, 1.15, night); face_fill.light_energy = lerpf(.22, .30, night); face_fill.light_color = Color("ffe2c0").lerp(Color("cfdcff"), night)
	env.ambient_light_energy = lerpf(.30, .50, night); rims[0].light_energy = lerpf(.75, 1.25, night); rims[1].light_energy = lerpf(.55, 1.0, night); rims[2].light_energy = lerpf(.22, .45, night)
	door_light.light_energy = 70.0 * door_open; yard.light_energy = 3.2 * door_open; env.volumetric_fog_density = lerpf(.016, .024, night)
	if beat_:
		var i := 0
		for q: Dictionary in flames: i += 1; var h: float = q.h * fire_k * (.72 + .28 * sin(t * 9.0 + q.p) + .16 * sin(t * 17.0 + q.p * 2.0)); q.n.visible = h > .02; q.n.scale = Vector3(.45 + .1 * sin(t * 7.0 + q.p), maxf(h, .01), .45); q.n.rotation = Vector3(0, q.p, sin(t * 8.0 + q.p) * .16)
		var gl := .25 + 1.9 * fire_k; Look.mat("ember").set_shader_parameter("glow", gl)

func things(dt: float) -> void:
	props.crate.position.x = lerpf(sim.crate.px, sim.crate.x, alpha); props.barrel.position.x = lerpf(sim.barrel.px, sim.barrel.x, alpha); props.plank.rotation.z = -atan(sim.tilt * L.tilt.swing / L.tilt.half)
	if sim.barrel.sooted != props.barrel.get_meta("soot", false): props.barrel.set_meta("soot", sim.barrel.sooted); for m in props.barrel.find_children("*", "MeshInstance3D", true, false): for i in m.mesh.get_surface_count(): var mt: ShaderMaterial = m.get_surface_override_material(i).duplicate(); mt.set_shader_parameter("soot", .75 if sim.barrel.sooted else 0.0); m.set_surface_override_material(i, mt)
	fence_v += (sim.fence_lift * 1.95 - fence_y) * 90.0 * dt - fence_v * 9.0 * dt; fence_y += fence_v * dt; props.fence.position.y = fence_y
	var pulling: bool = sim.dolls[1].target == "rope"; var goal: float = -.16 * sim.dolls[1].progress / L.rope.hold + sin(t * 9.0) * .05 if pulling else (.30 if sim.rope_pull > 0.0 or sim.fence_open else 0.0)
	rope_v += (goal - rope_y) * 160.0 * dt - rope_v * 10.0 * dt; rope_y += rope_v * dt; props.handle.position.y = 1.42 + rope_y; props.ropecord.scale.y = 2.8 - rope_y; props.pulley.rotation.z = rope_y * 9.0
	# 罩熊的竹箩
	var b := basket; var task: String = sim.bear.task if sim.bear else ""
	if task == "basket" and b.state == "up": b.state = "fall"; b.vy = 0.0
	if b.state == "fall":
		b.vy -= 17.0 * dt; b.y += b.vy * dt; b.x = lerpf(b.x, sim.bear.x, 1.0 - exp(-dt * 14.0))
		if b.y <= .22: b.y = .22; b.state = "on"; fx.thud(b.x); squeeze(b, .22)
	elif b.state == "on":
		if task == "basket": b.x = sim.bear.x; b.y = .22 + absf(sin(t * 7.0)) * .10; b.spin = sin(t * 7.0) * .13
		else: b.state = "off"; b.vy = 6.5; b.vx = 2.2
	elif b.state == "off": b.vy -= 13.0 * dt; b.y += b.vy * dt; b.x += b.vx * dt; b.spin -= dt * 4.0; b.z = lerpf(b.get("z", -.3), -1.0, dt * 3.0)
	if b.state == "off" and b.y < .55 and b.vy < 0.0: b.state = "rest"; b.y = .72; b.spin = -PI / 2 - .1; b.x = minf(b.x, 18.4); fx.thud(b.x)
	if sim.beat <= 1 and task != "basket" and b.state != "up": basket = { "y": 3.15, "x": 14.9, "vy": 0.0, "state": "up", "spin": 0.0 }; b = basket
	if sim.beat >= 2 and b.state == "up": b.state = "rest"; b.y = .72; b.x = 18.3; b.z = -1.0; b.spin = -PI / 2 - .1
	b.sq = move_toward(b.get("sq", 0.0), 0.0, dt * 1.6); props.bigbasket.position = Vector3(b.x, b.y, b.get("z", -.3)); props.bigbasket.rotation = Vector3(0, .4, b.spin); props.bigbasket.scale = Vector3(1.0 + b.sq, 1.0 - b.sq, 1.0 + b.sq) * (.97 if b.state != "rest" else .85); props.basketcord.visible = b.state == "up"; props.basketcord.scale.y = 4.9 - b.y - 2.0
	bear.sk.visible = true; bear.head.visible = not (b.state == "on")
	# 水瓢
	var ld: Node3D = props.ladle; var X := girls[0]; props.ladlewater.visible = sim.dolls[0].water
	if sim.ladle == "held":
		if ld.get_parent() != X.grip: ld.reparent(X.grip, false); ld.position = Vector3(0, -.065, .015)
		var g := X.grip.global_basis.orthonormalized(); var fw := X.global_basis.z.normalized(); var up := Vector3.UP; if gst[0].do == "throw": up = (Vector3.UP * .2 + fw).normalized(); fw = Vector3.UP
		elif gst[0].do == "scoop": fw = (fw - Vector3.UP * .8).normalized(); up = fw.cross(X.global_basis.x).normalized()
		elif not sim.dolls[0].water and sim.dolls[0].charge < 0.0: fw = (fw * .8 + Vector3.UP * .35).normalized(); up = X.global_basis.x.normalized().cross(fw) * -1.0
		ld.global_basis = Basis.looking_at(-fw, up if absf(up.dot(fw)) < .95 else g.y).scaled(Vector3.ONE); ld.visible = X.grip.visible
	else:
		if ld.get_parent() != self: ld.reparent(self, false)
		ld.visible = true; ld.scale = Vector3.ONE
		if sim.ladle == "shelf": ld.position = Vector3(L.ladle.x, 3.50, -.16); ld.rotation = Vector3(-PI / 2 - .1, 0, 0)
		else: ld.position = Vector3(sim.ladle_x, sim.ladle_y + .06, .05); ld.rotation = Vector3(0, 1.1, 0) if sim.ladle == "floor" else Vector3(t * 9.0, .4, t * 7.0)
	# 门
	var lift: float = sim.bar if sim.beat == 3 else 0.0; bar_pos = lerpf(bar_pos, lift, 1.0 - exp(-dt * 16.0))
	if sim.phase == "won": door_open = move_toward(door_open, 1.0, dt * .75); props.bar.visible = door_open < .02 or true; props.bar.position = props.bar.position.lerp(Vector3(20.3, .08, -.95), 1.0 - exp(-dt * 6.0)); props.bar.rotation.y = lerpf(props.bar.rotation.y, .5, dt * 5.0)
	else: door_open = 0.0; props.bar.position = Vector3(21.25, 1.10 + bar_pos * .42 + (sin(t * 41.0) * .006 if lift > .02 else 0.0), -1.60 + .06 * bar_pos); props.bar.rotation = Vector3.ZERO
	var e := door_open * door_open * (3 - 2 * door_open); props.leaf0.rotation.y = 1.75 * e; props.leaf1.rotation.y = -1.75 * e
	# 挂着的东西：碰到就晃
	var movers := [[sim.dolls[0].x, sim.dolls[0].y + 1.28, (sim.dolls[0].x - sim.dolls[0].px) * 60.0, .24], [sim.dolls[1].x, sim.dolls[1].y + 1.0, (sim.dolls[1].x - sim.dolls[1].px) * 60.0, .2]]
	if sim.bear and bst.dive <= 0.0: movers.append([sim.bear.x, 2.15, sim.bear.speed, .42])
	for h: Dictionary in hangs:
		h.quiet = maxf(0.0, h.quiet - dt); var tip: float = h.x + sin(h.a) * h.len
		for m: Array in movers:
			if m[1] > h.low and absf(m[0] - tip) < m[3] + .10 and absf(m[2]) + absf(h.v) > .25:
				h.v += (m[2] * .9 - h.v * h.len) * .35; h.zv += .4 * signf(m[0] - tip)
				if h.quiet <= 0.0 and absf(m[2]) > .5: h.quiet = .5; fx.rustle(h.kind, Vector3(tip, h.low + .3, h.n.position.z))
		h.v += (-9.8 / h.len * sin(h.a) + sin(t * .8 + h.x) * .05) * dt; h.v *= exp(-dt * .7); h.a = clampf(h.a + h.v * dt / 1.0, -.7, .7); h.zv += (-9.8 / h.len * h.z) * dt; h.zv *= exp(-dt * .8); h.z += h.zv * dt; h.n.rotation = Vector3(h.z * .5, 0, h.a)
	for n in bowls: var v: float = n.get_meta("v"); var a: float = n.get_meta("a"); v += (-a * 900.0 - v * 7.0) * dt; a += v * dt; n.set_meta("v", v); n.set_meta("a", a); n.rotation = Vector3(a * .35, 0, a)
	lid_hop = maxf(0.0, lid_hop - dt * 2.2); props.lid.position.y = 1.07 + absf(sin(lid_hop * PI * 3.0)) * .07 * lid_hop + (.006 * absf(sin(t * 26.0)) if fire_k > .5 and fmod(t, 4.0) < .7 else 0.0); props.lid.rotation.z = sin(lid_hop * 20.0) * .06 * lid_hop
	cat.pet = maxf(0.0, cat.pet - dt); var br := sin(t * (1.6 if cat.pet <= 0.0 else 3.2)); props.cat.scale = Vector3(1.0 + br * .012, 1.0 + br * .03, 1.0 + br * .012); props.cat_head.rotation = Vector3(.25 - .35 * minf(1.0, cat.pet), -.25, .1 + .12 * sin(t * 2.0) * minf(1.0, cat.pet)); props.cat_tail.rotation = Vector3(.1, 2.6 + .3 * sin(t * (.7 if cat.pet <= 0.0 else 5.0)) * (.4 + minf(1.0, cat.pet)), .15 * sin(t))
	for w in 2: pushers[w].position = Vector3(sim.dolls[w].x, sim.dolls[w].y, .45); 
	pushers[2].position = Vector3(sim.bear.x if sim.bear else -9.0, 0, .3)
func squeeze(b: Dictionary, k: float) -> void: b.sq = k

# ------------------------------------------------------------ 镜头：永远把两个人都放在画面里
const FRAME := [[12.6, 1.95, 3.9], [14.2, 1.80, 13.0], [13.4, 1.70, 16.3], [10.6, 1.55, 20.6]]
func look_cam(dt: float, snap := false) -> void:
	var a: float = lerpf(sim.dolls[0].px, sim.dolls[0].x, alpha); var b: float = lerpf(sim.dolls[1].px, sim.dolls[1].x, alpha); var f: Array = FRAME[mini(sim.beat, 3)]; var asp := get_viewport().get_visible_rect().size.aspect(); var kx := 2.0 * tan(deg_to_rad(13.0)) * asp
	var lo := minf(a, b) - 1.9; var hi := maxf(a, b) + 1.9
	if sim.beat in [1, 2] and sim.bear and sim.bear.task != "gone" and maxf(a, b) > 8.0: lo = minf(lo, sim.bear.x - 1.6); hi = maxf(hi, sim.bear.x + 1.6)
	var w := hi - lo; var d := clampf(maxf(w / kx, f[0]), 9.0, 21.0); var half := d * kx / 2.0; var x := (lo + hi) / 2.0; x = clampf(lerpf(x, clampf(f[2], hi - half, lo + half), .5), L.left + half - .9, L.right - half + .9)
	var top := maxf(sim.dolls[0].y, sim.dolls[1].y); var y: float = f[1] + maxf(0.0, top - 1.2) * .22 + (d - 12.0) * .05
	var goal := Vector3(x, y, 0)
	if cam_goal != null: goal = cam_goal[0]; d = cam_goal[1]
	var k := 1.0 if snap else 1.0 - exp(-dt * (2.6 if cam_goal == null else 1.5)); focus = focus.lerp(goal, k); dist = lerpf(dist, d, k); shake = maxf(0.0, shake - dt * 2.2)
	var j := Vector3(sin(t * 61.0), sin(t * 53.0 + 1.0), 0) * shake * shake * (.10 if cam_shake else 0.0)
	cam.look_at_from_position(focus + Vector3(0, .42, dist) + j, focus + j * .6 + Vector3(0, -.05, 0)); var at: CameraAttributesPractical = cam.attributes
	if at: at.dof_blur_far_distance = dist + 1.9; at.dof_blur_far_transition = 3.0; at.dof_blur_near_distance = dist - 1.7; at.dof_blur_near_transition = 1.2
