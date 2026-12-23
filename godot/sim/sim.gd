extends RefCounted
## 灶下的全部规则。不碰画面、不用随机数、不看时钟：同样的按键永远得到同样的结果。
const Mover := preload("res://sim/mover.gd")
const Brain := preload("res://sim/brain.gd")
const STEP := 1.0 / 60.0
const HAND := 1.03

var L := {}; var T := {}
var dolls: Array[Mover.Doll] = []
var bear: Brain = null
var beat := 0; var phase := "play"; var phase_left := 0.0; var time := 0.0
var crate := {}; var barrel := {}
var tilt := 1.0; var tilt_v := 0.0; var tilt_was := 1.0
var ladle := "shelf"; var ladle_x := 0.0; var ladle_y := 0.0; var ladle_v := 0.0      # shelf / fall / floor / held
var fire_on := true; var fire_left := 0.0
var fence_open := false; var fence_lift := 0.0; var rope_pull := 0.0
var hits := 0; var bar := 0.0; var bar_who := [false, false]
var drops: Array[Dictionary] = []
var stats: Array[Dictionary] = []
var events: Array[Dictionary] = []
var _idle := [0.0, 0.0]

func _init(data: Dictionary, start := 0) -> void:
	L = data.level; T = data.tuning
	for b: Dictionary in L.beats: stats.append({ "id": b.id, "seconds": 0.0, "catches": 0, "rescues": 0, "restarts": 0, "idle": [0.0, 0.0] })
	for i in 2: dolls.append(Mover.Doll.new())
	load_beat(start); respawn()

func body(who: int) -> Dictionary: return T.players.xiu if who == 0 else T.players.mei
func say(key: String) -> void: events.append({ "say": key })
func drain() -> Array[Dictionary]: var e := events; events = []; return e
func mood() -> String: return bear.mood() if bear else "calm"
func plank(x: float, t := INF) -> float: return L.tilt.mid - (tilt if t == INF else t) * L.tilt.swing * (x - L.tilt.x) / L.tilt.half
func on_plank(x: float) -> bool: return absf(x - L.tilt.x) <= L.tilt.half + 0.06
func is_lit(x: float) -> bool: return fire_on and x > L.fire.light[0] and x < L.fire.light[1]
func has_ladle() -> bool: return ladle == "held"

func load_beat(i: int) -> void:
	beat = i
	if i <= 1 or crate.is_empty():
		crate = { "id": "crate", "x": L.crate.x, "px": L.crate.x, "w": L.crate.w, "h": L.crate.h, "min": L.crate.min, "max": L.crate.max, "sooted": false, "moved": 0.0 }
		tilt = 1.0; tilt_v = 0.0; tilt_was = 1.0
	ladle = "shelf" if i == 0 else "held"
	fire_on = i <= 1; fire_left = 0.0; fence_open = i >= 2; fence_lift = 1.0 if i >= 2 else 0.0; rope_pull = 1.0 if i >= 2 else 0.0
	hits = 0; bar = 0.0; drops = []
	barrel = { "id": "barrel", "x": L.barrel.x, "px": L.barrel.x, "w": L.barrel.w, "h": L.barrel.h, "min": L.barrel.min, "max": L.barrel.max, "sooted": false, "moved": 0.0 }
	var b: Dictionary = L.beats[i]
	bear = Brain.new(b.bear, T.bear) if b.has("bear") else null
	_idle = [0.0, 0.0]
	events.append({ "beat": i })

func respawn() -> void:
	for who in 2:
		var p := Mover.Doll.new(); p.who = who; p.w = body(who).width; p.h = body(who).height; p.x = L.beats[beat].spawn[who]; p.px = p.x; p.prev = dolls[who].prev if dolls[who].prev.size() else Mover.no_input(); dolls[who] = p

func restart() -> void:
	stats[beat].restarts += 1; load_beat(beat); respawn(); phase = "play"; events.append({ "phase": "play" })

func push_rect(o: Dictionary) -> Rect2: return Rect2(o.x - o.w / 2, 0, o.w, o.h)
func solids(skip := "") -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(L.left - 2, -1, 2, 12), Rect2(L.right, -1, 2, 12)]
	if not fence_open: out.append(Rect2(L.fence.x, L.fence.gap, L.fence.w, L.fence.top - L.fence.gap))
	if skip != "crate": out.append(push_rect(crate))
	if skip != "barrel": out.append(push_rect(barrel))
	return out

func step(inputs: Array) -> void:
	time += STEP
	if phase != "play":
		for p in dolls: p.px = p.x; p.py = p.y; p.prev = inputs[p.who].duplicate()
		if phase == "failed":
			phase_left -= STEP
			if phase_left <= 0.0: restart()
		return
	var st := stats[beat]; st.seconds += STEP
	for o: Dictionary in [crate, barrel]: o.px = o.x; o.moved = 0.0
	bar_who = [false, false]
	step_tilt()
	for p in dolls:
		var busy: bool = inputs[p.who].values().has(true)
		act(p, Mover.no_input() if p.bundled else inputs[p.who])
		_idle[p.who] = 0.0 if busy or p.bundled else _idle[p.who] + STEP
		st.idle[p.who] = maxf(st.idle[p.who], _idle[p.who])
		p.grace = maxf(0.0, p.grace - STEP); p.meow_wait = maxf(0.0, p.meow_wait - STEP); p.wet = maxf(0.0, p.wet - STEP / 14.0)
		p.prev = inputs[p.who].duplicate()
	if fence_open: fence_lift = minf(1.0, fence_lift + STEP * 1.6)
	step_ladle(); step_water(); step_door()
	if not fire_on: fire_left = maxf(0.0, fire_left - STEP)
	for p in dolls: p.hidden = p.sooted and not is_lit(p.x) and p.grounded and (p.crouch or absf(p.vx) < 0.05)
	step_bear(); step_bundles()

# ------------------------------------------------------------ 踏碓
func step_tilt() -> void:
	tilt_was = tilt
	var torque := 0.0
	for p in dolls: if p.on_tilt and p.grounded: torque += (1.4 if p.who == 0 else 1.0) * (p.x - L.tilt.x)
	var goal := 1.0 if absf(torque) < 0.05 else signf(torque)
	tilt_v = move_toward(tilt_v, goal * T.tilt.speed, 60.0 * STEP); tilt = clampf(tilt + tilt_v * STEP, -1.0, 1.0)
	if absf(tilt) == 1.0:
		if absf(tilt_v) > 1.0 and tilt_was != tilt: events.append({ "clack": tilt })
		tilt_v = 0.0

func slam(p: Mover.Doll, v: float) -> void:
	var side := signf(p.x - L.tilt.x); var mate := dolls[1 - p.who]
	if v < T.tilt.minImpact or absf(p.x - L.tilt.x) < 0.25: return
	tilt_v = side * T.tilt.speed * 2.5
	if not (mate.on_tilt and mate.grounded and signf(mate.x - L.tilt.x) == -side and absf(mate.x - L.tilt.x) > 0.25) or mate.bundled: return
	var k := "mei" if mate.who == 1 else "xiu"
	var apex: float = minf(T.tilt[k + "Max"], T.tilt[k + "Base"] + T.tilt[k + "Gain"] * v * v)
	mate.vy = sqrt(2.0 * T.players.gravity * apex); mate.grounded = false; mate.on_tilt = false; mate.coyote = 0.0; mate.launched = true
	events.append({ "launch": mate.who, "apex": apex })
	if mate.who == 0: say("lightLaunch")
	else: say("launch" if apex > 2.75 else "lowLaunch")

# ------------------------------------------------------------ 玩家
func act(p: Mover.Doll, i: Dictionary) -> void:
	var locked := false; var forced := INF; p.pushing = 0
	var pressed: bool = i.act and not p.prev.act
	var hold := hold_target(p)
	if i.act and hold.id != "":
		locked = true
		if p.target != hold.id: p.target = hold.id; p.progress = 0.0
		if hold.id == "door": bar_who[p.who] = true
		else:
			p.progress += STEP
			if p.progress >= hold.seconds: p.progress = 0.0; p.target = ""; complete(hold.id, p)
	else:
		p.target = ""; p.progress = 0.0
		if pressed: tap(p)
	if p.who == 0:
		var can: bool = p.water and not p.crouch and not p.bundled and not i.down   # 瞄准时按下：不泼了
		if can and i.ability: p.charge = minf(1.0, maxf(0.0, p.charge) + STEP / T.water.chargeSeconds)
		elif can and p.charge >= 0.0: throw_water(p); p.charge = -1.0
		else: p.charge = -1.0
		if p.charge >= 0.0:
			locked = true
			if i.left != i.right: p.facing = 1 if i.right else -1
	elif i.ability and not p.prev.ability and not p.bundled: use_ash(p)
	if p.who == 0 and not p.bundled and not locked and p.grounded and not i.up and p.y < 0.01:
		var dir := int(i.right) - int(i.left); var o := near_push(p)
		if o.size() and dir != 0:
			var side := int(signf(o.x - p.x))
			if dir == side or i.act:
				var moved := push(p, o, dir * (body(0).sneakSpeed if p.crouch else body(0).pushSpeed) * STEP, dir == side)
				if moved != 0.0 or dir != side: forced = moved / STEP
				p.pushing = dir if moved != 0.0 else 0
		if o.size() and i.act: p.facing = int(signf(o.x - p.x))
		elif forced != INF: p.facing = dir
	move(p, i, locked, forced)

func near_push(p: Mover.Doll) -> Dictionary:
	for o: Dictionary in [crate, barrel]:
		var gap: float = absf(o.x - p.x) - o.w / 2 - p.w / 2
		if gap < 0.04 and gap > -0.02 and p.y < o.h - 0.01: return o
	return {}

func move(p: Mover.Doll, i: Dictionary, locked: bool, forced: float) -> void:
	var b := body(p.who); var g: float = T.players.gravity; var S := solids()
	p.px = p.x; p.py = p.y
	if i.down and p.grounded and not p.bundled: p.crouch = true; p.h = b.crouchHeight
	elif p.crouch and Mover.fits(p.box(b.height), S): p.crouch = false; p.h = b.height
	var dir := 0 if locked else int(i.right) - int(i.left)
	if forced != INF: p.vx = forced
	else:
		p.vx = move_toward(p.vx, dir * (b.sneakSpeed if p.crouch else b.runSpeed), T.players.accel * STEP)
		if dir != 0: p.facing = dir
	p.coyote = T.players.coyoteSeconds if p.grounded else maxf(0.0, p.coyote - STEP)
	p.buffer = T.players.jumpBufferSeconds if i.up and not p.prev.up else maxf(0.0, p.buffer - STEP)
	if p.buffer > 0.0 and p.coyote > 0.0 and not p.bundled and not locked and not p.crouch:
		p.vy = sqrt(2.0 * g * b.jumpHeight); p.buffer = 0.0; p.coyote = 0.0; p.grounded = false; p.on_tilt = false; p.launched = false; events.append({ "jump": p.who })
	p.vy = maxf(-14.0, p.vy - (g * 2.2 if p.vy > 0.0 and not i.up and not p.launched else g) * STEP)
	var want := p.vx * STEP; var got := Mover.sweep_x(p.box(), want, S); p.x += got
	if absf(got - want) > 1e-6: p.vx = 0.0
	# 竖直方向
	var was := p.y; var air := not p.grounded; var ny := p.y + p.vy * STEP; var land := -INF; var on := "floor"
	if p.vy <= 0.0:
		if ny <= 0.0: land = 0.0
		for r in S:
			if p.x + p.w / 2 > r.position.x + Mover.EPS and p.x - p.w / 2 < r.end.x - Mover.EPS and was >= r.end.y - 0.002 and ny <= r.end.y and r.end.y > land: land = r.end.y; on = "wood"
		if p.x > L.shelf.from - 0.1 and p.x < L.shelf.to + 0.1 and was >= L.shelf.y - 0.002 and ny <= L.shelf.y and L.shelf.y > land: land = L.shelf.y; on = "shelf"
		if on_plank(p.x):
			var top := plank(p.x)
			if (p.on_tilt or was >= plank(p.x, tilt_was) - 0.03 or (p.grounded and top - was < 0.13 and top >= was)) and (ny <= top or p.on_tilt) and top > land: land = top; on = "tilt"
	else:
		for r in S:
			if p.x + p.w / 2 > r.position.x + Mover.EPS and p.x - p.w / 2 < r.end.x - Mover.EPS and was + p.h <= r.position.y + 0.002 and ny + p.h > r.position.y: ny = r.position.y - p.h; p.vy = 0.0
	if land > -INF:
		var v := -p.vy; p.y = land; p.vy = 0.0; p.grounded = true; p.launched = false; p.on_top = on
		var fresh := on == "tilt" and not p.on_tilt; p.on_tilt = on == "tilt"
		if air: events.append({ "land": p.who, "v": v, "on": on, "x": p.x, "y": p.y })
		if fresh and air: slam(p, v)
	else: p.y = ny; p.grounded = false; p.on_tilt = false

## 旁边有什么要“按住互动”
func hold_target(p: Mover.Doll) -> Dictionary:
	var none := { "id": "", "seconds": 0.0 }
	if p.bundled: return none
	var mate := dolls[1 - p.who]
	if mate.bundled and absf(p.x - mate.x) < T.rescue.range and absf(p.y - mate.y) < 1.3: return { "id": "rescue", "seconds": T.rescue.holdSeconds }
	if beat == 3 and absf(p.x - L.door.x) < L.door.reach and p.y < 0.05: return { "id": "door", "seconds": T.barSeconds }
	if p.who == 0 or (bear and bear.task == "chase" and bear.chase_who == 1): return none
	if ladle == "shelf" and absf(p.x - L.ladle.x) < 0.5 and absf(p.y - L.shelf.y) < 0.05: return { "id": "ladle", "seconds": L.ladle.hold }
	if beat == 1 and not fence_open and absf(p.x - L.rope.x) < 0.45 and p.y < 0.05: return { "id": "rope", "seconds": L.rope.hold }
	return none

func complete(id: String, p: Mover.Doll) -> void:
	events.append({ "done": id, "who": p.who })
	if id == "rescue":
		var mate := dolls[1 - p.who]; mate.bundled = false; mate.bundle_left = 0.0; mate.grace = T.rescue.graceSeconds; p.grace = T.rescue.graceSeconds
		stats[beat].rescues += 1; say("rescued" if p.who == 0 else "rescued2")
	elif id == "ladle": ladle = "fall"; ladle_x = L.ladle.x; ladle_y = L.shelf.y - 0.2; ladle_v = 0.0; say("ladleDrop")
	elif id == "rope":
		fence_open = true; fire_on = false; bear.task = "basket"; bear.left = T.bear.basketSeconds; bear.suspicion = 0.0; say("ropeDone")

## 按一下互动
func tap(p: Mover.Doll) -> void:
	if p.bundled: return
	if p.who == 0 and has_ladle() and not p.water and p.grounded and near_any(p.x, L.jars, 0.55): p.water = true; events.append({ "scoop": p.x }); return
	if p.grounded and p.y < 0.05:
		for k in L.bowls.size(): if absf(p.x - L.bowls[k]) <= 0.176: events.append({ "bowl": k, "who": p.who }); return
		if absf(p.x - L.cat) < 0.5: events.append({ "cat": p.who }); return
	if p.who == 1 and p.meow_wait <= 0.0:
		p.meow_wait = T.meowCooldownSeconds; events.append({ "meow": p.x }); say("meow")
		if bear and bear.hear(p.x, "meow", 0.0) == "listen": say("listen")

func near_any(x: float, list: Array, d: float) -> bool:
	for q: float in list: if absf(x - q) <= d: return true
	return false

func soot_target(p: Mover.Doll) -> bool: return beat == 2 and not barrel.sooted and absf(barrel.x - p.x) < barrel.w / 2 + 0.6
func use_ash(p: Mover.Doll) -> void:
	if near_any(p.x, L.pots, 0.55) and p.y < 0.05: p.ash = int(T.ash.handfuls)
	if p.ash <= 0: return
	if soot_target(p) and p.sooted: barrel.sooted = true; p.ash -= 1; events.append({ "soot": "barrel" })
	elif not p.sooted: p.sooted = true; p.ash -= 1; events.append({ "soot": "mei" })

func push(p: Mover.Doll, o: Dictionary, dx: float, pushing: bool) -> float:
	var others := solids(o.id); var mate := dolls[1 - p.who]
	if not pushing: dx = Mover.sweep_x(p.box(), dx, others)
	dx = Mover.sweep_x(push_rect(o), clampf(o.x + dx, o.min, o.max) - o.x, others)
	if absf(dx) < 1e-7: return 0.0
	if absf(mate.y - o.h) < 0.02 and absf(mate.x - o.x) < (mate.w + o.w) / 2: mate.x += Mover.sweep_x(mate.box(), dx, others)
	elif push_rect(o).grow(-Mover.EPS).intersects(Rect2(mate.x - mate.w / 2 - dx, mate.y, mate.w, mate.h)):
		var m := Mover.sweep_x(mate.box(), dx, others)
		if absf(m - dx) > 1e-6: return 0.0
		mate.x += dx
	o.x += dx; o.moved += absf(dx); return dx

# ------------------------------------------------------------ 水瓢、水
func step_ladle() -> void:
	if ladle == "fall":
		ladle_v -= T.players.gravity * STEP; ladle_y += ladle_v * STEP
		if ladle_y <= 0.06:
			ladle_y = 0.06; ladle_v = -ladle_v * 0.4
			if ladle_v < 0.8: ladle = "floor"; events.append({ "clatter": ladle_x })
	if ladle in ["fall", "floor"] and absf(dolls[0].x - ladle_x) < 0.5 and ladle_y < dolls[0].y + 1.2 and not dolls[0].bundled:
		ladle = "held"; say("ladleGot"); load_next(1)

## 接着往下走，不重置人的位置
func load_next(i: int) -> void:
	beat = i; _idle = [0.0, 0.0]
	if i == 2: bear.spec = L.beats[2].bear; bear.task = "post"; bear.suspicion = 0.0
	events.append({ "beat": i })

func throw_vx(p: Mover.Doll) -> float: return p.facing * (T.water.minThrow + (T.water.maxThrow - T.water.minThrow) * maxf(0.0, p.charge))
func throw_water(p: Mover.Doll) -> void:
	drops.append({ "x": p.x + p.facing * 0.25, "y": p.y + HAND, "px": p.x, "py": p.y + HAND, "vx": throw_vx(p), "vy": T.water.liftSpeed, "id": time }); p.water = false; events.append({ "throw": p.charge })

## 瞄准线：碰到东西就停，看得出会泼到哪里
func aim_path(p: Mover.Doll) -> Dictionary:
	var out := PackedVector2Array(); var vx := throw_vx(p); var S := solids(); var hit := "floor"
	for i in 70:
		var s := i * 0.025; var q := Vector2(p.x + p.facing * 0.25 + vx * s, p.y + HAND + T.water.liftSpeed * s - T.water.gravity * s * s / 2.0)
		out.append(q)
		if q.y < 0.0: break
		var stop := false
		for r in S: if r.has_point(q): stop = true; hit = "wall"
		if bear and bear.task != "gone" and T.water.liftSpeed < T.water.gravity * s and absf(q.x - bear.x) < T.bear.width / 2 and q.y < T.bear.height: stop = true; hit = "bear"
		if stop: break
	if fire_on and absf(out[-1].x - L.fire.x) <= T.water.splashRadius and out[-1].y < 0.6: hit = "fire"
	return { "points": out, "hit": hit }

func step_water() -> void:
	var S := solids(); var keep: Array[Dictionary] = []
	for d in drops:
		d.px = d.x; d.py = d.y; d.vy -= T.water.gravity * STEP; d.x += d.vx * STEP; d.y += d.vy * STEP
		var on_bear: bool = bear != null and bear.task != "gone" and d.vy < 0.0 and absf(d.x - bear.x) < T.bear.width / 2 and d.y < T.bear.height
		var on_solid: bool = d.y < 0.0
		for r in S: if r.has_point(Vector2(d.x, d.y)): on_solid = true
		if on_bear or on_solid: splash(d.x, maxf(0.0, d.y), on_bear)
		else: keep.append(d)
	drops = keep

func splash(x: float, y: float, on_bear: bool) -> void:
	var R: float = T.water.splashRadius; var hit := false; var blocked := false; var doused := false
	for p in dolls:
		if absf(p.x - x) > R or absf(p.y + p.h / 2 - y) > R + p.h / 2: continue
		p.wet = 1.0; events.append({ "soaked": p.who })
		if p.who == 1 and (p.sooted or p.ash > 0): p.sooted = false; p.ash = 0; say("washed")
	if absf(barrel.x - x) < R: barrel.sooted = false
	if beat <= 1 and absf(L.fire.x - x) < T.fire.douseRadius and y < 1.4: doused = fire_on; fire_on = false; fire_left = T.fire.relightSeconds
	if bear and bear.spec.has("post"):
		if on_bear and beat == 2:
			if bear.sleeve_down():
				hit = true; hits += 1; bear.task = "wipe"; bear.left = T.bear.wipeSeconds; bear.suspicion = maxf(bear.suspicion, 30.0); say("hit%d" % mini(3, hits))
				if hits >= int(T.hitsToWin): bear.task = "flee"; bear.to = L.bin; unmask()
			elif not bear.task in ["chase", "wipe", "flee"]: blocked = true; say("blocked"); bear.hear(bear.spec.bounds[0], "noise", T.water.noiseSeconds)
		else: bear.hear(x, "noise", T.water.noiseSeconds)
	events.append({ "splash": Vector2(x, y), "bear": on_bear, "hit": hit, "blocked": blocked, "doused": doused })

func unmask() -> void:
	for p in dolls: p.bundled = false; p.bundle_left = 0.0
	events.append({ "unmasked": true }); load_next(3)

func step_door() -> void:
	if beat != 3: return
	if bar_who[0] and bar_who[1]: bar = minf(1.0, bar + STEP / T.barSeconds)
	else: bar = maxf(0.0, bar - STEP * 1.5)
	if bar >= 1.0: phase = "won"; events.append({ "phase": "won" })

# ------------------------------------------------------------ 熊
func senses() -> Dictionary:
	var targets := []
	for p in dolls: targets.append({ "who": p.who, "x": p.x, "y": p.y, "h": p.h, "hidden": p.hidden, "lit": is_lit(p.x), "ignore": p.bundled or p.grace > 0.0 })
	var covers := []
	for o: Dictionary in [crate, barrel]: covers.append({ "x": o.x, "h": o.h, "reach": o.w / 2 + 0.95 })
	var m: Variant = barrel.x if barrel.moved > 1e-5 else null
	return { "targets": targets, "solids": solids(), "covers": covers, "soot_mover": m if barrel.sooted else null, "plain_mover": null if barrel.sooted else m,
		"fire_out": beat <= 1 and not fire_on and not fence_open, "fire_spot": L.fire.spot, "fire_left": fire_left, "time": time }

func step_bear() -> void:
	if not bear: return
	for e: Dictionary in bear.step(senses()):
		if e.has("relit"): fire_on = true; events.append(e)
		elif e.has("caught"):
			var p := dolls[int(e.caught)]; p.bundled = true; p.bundle_left = T.rescue.limitSeconds; p.charge = -1.0; p.target = ""; p.progress = 0.0; p.crouch = false; p.h = body(p.who).height
			stats[beat].catches += 1; events.append(e)
		else: events.append(e)
	if bear.task == "basket" and bear.left <= 0.0 and dolls[0].x > 11.0 and dolls[1].x > 11.0 and not dolls[0].bundled and not dolls[1].bundled:
		events.append({ "basket_off": bear.x }); say("basketOff"); load_next(2)

func step_bundles() -> void:
	var fail := dolls[0].bundled and dolls[1].bundled
	for p in dolls:
		if not p.bundled: continue
		if dolls[1 - p.who].target != "rescue": p.bundle_left -= STEP
		if p.bundle_left <= 0.0 or (p.who == 1 and not fence_open and p.x > L.fence.x): fail = true # 姐姐过不去，不让人白等
	if fail: phase = "failed"; phase_left = T.restartSeconds; events.append({ "phase": "failed" })

## 屏幕上的按键提示：{key: act/ability, zh, en, progress}
func prompt(p: Mover.Doll) -> Dictionary:
	if p.bundled or phase != "play": return {}
	var h := hold_target(p); var text := { "rescue": ["解开围裙", "Untie"], "door": ["按住，一起抬", "Hold, lift together"], "ladle": ["摘下水瓢", "Take the ladle"], "rope": ["拉绳", "Pull the rope"] }
	if h.id != "": return { "key": "act", "zh": text[h.id][0], "en": text[h.id][1], "progress": bar if h.id == "door" else (p.progress / h.seconds if p.target == h.id else 0.0) }
	if p.who == 0:
		if has_ladle() and not p.water and near_any(p.x, L.jars, 0.55): return { "key": "act", "zh": "舀水", "en": "Fill the ladle", "progress": 0.0 }
		if near_push(p).size() and p.pushing == 0: return { "key": "act", "zh": "抓住，可以往回拉", "en": "Grab to pull back", "progress": 0.0 }
	elif near_any(p.x, L.pots, 0.55) and p.y < 0.05 and beat >= 1 and (not p.sooted or p.ash < int(T.ash.handfuls)): return { "key": "ability", "zh": "取灰抹身", "en": "Put on soot", "progress": 0.0 }
	elif p.ash > 0 and p.sooted and soot_target(p): return { "key": "ability", "zh": "把桶抹黑", "en": "Soot the barrel", "progress": 0.0 }
	if p.grounded and p.y < 0.05:
		if absf(p.x - L.cat) < 0.5: return { "key": "act", "zh": "摸猫", "en": "Pet the cat", "progress": 0.0 }
		if p.x > L.bowls[0] - 0.18 and p.x < L.bowls[-1] + 0.18: return { "key": "act", "zh": "敲碗", "en": "Ring the bowl", "progress": 0.0 }
	return {}
