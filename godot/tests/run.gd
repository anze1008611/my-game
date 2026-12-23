extends SceneTree
## 规则测试：godot --headless --path godot -s tests/run.gd [-- 名字 [种子数]]
const Sim := preload("res://sim/sim.gd")
const Data := preload("res://sim/data.gd")
const Mover := preload("res://sim/mover.gd")
const Bot := preload("res://tests/bot.gd")
var data := {}; var bad := 0; var ran := 0; var seeds := 0; var zones := [0, 1, 2, 3]

func ok(name: String, cond: bool, note := "") -> void:
	ran += 1
	if not cond: bad += 1
	if not cond or note != "": print("%s  %s%s" % ["通过" if cond else "失败", name, "（%s）" % note if note != "" else ""])

const ORDER := ["left", "right", "up", "down", "act", "ability"]
func _init() -> void:
	data = Data.load_all(); var args := OS.get_cmdline_user_args(); var only := args[0] if args.size() else ""; seeds = int(args[1]) if args.size() > 1 else 0
	if args.size() > 2: zones = [int(args[2])]
	for t: String in ["data", "tilt", "rules", "coop", "slow", "tab", "solo", "stuck"]:
		if only == "" or only == t: call("t_" + t)
	print("共 %d 项，失败 %d 项" % [ran, bad]); quit(1 if bad else 0)

func key(names: String) -> Dictionary:
	var i := Mover.no_input()
	for k in names.split(" ", false): i[k] = true
	return i
func hold(s, a: String, b: String, sec: float) -> void: for k in int(sec * 60): s.step([key(a), key(b)])
func put(s, who: int, x: float, y := 0.0) -> void: s.dolls[who].x = x; s.dolls[who].y = y; s.dolls[who].vx = 0.0; s.dolls[who].vy = 0.0

func t_data() -> void:
	var dir := "user://t_data"; DirAccess.make_dir_recursive_absolute(dir)
	var w := func(n: String, text: String): var f := FileAccess.open(dir + "/" + n, FileAccess.WRITE); f.store_string(text); f.close()
	w.call("tuning.json", "{\n \"meowCooldownSeconds\": 2\n \"hitsToWin\": 1 }"); var d := Data.load_all(dir)
	ok("少一个逗号：照常用内置数值，并说出文件名", d.tuning.hitsToWin == 3.0 and d.problems.size() == 1 and "tuning.json" in d.problems[0], d.problems[0] if d.problems.size() else "没有提示")
	w.call("tuning.json", "{ \"hitsToWin\": \"三\", \"meowCooldownSeconds\": 2 }"); d = Data.load_all(dir)
	ok("数字写成文字：这一项用内置的，别的改动保留", d.tuning.hitsToWin == 3.0 and d.tuning.meowCooldownSeconds == 2.0 and d.problems.size() == 1)
	w.call("tuning.json", "{ \"players\": { \"gravity\": 0 } }"); d = Data.load_all(dir)
	ok("重力填 0：退回内置值", d.tuning.players.gravity > 1.0 and d.tuning.players.has("xiu"))
	w.call("tuning.json", char(0xFEFF) + "{ \"meowCooldownSeconds\": 2 }"); d = Data.load_all(dir)
	ok("记事本存的文件（带文件头）：照样能读", d.problems.is_empty() and d.tuning.meowCooldownSeconds == 2.0)
	for n in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir + "/" + n)
	ok("每句台词都有中英文和说话人", d.story.lines.values().all(func(l): return l.zh != "" and l.en != "" and d.story.names.has(l.who)))

func launch_top(from_crate: bool) -> float:
	var s := Sim.new(data); s.crate.x = 2.42; put(s, 1, 5.0); put(s, 0, 2.5 if from_crate else 2.0, 0.75 if from_crate else 0.0)
	if not from_crate: s.crate.x = 0.0
	hold(s, "", "", 0.5); var top := 0.0
	for k in 150: s.step([key("right up" if k < 50 and s.dolls[0].x < 3.0 else ""), key("")]); top = maxf(top, s.dolls[1].y)
	return top
func t_tilt() -> void:
	var low := launch_top(false); var high := launch_top(true)
	ok("从地上跳，弹不上搁板", low < 2.6 and low > 1.0, "%.2f 米" % low); ok("从箱子上跳，弹得上搁板", high >= 2.9, "%.2f 米" % high)
	var s := Sim.new(data); put(s, 0, 5.0); put(s, 1, 2.6, 2.0); hold(s, "", "right", 0.3); var top := 0.0
	for k in 120: s.step([key(""), key("")]); top = maxf(top, s.dolls[0].y)
	ok("细妹弹不动阿秀", top < 1.7, "%.2f 米" % top)
	s = Sim.new(data); put(s, 1, 0.0); s.dolls[1].x = 0.3; top = 0.0
	for k in 600: s.step([key(""), key("up" if k % 60 < 40 else "")]); top = maxf(top, s.dolls[1].y)
	ok("细妹自己跳不上搁板", top < 1.9)
	s = Sim.new(data); hold(s, "right", "", 6.0); ok("箱子推到踏碓边就停", absf(s.crate.x - 2.42) < 0.01 and s.dolls[0].x < 2.1)

func t_rules() -> void:
	var s := Sim.new(data, 1); s.dolls[0].water = true; put(s, 0, 9.2); s.dolls[0].facing = 1
	for k in 200:
		s.step([key("ability") if k < 200 and s.dolls[0].charge < 0.31 and s.dolls[0].water else key(""), key("")])
	ok("越过竹篱能泼灭灶火", not s.fire_on)
	s = Sim.new(data, 1); put(s, 1, 9.55); hold(s, "", "ability", 0.1); ok("锅边能抹灰", s.dolls[1].sooted); s.splash(9.6, 0.3, false); ok("水会洗掉灰，人会湿", not s.dolls[1].sooted and s.dolls[1].wet > 0.9)
	s = Sim.new(data, 1); hold(s, "right", "", 4.0); ok("阿秀钻不过竹篱", s.dolls[0].x < 10.3)
	s = Sim.new(data, 1); put(s, 1, 10.0); hold(s, "", "down right", 1.5); ok("细妹蹲着能钻过去", s.dolls[1].x > 10.6)
	s = Sim.new(data, 1); put(s, 1, 12.0); hold(s, "", "", 6.0); ok("站在灶火光里会被抓，马上从检查点重来", s.stats[1].catches == 1 and s.stats[1].restarts == 1 and s.phase == "play")
	s = Sim.new(data, 1); put(s, 1, 14.0); s.dolls[1].sooted = true; s.splash(12.4, 0.2, false); hold(s, "", "down", 6.0); ok("抹了灰蹲在黑影里，熊从身边走过也看不见", s.stats[1].catches == 0 and s.bear.x < 13.5)
	s = Sim.new(data, 2); s.bear.task = "listen"; s.bear.left = 9.0; s.bear.to = 20.0
	for k in 3: s.bear.task = "listen"; s.splash(s.bear.x, 1.5, true)
	ok("泼中三次，熊躲进谷桶", s.beat == 3 and s.bear.task == "flee"); hold(s, "", "", 4.0); ok("熊躲好以后不再出来", s.bear.task == "gone")
	put(s, 0, 21.0); put(s, 1, 21.5); hold(s, "act", "", 3.0); ok("一个人抬不动门杠", s.phase == "play"); hold(s, "act", "act", 1.5); ok("两个人一起就抬起来", s.phase == "won")
	s = Sim.new(data, 2); s.dolls[1].bundled = true; s.dolls[1].bundle_left = 6.0; put(s, 1, 14.5); put(s, 0, 12.0); s.bear.task = "gloat"; s.bear.left = 5.0; put(s, 0, 14.1, 0.92); hold(s, "act", "", 1.2); ok("同伴按住互动能解开", not s.dolls[1].bundled)
	s = Sim.new(data); put(s, 1, -1.8); hold(s, "", "act", 0.1); ok("碗琴会响", s.drain().any(func(e): return e.get("bowl", -1) == 2))
	var a := Sim.new(data); var b := Sim.new(data)
	for k in 1200: var i := [key("right up" if k % 90 < 50 else "act"), key("right" if k % 70 < 40 else "up ability")]; a.step(i); b.step(i)
	ok("同样的按键，结果完全一样", a.dolls[0].x == b.dolls[0].x and a.dolls[1].x == b.dolls[1].x and a.bear.x == b.bear.x)

func play(s, z: int, sec: float, every := 1, late := 0, mute := -1) -> bool:
	var bot := Bot.new(); var seen := []; var keys := [key(""), key("")]
	for k in int(sec * 60):
		if s.beat > z or s.phase == "won": return true
		if k % every == 0: seen.append(bot.next(s))
		if seen.size() > late: keys = seen[seen.size() - 1 - late]
		var i := keys.duplicate(); if mute >= 0: i[mute] = key("")
		s.step(i)
	return s.beat > z or s.phase == "won"

func t_coop() -> void:
	for z in 4:
		var s := Sim.new(data, z); var done := play(s, z, 100.0); var st: Dictionary = s.stats[z]
		ok("第 %d 拍两人能过" % (z + 1), done and maxf(st.idle[0], st.idle[1]) <= 8.0, "%.1f 秒，被兜 %d，重来 %d，最长空等 阿秀 %.1f 细妹 %.1f" % [st.seconds, st.catches, st.restarts, st.idle[0], st.idle[1]])
	var s := Sim.new(data); var bot := Bot.new()
	for k in 60 * 300: if s.phase != "won": s.step(bot.next(s))
	var n: int = s.stats.reduce(func(a, q): return a + q.catches, 0)
	ok("从头到尾一口气通关，没被兜", s.phase == "won" and n == 0, "%.0f 秒，被兜 %d" % [s.time, n])
	s = Sim.new(data, 1); s.dolls[0].water = true; hold(s, "ability", "", 0.4); s.step([key("down"), key("")]); hold(s, "", "", 0.3)
	ok("瞄准时按下，水不会泼出去", s.dolls[0].water and s.drops.is_empty())
func t_slow() -> void:
	for q: Array in [[3, 1], [6, 1], [8, 1]]:
		for z in 4: var s := Sim.new(data, z); ok("反应慢 %.2f 秒也能过第 %d 拍" % [q[0] * (q[1] + 1) / 60.0, z + 1], play(s, z, 120.0, q[0], q[1]), "停在 X%.1f M%.1f 重来%d" % [s.dolls[0].x, s.dolls[1].x, s.stats[z].restarts])

class Masher:
	var r := RandomNumberGenerator.new(); var left := {}; var on := {}; var lean := 0.5
	func _init(sd: int) -> void: r.seed = sd; lean = 0.75 if r.randf() < 0.75 else 0.3
	func next() -> Dictionary:
		for k: String in ["left", "right", "up", "down", "act", "ability"]:
			left[k] = left.get(k, 0) - 1
			if left[k] <= 0: left[k] = 5 + r.randi() % 80; on[k] = r.randf() < (lean if k == "right" else 1.0 - lean if k == "left" else 0.35 if k == "down" else 0.5)
		return on.duplicate()

## 一个人用 Tab 换着玩：每次只动一个，没动的那个保持蹲着、按住。四段都要能过
func t_tab() -> void:
	for beat in 4:
		var s := Sim.new(data, beat); var bot := Bot.new(); var on := 0; var kept := {}; var since := 0.0; var t := 0
		while t < 60 * 240 and s.phase != "won" and s.beat == beat:
			t += 1; since += 1.0 / 60.0; var want: Array = bot.next(s); var mine: Dictionary = want[on]; var his: Dictionary = want[1 - on]
			var idle: bool = not mine.values().any(func(v): return v) or (since > .8 and absf(s.dolls[on].vx) < .05 and not mine.get("ability", false)); var need: bool = ORDER.any(func(k): return his.get(k, false) != kept.get(k, false))
			var fly: bool = on == 0 and s.dolls[1].launched and not s.dolls[1].grounded   # 细妹弹起来了，马上换成她
			if (since > .35 and need and (idle or since > 2.5)) or fly:
				var hold := {}; for k: String in ["down", "act", "ability"]: hold[k] = mine.get(k, false)
				kept = hold; on = 1 - on; since = 0.0; mine = want[on]
			var other := {}; for k: String in ORDER: other[k] = kept.get(k, false)
			s.step([mine, other] if on == 0 else [other, mine])
		ok("一个人用 Tab，第 %d 段能过" % (beat + 1), s.phase == "won" or s.beat > beat, "%.0f 秒，被兜 %d" % [t / 60.0, s.stats[beat].catches])

func t_solo() -> void:
	for who in 2:
		for z in zones:
			var passed := -1
			for sd in range(1, (seeds if seeds else 20) + 1):
				var s := Sim.new(data, z); var m := Masher.new(sd * 97 + z)
				for k in 60 * 45:
					var i := [key(""), key("")]; i[who] = m.next(); s.step(i)
				if s.beat > z or s.phase == "won": passed = sd; break
			ok("只有%s，第 %d 拍乱按过不去" % [["阿秀", "细妹"][who], z + 1], passed < 0, "种子 %d 过了" % passed if passed >= 0 else "")
			var g := Sim.new(data, z); ok("只有%s，第 %d 拍照攻略打也过不去" % [["阿秀", "细妹"][who], z + 1], not play(g, z, 60.0, 1, 0, 1 - who))
func t_stuck() -> void:
	for z in zones:
		var slow := []
		for sd in range(1, (seeds if seeds else 40) + 1):
			var s := Sim.new(data, z); var a := Masher.new(sd * 31 + z); var b := Masher.new(sd * 57 + 5)
			for k in 60 * 25: if s.beat == z: s.step([a.next(), b.next()])
			if s.beat > z or s.phase == "won": continue
			var at := "X%.2f,%.2f M%.2f,%.2f 箱%.2f 桶%.2f" % [s.dolls[0].x, s.dolls[0].y, s.dolls[1].x, s.dolls[1].y, s.crate.x, s.barrel.x]
			if not play(s, z, 120.0): slow.append("种子%d 从 %s 停在 X%.2f,%.2f M%.2f,%.2f 熊%s%.1f" % [sd, at, s.dolls[0].x, s.dolls[0].y, s.dolls[1].x, s.dolls[1].y, s.bear.task if s.bear else "-", s.bear.x if s.bear else 0.0])
		ok("第 %d 拍乱玩之后，合作仍能通关" % (z + 1), slow.is_empty(), "\n   ".join(slow.slice(0, 4)))
