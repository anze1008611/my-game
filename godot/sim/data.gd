extends RefCounted
## 读取台词、关卡、手感、键位。程序旁边的 data 文件夹优先；改坏了就用内置的，并说清楚哪个文件错了。
const NAMES := ["tuning", "level", "story", "controls"]

static func load_all(outside := "") -> Dictionary:
	var out := { "problems": [] as Array[String] }
	for n: String in NAMES:
		var base: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % n))
		var path := outside.path_join(n + ".json")
		if outside != "" and FileAccess.file_exists(path):
			var text := FileAccess.get_file_as_string(path); var j := JSON.new()
			if text != "" and text.unicode_at(0) == 0xFEFF: text = text.substr(1)   # 记事本加的文件头。别写成字符串比较：导出后那个字符会变成空的
			if j.parse(text) != OK:
				out.problems.append("data/%s.json 第 %d 行附近格式不对，先用内置的。常见原因：少了逗号、多了逗号，或引号、括号没有成对。" % [n, j.get_error_line() + 1])
			else:
				var bad: Array[String] = []
				base = merge(base, j.data, "", bad)
				if bad.size() > 0: out.problems.append("data/%s.json 里“%s”%s，这一项先用内置的。" % [n, bad[0], "等 %d 处填得不对" % bad.size() if bad.size() > 1 else "填得不对"])
		out[n] = base
	return out

## 按内置数据的样子核对：缺的补上，类型不对的退回内置值
static func merge(base: Variant, mine: Variant, at: String, bad: Array[String]) -> Variant:
	if base is Dictionary:
		if not mine is Dictionary: bad.append(at); return base
		var d := {}
		for k: String in base: d[k] = merge(base[k], mine[k], (at + "." if at != "" else "") + k, bad) if mine.has(k) else base[k]
		return d
	if base is Array:
		if not mine is Array or mine.size() < base.size(): bad.append(at); return base
		var a := []
		for i in base.size(): a.append(merge(base[i], mine[i], "%s[%d]" % [at, i + 1], bad))
		return a
	if typeof(base) != typeof(mine): bad.append(at); return base
	if base is float and (not is_finite(mine) or (base > 0.0 and mine < 0.0) or (mine == 0.0 and base > 0.0)): bad.append(at); return base
	return mine
