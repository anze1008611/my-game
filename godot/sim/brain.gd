extends RefCounted
## 熊的脑子：看、听、闻、追、兜。状态：平静 → 起疑 → 搜查 → 追赶。
const Mover := preload("res://sim/mover.gd")
const STEP := 1.0 / 60.0

var x := 0.0; var px := 0.0; var facing := -1
var task := "post"        # post go listen relight chase retreat gloat wipe basket flee gone
var why := ""; var to := 0.0; var left := 0.0
var chase_who := 0; var unseen := 0.0; var last_x := 0.0; var stuck := 0.0
var suspicion := 0.0; var patrol_to := 0; var deaf := 0.0
var clue_x := 0.0; var clue_who := 0; var speed := 0.0
var spec := {}; var t := {}

func _init(s: Dictionary, tuning: Dictionary) -> void: spec = s; t = tuning; x = s.post; px = x; facing = int(s.facing); clue_x = x

func mood() -> String: return "chase" if task == "chase" else "search" if suspicion >= t.searchAt else "suspicious" if suspicion >= t.suspiciousAt else "calm"
func blind() -> bool: return task in ["retreat", "gloat", "wipe", "basket", "flee", "gone"]
func sleeve_down() -> bool: return task == "listen"

## 看得有多清楚：每秒涨多少警觉，0 是看不见。m: {x, y, h, hidden, lit, ignore}
func notice(m: Dictionary, solids: Array[Rect2], covers: Array) -> float:
	if m.ignore or blind(): return 0.0
	var dx: float = m.x - x; var dist := absf(dx)
	if signf(dx) != facing or m.hidden: return 0.0
	if not m.lit and dist > t.sightDark: return 0.0
	for c: Dictionary in covers:
		if (c.x - x) * facing > 0 and (m.x - c.x) * facing > 0 and absf(m.x - c.x) < c.reach and m.h < c.h and m.y < 0.01: return 0.0
	var eye := Vector2(x + facing * 0.27, t.height - 0.2); var open := false
	for py: float in [m.y + m.h - 0.08, m.y + m.h * 0.5]:
		var clear := true
		for s in solids:
			if Mover.hits(eye, Vector2(m.x, py), s): clear = false; break
		if clear: open = true; break
	if not open: return 0.0
	var base: float = (t.seeLit if m.lit else t.seeDark) * (1.0 - 0.5 * minf(1.0, dist / 8.2))
	if task == "listen": return base * t.listenFactor
	return base * t.closeFactor if dist < t.closeReach else base

func can_see_x(at: float) -> bool: return not blind() and signf(at - x) == facing and absf(at - x) < t.sightDark
func walk(goal: float, v: float, face := true) -> bool:
	var d := goal - x; var s := v * STEP
	if absf(d) <= s: x = goal; return true
	if face: facing = int(signf(d))
	x += signf(d) * s; return false

## w: {targets, solids, covers, soot_mover, plain_mover, fire_out, fire_spot, fire_left, time}；返回这一步发生的事
func step(w: Dictionary) -> Array:
	var ev := []; px = x
	if task == "gone": return ev
	var best := 0.0; var seen := {}
	for m: Dictionary in w.targets:
		var r := notice(m, w.solids, w.covers)
		if r > best: best = r; seen = m
	deaf = maxf(0.0, deaf - STEP)
	var before := suspicion; var calm := true
	if best > 0.0: suspicion += best * STEP; clue_x = seen.x; clue_who = seen.who; calm = false
	elif task != "chase":
		for k: String in ["plain_mover", "soot_mover"]:
			if w[k] == null or not can_see_x(w[k]): continue
			calm = false; clue_x = w[k]; clue_who = 0
			if absf(clue_x - x) < t.closeReach: suspicion = 100.0
			else: suspicion = minf(100.0 if k == "plain_mover" else 99.0, suspicion + (t.seePlainObject if k == "plain_mover" else t.seeMovingObject) * STEP)
			if suspicion >= t.searchAt and before < t.searchAt: ev.append({ "say": "barrelWalks" })
			break
		if calm: suspicion = maxf(0.0, suspicion - t.calmDown * STEP)
	suspicion = clampf(suspicion, 0.0, 100.0)
	if suspicion >= 100.0 and task != "chase" and not blind():
		task = "chase"; chase_who = clue_who; unseen = 0.0; last_x = clue_x; stuck = 0.0; ev.append({ "say": "chase" })
	elif not spec.get("stayPut", false) and suspicion >= t.searchAt and before < t.searchAt and task in ["post", "go"]:
		task = "go"; to = clampf(clue_x, spec.bounds[0], spec.bounds[1]); left = t.sniffSeconds; why = "seen"; ev.append({ "say": "search" })
	elif suspicion >= t.suspiciousAt and before < t.suspiciousAt: ev.append({ "say": "suspicious" })
	if w.fire_out and task in ["post", "go", "listen"]: task = "relight"; ev.append({ "say": "fireOut" })
	match task:
		"post":
			if suspicion < t.suspiciousAt:
				if spec.has("patrol"):
					if walk(spec.patrol[patrol_to], t.walkSpeed * 0.7): patrol_to = 1 - patrol_to
				elif walk(spec.post, t.walkSpeed): facing = int(spec.facing)
		"go":
			if walk(to, t.walkSpeed):
				if why == "peek": facing = -1
				elif why in ["meow", "seen"]:
					for m: Dictionary in w.targets:
						if not m.ignore and absf(m.x - x) < t.sniffRadius: suspicion = minf(100.0, suspicion + (t.sniffRate + t.calmDown) * STEP); clue_x = m.x; clue_who = m.who
				left -= STEP
				if left <= 0.0: task = "post"
		"listen":
			if absf(to - x) > 0.04: facing = int(signf(to - x))
			left -= STEP
			if left <= 0.0:
				deaf = t.ignoreMeowSeconds
				if spec.get("stayPut", false): task = "post"
				else: task = "go"; to = clampf(to, spec.bounds[0], spec.bounds[1]); left = t.sniffSeconds; why = "meow"
		"relight":
			if walk(w.fire_spot, t.relightWalkSpeed):
				facing = -1
				if w.fire_left <= 0.0: ev.append({ "relit": true }); ev.append({ "say": "fireBack" }); task = "post"
		"chase":
			var m: Dictionary = w.targets[chase_who]
			if m.ignore: task = "post"; suspicion = 0.0
			else:
				if notice(m, w.solids, w.covers) > 0.0: unseen = 0.0; last_x = m.x
				else: unseen += STEP
				var goal := clampf(last_x, spec.chase[0], spec.chase[1])
				if walk(goal, t.chaseSpeed) and goal != last_x: stuck += STEP
				else: stuck = 0.0
				if absf(m.x - x) < t.catchReach and m.y < 1.3:
					ev.append({ "caught": m.who }); ev.append({ "say": "caught" }); suspicion = 0.0; facing = -facing; task = "gloat"; left = t.gloatSeconds
				elif stuck > t.standoffSeconds: suspicion = 0.0; task = "retreat"; ev.append({ "say": "giveUp" })
				elif unseen > t.loseSeconds: suspicion = t.suspiciousAt; task = "post"; ev.append({ "say": "lost" })
		"retreat": if walk(spec.post, t.walkSpeed * 1.5): facing = int(spec.facing); task = "post"
		"gloat":
			walk(clampf(x + facing * 2.7, spec.bounds[0], spec.bounds[1]), t.walkSpeed); left -= STEP
			if left <= 0.0: task = "post"
		"wipe":
			left -= STEP
			if left <= 0.0: task = "go"; to = spec.bounds[0]; left = t.peekSeconds; why = "peek"
		"basket": left -= STEP; walk(clampf(18.2 + sin(w.time * 2.3) * 0.9, x - 1.0, x + 1.0), t.walkSpeed * 1.25)
		"flee": if walk(to, t.chaseSpeed * 0.8): task = "gone"; ev.append({ "hid": true })
	speed = (x - px) / STEP
	return ev

## 听见响动：猫叫会抬头听，泼水声会走过去看
func hear(at: float, kind: String, noise: float) -> String:
	if blind() or task in ["chase", "relight", "listen"]: return ""
	var goal := clampf(at, spec.bounds[0], spec.bounds[1])
	if kind == "meow":
		if deaf > 0.0: return ""
		if task == "post": task = "listen"; to = at; left = t.listenSeconds; return "listen"
		if task == "go" and why != "peek": to = goal; left = t.sniffSeconds; why = "meow"; return "go"
		return ""
	if spec.get("stayPut", false) or (task == "go" and why == "peek"): return ""
	task = "go"; to = goal; left = noise; why = "noise"; return "go"
