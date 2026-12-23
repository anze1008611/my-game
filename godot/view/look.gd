extends RefCounted
## 材质表。同一种东西每个人物各有一份，这样弄湿、抹灰互不影响。
const SHADER := preload("res://view/cloth.gdshader")
static var tex: ImageTexture3D
# 名字: [色1, 色2, 纹理疏密, 拉伸, 凹凸, 混合, 粗糙, 金属, 绒光]
const V1 := Vector3.ONE
const M := {
	"xiu_coat": ["2f9fe0", "1f7fc4", 46, V1, .8, .8, .96, 0, .9], "xiu_trim": ["efe2c4", "d8c8a4", 60, V1, .8, .6, .95, 0, .5], "xiu_pants": ["2b3150", "1e2338", 50, V1, .8, .7, .96, 0, .6], "xiu_shoe": ["1f1f28", "14141b", 50, V1, .6, .6, .95, 0, .6],
	"xiu_skin": ["f0bd95", "e6ab83", 55, V1, .35, .5, .88, 0, .5], "xiu_blush": ["ee8a78", "e67f70", 60, V1, .3, .5, .95, 0, .3], "xiu_tie": ["f2c94c", "e0b23c", 40, V1, .5, .5, .9, 0, .4],
	"mei_coat": ["ef8fa6", "dd7a93", 46, V1, .8, .8, .96, 0, .8], "mei_trim": ["f5d56a", "e4bf52", 60, V1, .8, .6, .95, 0, .5], "mei_pants": ["4e4f80", "3c3d66", 50, V1, .8, .7, .96, 0, .6], "mei_shoe": ["c9a03a", "a98228", 50, V1, .6, .6, .95, 0, .6],
	"mei_skin": ["f3c29c", "e9b088", 55, V1, .35, .5, .88, 0, .5], "mei_blush": ["f08c80", "e67f70", 60, V1, .3, .5, .95, 0, .3], "mei_tie": ["f2c94c", "e0b23c", 40, V1, .5, .5, .9, 0, .4],
	"hair": ["1d1719", "100d0f", 38, Vector3(1, 1, 3), .9, .8, .8, 0, 1.6], "hair_fz": ["2a2123", "150f12", 20, V1, 0, .5, .8, 0, 1.0], "tie": ["f2c94c", "e0b23c", 40, V1, .5, .5, .9, 0, .4],
	"eye_white": ["fbf6ea", "efe7d6", 30, V1, .05, .3, .45, 0, 0], "eye_iris": ["6a3a1c", "4a2510", 60, V1, .1, .7, .12, 0, 0], "eye_black": ["050406", "050406", 10, V1, 0, 0, .06, 0, 0], "eye_glint": ["ffffff", "ffffff", 10, V1, 0, 0, .3, 0, 0], "mouth": ["8c2a26", "701e1c", 40, V1, .3, .5, .8, 0, 0], "tongue": ["e07a72", "cc665f", 40, V1, .3, .5, .7, 0, 0],
	"button": ["e8b83a", "c8962a", 30, V1, .15, .4, .35, .4, 0], "thread_red": ["b8443a", "9c342c", 90, V1, .8, .5, .85, 0, .4], "thread_cream": ["e9dcbc", "d6c69e", 90, V1, .8, .5, .85, 0, .4],
	"bear": ["2e221c", "1c1410", 26, V1, 1.0, .8, .95, 0, .6], "bear_fz": ["4a372c", "261a14", 7, V1, 0, .9, .78, 0, .7], "bear_face": ["8a5a34", "6a4024", 30, V1, .8, .6, .9, 0, .6], "bear_face_fz": ["a06c40", "7a4c2a", 9, V1, 0, .9, .8, 0, .9],
	"bear_coat": ["444a76", "323760", 34, V1, 1.0, .8, .97, 0, .8], "bear_trim": ["cfc0a0", "b4a482", 50, V1, .8, .7, .95, 0, .4], "patch": ["8a6450", "6a4c3c", 60, V1, .9, .8, .97, 0, .5], "patch2": ["5e7a62", "48604c", 60, V1, .9, .8, .97, 0, .5], "nose": ["0a090a", "070607", 30, V1, .25, .4, .22, 0, 0], "claw": ["e8dcbc", "c8b48a", 20, V1, .2, .6, .35, 0, 0], "ear_in": ["8a5f52", "6e4a40", 40, V1, .5, .5, .95, 0, .4], "pad": ["6e4a40", "553830", 40, V1, .5, .5, .9, 0, .3],
	"bear_eye": ["ffc21a", "f09a08", 20, V1, 0, .5, .10, 0, 0], "scarf": ["b62a22", "931d18", 50, V1, .8, .8, .95, 0, .8], "scarf_edge": ["e0cfa8", "c8b48a", 60, V1, .8, .5, .95, 0, .4], "flower": ["f6eee0", "e8dcc8", 30, V1, .2, .4, .9, 0, 0], "sack": ["2d4f86", "223d6a", 50, V1, .8, .7, .96, 0, .8],
	"curtain": ["2a3560", "1f2848", 40, V1, .9, .8, .97, 0, .7], "lime": ["cdbf9e", "a2926f", 5, V1, .26, .9, .97, 0, 0], "pumpkin": ["b8702c", "8a4e1c", 14, V1, .5, .8, .6, 0, 0], "grass": ["2c3a30", "1c281f", 10, V1, 1.2, .8, 1, 0, 0], "path": ["8a7c64", "6a5e4a", 8, V1, 1.0, .8, .95, 0, 0],
	"stove": ["8a745c", "655340", 13, V1, 1.1, .9, .95, 0, 0], "stove2": ["96704e", "684c34", 14, V1, 1.1, .9, .95, 0, 0], "adobe": ["95805e", "705c44", 11, V1, 1.2, .9, .97, 0, 0], "adobe2": ["7e6a50", "5c4a38", 11, V1, 1.2, .9, .97, 0, 0], "mortar": ["554a3c", "3c3328", 16, V1, .9, .9, 1, 0, 0], "clay": ["98846a", "74624c", 14, V1, 1.0, .9, .85, 0, 0], "ash": ["2a2624", "161312", 22, V1, 1.2, .9, 1, 0, 0], "soot": ["0c0b0b", "070606", 22, V1, .7, .5, 1, 0, 0],
	"tile": ["665242", "4a3a2e", 12, V1, .8, .9, .66, 0, 0], "tile2": ["54453c", "3e322b", 12, V1, .8, .9, .60, 0, 0], "iron": ["202024", "141417", 30, V1, .5, .7, .42, .75, 0],
	"wood": ["96653a", "623d1d", 16, Vector3(3.2, .35, 3.2), 1.0, 1, .72, 0, 0], "woodx": ["96653a", "623d1d", 16, Vector3(.35, 3.2, 3.2), 1.0, 1, .72, 0, 0], "wood2": ["563926", "35210f", 15, Vector3(1.4, 1.4, 1.4), 1.0, 1, .8, 0, 0], "log": ["5d4632", "372819", 22, Vector3(2, 2, .4), 1.2, 1, .95, 0, 0], "logend": ["c39a63", "8f6a3e", 40, V1, .6, 1, .9, 0, 0], "bamboo": ["a89a52", "7c7434", 26, Vector3(1, .6, 1), .5, .8, .5, 0, 0], "bamboo2": ["8a8a48", "646a30", 26, Vector3(1, .6, 1), .5, .8, .5, 0, 0],
	"rope": ["a58a58", "7c6640", 80, V1, 1.2, .8, .97, 0, .3], "basket": ["b08a4c", "6e5226", 70, Vector3(1, 2.4, 1), 1.5, 1, .85, 0, 0], "corn": ["e8a92a", "c27c14", 70, V1, 1.1, .9, .55, 0, 0], "husk": ["cdb77e", "a8925c", 50, V1, .8, .7, .95, 0, 0], "chili": ["7a1c14", "55100c", 30, V1, .3, .7, .35, 0, 0], "leaf": ["4e6a34", "384e24", 40, V1, .6, .7, .8, 0, .3],
	"bowl": ["c9cfcc", "9fb0b4", 14, V1, .1, .7, .22, 0, 0], "bowlline": ["33548c", "284270", 20, V1, .1, .5, .3, 0, 0], "glaze": ["57341f", "331c10", 12, V1, .3, 1, .20, 0, 0], "waterflat": ["16303e", "0f2230", 3, V1, .15, .5, .04, 0, 0], "stone": ["7c7c78", "5a5a58", 14, V1, 1.1, .9, .9, 0, 0], "paper": ["d8c49a", "c0a878", 30, V1, .3, .5, .95, 0, 0], "ink": ["2a2420", "1c1816", 30, V1, .2, .5, .9, 0, 0],
	"yarn": ["e0a23a", "c4861f", 90, Vector3(1, 3, 1), 1.4, .8, .95, 0, .7], "yarn2": ["5aa08a", "437e6c", 90, Vector3(1, 3, 1), 1.4, .8, .95, 0, .7], "cat": ["e0a050", "b87430", 12, Vector3(1, 1, 4), .5, 1, .95, 0, .6], "cat_fz": ["ecb060", "c08038", 10, Vector3(1, 1, 4), 0, 1, .9, 0, .8], "catw": ["f0e6d2", "ddd0b8", 30, V1, .5, .5, .95, 0, .6], "catw_fz": ["f6eedc", "e4d8c0", 30, V1, 0, .5, .9, 0, .6],
	"brass": ["b8904a", "8a6830", 20, V1, .3, .6, .35, .8, 0], "steel": ["c8ccd4", "a0a6b0", 10, V1, .05, .3, .25, .9, 0], "far": ["0c1430", "0a102a", 4, V1, 0, .5, 1, 0, 0], "moon": ["fff6da", "f4e6c0", 6, V1, 0, .5, 1, 0, 0],
}
const GLOW := { "fl_red": ["f02c06", 1.3], "fl_org": ["ff6208", 1.9], "fl_yel": ["ffa822", 2.6], "ember": ["ff3a08", 2.2] }
static var shared := {}

static func noise() -> ImageTexture3D:
	if tex == null: tex = ImageTexture3D.new(); tex.create(Image.FORMAT_RGBA8, 64, 64, 64, true, load("res://assets/noise.res").marks.images)
	return tex

static func mat(n: String, cache := shared, who := "") -> Material:
	if n == "skin": n = who + "_skin"
	if cache.has(n): return cache[n]
	var fz := n.ends_with("_fz"); var k := n if M.has(n) or not fz else n.trim_suffix("_fz"); var d: Array = M.get(k, ["ff00ff", "ff00ff", 20, V1, .3, .5, .9, 0, 0]); var m := ShaderMaterial.new(); m.shader = SHADER
	if GLOW.has(n): d = [GLOW[n][0], GLOW[n][0], 20, V1, .1, .2, 1, 0, 0]; m.set_shader_parameter("glow", GLOW[n][1])
	m.set_shader_parameter("noise", noise())
	for i in 9: m.set_shader_parameter(["col", "col2", "scale", "stretch", "bump", "mixamt", "rough", "metal", "sheen"][i], Color(d[i]) if i < 2 else d[i])
	if n.begins_with("adobe"): m.set_shader_parameter("lime", .92)
	if n in ["eye_glint", "moon"]: m.set_shader_parameter("glow", .8)
	if n == "bear_eye": m.set_shader_parameter("glow", .9)
	if fz: m.set_shader_parameter("bump", 0.0); m.set_shader_parameter("back", .3)
	cache[n] = m; return m

## 给网格的每一块上材质
static func dress(mi: MeshInstance3D, cache := shared, who := "") -> void:
	for i in mi.mesh.get_surface_count(): mi.set_surface_override_material(i, mat(mi.mesh.surface_get_name(i), cache, who))
	if mi.mesh.get_surface_count() and mi.mesh.surface_get_name(0).ends_with("_fz"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func add(parent: Node, pack: Resource, name: String, cache := shared, who := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = pack.meshes[name]; mi.name = name; parent.add_child(mi); dress(mi, cache, who)
	for h in 2:
		if pack.meshes.has("%s_fz%d" % [name, h]): var q := MeshInstance3D.new(); q.mesh = pack.meshes["%s_fz%d" % [name, h]]; q.add_to_group("fuzz%d" % h); mi.add_child(q); dress(q, cache, who)
	return mi
