extends RefCounted
## 人物的状态、移动和碰撞。y 是脚底，向上为正。方块用 Rect2，position 是左下角。
const STEP := 1.0 / 60.0
const EPS := 0.0005

class Doll extends RefCounted:
	var who := 0
	var x := 0.0; var y := 0.0; var px := 0.0; var py := 0.0
	var vx := 0.0; var vy := 0.0; var h := 1.0; var w := 0.4
	var facing := 1; var grounded := true; var crouch := false; var on_tilt := false; var on_top := "floor"
	var coyote := 0.0; var buffer := 0.0; var launched := false
	var bundled := false; var bundle_left := 0.0; var grace := 0.0
	var water := false; var charge := -1.0
	var sooted := false; var ash := 0; var wet := 0.0; var meow_wait := 0.0
	var target := ""; var progress := 0.0; var pushing := 0; var hidden := false
	var prev := {}
	func box(hh := -1.0) -> Rect2: return Rect2(x - w / 2, y, w, h if hh < 0.0 else hh)

static func no_input() -> Dictionary: return { "left": false, "right": false, "up": false, "down": false, "act": false, "ability": false }

static func sweep_x(r: Rect2, dx: float, solids: Array[Rect2]) -> float:
	var to := r.position.x + dx
	for s in solids:
		if r.position.y >= s.end.y - EPS or r.end.y <= s.position.y + EPS: continue
		if dx > 0.0 and r.end.x <= s.position.x + EPS and to + r.size.x > s.position.x: to = minf(to, s.position.x - r.size.x)
		if dx < 0.0 and r.position.x >= s.end.x - EPS and to < s.end.x: to = maxf(to, s.end.x)
	return to - r.position.x

static func fits(r: Rect2, solids: Array[Rect2]) -> bool:
	var q := r.grow(-EPS)
	for s in solids: if q.intersects(s): return false
	return true

## 线段会不会穿过方块
static func hits(a: Vector2, b: Vector2, r: Rect2) -> bool:
	var t0 := 0.0; var t1 := 1.0; var d := b - a
	for q: Vector2 in [Vector2(-d.x, a.x - r.position.x), Vector2(d.x, r.end.x - a.x), Vector2(-d.y, a.y - r.position.y), Vector2(d.y, r.end.y - a.y)]:
		if q.x == 0.0:
			if q.y < 0.0: return false
			continue
		var t := q.y / q.x
		if q.x < 0.0: t0 = maxf(t0, t)
		else: t1 = minf(t1, t)
		if t0 > t1: return false
	return true
