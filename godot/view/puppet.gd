extends Node3D
## 会动的布偶：一副平铺的骨架，加上单独的头。姿势用“手脚放哪里、身子怎么歪”来说，手肘和膝盖自动弯。
const Look := preload("res://view/look.gd")
var who := ""; var pack: Resource; var cache := {}; var J := {}; var U := 1.0
var sk: Skeleton3D; var body: MeshInstance3D; var rig: Node3D; var head: Node3D; var eyes: Array[Node3D] = []
var cur := {}; var hand: Array[Transform3D] = [Transform3D(), Transform3D()]; var chest_at := Transform3D(); var bone := {}

func setup(p: Resource, name_: String) -> void:
	pack = p; who = name_; J = pack.rigs[who]; rig = Node3D.new(); add_child(rig); sk = Skeleton3D.new(); rig.add_child(sk)
	for b: String in pack.bones: bone[b] = sk.get_bone_count(); sk.add_bone(b); sk.set_bone_rest(bone[b], Transform3D(Basis(), J[b])); sk.set_bone_pose_position(bone[b], J[b])
	body = Look.add(sk, pack, who + "_body", cache, who); var skin := sk.create_skin_from_rest_transforms()
	for m: MeshInstance3D in [body] + body.get_children(): m.skin = skin; m.skeleton = m.get_path_to(sk); m.custom_aabb = AABB(Vector3(-1.4, -.5, -1.4), Vector3(2.8, 3.4, 2.8))
	head = Node3D.new(); rig.add_child(head); Look.add(head, pack, who + "_head", cache, who)

func shade(key: String, v: Variant) -> void:
	for m: ShaderMaterial in cache.values(): m.set_shader_parameter(key, v)

static func bend(a: Vector3, t: Vector3, l1: float, l2: float, hint: Vector3) -> Array:
	var d := t - a; var L := clampf(d.length(), absf(l1 - l2) + .001, l1 + l2 - .001); var dir := d.normalized() if d.length() > 1e-5 else Vector3.DOWN
	var k := (l1 * l1 - l2 * l2 + L * L) / (2.0 * L); var h := sqrt(maxf(0.0, l1 * l1 - k * k)); var side := hint - dir * hint.dot(dir)
	return [a + dir * k + (side.normalized() if side.length() > 1e-4 else Vector3.BACK) * h, a + dir * L]
static func aim(from: Vector3, to: Vector3, base: Basis) -> Basis:
	var q := base * from; var n := to.normalized(); q = q.normalized()
	return base if q.is_equal_approx(n) else Basis(Quaternion(q, n)) * base
static func about(p: Vector3, b: Basis, move := Vector3.ZERO) -> Transform3D: return Transform3D(b, p + move - b * p)

func set_bone(b: String, t: Transform3D) -> void:
	var q := t * Transform3D(Basis(), J[b]); var i: int = bone[b]; sk.set_bone_pose_position(i, q.origin); sk.set_bone_pose_rotation(i, q.basis.get_rotation_quaternion()); sk.set_bone_pose_scale(i, q.basis.get_scale())

## p: 目标姿势；k: 这一格往目标靠多少（1 = 立刻到位）
func pose(p: Dictionary, k := 1.0) -> void:
	for n: String in p: cur[n] = lerp(cur[n], p[n], k) if cur.has(n) else p[n]
	var c := cur; var B := about(J.body, Basis.from_euler(Vector3(c.lean, c.twist, c.roll)), c.off); var C := B * about(J.chest, Basis.from_euler(c.bend)); chest_at = C
	set_bone("body", B); set_bone("chest", C); set_bone("hem", B * about(J.hem, Basis.from_euler(c.hem) * Basis.from_scale(Vector3(1.0 + c.flare, 1, 1.0 + c.flare))))
	for i in 2:
		var s := str(i); var sg := -1.0 if i == 0 else 1.0
		var S: Vector3 = C * J["au" + s]; var H: Vector3 = C * (c["h" + s] as Vector3); var l1: float = (J["af" + s] - J["au" + s]).length(); var l2: float = (J["ah" + s] - J["af" + s]).length()
		var e := bend(S, H, l1, l2, C.basis * (Vector3(sg * .55, -.5, -.6) + (c.elbow as Vector3) * Vector3(sg, 1, 1))); var R1 := aim(J["af" + s] - J["au" + s], e[0] - S, C.basis); var R2 := aim(J["ah" + s] - J["af" + s], e[1] - e[0], R1)
		set_bone("au" + s, Transform3D(R1, S - R1 * J["au" + s])); set_bone("af" + s, Transform3D(R2, e[0] - R2 * J["af" + s])); set_bone("ah" + s, Transform3D(R2, e[1] - R2 * J["ah" + s])); hand[i] = Transform3D(R2, e[1])
		var P: Vector3 = B * J["lu" + s]; var F: Vector3 = c["f" + s]; l1 = (J["lf" + s] - J["lu" + s]).length(); l2 = (J["lh" + s] - J["lf" + s]).length()
		e = bend(P, F, l1, l2, B.basis * Vector3(sg * (.25 + c.knee), .1, 1)); R1 = aim(J["lf" + s] - J["lu" + s], e[0] - P, B.basis); R2 = aim(J["lh" + s] - J["lf" + s], e[1] - e[0], R1)
		set_bone("lu" + s, Transform3D(R1, P - R1 * J["lu" + s])); set_bone("lf" + s, Transform3D(R2, e[0] - R2 * J["lf" + s])); var RF := Basis.from_euler(Vector3(c["p" + s], 0, 0)); set_bone("lh" + s, Transform3D(RF, e[1] - RF * J["lh" + s]))
	var f: Dictionary = pack.face[who]; var neck := Vector3(f.neck[0], f.neck[1], f.neck[2]); var hb := C.basis * Basis.from_euler(c.head)
	head.transform = Transform3D(hb, C * neck + hb * Vector3(0, f.head_up, 0) * (1.0 if who != "bear" else 1.0))

func stand() -> Dictionary: # 站着不动时的姿势（以阿秀的身材为准，U 是缩放）
	return { "off": Vector3.ZERO, "lean": 0.0, "twist": 0.0, "roll": 0.0, "bend": Vector3.ZERO, "hem": Vector3.ZERO, "flare": 0.0, "head": Vector3.ZERO, "elbow": Vector3.ZERO, "knee": 0.0, "h0": Vector3(-.26, .47, .06) * U, "h1": Vector3(.26, .47, .06) * U, "f0": J.lh0, "f1": J.lh1, "p0": 0.0, "p1": 0.0 }
