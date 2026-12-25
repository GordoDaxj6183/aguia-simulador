extends Node
## Audio. O grito e sintetizado aqui, amostra por amostra, com parametros sorteados: nunca sai igual.
var S := {}
var p2: Array[AudioStreamPlayer] = []; var p3: Array[AudioStreamPlayer3D] = []; var loops := {}
var i2 := 0; var i3 := 0
var bank := {"real": [], "filme": []}; var busy := false; var mtx := Mutex.new()
var env_real: PackedFloat32Array; var scream_env := PackedFloat32Array(); var scream_t := -1.0
var music: AudioStreamPlayer; var music_b: AudioStreamPlayer; var cur_track := ""
var amb_t := 3.0; var muted := false
const RATE := 32000
func bus(n: String, send := "Master") -> int:
	var i := AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, n); AudioServer.set_bus_send(i, send); return i
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus("SFX"); bus("Amb"); bus("Musica"); var v := bus("Voz", "SFX")
	var d := AudioEffectDelay.new(); d.dry = 1.0; d.tap1_active = true; d.tap1_delay_ms = 620; d.tap1_level_db = -15; d.tap1_pan = -0.5; d.tap2_active = true; d.tap2_delay_ms = 1150; d.tap2_level_db = -21; d.tap2_pan = 0.6; AudioServer.add_bus_effect(v, d)
	var r := AudioEffectReverb.new(); r.room_size = 0.85; r.damping = 0.6; r.wet = 0.17; r.dry = 0.95; r.hipass = 0.2; AudioServer.add_bus_effect(v, r)
	var lim := AudioEffectHardLimiter.new(); AudioServer.add_bus_effect(0, lim)
	for f in ResourceLoader.list_directory("res://snd"):
		if f.ends_with(".wav") or f.ends_with(".ogg"): S[f.get_basename()] = load("res://snd/" + f)
	for i in 14: var a := AudioStreamPlayer.new(); a.bus = "SFX"; add_child(a); p2.append(a)
	for i in 18: var a := AudioStreamPlayer3D.new(); a.bus = "SFX"; a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; add_child(a); p3.append(a)
	for n in ["vento_baixo", "vento_alto", "folhas", "mar", "riacho", "cachoeira", "grilos", "chuva", "fogo"]:
		var w: AudioStreamWAV = S[n]; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = int(w.get_length() * w.mix_rate); var a := AudioStreamPlayer.new(); a.stream = w; a.bus = "Amb"; a.volume_db = -80; add_child(a); a.play(); loops[n] = a
	for n in ["trilha_dia", "trilha_noite", "trilha_menu"]: if S.has(n): (S[n] as AudioStreamOggVorbis).loop = true
	music = AudioStreamPlayer.new(); music.bus = "Musica"; add_child(music); music_b = AudioStreamPlayer.new(); music_b.bus = "Musica"; add_child(music_b); _refill()
func vol(b: String, v: float) -> void: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), linear_to_db(maxf(v, 0.0001)))
func play(n: String, db := 0.0, pitch := 1.0, b := "SFX") -> void:
	if not S.has(n): return
	i2 = (i2 + 1) % p2.size(); var a := p2[i2]; a.stream = S[n]; a.volume_db = db; a.pitch_scale = pitch; a.bus = b; a.play()
func play3(n: String, p: Vector3, db := 0.0, pitch := 1.0, unit := 12.0) -> void:
	if not S.has(n): return
	i3 = (i3 + 1) % p3.size(); var a := p3[i3]; a.stream = S[n]; a.global_position = p; a.volume_db = db; a.pitch_scale = pitch; a.unit_size = unit; a.max_distance = unit * 40.0; a.play()
func loopv(n: String, v: float, pitch := 1.0) -> void:
	var a: AudioStreamPlayer = loops[n]; a.volume_db = lerpf(a.volume_db, linear_to_db(maxf(v, 0.0005)), 0.12); a.pitch_scale = pitch
func track(n: String) -> void:
	if n == cur_track or not S.has(n): return
	cur_track = n; var o := music; music = music_b; music_b = o; music.stream = S[n]; music.volume_db = -50; music.play(); var t := create_tween().set_parallel(); t.tween_property(music, "volume_db", -7.0, 5.0); t.tween_property(o, "volume_db", -60.0, 5.0); t.chain().tween_callback(o.stop)

# ------------------------------------------------------------ grito procedural
func _refill() -> void:
	if busy: return
	if bank.real.size() < 3 or bank.filme.size() < 2: busy = true; WorkerThreadPool.add_task(_gen)
func _gen() -> void:
	while true:
		mtx.lock(); var a: int = bank.real.size(); var b: int = bank.filme.size(); mtx.unlock()
		if a >= 3 and b >= 2: break
		var k := "real" if a < 3 else "filme"; var r := synth(k, randi()); mtx.lock(); bank[k].append(r); mtx.unlock()
	busy = false
## Devolve [stream, envelope a 100 Hz].
static func synth(kind: String, seed: int) -> Array:
	var r := RandomNumberGenerator.new(); r.seed = seed; var notes: Array = []   # [t0, dur, f0, f1, f2, amp]
	var t := 0.02
	if kind == "real":   # chamado verdadeiro: assobios agudos entrecortados que aceleram e descem
		var b := r.randf_range(2750.0, 3250.0)
		for i in r.randi_range(2, 4): var d := r.randf_range(0.085, 0.12); notes.append([t, d, b * 0.80, b * r.randf_range(1.06, 1.16), b * 0.84, 0.75 + 0.08 * i]); t += d + r.randf_range(0.045, 0.085)
		t += r.randf_range(0.04, 0.12); var n := r.randi_range(6, 10); var f := b * r.randf_range(1.22, 1.36)
		for i in n: var u := i / float(n); var d := lerpf(0.082, 0.062, u); notes.append([t, d, f * 0.82, f * 1.05, f * 0.76, (1.0 - 0.55 * u * u)]); f *= r.randf_range(0.93, 0.965); t += d + lerpf(0.030, 0.048, u)
	else:   # grito longo e rasgado "de cinema"
		var b := r.randf_range(2950.0, 3350.0); var d := r.randf_range(1.5, 2.1); notes.append([t, d, b * 0.62, b, b * r.randf_range(0.50, 0.58), 1.0]); t += d
	var total := int((t + 0.05) * RATE); var by := PackedByteArray(); by.resize(total * 2); var env := PackedFloat32Array(); env.resize(int(total / 320.0) + 2)
	var ph := r.randf() * TAU; var ns := 0.0; var ns2 := 0.0; var film := kind == "filme"; var jit := 0.0; var jt := 0.0; var am := r.randf_range(58.0, 82.0); var amp_h2 := r.randf_range(0.20, 0.34); var amp_h3 := r.randf_range(0.06, 0.12)
	for nt in notes:
		var s0 := int(nt[0] * RATE); var len := int(nt[1] * RATE)
		for i in len:
			var u := i / float(len); var f: float
			if film: f = lerpf(nt[2], nt[3], smoothstep(0.0, 0.10, u)) if u < 0.10 else lerpf(nt[3], nt[4], pow((u - 0.10) / 0.90, 1.35))
			else: f = lerpf(nt[2], nt[3], sin(minf(u / 0.42, 1.0) * PI * 0.5)) if u < 0.42 else lerpf(nt[3], nt[4], (u - 0.42) / 0.58)
			if i % 48 == 0: jt = r.randf_range(-1.0, 1.0)
			jit += (jt - jit) * 0.02; f *= 1.0 + jit * (0.030 if film else 0.014); ph += TAU * f / RATE; var w := r.randf_range(-1.0, 1.0); ns += (w - ns) * 0.55; ns2 += (ns - ns2) * 0.20
			var a: float = nt[5]; if film: a *= minf(u / 0.035, 1.0) * pow(1.0 - u, 0.55) * (0.80 + 0.20 * sin(TAU * am * i / RATE))
			else: a *= pow(sin(PI * minf(u * 1.04, 1.0)), 0.55)
			var x := sin(ph) + amp_h2 * sin(2.0 * ph + 0.6) + amp_h3 * sin(3.0 * ph + 1.1); x = x * (1.0 - (0.16 if film else 0.05)) + (ns - ns2) * (0.75 if film else 0.22) * (0.6 + 0.4 * sin(ph))
			if film: x = tanh(x * 1.5) * 0.72 + 0.16 * sin(ph * 0.5) * smoothstep(0.35, 1.0, u)
			by.encode_s16((s0 + i) * 2, int(clampf(x * a * 0.58, -1, 1) * 32000.0)); var e := (s0 + i) / 320; if a > env[e]: env[e] = a
	var st := AudioStreamWAV.new(); st.format = AudioStreamWAV.FORMAT_16_BITS; st.mix_rate = RATE; st.data = by; return [st, env]
func scream(kind := "real") -> float:
	mtx.lock(); var l: Array = bank[kind]; var r = l.pop_front() if l.size() > 0 else null; mtx.unlock(); if r == null: r = synth(kind, randi())
	i2 = (i2 + 1) % p2.size(); var a := p2[i2]; a.stream = r[0]; a.volume_db = -3.0; a.pitch_scale = 1.0; a.bus = "Voz"; a.play(); scream_env = r[1]; scream_t = 0.0; _refill(); return scream_env.size() / 100.0
func jaw(dt: float) -> float:
	if scream_t < 0.0: return 0.0
	scream_t += dt; var i := int(scream_t * 100.0); if i >= scream_env.size(): scream_t = -1.0; return 0.0
	return scream_env[i]
## ambiente: chamado todo quadro
func ambient(dt: float, p: Vector3, spd: float, agl: float, tuck: float, inner: bool, night: float, rain: float, forest: float, fire: Vector3) -> void:
	var g := clampf(spd / 45.0, 0, 1.4); var k := 1.0 if inner else 0.8
	loopv("vento_baixo", (0.05 + 0.75 * pow(g, 1.3)) * k + 0.10 * clampf(agl / 200.0, 0, 1), 0.72 + 0.65 * g); loopv("vento_alto", (0.02 + 0.62 * pow(g, 1.9)) * k * (1.0 + 0.5 * tuck), 0.70 + 0.75 * g + 0.15 * tuck)
	loopv("folhas", 0.24 * forest * exp(-maxf(agl - 5.0, 0) / 40.0)); var h = World.height(p.x, p.z); var sea := clampf(1.0 - (h - 1.0) / 22.0, 0, 1) if h > -4.0 else 1.0; loopv("mar", 0.42 * sea * exp(-agl / 75.0))
	var rd := 1e9; if absf(p.x - 500.0) < 700.0 and p.z > -100.0 and p.z < 2500.0: for i in range(0, World.river.size(), 6): rd = minf(rd, World.river[i].distance_squared_to(p))
	loopv("riacho", 0.34 * exp(-sqrt(rd) / 38.0)); loopv("cachoeira", 0.95 * exp(-p.distance_to(Vector3(763, 85, 322)) / 95.0)); loopv("grilos", 0.16 * night * exp(-agl / 30.0) * (1.0 - rain)); loopv("chuva", 0.45 * rain); loopv("fogo", 0.5 * exp(-p.distance_to(fire) / 9.0) if fire != Vector3.ZERO else 0.0)
	amb_t -= dt
	if amb_t < 0.0: amb_t = randf_range(1.2, 5.0) * (1.0 + night * 2.0); if forest > 0.2 and agl < 90.0 and rain < 0.3 and night < 0.7: play3("passaro%d" % (randi() % 6), p + Vector3(randf_range(-35, 35), -minf(agl, 12) + randf_range(0, 10), randf_range(-35, 35)), -9.0, randf_range(0.85, 1.15), 9.0)
