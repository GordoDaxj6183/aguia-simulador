extends Node3D
## A aguia: fisica de voo, pouso, chao, agua, garras e traducao de tudo isso em pose procedural.
enum {FLY, LAND, PERCH, WALK, SWIM, TUMBLE}
signal event(name: String, data: Dictionary)
var rig: Node3D
var forest: Node3D; var places: Node3D; var sky: Node3D; var life: Node3D
var state := PERCH; var st := 0.0
var vel := Vector3.ZERO; var fwd := Vector3(0, 0, -1); var upv := Vector3.UP
var aim_yaw := 0.0; var aim_pitch := 0.0
var stamina := 1.0; var food := 0.85
var perk_wing := 0.0; var perk_lung := 0.0; var perk_talon := 0.0
var held = null
var speed := 0.0; var gload := 1.0; var agl := 0.0; var lift := 0.0; var bank := 0.0; var tuckv := 0.0
var perch := {}; var target := {}; var land_try := {}
var body_yaw := 0.0; var body_pitch := 0.0
var inp := {"flap": false, "dive": false, "brake": false, "l": 0.0, "f": 0.0, "talons": false, "wake": false}
var thermals: Array = []
var hop := 0.0; var spring := 0.0; var spring_v := 0.0
var a_s := Vector3.UP; var turn_s := 0.0; var pitch_s := 0.0
var foot_w := [Vector3.ZERO, Vector3.ZERO]; var foot_from := [Vector3.ZERO, Vector3.ZERO]; var foot_to := [Vector3.ZERO, Vector3.ZERO]; var foot_k := [1.0, 1.0]
var blink_t := 2.0; var blink := 0.0; var idle_t := 4.0; var rouse := 0.0; var peck := 0.0; var jaw := 0.0; var scream_t := 0.0; var throwb := 0.0
var wet := 0.0; var takeoff := 0.0; var autoflap := 0.0; var skim := 0.0; var roll_trick := 0.0; var roll_dir := 1.0
var tumble_spin := Vector3.ZERO; var stroke_prev := 0.0; var view_dir := Vector3.FORWARD; var struggle := 0.0; var eat := 0.0; var brush := 0.0
var grace := 0.0; var lock := false   # evita redecolar se o jogador pousou segurando Espaco
var assist := Vector3.ZERO; var assist_w := 0.0
var time := 0.0; var fr := 0; var near_trees: Array = []
const G := Vector3(0, -9.81, 0)

func _ready() -> void:
	rig = load("res://scripts/eagle_rig.gd").new(); add_child(rig)
	var r := RandomNumberGenerator.new(); r.seed = 77
	var c := [[-650, 1050], [150, 900], [960, 620], [-250, 350], [1500, 900], [-1700, 500], [1200, -900], [-900, 2000], [-2500, 1500], [2300, 500], [300, 1600], [-300, -900], [2000, 1700], [-2200, -200]]
	for k in c: thermals.append({"p": Vector2(k[0], k[1]), "r": r.randf_range(55, 95), "s": r.randf_range(3.6, 6.2), "top": World.height(k[0], k[1]) + r.randf_range(380, 620)})

static func dir(yaw: float, pitch: float) -> Vector3: return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
func aim() -> Vector3: return dir(aim_yaw, aim_pitch)
func flying() -> bool: return state == FLY or state == LAND or state == TUMBLE

func place(p: Dictionary, yaw := 0.0) -> void:
	perch = p; state = PERCH; st = 5.0; vel = Vector3.ZERO; body_yaw = yaw; aim_yaw = yaw; aim_pitch = 0.0; fwd = dir(yaw, 0.0); body_pitch = 1.02; spring = 0.0; _perch_pose(0.0, true)

func updraft(p: Vector3) -> float:
	var w := 0.0; var day = 1.0 - 0.75 * sky.night
	for t in thermals:
		var d: float = Vector2(p.x, p.z).distance_to(t.p)
		if d < t.r * 1.6 and p.y < t.top + 60.0: w += t.s * day * exp(-pow(d / t.r, 2.0) * 1.3) * smoothstep(t.top + 60.0, t.top - 80.0, p.y) * smoothstep(0.0, 25.0, agl)
	var n = World.normal(p.x, p.z, 26.0); var wd: Vector3 = sky.wind_v
	w += clampf(-(n.x * wd.x + n.z * wd.z) * 1.25, -0.7, 5.0) * exp(-agl / 95.0) * smoothstep(1.0, 8.0, agl)
	return w

func step(dt: float) -> void:
	time += dt; st += dt; fr += 1; grace = maxf(0.0, grace - dt)
	jaw = maxf(0.0, jaw - dt * 5.0); scream_t = maxf(0.0, scream_t - dt); wet = maxf(0.0, wet - dt * 0.03)
	food = maxf(0.0, food - dt / 1500.0 * (1.6 if state == FLY and rig.T.flap > 0.3 else 1.0))
	if not inp.flap: lock = false
	match state:
		FLY: var n := 1 + int(dt * 70.0); for i in n: if state == FLY: _fly(dt / n)
		LAND: _land(dt)
		PERCH: _perch(dt)
		WALK: _walk(dt)
		SWIM: _swim(dt)
		TUMBLE: _tumble(dt)
	speed = vel.length()
	_common(dt)
	rig.up_body = global_basis.inverse() * Vector3.UP
	rig.pose(dt)
	if held != null: held.carry(global_transform * rig.grab_pos, global_basis, vel, dt)
	# som de asa na batida pra baixo
	if stroke_prev > 0.15 and rig.stroke <= 0.15 and rig.V.flap > 0.2 and state != PERCH: event.emit("flap", {"a": rig.V.flap})
	stroke_prev = rig.stroke

# ------------------------------------------------------------------ VOO
func _fly(dt: float) -> void:
	if inp.l != 0.0: aim_yaw -= inp.l * dt * lerpf(1.35, 0.8, tuckv)
	var v := maxf(vel.length(), 0.1); var d := vel / v; var a := aim()
	if assist_w > 0.01: a = a.lerp(assist, assist_w).normalized() if a.dot(assist) > -0.9 else a
	var load: float = held.mass / 4.6 if held != null else 0.0; load *= 1.0 - 0.35 * perk_talon
	var dive: bool = inp.dive; tuckv = move_toward(tuckv, 1.0 if dive else 0.0, dt * 3.2)
	var tired := 0.45 if stamina < 0.02 else 1.0
	var flap: bool = inp.flap and not dive
	autoflap = move_toward(autoflap, 1.0 if (v < 14.0 and a.y > -0.22 and not inp.brake and not dive and lift < 1.5) else 0.0, dt * 1.6)
	var pw := maxf((1.0 if flap else 0.0) * tired, autoflap * 0.58); if takeoff > 0.0: takeoff -= dt; pw = maxf(pw, 1.0)
	if flap or takeoff > 0.0: stamina = maxf(0.0, stamina - dt / (26.0 + 16.0 * perk_lung) * (1.0 + load))
	else: stamina = minf(1.0, stamina + dt / 11.0 * (0.35 + 0.65 * smoothstep(0.0, 0.25, food)))
	rig.flap_hz = lerpf(2.35, 3.5, clampf(1.3 - v / 15.0, 0, 1)) * (1.0 + 0.12 * load)
	var fl: float = clampf(rig.V.flap, 0, 1); var beat: float = 0.35 + 1.45 * rig.down
	var w := updraft(global_position); lift = lerpf(lift, w, 1.0 - exp(-3.0 * dt))
	var gy = World.height(global_position.x, global_position.z); var wl = World.water(global_position.x, global_position.z); var hh := maxf(gy, wl); agl = global_position.y - hh
	# sustentacao limitada pela velocidade
	var vs := 7.0 * sqrt(1.0 + load) * (0.84 if inp.brake else 1.0) * (1.0 - 0.06 * perk_wing); var amax := 9.81 * minf(4.6 - 2.0 * tuckv, pow(v / vs, 2.0) * (1.0 - 0.5 * tuckv)) + fl * 7.5 * clampf(1.55 - v / 13.0, 0.0, 1.0) * tired
	d = d.normalized(); a = a.normalized(); var ang := acos(clampf(d.dot(a), -1, 1)); var per := (a - d * a.dot(d)); if per.length() < 0.02 and ang > 1.5: per = global_basis.x
	var k := lerpf(2.9, 1.9, tuckv) * (0.55 + 0.45 * clampf(v / 14.0, 0, 1)); var want := per.normalized() * minf(ang, 1.25) * k * v if ang > 0.0005 else Vector3.ZERO
	# colchao de efeito solo: rasante gostoso sem bater
	var sink := vel.y + w; skim = 0.0
	if agl < 3.2 and a.y > -0.55 and not inp.talons:
		var push := clampf((1.5 - agl) * 9.0 - sink * 3.2, 0.0, 34.0) * smoothstep(3.2, 1.2, agl) * smoothstep(5.0, 11.0, v); want += Vector3.UP * push; skim = smoothstep(3.0, 0.9, agl) if wl > -500.0 else 0.0
	elif inp.talons and agl < 2.0 and wl > -500.0 and a.y > -0.6: want += Vector3.UP * clampf((0.42 - agl) * 26.0 - sink * 5.0, 0.0, 60.0) * smoothstep(6.0, 10.0, v)
	var gp := G - d * G.dot(d); var ar := want - gp; var al := ar.length(); if al > amax: ar *= amax / al; al = amax
	gload = lerpf(gload, al / 9.81, 1.0 - exp(-8.0 * dt))
	var cd := lerpf(0.0030 * (1.0 - 0.12 * perk_wing), 0.0027, tuckv) + (0.030 if inp.brake else 0.0) + (0.0035 if inp.talons else 0.0) + 0.0016 * load + maxf(0.0, v - 27.0) * 0.00008 * (1.0 - tuckv)
	var ge := lerpf(0.42, 1.0, clampf(agl / 2.6, 0, 1)); var ci := 46.0 * ge * (1.0 - 0.55 * tuckv); var n := al / 9.81
	var drag := cd * v * v + ci * n * n / maxf(v * v, 30.0); drag = minf(drag, v / dt * 0.5)
	var th := pw * fl * beat * (84.0 + 12.0 * perk_wing) / maxf(v, 6.5) * (1.0 - 0.12 * load)
	vel += (ar + G + d * (th - drag)) * dt
	if brush > 0.0: vel *= 1.0 - minf(0.9, brush * dt * 1.6)
	var wd: Vector3 = sky.wind_v
	global_position += (vel + Vector3.UP * w + wd * 0.12 * smoothstep(2.0, 20.0, agl)) * dt
	var sea_r := Vector2(global_position.x, global_position.z).length()
	if sea_r > 5600.0: aim_yaw = lerp_angle(aim_yaw, atan2(global_position.x, global_position.z), dt * 0.8); if fmod(time, 6.0) < dt: event.emit("edge", {})
	if global_position.y > 1500.0: vel.y -= (global_position.y - 1500.0) * 0.05 * dt; vel.y = minf(vel.y, 3.0)
	# orientacao
	v = maxf(vel.length(), 0.1); d = vel / v
	a_s = a_s.lerp(ar + Vector3.UP * 1.4 * (1.0 - tuckv), 1.0 - exp(-6.5 * dt)); var aoa := clampf(0.05 + 0.30 * pow(vs / v, 2.0) * n, 0.02, 0.5) * (1.0 - tuckv) + (0.62 * clampf(1.4 - v / 22.0, 0, 1) if inp.brake else 0.0)
	var uu := (a_s - d * a_s.dot(d)); uu = uu.normalized() if uu.length() > 0.05 else upv; upv = upv.normalized().lerp(uu, 1.0 - exp(-9.0 * dt)).normalized() if upv.dot(uu) > -0.9 else (upv + global_basis.x * 0.1).normalized()
	var f2 := (d * cos(aoa) + upv * sin(aoa)).normalized(); fwd = fwd.lerp(f2, 1.0 - exp(-12.0 * dt)).normalized() if fwd.dot(f2) > -0.9 else f2
	var bz := -fwd; var bx := upv.cross(bz).normalized(); var by := bz.cross(bx); var bs := Basis(bx, by, bz)
	if roll_trick > 0.0: roll_trick = maxf(0.0, roll_trick - dt * 1.55); bs = Basis(fwd.normalized(), roll_dir * TAU * smoothstep(0.0, 1.0, 1.0 - roll_trick)) * bs
	global_basis = bs.orthonormalized(); bank = asin(clampf(-bx.y, -1, 1))
	var tr := (d.cross(a)).dot(Vector3.UP); turn_s = lerpf(turn_s, clampf(tr * 2.0, -1, 1), 1.0 - exp(-5.0 * dt)); pitch_s = lerpf(pitch_s, clampf((n - 1.0) * 0.4, -1, 1), 1.0 - exp(-6.0 * dt))
	body_yaw = atan2(-fwd.x, -fwd.z)
	# pose
	var T: Dictionary = rig.T; T.fold = 0.0; T.tuck = tuckv * clampf(0.35 + v / 45.0, 0, 1); T.flare = clampf(1.5 - v / 13.0, 0, 1) * 0.7 if inp.brake else 0.0
	T.flap = clampf(pw * (0.72 + 0.35 * clampf(1.4 - v / 14.0, 0, 1)), 0, 1.05) if pw > 0.05 else 0.0
	T.elev = 0.10 + 0.05 * sin(time * 0.7) * (1.0 - tuckv) + clampf(gload - 1.0, -0.6, 3.0) * 0.055 + 0.05 * clampf(lift * 0.2, 0, 1); T.sweep = clampf((v - 15.0) / 20.0, 0, 1) * 0.75 + 0.25 * clampf(gload - 2.0, 0, 1) * 0.3
	var jit := 0.02 * sin(time * 2.3) + 0.014 * sin(time * 5.1); T.twist_r = turn_s * 0.16 + jit - (0.25 if inp.brake else 0.0) * 0.0; T.twist_l = -turn_s * 0.16 - jit; T.asym = turn_s * 0.35 + jit; T.bend = 0.035 + 0.050 * clampf(gload, 0, 3.5) + 0.02 * load; T.droop = 0.3 * tuckv
	T.tail_spread = clampf(0.34 + 0.30 * absf(turn_s) + 0.55 * clampf(1.4 - v / 12.0, 0, 1) + (0.4 if inp.brake else 0.0) + 0.12 * clampf(lift, 0, 3), 0, 1) * (1.0 - 0.92 * tuckv) ; T.tail_pitch = -pitch_s * 0.30 + (0.50 if inp.brake else 0.0) + 0.05; T.tail_roll = -turn_s * 0.45; T.tail_yaw = turn_s * 0.3
	T.leg_out = 1.0 if inp.talons else 0.0; T.grip = (1.0 if held != null else (0.0 if inp.talons else 0.5)); if held != null: T.leg_out = 0.55
	T.flutter = clampf(v / 42.0, 0.05, 1.3) + clampf(1.0 - v / vs, 0, 1) * 0.8; T.ruffle = 0.0; T.stance = 0.0; T.neck_up = 0.0; T.crouch = 0.0
	if fr % 2 == 0: _contacts(hh, gy, wl, v)

func _contacts(hh: float, gy: float, wl: float, v: float) -> void:
	brush = 0.0; near_trees = forest.near(global_position, 9.0) if agl < 60.0 else []
	for t in near_trees:
		var p: Vector3 = t[0]
		if global_position.y > p.y or global_position.y < t[1]: continue
		var q := (p.y - global_position.y) / maxf(p.y - t[1], 1.0); var d := Vector2(p.x - global_position.x, p.z - global_position.z).length(); var trunk: float = 0.42 * t[3] * q + 0.12
		if d < trunk + 0.22 and grace > 0.0: global_position += Vector3(global_position.x - p.x, 0, global_position.z - p.z).normalized() * 0.12; continue
		if d < trunk + 0.22 and v > 5.0: _hit(Vector3(global_position.x - p.x, 0.15, global_position.z - p.z).normalized(), v); return
		var R: float = t[2] * minf(1.0, q * 1.5) if t[4] != 2 else (t[2] if q < 0.55 else 0.0)
		if d < R: brush = maxf(brush, 1.0)
	if brush > 0.0 and fr % 12 == 0: event.emit("rustle", {})
	var low := global_position.y - 0.16
	if wl > gy and low < wl:
		var down := -vel.y
		if (v > 13.0 and down < 5.0) and (held == null or held.mass < 3.3): global_position.y = wl + 0.18; vel.y = maxf(vel.y, 1.2); vel *= 0.93; event.emit("skim_hit", {}); wet = minf(1.0, wet + 0.15)
		else: _enter_swim(wl, v)
	elif low < gy:
		var n = World.normal(global_position.x, global_position.z); var im := -vel.dot(n)
		if im > 9.5 or (v > 24.0 and im > 4.5): _hit(n, v)
		elif v < 13.5 or im > 3.0: _touchdown()
		else: global_position.y = gy + 0.2; vel = vel.slide(n) * 0.97 + n * 1.0; event.emit("scrape", {})
	else:
		for s in places.perches:   # construcoes: colisao simples com telhados
			if st > 1.5 and vel.y < 0.0 and s.kind == 2 and s.p.distance_squared_to(global_position) < 0.25 and v < 10.0: _arrive(s); return

func _hit(n: Vector3, v: float) -> void:
	event.emit("crash", {"v": v}); vel = vel.bounce(n) * 0.28 + n * 2.0; if held != null and v > 14.0: drop()
	stamina *= 0.6; state = TUMBLE; st = 0.0; tumble_spin = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * clampf(v * 0.6, 4, 11)

func _tumble(dt: float) -> void:
	vel += G * dt; vel *= 1.0 - dt * 0.6; global_position += vel * dt; if tumble_spin.length() > 0.01: global_basis = (Basis(tumble_spin.normalized(), tumble_spin.length() * dt) * global_basis).orthonormalized(); tumble_spin *= 1.0 - dt * 1.1
	var T: Dictionary = rig.T; T.fold = 0.25; T.flap = 0.5; T.tuck = 0.0; T.flare = 0.5; T.leg_out = 0.6; T.ruffle = 0.8; T.flutter = 1.0; rig.flap_hz = 5.0
	var gy = World.height(global_position.x, global_position.z); var wl = World.water(global_position.x, global_position.z); agl = global_position.y - maxf(gy, wl)
	if wl > gy and global_position.y < wl + 0.1: _enter_swim(wl, vel.length()); return
	if global_position.y < gy + 0.2:
		global_position.y = gy + 0.2; if vel.y < -2.5: vel.y *= -0.3; event.emit("thud", {})
		else: _touchdown(); return
	if (st > 0.9 and agl > 5.0) or (st > 1.8 and agl > 0.8): grace = 2.0; state = FLY; st = 0.0; fwd = dir(aim_yaw, 0.0); vel = fwd * 8.0; upv = Vector3.UP; takeoff = 0.8

func _touchdown() -> void:
	lock = inp.flap; var v := vel; state = WALK; st = 0.0; vel = Vector3(v.x, 0, v.z).limit_length(6.0); body_yaw = atan2(-vel.x, -vel.z) if vel.length() > 0.5 else body_yaw; spring_v = -2.2; _plant(); event.emit("land", {"kind": 3, "v": v.length()})

# ------------------------------------------------------------------ POUSO ASSISTIDO
func find_target(view: Vector3) -> Dictionary:
	var best := {}; var bs := 0.0; var p := global_position; var rng := 40.0 + speed * 3.2
	var l: Array = []
	for s in places.perches: if s.p.distance_squared_to(p) < rng * rng: l.append(s)
	for t in forest.near(p + view * minf(rng * 0.45, 45.0), minf(rng * 0.6, 55.0)):
		if t[4] != 2: l.append({"p": t[0] - Vector3(0, 0.10 * t[3], 0), "kind": 1, "name": "Topo da árvore" if t[4] != 3 else "Tronco seco"})
	for s in l:
		var d: Vector3 = s.p - p; var L := d.length(); if L < 1.5 or L > rng: continue
		var c := d.dot(view) / L; if c < 0.72: continue
		var sc := (c - 0.70) * 4.0 + (1.0 - L / rng) * 0.6 + (0.45 if s.kind != 1 else 0.0) + (0.5 if s.name == "Seu ninho" else 0.0)
		if sc > bs: bs = sc; best = s
	if best.is_empty() or bs < 0.55:
		var q := p; var hit := false
		for i in 46:
			q += view * (0.8 + i * 0.12); if q.distance_to(p) > rng: break
			if q.y < World.height(q.x, q.z) + 0.05: hit = World.water(q.x, q.z) < -500.0; break
		if hit and World.normal(q.x, q.z).y > 0.72: best = {"p": Vector3(q.x, World.height(q.x, q.z), q.z), "kind": 3, "name": "Chão"}
	return best
func begin_land(t: Dictionary) -> void: target = t; state = LAND; st = 0.0; event.emit("approach", {})
func _land(dt: float) -> void:
	var tp: Vector3 = target.p + Vector3.UP * 0.23; var to := tp - global_position; var L := to.length()
	if inp.dive or st > 14.0: state = FLY; return
	# chega por baixo e sobe no final, como ave de verdade
	var low := clampf(L * 0.13, 0.0, 4.0) if target.kind != 3 else -clampf(L * 0.10, 0.0, 2.0); var gp := tp - Vector3(0, low, 0)
	var gh = World.ground(global_position.x, global_position.z) + 1.2; if L > 5.0: gp.y = maxf(gp.y, gh)
	var vd := clampf(L * 1.15 + 1.2, 1.5, maxf(16.0, minf(speed, 30.0))); var des := (gp - global_position).normalized() * vd
	var ac := (des - vel) * lerpf(4.6, 2.2, clampf(L / 40.0, 0, 1)); ac = ac.limit_length(38.0); vel += ac * dt; global_position += vel * dt
	var near := smoothstep(13.0, 2.0, L); var h := Vector3(vel.x, 0, vel.z); if h.length() > 0.8 and L > 1.0: body_yaw = lerp_angle(body_yaw, atan2(-h.x, -h.z), 1.0 - exp(-7.0 * dt))
	var pit := lerpf(asin(clampf(vel.normalized().y, -1, 1)) + 0.12, 0.98, near); var f := dir(body_yaw, pit); fwd = (fwd.lerp(f, 1.0 - exp(-9.0 * dt)) + f * 0.001).normalized(); upv = (upv.lerp((Vector3.UP + ac * 0.03).normalized(), 1.0 - exp(-7.0 * dt)) + Vector3.UP * 0.001).normalized(); _face()
	agl = global_position.y - World.ground(global_position.x, global_position.z)
	var T: Dictionary = rig.T; T.fold = 0.0; T.tuck = 0.0; T.flare = near; T.flap = clampf(near * 0.9 + clampf(1.0 - speed / 9.0, 0, 1) * 0.5, 0, 0.95) if L < 9.0 else 0.0; rig.flap_hz = 3.3; T.elev = 0.14 + 0.12 * near; T.sweep = 0.0; T.bend = 0.10 + 0.06 * near; T.tail_spread = 0.45 + 0.55 * near; T.tail_pitch = 0.65 * near; T.tail_roll = 0.0; T.tail_yaw = 0.0
	T.leg_out = smoothstep(15.0, 4.0, L) if held == null else 0.5; T.grip = (0.0 if held == null else 1.0); T.stance = 0.0; T.flutter = 0.5 + near; T.neck_up = near * 0.5; T.twist_l = 0.0; T.twist_r = 0.0; T.asym = 0.03 * sin(time * 3.0); tuckv = 0.0
	stamina = minf(1.0, stamina + dt * 0.05)
	if L < 0.30 or (L < 0.8 and vel.dot(to) < 0.0): _arrive(target)
func _arrive(t: Dictionary) -> void:
	lock = inp.flap; var v := vel.length(); perch = t; vel = Vector3.ZERO; st = 0.0; spring = 0.0; spring_v = -clampf(v * 0.35, 0.8, 2.6)
	if t.kind == 3: state = WALK; global_position = t.p + Vector3.UP * 0.23; _plant()
	else: state = PERCH; body_pitch = 0.98
	event.emit("land", {"kind": t.kind, "name": t.name, "v": v, "p": t.p})
func _face() -> void:
	var bz := -fwd; var bx := upv.cross(bz); bx = bx.normalized() if bx.length() > 0.02 else global_basis.x; global_basis = Basis(bx, bz.cross(bx), bz).orthonormalized(); bank = 0.0

# ------------------------------------------------------------------ POUSADA
func leap() -> void:
	if state == PERCH or state == WALK or state == SWIM:
		var a := aim(); var hi := agl > 6.0; var sw := state == SWIM; state = FLY; st = 0.0; body_yaw = aim_yaw; var f := dir(aim_yaw, maxf(aim_pitch, -0.35 if hi else 0.25)); vel = f * (6.8 if not sw else 4.5) + Vector3.UP * (2.6 if hi else 4.6); fwd = dir(aim_yaw, 0.55); upv = Vector3.UP; a_s = Vector3.UP * 9.8; takeoff = 0.7 if hi else 1.5; rig.phase = 0.02; tuckv = 0.0; global_position.y += 0.05; event.emit("takeoff", {"water": sw})
func _perch(dt: float) -> void:
	var dy := wrapf(aim_yaw - body_yaw, -PI, PI); if absf(dy) > 2.0: body_yaw += signf(dy) * dt * 2.6; hop = minf(1.0, hop + dt * 6.0) 
	else: hop = maxf(0.0, hop - dt * 5.0)
	agl = perch.p.y - World.ground(perch.p.x, perch.p.z); stamina = minf(1.0, stamina + dt / 6.0); lift = 0.0; gload = 1.0; _perch_pose(dt, false)
	if inp.flap and not lock and st > 0.35: leap()
	elif perch.kind == 2 and (absf(inp.f) + absf(inp.l) > 0.1) and st > 0.4 and agl < 1.0: state = WALK; _plant()
func _perch_pose(dt: float, snap: bool) -> void:
	spring_v += (-spring * 190.0 - spring_v * 15.0) * dt; spring += spring_v * dt; spring = clampf(spring, -0.10, 0.05)
	var eating := eat > 0.0; body_pitch = lerpf(body_pitch, 0.34 if eating else 1.04 + 0.04 * sin(time * 0.6) - rouse * 0.15, 1.0 - exp(-(5.0) * dt)) if not snap else 1.04
	var sway: float = sky.wind_v.length() * 0.004 * sin(time * 1.3) if perch.kind != 2 else 0.0; fwd = dir(body_yaw, body_pitch); upv = Vector3.UP; _face(); global_basis = Basis(global_basis.z, sway + 0.05 * hop * sin(time * 17.0)) * global_basis
	var base: Vector3 = perch.p; var f0 := dir(body_yaw, 0.0); var h := 0.232 + spring - (0.03 if eating else 0.0); global_position = base + Vector3.UP * h - f0 * 0.012 + Vector3(sway, 0, sway * 0.5) * 0.4
	var r := Vector3.UP.cross(-f0).normalized() * -1.0; r = f0.cross(Vector3.UP).normalized(); var gap: float = [0.052, 0.034, 0.058, 0.058][perch.kind]
	for i in 2:
		var s := 1.0 if i == 0 else -1.0; var up := 0.012 * maxf(0.0, sin(time * 17.0 + i * PI)) * hop; var w := base + r * gap * s + Vector3.UP * (0.0115 + up) + f0 * 0.02; var yb := Basis(Vector3.UP, body_yaw - s * 0.22); rig.foot_t[i] = global_transform.affine_inverse() * Transform3D(yb, w); foot_w[i] = w
	_rest_pose([0.24, 0.85, 0.05, 0.05][perch.kind])
func _rest_pose(grip: float) -> void:
	var T: Dictionary = rig.T; var sett := smoothstep(0.15, 0.75, st); T.fold = sett if scream_t <= 0.0 else sett * (1.0 - 0.10 * jaw); T.tuck = 0.0; T.flare = 1.0 - sett; T.flap = 0.35 * (1.0 - sett) if st < 0.4 else 0.0; T.elev = 0.1; T.sweep = 0.0; T.bend = 0.02; T.flutter = clampf(sky.wind_v.length() * 0.03, 0.05, 0.4) + 0.6 * rouse * absf(sin(time * 30.0)); T.ruffle = rouse + 0.10 + 0.25 * sky.rain
	T.tail_spread = 0.05 + 0.6 * (1.0 - sett) + 0.18 * rouse; T.tail_pitch = -0.10 - 0.02 * sin(time * 1.7) + clampf(-spring * 3.0, -0.2, 0.3); T.tail_yaw = 0.05 * sin(time * 0.4); T.tail_roll = 0.0; T.leg_out = 0.6; T.stance = 1.0; T.grip = grip; T.neck_up = 1.0 - 0.8 * float(eat > 0.0); T.twist_l = 0.0; T.twist_r = 0.0; T.asym = 0.0; T.droop = 0.0; rig.V.stance = 1.0

# ------------------------------------------------------------------ CHAO
func _plant() -> void:
	for i in 2: foot_w[i] = _home(i); foot_k[i] = 1.0
func _home(i: int, lead := 0.0) -> Vector3:
	var f0 := dir(body_yaw, 0.0); var r := f0.cross(Vector3.UP).normalized(); var p := global_position + r * 0.062 * (1.0 if i == 0 else -1.0) + f0 * 0.02 + Vector3(vel.x, 0, vel.z) * lead; p.y = World.height(p.x, p.z) + 0.0115
	if perch.has("kind") and perch.kind == 2 and Vector2(p.x - perch.p.x, p.z - perch.p.z).length() < 1.6 and perch.p.y > p.y: p.y = perch.p.y + 0.0115
	return p
func _walk(dt: float) -> void:
	var mv := Vector2(inp.l, inp.f); var run: bool = inp.dive; var tgt := Vector3.ZERO
	if eat <= 0.0 and st > 0.25 and mv.length() > 0.1:
		var wd := (dir(aim_yaw, 0.0) * mv.y + dir(aim_yaw, 0.0).cross(Vector3.UP).normalized() * mv.x).normalized(); body_yaw = lerp_angle(body_yaw, atan2(-wd.x, -wd.z), 1.0 - exp(-6.0 * dt)); tgt = dir(body_yaw, 0.0) * (3.1 if run else 0.95)
	vel = vel.lerp(tgt, 1.0 - exp(-(4.0 if st > 0.8 else 2.0) * dt)); vel.y = 0.0; var np := global_position + vel * dt
	if World.normal(np.x, np.z).y < 0.55: np = global_position
	if World.water(np.x, np.z) > World.height(np.x, np.z) + 0.16: _enter_swim(World.water(np.x, np.z), 0.0); return
	global_position.x = np.x; global_position.z = np.z; spring_v += (-spring * 170.0 - spring_v * 13.0) * dt; spring = clampf(spring + spring_v * dt, -0.10, 0.06)
	var sp := vel.length(); agl = 0.0; lift = 0.0; gload = 1.0; stamina = minf(1.0, stamina + dt / 7.0); var rate := lerpf(5.2, 9.0, clampf(sp / 3.0, 0, 1)); var gy := 0.0
	for i in 2:
		var h := _home(i, 0.09 + sp * 0.012); if foot_k[i] >= 1.0 and foot_k[1 - i] > 0.62 and foot_w[i].distance_to(h) > 0.055 + sp * 0.022: foot_from[i] = foot_w[i]; foot_k[i] = 0.0; if sp > 0.3: event.emit("step", {})
		if foot_k[i] < 1.0: foot_k[i] = minf(1.0, foot_k[i] + dt * rate); foot_to[i] = h; var e := smoothstep(0.0, 1.0, foot_k[i]); foot_w[i] = foot_from[i].lerp(h, e) + Vector3.UP * sin(foot_k[i] * PI) * (0.045 + 0.03 * sp)
		gy += _home(i).y * 0.5
	var wob := (float(foot_k[0] < 1.0) * sin(foot_k[0] * PI) - float(foot_k[1] < 1.0) * sin(foot_k[1] * PI)); turn_s = lerpf(turn_s, wob, 1.0 - exp(-10.0 * dt)); global_position.y = lerpf(global_position.y, gy + 0.222 + spring + absf(turn_s) * 0.012, 1.0 - exp(-18.0 * dt))
	var eating := eat > 0.0; body_pitch = lerpf(body_pitch, 0.18 if eating else lerpf(0.86, 0.42, clampf(sp / 2.5, 0, 1)), 1.0 - exp(-6.0 * dt)); fwd = dir(body_yaw, body_pitch); upv = Vector3.UP; _face(); global_basis = Basis(dir(body_yaw, 0), -turn_s * 0.13) * global_basis
	for i in 2: var n = World.normal(foot_w[i].x, foot_w[i].z); var yb := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, body_yaw - (0.18 if i == 0 else -0.18)) * Basis(Vector3.RIGHT, -0.7 * sin(foot_k[i] * PI) if foot_k[i] < 1.0 else 0.0); rig.foot_t[i] = global_transform.affine_inverse() * Transform3D(yb, foot_w[i])
	_rest_pose(0.0); rig.T.neck_up = 0.75 - 0.5 * clampf(sp / 3.0, 0, 1) if not eating else 0.0
	if sp > 1.6: rig.T.fold = 0.55; rig.T.flap = 0.25; rig.flap_hz = 4.2; rig.T.elev = 0.3
	if inp.flap and not lock and st > 0.3: leap()

# ------------------------------------------------------------------ AGUA
func _enter_swim(wl: float, v: float) -> void:
	state = SWIM; st = 0.0; vel = Vector3(vel.x, 0, vel.z).limit_length(4.0); global_position.y = wl; wet = 1.0; event.emit("splash", {"v": v}); perch = {"p": Vector3(0, wl, 0), "kind": 3, "name": ""}
func _swim(dt: float) -> void:
	var wl = World.water(global_position.x, global_position.z); var gy = World.height(global_position.x, global_position.z); agl = 0.0; wet = 1.0; lift = 0.0; gload = 1.0
	if wl < -500.0 or gy > wl - 0.14: state = WALK; st = 0.0; _plant(); event.emit("shake", {}); rouse = 1.4; return
	var row: bool = inp.f > 0.1 or inp.flap; body_yaw = lerp_angle(body_yaw, aim_yaw - inp.l * 0.7, 1.0 - exp(-1.8 * dt)); rig.flap_hz = 1.15
	var f0 := dir(body_yaw, 0.0); vel += f0 * (4.6 * rig.down * rig.V.flap if row else 0.0) * dt; vel *= 1.0 - dt * 0.75; vel.y = 0.0; global_position += vel * dt; global_position.y = lerpf(global_position.y, wl + 0.015 + 0.03 * sin(time * 1.7) + 0.05 * rig.down * rig.V.flap, 1.0 - exp(-6.0 * dt))
	fwd = dir(body_yaw, 0.26 + 0.05 * sin(time * 1.4)); upv = Vector3.UP; _face(); stamina = minf(1.0, stamina + dt / 14.0)
	var T: Dictionary = rig.T; T.fold = 0.0 if row else 0.35; T.flap = 0.85 if row else 0.0; T.elev = 0.22; T.tuck = 0.0; T.flare = 0.0; T.sweep = 0.2; T.bend = 0.08; T.tail_spread = 0.3; T.tail_pitch = 0.15; T.leg_out = 0.35; T.grip = 1.0 if held != null else 0.3; T.stance = 0.0; T.flutter = 0.1; T.neck_up = 0.5; T.ruffle = 0.0; T.tail_roll = 0.0; T.tail_yaw = 0.0; T.twist_l = 0.0; T.twist_r = 0.0; T.asym = 0.0
	if row and fr % 22 == 0: event.emit("row", {})
	if inp.flap and st > 1.0 and (held == null or held.mass < 3.3):
		hop += dt; if hop > 0.9: hop = 0.0; leap()
	else: hop = 0.0

# ------------------------------------------------------------------ comum: cabeca, olho, bico, comer
func _common(dt: float) -> void:
	blink_t -= dt; if blink_t < 0.0: blink_t = randf_range(1.6, 6.0) * (0.5 if tuckv > 0.5 else 1.0); blink = 1.0
	blink = maxf(0.0, blink - dt * 4.5); rig.T.blink = clampf(blink * 2.0, 0, 1) if tuckv < 0.7 or speed < 34.0 else 0.75   # terceira palpebra protege no mergulho
	if state == PERCH or state == WALK:
		idle_t -= dt; if idle_t < 0.0: idle_t = randf_range(9, 24); if rouse <= 0.0 and vel.length() < 0.3 and eat <= 0.0: rouse = 1.0; event.emit("rouse", {})
	rouse = maxf(0.0, rouse - dt * 0.85); rig.T.jaw = maxf(jaw, 0.8 * absf(sin(peck * 9.0)) if eat > 0.0 else 0.0)
	var vd := view_dir
	if state == PERCH or state == WALK:
		rig.head_direct = 0.0
		if eat > 0.0: peck += dt; rig.look_yaw = 0.25 * sin(peck * 2.1); rig.look_pitch = -1.25 + 0.55 * maxf(0.0, sin(peck * 3.3)); rig.look_roll = 0.3 * sin(peck * 5.0)
		else: rig.look_yaw = clampf(wrapf(atan2(-vd.x, -vd.z) - body_yaw, -PI, PI), -2.7, 2.7); rig.look_pitch = clampf(asin(clampf(vd.y, -1, 1)), -1.25, 1.1) + throwb * 0.7; rig.look_roll = 0.0
	else:
		rig.head_direct = 1.0; var vv := vd; var c := vv.angle_to(fwd); if c > 1.5: vv = fwd.normalized().slerp(vv.normalized(), 1.5 / c) if c < 3.1 else fwd
		var u := (Vector3.UP * (1.0 - smoothstep(0.75, 0.97, absf(vv.y))) + global_basis.y * smoothstep(0.7, 0.95, absf(vv.y))).normalized(); if absf(u.dot(vv)) > 0.99: u = global_basis.y
		if absf(u.dot(vv)) < 0.995: rig.head_q = (global_basis.inverse() * Basis.looking_at(vv, u.lerp(global_basis.y, 0.25).normalized())).get_rotation_quaternion() * Quaternion(Vector3.RIGHT, throwb * 0.5)
	throwb = move_toward(throwb, 1.0 if jaw > 0.25 else 0.0, dt * 5.0); rig.mf.set_shader_parameter("wet", wet)
func scream(env: float) -> void: jaw = maxf(jaw, env)
func drop() -> void:
	if held != null: var h = held; held = null; h.release(vel); event.emit("drop", {})
