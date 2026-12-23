extends RefCounted
## 两人合作的自动玩家：只看状态、只给按键。规则测试和整局实测共用。
const Mover := preload("res://sim/mover.gd")
var s; var lag := 1.0 / 60.0; var last := 0.0; var spot := 19.4

func next(sim) -> Array:
	s = sim
	if s.time > last: lag = minf(0.25, s.time - last)
	last = s.time
	var a := Mover.no_input(); var b := Mover.no_input(); var X = s.dolls[0]; var M = s.dolls[1]
	if s.phase != "play" or (X.bundled and M.bundled): return [a, b]
	if X.bundled or M.bundled:
		var me = M if X.bundled else X; var o = X if X.bundled else M; var i := b if X.bundled else a
		if absf(me.x - o.x) < 0.5: i.act = true
		else: walk(i, me, o.x, 0.4)
		return [a, b]
	match s.beat:
		0: tilt(a, b, X, M)
		1: fire(a, b, X, M)
		2: face(a, b, X, M)
		3:
			if walk(a, X, 20.9, 0.3): a.act = true
			if walk(b, M, 21.6, 0.3): b.act = true
	return [a, b]

func pulse() -> bool: return fmod(s.time, 0.4) < 0.2
func toward(i: Dictionary, p, x: float) -> void: i["right" if x > p.x else "left"] = true
func hop(i: Dictionary, p, x: float) -> void: toward(i, p, x); i.down = false; i.up = not p.grounded or fmod(s.time, 0.6) < 0.45
func walk(i: Dictionary, p, x: float, tol := 0.2) -> bool:
	var d := x - float(p.x)
	if absf(d) <= tol and p.grounded: return true
	for o in [s.crate, s.barrel]:
		var ahead: float = (o.x - p.x) * signf(d)
		if ahead > -o.w / 2 - 0.25 and ahead - o.w / 2 < 0.7 and ahead < absf(d) + o.w / 2 and p.y < o.h - 0.03: hop(i, p, x); return false
	if not p.grounded: toward(i, p, x); i.up = true; return false
	toward(i, p, x)
	if absf(d) < 0.6: i.down = true
	return false

func tilt(a: Dictionary, b: Dictionary, X, M) -> void:
	var c = s.crate; var ready: bool = M.on_tilt and M.x > 4.75 and s.tilt > 0.9
	if s.ladle != "shelf":
		walk(a, X, s.ladle_x, 0.1); return
	# 细妹：站到右头，弹起来以后往右落到搁板上
	if M.y > 2.65 or M.launched:
		if M.grounded:
			if walk(b, M, 7.4, 0.35): b.act = true
		elif M.y > 2.72 or M.vy < 0.0: b.right = M.x < 6.6
	elif M.x < c.x + 0.6 and c.x < 2.3 and absf(M.x - c.x) < 1.6 and M.x > c.x: b.right = true
	else: walk(b, M, 5.0, 0.12)
	# 阿秀：把箱子推到头，站上去，等细妹站好再跳
	if c.x < 2.34:
		if X.y > 0.01 and not X.on_tilt: a.left = true; a.up = not X.grounded
		elif X.x < c.x - 0.55: a.right = true
		else: hop(a, X, c.x - 1.4)
	elif X.y > 0.7 and X.grounded and absf(X.x - c.x) < 0.6:
		if ready: a.up = fmod(s.time, 0.5) < 0.3; a.right = a.up
		elif X.x < c.x + 0.05: a.right = true; a.down = true
	elif not X.grounded and X.facing == 1: a.up = true; a.right = X.x < (3.05 if X.y > 0.9 else c.x + 0.1)
	elif X.x > c.x - 0.3 : # 在踏碓这边：翻回箱子上
		if X.x > c.x + 1.0: a.left = true
		else: hop(a, X, c.x - 0.1)
	elif walk(a, X, c.x - 0.95, 0.15): hop(a, X, c.x + 0.1)

func fire(a: Dictionary, b: Dictionary, X, M) -> void:
	if s.fence_open: walk(a, X, 12.0, 0.3); walk(b, M, 11.5, 0.3); return
	var inside: bool = M.x > 10.35
	if not M.sooted and not inside:
		if walk(b, M, 9.55, 0.3): b.ability = pulse()
	elif not M.sooted: # 没灰还在里面：趁黑跑回去
		if s.fire_on: b.down = true; b.right = M.x > 12.7 and M.x < 13.2; b.left = M.x > 11.3 and M.x <= 12.7
		else: walk(b, M, 9.55, 0.3)
	elif not inside and s.fire_on:
		if walk(b, M, 10.05, 0.1): b.down = true
	else:
		b.down = true
		var clear: bool = not s.fire_on and (s.bear.x < M.x or s.bear.x > 15.5 and s.bear.facing == 1)
		if s.fire_on and M.x < 13.2 and M.x > 12.7: b.right = true # 火亮了：贴着木桶蹲好
		elif M.x > 13.0 and M.x < 14.35 and (clear or not M.grounded or M.y > 0.05): hop(b, M, 15.0)
		elif M.x > 13.0 and M.x < 14.35: pass
		elif absf(M.x - 16.3) > 0.3: toward(b, M, 16.3)
		else: b.act = true
	if X.charge < 0.0 and not walk(a, X, 9.12, 0.12): return
	if not X.water: a.act = pulse(); return
	if X.facing < 0: a.right = true
	var ahead: float = M.x + M.vx * 1.4; var safe := absf(ahead - 12.3) > 0.86 and absf(M.x - 12.3) > 0.86 and signf(ahead - 12.3) == signf(M.x - 12.3)
	var due: bool = ((M.sooted and M.x > 9.9) or inside) if s.fire_on else s.fire_left < 2.0
	aim(a, X, 12.4, due and safe)
	if X.charge < 0.0 and not (due and safe): a.right = false

func aim(i: Dictionary, p, x: float, go: bool) -> void:
	if not go:
		if p.charge >= 0.0: i.down = true
		return
	var fly := 1.2 if x < 13.0 else 1.05
	var want := ((absf(x - p.x) - 0.25) / fly - 1.25) / 4.25
	i.ability = p.charge < 0.0 or p.charge + lag * 1.5 / 1.2 < want

func face(a: Dictionary, b: Dictionary, X, M) -> void:
	var B = s.bear
	if not M.sooted:
		if walk(b, M, 20.0 if M.x > 15.5 else 9.55, 0.3): b.ability = pulse()
	elif M.x < 14.3: # 等熊转过去，再翻过木桶
		if M.x < 12.6: toward(b, M, 14.0); b.down = M.x > 11.0
		elif M.y > 0.05 or not M.grounded or (B.facing == 1 and B.x > 17.0): hop(b, M, 15.0)
		else: b.down = true
	else:
		b.down = true
		var ready: bool = X.water and X.x > 12.7 and X.x < 13.3 and B.task == "post" and B.x < M.x - 0.95 and B.suspicion < 25.0
		if B.task in ["listen", "go"]:
			spot = 19.0 if M.x > 19.7 else 20.4
			var away: float = (21.3 if M.x > B.x else 17.6) if B.task == "go" and absf(B.x - M.x) < 1.5 else spot
			if absf(M.x - away) > 0.17: toward(b, M, away)
		elif absf(M.x - spot) > 0.17: toward(b, M, spot)
		elif ready and M.meow_wait <= 0.0: b.act = pulse()
	if X.x > 13.4: walk(a, X, 13.05); return
	if X.x < 11.0: walk(a, X, 12.8); return
	a.down = true
	if not X.water:
		if absf(X.x - 12.8) > 0.3: toward(a, X, 12.8)
		else: a.act = pulse()
		return
	if X.charge < 0.0 and absf(X.x - 13.05) > 0.14: toward(a, X, 13.05); return
	if X.facing < 0:
		a.right = true
		if X.charge < 0.0: return
	if B.task == "listen" and B.facing == 1 and (X.charge >= 0.0 or B.left > 1.35 + lag): a.down = false; aim(a, X, B.x, true)
