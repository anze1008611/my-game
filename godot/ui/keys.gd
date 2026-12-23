extends RefCounted
## 键盘和手柄。按键记在自己这里，切出窗口或拔掉手柄时能一次全放开。
const ORDER := ["left", "right", "up", "down", "act", "ability"]
const PADS := { "act": JOY_BUTTON_X, "up": JOY_BUTTON_A, "ability": JOY_BUTTON_B }
const NICE := { "Left": "←", "Right": "→", "Up": "↑", "Down": "↓", "Period": "。", "Slash": "/", "Kp 0": "小0", "Kp Period": "小 .", "Space": "空格", "Comma": "，", "Semicolon": "；" }
var schemes: Array; var scheme := 0; var down := {}; var pads: Array[int] = []; var axis := {}; var button := {}; var swap := false; var by_pad := [false, false]
var tapped := {}; var solo := false; var active := 0; var kept := [{}, {}]
signal pads_changed(lost: bool)

func _init(controls: Dictionary) -> void:
	schemes = controls.schemes
	for d in Input.get_connected_joypads(): pads.append(d)
func code(who: int, k: String) -> Key: return OS.find_keycode_from_string(schemes[scheme][["p1", "p2"][who]][k])
func name_of(who: int, k: String) -> String:
	if solo and who != active: return "Tab"
	if by_pad[who]: return { "act": "X", "up": "A", "ability": "B", "left": "左", "right": "右", "down": "下" }[k]
	var n: String = schemes[scheme][["p1", "p2"][0 if solo else who]][k]; return NICE.get(n, n)
func pad_of(who: int) -> int:
	if pads.is_empty(): return -1
	if pads.size() == 1: return pads[0] if who == (0 if swap else 1) else -1
	return pads[(1 - who) if swap else who]
func joy(device: int, connected: bool) -> void:
	axis.erase(device); button.erase(device); pads.erase(device)
	if connected: pads.append(device); pads.sort()
	else: by_pad = [false, false]
	pads_changed.emit(not connected)
func release_all() -> void: down.clear(); tapped.clear(); axis.clear(); button.clear(); kept = [{}, {}]

func feed(e: InputEvent) -> void:
	if e is InputEventKey:
		if e.echo: return
		var k: Key = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
		if e.pressed:
			down[k] = true; tapped[k] = true   # 按得再快，也至少算一步
			for w in 2: for n: String in ORDER: if code(w, n) == k: by_pad[w] = false
		else: down.erase(k)
	elif e is InputEventJoypadButton:
		if not button.has(e.device): button[e.device] = {}
		button[e.device][e.button_index] = e.pressed; used(e.device)
		if e.pressed: tapped[[e.device, e.button_index]] = true
	elif e is InputEventJoypadMotion:
		if not axis.has(e.device): axis[e.device] = {}
		axis[e.device][e.axis] = e.axis_value
		if absf(e.axis_value) > .5: used(e.device)
func used(device: int) -> void:
	for w in 2: if pad_of(w) == device: by_pad[w] = true
func pad_key(d: int, k: String) -> bool:
	var a: Dictionary = axis.get(d, {}); var b: Dictionary = button.get(d, {})
	match k:
		"left": return a.get(JOY_AXIS_LEFT_X, 0.0) < -.42 or b.get(JOY_BUTTON_DPAD_LEFT, false)
		"right": return a.get(JOY_AXIS_LEFT_X, 0.0) > .42 or b.get(JOY_BUTTON_DPAD_RIGHT, false)
		"down": return a.get(JOY_AXIS_LEFT_Y, 0.0) > .55 or b.get(JOY_BUTTON_DPAD_DOWN, false) or b.get(JOY_BUTTON_LEFT_SHOULDER, false)
		"up": return b.get(JOY_BUTTON_A, false)
		"act": return b.get(JOY_BUTTON_X, false) or b.get(JOY_BUTTON_Y, false)
	return b.get(JOY_BUTTON_B, false) or a.get(JOY_AXIS_TRIGGER_RIGHT, 0.0) > .4
func raw(who: int) -> Dictionary:
	var o := {}; var d := pad_of(who)
	for k: String in ORDER: o[k] = down.has(code(who, k)) or tapped.has(code(who, k)) or (d >= 0 and (pad_key(d, k) or (PADS.has(k) and tapped.has([d, PADS[k]]))))
	return o
## 两个人这一步的按键。单人练习时：两套键都操控当前这个，另一个保持刚才的蹲、按住
func read() -> Array:
	var a := raw(0); var b := raw(1)
	if not solo: return [a, b]
	var m := {}
	for k: String in ORDER: m[k] = a[k] or b[k]
	var out := [m, m]; out[1 - active] = { "left": false, "right": false, "up": false, "down": kept[1 - active].get("down", false), "act": kept[1 - active].get("act", false), "ability": kept[1 - active].get("ability", false) }
	return out
func switch() -> void:
	var a := raw(0); var b := raw(1); var m := {}
	for k: String in ORDER: m[k] = a[k] or b[k]
	kept[active] = m; active = 1 - active; kept[active] = {}; down.clear(); tapped.clear()
func rumble(who: int, weak: float, strong: float, sec: float) -> void:
	var w := who
	if solo and who != active: return
	var d := pad_of(w)
	if d >= 0 and by_pad[w]: Input.start_joy_vibration(d, weak, strong, sec)
