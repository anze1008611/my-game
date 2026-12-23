extends Node3D
var shader := preload("res://cloth.gdshader")
var cache := {}
var fire_out := false
# 名字: [色1, 色2, 纹理疏密, 拉伸, 凹凸, 混合, 粗糙, 金属, 绒光]
var M := {
 "xiu_coat":["2f9fe0","1f7fc4",46,Vector3(1,1,1),.5,.8,.96,0,.9], "xiu_trim":["efe2c4","d8c8a4",60,Vector3.ONE,.5,.6,.95,0,.5], "xiu_pants":["23283f","191d30",50,Vector3.ONE,.5,.7,.96,0,.6], "xiu_shoe":["1a1a22","111118",50,Vector3.ONE,.4,.6,.95,0,.6],
 "xiu_skin":["f0bd95","e6ab83",55,Vector3.ONE,.22,.5,.88,0,.5], "xiu_blush":["ee8a78","e67f70",60,Vector3.ONE,.2,.5,.95,0,.3], "xiu_tie":["f2c94c","e0b23c",40,Vector3.ONE,.3,.5,.9,0,.4],
 "mei_coat":["ef8fa6","dd7a93",46,Vector3.ONE,.5,.8,.96,0,.8], "mei_trim":["f5d56a","e4bf52",60,Vector3.ONE,.5,.6,.95,0,.5], "mei_pants":["4a4a78","3a3a60",50,Vector3.ONE,.5,.7,.96,0,.6], "mei_shoe":["c9a03a","a98228",50,Vector3.ONE,.4,.6,.95,0,.6],
 "mei_skin":["f3c29c","e9b088",55,Vector3.ONE,.22,.5,.88,0,.5], "mei_blush":["f08c80","e67f70",60,Vector3.ONE,.2,.5,.95,0,.3], "mei_tie":["f2c94c","e0b23c",40,Vector3.ONE,.3,.5,.9,0,.4],
 "hair":["1b1517","0e0b0d",38,Vector3(1,3,1),.6,.8,.8,0,1.6], "hair_fz":["241b1d","120d0f",20,Vector3.ONE,0,.5,.8,0,1.0], "tie":["f2c94c","e0b23c",40,Vector3.ONE,.3,.5,.9,0,.4],
 "eye_white":["fbf6ea","efe7d6",30,Vector3.ONE,.03,.3,.45,0,0], "eye_iris":["6a3a1c","4a2510",60,Vector3.ONE,.05,.7,.12,0,0], "eye_black":["050406","050406",10,Vector3.ONE,0,0,.06,0,0], "eye_glint":["ffffff","ffffff",10,Vector3.ONE,0,0,.3,0,0], "mouth":["8c2a26","701e1c",40,Vector3.ONE,.2,.5,.8,0,0],
 "button":["e8b83a","c8962a",30,Vector3.ONE,.1,.4,.35,.4,0], "thread_red":["b8443a","9c342c",90,Vector3(1,1,1),.5,.5,.85,0,.4], "thread_cream":["e9dcbc","d6c69e",90,Vector3.ONE,.5,.5,.85,0,.4],
 "bear":["241a16","140e0c",26,Vector3.ONE,.7,.8,.95,0,.6], "bear_fz":["3a2a22","1a120e",7,Vector3.ONE,0,.9,.78,0,.7], "bear_face":["0d0b0c","060506",30,Vector3.ONE,.5,.6,.9,0,.6], "bear_face_fz":["1b1617","080607",9,Vector3.ONE,0,.9,.72,0,1.0],
 "bear_coat":["3d4166","2c3050",34,Vector3.ONE,.6,.8,.97,0,.8], "bear_trim":["cfc0a0","b4a482",50,Vector3.ONE,.5,.7,.95,0,.4], "patch":["7a5a48","5e4336",60,Vector3.ONE,.6,.8,.97,0,.5], "nose":["080708","050405",30,Vector3.ONE,.15,.4,.22,0,0], "claw":["e8dcbc","c8b48a",20,Vector3.ONE,.1,.6,.35,0,0], "ear_in":["8a5f52","6e4a40",40,Vector3.ONE,.3,.5,.95,0,.4],
 "bear_eye":["ffc21a","f09a08",20,Vector3.ONE,0,.5,.10,0,0], "scarf":["b62a22","931d18",50,Vector3.ONE,.5,.8,.95,0,.8], "scarf_edge":["e0cfa8","c8b48a",60,Vector3.ONE,.5,.5,.95,0,.4], "flower":["f6eee0","e8dcc8",30,Vector3.ONE,.1,.4,.9,0,0],
 "stove":["7d6a55","5c4b3b",13,Vector3.ONE,.8,.9,.95,0,0], "stove2":["85664a","5c4431",14,Vector3.ONE,.8,.9,.95,0,0], "adobe":["8c7657","6a573f",11,Vector3.ONE,.9,.9,.97,0,0], "adobe2":["76624a","574736",11,Vector3.ONE,.9,.9,.97,0,0], "mortar":["4a4034","342c22",16,Vector3.ONE,.6,.9,1,0,0], "lime":["b9ae97","9a8e76",12,Vector3.ONE,.7,.9,.97,0,0], "clay":["8d7a62","6b5a46",14,Vector3.ONE,.7,.9,.85,0,0], "ash":["2a2624","161312",22,Vector3.ONE,.9,.9,1,0,0], "soot":["080707","050404",22,Vector3.ONE,.5,.5,1,0,0],
 "tile":["5d4a3c","43342a",12,Vector3.ONE,.55,.9,.62,0,0], "tile2":["4c3e36","382c26",12,Vector3.ONE,.55,.9,.55,0,0], "iron":["1c1c20","101013",30,Vector3.ONE,.35,.7,.42,.75,0],
 "wood":["8a5c34","5a3719",16,Vector3(3.2,.35,3.2),.8,1,.72,0,0], "wood2":["4e3321","2e1c11",15,Vector3(1.2,1.2,1.2),.9,1,.8,0,0], "log":["55402d","32241a",22,Vector3(2,2,.4),1,1,.95,0,0], "logend":["c39a63","8f6a3e",40,Vector3.ONE,.4,1,.9,0,0], "bamboo":["b99b4e","8c7432",26,Vector3(1,.6,1),.35,.8,.5,0,0],
 "rope":["a58a58","7c6640",80,Vector3.ONE,.9,.8,.97,0,.3], "basket":["b08a4c","6e5226",70,Vector3(1,2.4,1),1.2,1,.85,0,0], "corn":["e8a92a","c27c14",70,Vector3.ONE,.8,.9,.55,0,0], "husk":["cdb77e","a8925c",50,Vector3.ONE,.5,.7,.95,0,0], "chili":["7a1c14","55100c",30,Vector3.ONE,.2,.7,.35,0,0],
 "bowl":["c9cfcc","9fb0b4",14,Vector3.ONE,.08,.7,.22,0,0], "glaze":["4a2c1a","2a170d",12,Vector3.ONE,.22,1,.20,0,0], "waterflat":["10202c","0c1822",3,Vector3.ONE,.1,.5,.04,0,0],
}
var fire: OmniLight3D; var env: Environment; var cam: Camera3D
func _ready():
	for a in OS.get_cmdline_user_args(): if a == "--out": fire_out = true
	var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file("res://scene.glb", st); var s := doc.generate_scene(st); add_child(s)
	paint(s)
	env = Environment.new(); var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("0a1230"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("3a4f96"); env.ambient_light_energy = .16 if not fire_out else .22
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.12
	env.ssao_enabled = true; env.ssao_radius = .5; env.ssao_intensity = 2.6; env.ssil_enabled = true; env.ssil_intensity = 1.0
	env.glow_enabled = true; env.glow_intensity = .42; env.glow_bloom = .04; env.glow_hdr_threshold = 1.1
	env.volumetric_fog_enabled = true; env.volumetric_fog_density = .022; env.volumetric_fog_albedo = Color("b8c4e8"); env.volumetric_fog_length = 16; env.volumetric_fog_ambient_inject = .05; env.volumetric_fog_anisotropy = .35; env.volumetric_fog_temporal_reprojection_enabled = false
	env.adjustment_enabled = true; env.adjustment_saturation = 1.14; env.adjustment_contrast = 1.06
	# 月光从窗外打进来
	var moon := SpotLight3D.new(); moon.position = Vector3(4.2, 5.6, -7.2); add_child(moon); moon.look_at(Vector3(1.0, .5, .6)); moon.light_color = Color("8fb2ff"); moon.light_energy = 150 if not fire_out else 210; moon.spot_range = 22; moon.spot_angle = 12; moon.spot_attenuation = 1.0; moon.shadow_enabled = true; moon.light_volumetric_fog_energy = 1.1; moon.shadow_blur = .5; moon.shadow_bias = .03
	fire = OmniLight3D.new(); fire.position = Vector3(-.75, .40, .10); fire.light_color = Color("ff9a52"); fire.light_energy = 6.0; fire.omni_range = 8.5; fire.omni_attenuation = 1.15; fire.shadow_enabled = true; fire.light_size = .10; fire.light_volumetric_fog_energy = .45; fire.shadow_bias = .04; fire.visible = not fire_out; add_child(fire)
	var f2 := OmniLight3D.new(); f2.position = Vector3(-.75, .75, 1.75); f2.light_color = Color("ffb070"); f2.light_energy = 1.7; f2.omni_range = 5.5; f2.visible = not fire_out; add_child(f2)
	for b in [[Vector3(0, 6.3, -1.75), Vector3(14, 4, .3)], [Vector3(0, 8.2, 0), Vector3(14, .2, 9)]]:
		var bx := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = b[1]; bx.mesh = bm; bx.position = b[0]; bx.material_override = mk("wood2"); add_child(bx)
	# 轮廓光：左后方淡蓝，右后方勾熊的背
	rim(Vector3(-4.6, 3.6, -1.2), Vector3(-2.7, .8, .7), Color("6f95ff"), 16 if not fire_out else 34); rim(Vector3(4.3, 3.3, -.9), Vector3(2.5, 1.5, 0), Color("86a8ff"), 14)
	rim(Vector3(-.4, 3.2, 5.2), Vector3(.4, .6, .5), Color("6d86d8"), 6.5 if not fire_out else 15)
	cam = Camera3D.new(); add_child(cam); cam.fov = 26; cam.position = Vector3(-.15, 2.05, 9.4); cam.look_at(Vector3(-.12, 1.42, 0)); var at := CameraAttributesPractical.new(); at.dof_blur_far_enabled = true; at.dof_blur_far_distance = 10.6; at.dof_blur_far_transition = 3.0; at.dof_blur_near_enabled = true; at.dof_blur_near_distance = 7.6; at.dof_blur_near_transition = 1.2; at.dof_blur_amount = .07; cam.attributes = at
	shot()
func rim(p, t, c, e):
	var l := SpotLight3D.new(); l.position = p; add_child(l); l.look_at(t); l.light_color = c; l.light_energy = e; l.spot_range = 9; l.spot_angle = 34; l.shadow_enabled = true; l.light_volumetric_fog_energy = .15; l.light_specular = .4
func mk(n: String) -> Material:
	n = n.split(".")[0]
	if cache.has(n): return cache[n]
	var m: Material
	if n == "water":
		var w := StandardMaterial3D.new(); w.albedo_color = Color(.55, .82, 1, .42); w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; w.roughness = .04; w.metallic_specular = .9; w.rim_enabled = true; w.rim = 1.0; w.rim_tint = .1; w.emission_enabled = true; w.emission = Color("3f86c8"); w.emission_energy_multiplier = .35; w.refraction_enabled = true; w.refraction_scale = .04; m = w
	else:
		var k := n; var fz := n.ends_with("_fz"); if fz and not M.has(n): k = n.trim_suffix("_fz")
		var g := {"fl_red": ["f02c06", .55], "fl_org": ["ff6208", .8], "fl_yel": ["ffa822", 1.1], "ember": ["ff3a08", 1.4]}
		var d: Array = M.get(k, ["888888", "777777", 20, Vector3.ONE, .3, .5, .9, 0, 0]); var sm := ShaderMaterial.new(); sm.shader = shader
		if g.has(n): d = [g[n][0], g[n][0], 20, Vector3.ONE, .1, .2, 1, 0, 0]; sm.set_shader_parameter("glow", g[n][1] if not fire_out else .0); if fire_out: d[0] = "1a1412"; d[1] = "0e0a09"
		if n.begins_with("fl_") and fire_out: d = ["15100f", "0a0808", 20, Vector3.ONE, .3, .5, 1, 0, 0]
		if n == "bear_eye": sm.set_shader_parameter("glow", .55 if not fire_out else 1.5)
		if n == "eye_glint": sm.set_shader_parameter("glow", .8)
		if n.begins_with("mei_"): sm.set_shader_parameter("soot", .30 if n != "mei_skin" and n != "mei_skin_fz" else .24)
		for i in 9: sm.set_shader_parameter(["col", "col2", "scale", "stretch", "bump", "mixamt", "rough", "metal", "sheen"][i], Color(d[i]) if i < 2 else d[i])
		if n.begins_with("adobe"): sm.set_shader_parameter("lime", 1.0)
		if fz: sm.set_shader_parameter("bump", 0.0); sm.set_shader_parameter("back", .25)
		m = sm
	cache[n] = m; return m
func paint(n: Node):
	if n is MeshInstance3D:
		for i in n.mesh.get_surface_count():
			var o: Material = n.mesh.surface_get_material(i); n.set_surface_override_material(i, mk(o.resource_name if o else "x"))
			if o and (o.resource_name.begins_with("water") or o.resource_name.begins_with("fl_") or o.resource_name.begins_with("ember")): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if o and fire_out and (o.resource_name.begins_with("fl_") or o.resource_name == "water"): n.visible = false
	for c in n.get_children(): paint(c)
func shot():
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.save_png("res://../out_%s.png" % ("night" if fire_out else "fire")); print("shot ", im.get_size()); get_tree().quit()
