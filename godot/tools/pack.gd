extends SceneTree
## 把 tools/art 生成的 .bin 转成 Godot 能直接载入的资源。用法见 tools/build.sh
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var name := a.get_file().get_basename()
		if a.ends_with(".raw"): noise(a); continue
		var f := FileAccess.open(a, FileAccess.READ); var n := f.get_32(); var h: Dictionary = JSON.parse_string(f.get_buffer(n).get_string_from_utf8()); var base := 4 + n
		var p: Resource = load("res://view/pack.gd").new(); p.bones = h.bones; p.face = h.get("face", {}); p.marks = h.get("marks", {})
		for r: String in h.rigs: for b: String in h.rigs[r]: var v: Array = h.rigs[r][b]; h.rigs[r][b] = Vector3(v[0], v[1], v[2])
		p.rigs = h.rigs; var tri := 0
		for m: String in h.meshes:
			var im := ImporterMesh.new()
			for s: Dictionary in h.meshes[m]:
				var get_buf := func(k: String) -> PackedByteArray: f.seek(base + int(s[k][0])); return f.get_buffer(int(s[k][1]))
				var A := []; A.resize(Mesh.ARRAY_MAX)
				var v: PackedVector3Array = get_buf.call("v").to_vector3_array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); uv.resize(v.size()); uv2.resize(v.size())
				for i in v.size(): uv[i] = Vector2(v[i].x, v[i].y); uv2[i] = Vector2(v[i].z, 0)
				var cb: PackedByteArray = get_buf.call("c"); var col := PackedColorArray(); col.resize(v.size())
				for i in v.size(): col[i] = Color8(cb[i * 4], cb[i * 4 + 1], cb[i * 4 + 2], 255)
				A[Mesh.ARRAY_VERTEX] = v; A[Mesh.ARRAY_NORMAL] = get_buf.call("n").to_vector3_array(); A[Mesh.ARRAY_COLOR] = col; A[Mesh.ARRAY_TEX_UV] = uv; A[Mesh.ARRAY_TEX_UV2] = uv2; A[Mesh.ARRAY_INDEX] = get_buf.call("t").to_int32_array()
				if s.has("b"): A[Mesh.ARRAY_BONES] = get_buf.call("b").to_int32_array(); A[Mesh.ARRAY_WEIGHTS] = get_buf.call("w").to_float32_array()
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, null, s.mat); tri += A[Mesh.ARRAY_INDEX].size() / 3
			if not m.contains("_fz"): im.generate_lods(60.0, 25.0, [])   # 远处自动换简模，省显卡
			p.meshes[m] = im.get_mesh()
		var out := "res://assets/%s.res" % name; var e := ResourceSaver.save(p, out, ResourceSaver.FLAG_COMPRESS)
		print(name, " ", "ok" if e == OK else "错误 %d" % e, " 三角形 ", tri, " 文件 %.1f MB" % (FileAccess.open(out, FileAccess.READ).get_length() / 1e6))
	quit()

func noise(path: String) -> void:
	var b := FileAccess.get_file_as_bytes(path); var N := 64; var img: Array[Image] = []; var level := []
	for z in N: level.append(Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, b.slice(z * N * N * 4, (z + 1) * N * N * 4)))
	img.append_array(level); var n := N
	while n > 1: # 自己做缩小的层
		n /= 2; var next := []
		for z in n:
			var a: Image = level[z * 2].duplicate(); var c: Image = level[z * 2 + 1].duplicate(); var o := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
			for y in n: for x in n:
				var s := Color(0, 0, 0, 0)
				for q: Image in [a, c]: for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]: s += q.get_pixel(x * 2 + d.x, y * 2 + d.y)
				o.set_pixel(x, y, s / 8.0)
			next.append(o)
		img.append_array(next); level = next
	var p: Resource = load("res://view/pack.gd").new(); p.marks = { "images": img }; print("noise ", ResourceSaver.save(p, "res://assets/noise.res", ResourceSaver.FLAG_COMPRESS))
