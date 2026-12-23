extends Node
## 声音：效果按左右位置分到五条声道，音乐三层一起放，按紧张程度混。
var cache := {}; var pool: Array[AudioStreamPlayer] = []; var next := 0; var music: AudioStreamPlayer; var layers := AudioStreamSynchronized.new(); var full: AudioStreamPlayer; var fire: AudioStreamPlayer; var night: AudioStreamPlayer; var cam_x := 0.0; var half := 7.0
var mix := [-60.0, -60.0, -60.0]; var full_on := false; var rng := RandomNumberGenerator.new(); var last := {}; var count := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in ["Music", "Voice", "Sfx", "S0", "S1", "S2", "S3", "S4"]:
		if AudioServer.get_bus_index(b) >= 0: continue
		AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, b)
		if b.length() == 2: AudioServer.set_bus_send(i, "Sfx"); var p := AudioEffectPanner.new(); p.pan = (int(b[1]) - 2) * .34; AudioServer.add_bus_effect(i, p)
	if AudioServer.get_bus_effect_count(0) == 0: var l := AudioEffectHardLimiter.new(); l.ceiling_db = -1.0; AudioServer.add_bus_effect(0, l)
	for i in 28: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for f in ResourceLoader.list_directory("res://audio"): if f.ends_with(".wav") or f.ends_with(".ogg"): cache[f.get_basename()] = load("res://audio/" + f)
	layers.stream_count = 3
	for i in 3: var s: AudioStreamOggVorbis = cache["music_" + ["calm", "wary", "chase"][i]]; s.loop = true; layers.set_sync_stream(i, s); layers.set_sync_stream_volume(i, -60.0)
	music = loop(layers, "Music", 0.0); cache.music_full.loop = true; full = loop(cache.music_full, "Music", -60.0); cache.loop_fire.loop = true; fire = loop(cache.loop_fire, "Sfx", -60.0); cache.loop_night.loop = true; night = loop(cache.loop_night, "Sfx", -26.0)
func loop(s: AudioStream, bus: String, db: float) -> AudioStreamPlayer: var p := AudioStreamPlayer.new(); p.stream = s; p.bus = bus; p.volume_db = db; add_child(p); p.play(); return p
func volume(bus: String, v: float) -> void: var i := AudioServer.get_bus_index(bus); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, .0001))); AudioServer.set_bus_mute(i, v <= .001)
func play(name_: String, x := INF, db := 0.0, pitch := 1.0, bus := "") -> void:
	if not cache.has(name_): push_warning("没有这个声音：" + name_); return
	var now := Time.get_ticks_msec()
	if now - last.get(name_, -999) < 28: return
	last[name_] = now; count[name_] = count.get(name_, 0) + 1
	var p := pool[next]; next = (next + 1) % pool.size(); p.stream = cache[name_]; var d := 0.0 if x == INF else clampf((x - cam_x) / half, -1.3, 1.3)
	p.bus = bus if bus != "" else "S%d" % int(round((clampf(d, -1, 1) + 1.0) * 2.0)); p.volume_db = db - 5.0 - maxf(0.0, absf(d) - 1.0) * 14.0; p.pitch_scale = pitch; p.play()
func mood(dt: float, calm: float, wary: float, chase: float, fire_k: float, night_k: float) -> void:
	var want := [calm, wary, chase]
	for i in 3: mix[i] = move_toward(mix[i], linear_to_db(maxf(want[i], .001)), dt * (70.0 if want[i] > .01 else 26.0)); layers.set_sync_stream_volume(i, mix[i])
	full.volume_db = move_toward(full.volume_db, -3.0 if full_on else -60.0, dt * 34.0); fire.volume_db = move_toward(fire.volume_db, lerpf(-60.0, -13.0, fire_k) - absf(cam_x - 12.4) * .5, dt * 60.0); night.volume_db = lerpf(-28.0, -18.0, night_k)
