extends RefCounted
## 说话：排队、字幕停留多久、布偶嗓音。剧情什么时候说哪句也在这里。
const RATE := { "xiu": .125, "mei": .108, "gran": .175, "bear": .165 }
const URGENT := ["chase", "caught", "hit1", "hit2", "hit3", "ropeDone", "launch", "ladleDrop", "rescued", "rescued2", "washed", "fireOut", "barrelWalks"]
const SMALL := ["meow", "suspicious", "fireBack", "listen", "blocked", "lowLaunch", "lightLaunch", "search", "lost"]   # 正说着话就不插嘴
var story: Dictionary; var sound; var stage; var line := {}; var left := 0.0; var age := 0.0; var queue: Array[Dictionary] = []; var said := {}; var beep := 0.0; var beeps := 0; var n := 0; var hum := 4.0; var idle := 0.0; var alone := 0.0
const Text := preload("res://ui/text.gd")

func clear() -> void: queue.clear(); line = {}; left = 0.0
func busy() -> bool: return not line.is_empty() or queue.size() > 0
func say(key: String, wait := 0.0) -> void:
	if not story.lines.has(key): push_warning("没有这句：" + key); return
	if key in SMALL and (busy() or said.get(key, -99.0) > age - 7.0): return
	if key in URGENT: queue.clear(); if not line.is_empty(): left = 0.0; line = {}
	queue.append({ "key": key, "wait": wait })
func once(key: String, wait := 0.0) -> bool:
	if said.has(key): return false
	said[key] = age; say(key, wait); return true
func syllables(t: String) -> int: return t.length() if Text.lang == "zh" else int(t.length() * .42)

func step(dt: float) -> void:
	age += dt
	if not line.is_empty():
		left -= dt; beep -= dt
		if beeps > 0 and beep <= 0.0:
			var w: String = line.who; beep = RATE[w] * (1.0 + .12 * sin(n * 1.9)); beeps -= 1; n += 1; sound.play("voice_%s%d" % [w, (n * 5 + int(line.text.unicode_at(n % line.text.length()))) % 8], stage.sim.dolls[["xiu", "mei"].find(w)].x if w in ["xiu", "mei"] else stage.sim.bear.x if w == "bear" and stage.sim.bear else INF, -9.0 if w != "bear" else -7.0, 1.0 + .05 * sin(n * 2.3), "Voice" if w == "gran" else "")
			if stage.talk.has(w): stage.talk[w] = .22
		if left <= 0.0: line = {}
	if line.is_empty() and queue.size() > 0:
		queue[0].wait -= dt
		if queue[0].wait <= 0.0:
			var k: String = queue.pop_front().key; var l: Dictionary = story.lines[k] if story.lines.has(k) else {}; if l.is_empty(): l = story.choice[k.substr(7)].duplicate(); l.who = "gran"
			var s: String = Text.pick(l); said[k] = age; line = { "key": k, "who": l.who, "text": s }; var c := syllables(s); left = 1.15 + c * .155; beeps = mini(c, 16) if k != "meow" else 0; beep = 0.0

## 看着规则里的状态，到时候就开口
func watch(sim, dt: float) -> void:
	if sim.phase != "play": return
	var xiu = sim.dolls[0]; var mei = sim.dolls[1]; idle += dt
	match sim.beat:
		1:
			if absf(mei.x - sim.L.pots[0]) < 1.6 or absf(xiu.x - sim.L.pots[0]) < 1.4: once("sootFirst", .4)
			if mei.sooted and said.has("sootFirst"): once("sootOn", .5)
			if sim.fire_on and sim.bear and sim.bear.task == "post" and sim.mood() == "calm" and not busy(): hum -= dt; if hum <= 0.0: hum = 16.0; say("hum")
		3:
			if mei.target == "door" and xiu.target != "door": alone += dt; if alone > .7: once("door1")
			if mei.target == "door" and xiu.target == "door": once("door2")
func on_beat(i: int, fresh: bool) -> void:
	idle = 0.0; alone = 0.0
	if not fresh: return
	match i:
		0: once("quarrel1", .8); once("quarrel2", .25); once("quarrel3", .3)
		1: once("ladleGot2", .2); hum = 3.0
		2: once("together", .3); once("together2", .2)
		3: once("truth", .4); once("truth2", .3)
