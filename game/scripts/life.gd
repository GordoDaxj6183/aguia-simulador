extends Node3D
## Toda a fauna (e gente): agentes leves desenhados com MultiMesh; so os proximos (ou os que a visao alcanca) sao atualizados todo quadro.
signal event(name: String, d: Dictionary)
class Agent:
	var k: String; var g: String; var p: Vector3; var v := Vector3.ZERO; var yaw := 0.0; var pitch := 0.0; var roll := 0.0; var ph := randf() * TAU; var am := 0.0; var ax := 0.0
	var st := 0; var t := 0.0; var home := Vector3.ZERO; var hr := 30.0; var mass := 1.0; var sc := 1.0; var glow := 0.0; var on := true; var held := false; var dep := 0.5; var dept := 0.5; var a := randf() * TAU; var mate = null; var wl := 0.0; var acc := 0.0; var dead := false; var life = null; var b := Basis.IDENTITY; var strug := 0.0; var fy := 0.0
	func carry(pt: Vector3, bs: Basis, vel: Vector3, dt: float) -> void:
		held = true; strug = maxf(0.0, strug - dt * 0.22); ph += dt * (9.0 + 26.0 * strug); am = 0.25 + 1.1 * strug; var fish := g in ["truta", "salmao", "salmaorei"]
		b = bs * Basis(Vector3(0, 0, 1), 0.25 * strug * sin(ph * 0.7)) * Basis(Vector3.RIGHT, -0.10 if fish else -0.45) * Basis(Vector3.UP, 0.18 * strug * sin(ph)); p = pt - bs.y * ({"truta": 0.052, "salmao": 0.085, "salmaorei": 0.118, "coelho": 0.185, "rato": 0.03, "pato": 0.115}.get(g.trim_suffix("_p"), 0.1)) * sc
	func release(vel: Vector3) -> void: held = false; st = 9; v = vel * 0.9; fy = p.y; t = 0.0
var L: Array[Agent] = []; var G := {}; var eagle: Node3D; var places: Node3D; var sky: Node3D; var forest: Node3D; var fx: Node3D
const PREY := {"coelho": 1.5, "rato": 0.05, "truta": 1.1, "salmao": 2.9, "salmaorei": 6.2, "pato": 1.2}
const VIS := {"rato": 60.0, "coelho": 230.0, "truta": 190.0, "salmao": 230.0, "salmaorei": 270.0, "gaivota": 520.0, "gaivota_p": 300.0, "corvo": 420.0, "corvo_p": 260.0, "pato": 380.0, "pato_p": 330.0, "pescadora": 700.0, "pescadora_p": 400.0, "cervo": 420.0, "corca": 420.0, "urso": 520.0, "orca": 2600.0, "pescador": 330.0, "observador": 330.0, "morador": 330.0, "filhote": 160.0}
var fr := 0; var mob_cd := 80.0; var mob_t := 0.0; var scream_p := 0.0; var rng := RandomNumberGenerator.new(); var respawn: Array = []; var focus = null
var chick_scale := 1.0

func _grp(n: String, cap: int, kind: int, gait: float, ln: float, shine := 0.0, glow := Color(1.0, 0.55, 0.12)) -> void:
	var m: ShaderMaterial = World.mat("animal", {"kind": kind, "gait": gait, "len": ln, "shine": shine, "glow_col": Vector3(glow.r, glow.g, glow.b)}); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = World.load_mesh(n, {"animal": m}); mm.instance_count = cap; mm.visible_instance_count = 0
	for i in cap: mm.set_instance_color(i, Color.WHITE)
	mm.custom_aabb = AABB(Vector3(-9000, -100, -9000), Vector3(18000, 2500, 18000)); var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.custom_aabb = mm.custom_aabb; add_child(i); G[n] = {"mm": mm, "n": 0, "cap": cap}
func add(k: String, p: Vector3, hr := 30.0) -> Agent:
	var a := Agent.new(); a.k = k; a.g = k; a.p = p; a.home = p; a.hr = hr; a.yaw = rng.randf() * TAU; a.mass = PREY.get(k, 1.0); a.t = rng.randf_range(0, 4); a.life = self; a.glow = 1.0 if PREY.has(k) else 0.25; L.append(a); return a
func meadow(c: Vector3, r0: float, r1: float) -> Vector3:
	for i in 60:
		var a := rng.randf() * TAU; var r := lerpf(r0, r1, sqrt(rng.randf())); var x := c.x + cos(a) * r; var z := c.z + sin(a) * r; var h = World.height(x, z)
		if h > 4.5 and h < 330.0 and World.ctl(x, z).r < 0.22 and World.normal(x, z).y > 0.90 and World.water(x, z) < -500: return Vector3(x, h, z)
	return Vector3.INF
func setup() -> void:
	rng.seed = 2024
	_grp("coelho", 80, 0, 1.0, 0.40); _grp("rato", 60, 0, 1.0, 0.10); _grp("truta", 120, 2, 0, 0.46, 0.8, Color(0.3, 0.9, 1.0)); _grp("salmao", 80, 2, 0, 0.74, 0.85, Color(0.35, 0.85, 1.0)); _grp("salmaorei", 20, 2, 0, 1.02, 0.7, Color(1.0, 0.5, 0.2)); _grp("gaivota", 60, 1, 0, 0.56); _grp("gaivota_p", 40, 1, 0, 0.56); _grp("corvo", 24, 1, 0, 0.5); _grp("corvo_p", 24, 1, 0, 0.5); _grp("pescadora", 4, 1, 0, 0.57); _grp("pescadora_p", 4, 1, 0, 0.57); _grp("pato", 40, 1, 0, 0.56); _grp("pato_p", 40, 1, 0, 0.56)
	_grp("cervo", 12, 0, 0.0, 1.5); _grp("corca", 26, 0, 0.0, 1.5); _grp("urso", 5, 0, 0.0, 1.8); _grp("orca", 8, 3, 0, 6.5, 0.95); _grp("pescador", 6, 4, 0.0, 1.8); _grp("observador", 4, 4, 0.0, 1.8); _grp("morador", 8, 4, 0.0, 1.8); _grp("filhote", 2, 0, 0.0, 0.3)
	for c in [[-650, 1150, 26, 380], [960, 640, 9, 110], [-250, 350, 12, 210], [250, 2150, 6, 230], [1050, 60, 8, 260], [-560, 1250, 7, 140]]:
		for i in c[2]: var p := meadow(Vector3(c[0], 0, c[1]), 10, c[3]); if p != Vector3.INF: add("coelho", p, 24).sc = rng.randf_range(0.88, 1.15); if i % 2 == 0: var q := meadow(p, 5, 60); if q != Vector3.INF: add("rato", q, 8)
	for i in 5: var c := meadow(Vector3([-700, -200, 980, -500, 1080][i], 0, [900, 380, 760, 1500, 100][i]), 20, 200); if c != Vector3.INF: for j in rng.randi_range(3, 5): var p := meadow(c, 3, 26); if p != Vector3.INF: add("cervo" if j == 0 else "corca", p, 40).sc = rng.randf_range(0.9, 1.05)
	# peixes: lago, rio e baias
	for i in 9: var a := i * 0.7; var c := Vector3(World.lake.x + cos(a) * World.lake.rx * 0.62, 118, World.lake.z + sin(a) * World.lake.rz * 0.62); for j in 7: var f := add("truta" if j < 5 else "salmao", c + Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9)), 34); f.wl = 118.0; f.home = c; f.sc = rng.randf_range(0.85, 1.2)
	for i in range(18, World.river.size() - 6, 11): var r = World.river[i]; if r.y > 0.3: for j in 2: var f := add("salmao" if (i + j) % 3 else "truta", r + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)), World.river_w[i] * 0.55); f.wl = r.y; f.home = r; f.sc = rng.randf_range(0.8, 1.05)
	for c in [[120, 2560], [330, 2620], [-3560, 1750], [-3450, 300], [-3300, -700], [900, 3000], [-900, 2900], [3050, 400], [2600, 2900]]:
		var c3 := _sea(c[0], c[1]); if c3 != Vector3.INF: for j in 7: var f := add("salmaorei" if j == 0 else "salmao", c3 + Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-10, 10)), 40); f.wl = 0.0; f.home = c3
	for i in 14: var a := i / 14.0 * TAU; add("pato", Vector3(World.lake.x + cos(a) * World.lake.rx * (0.80 - 0.12 * (i % 3)), 118, World.lake.z + sin(a) * World.lake.rz * (0.80 - 0.12 * (i % 3))), 26).wl = 118.0
	var cais: Vector3 = World.poi.get("cais", Vector3(300, 1, 2300))
	for i in 16: var g := add("gaivota", cais + Vector3(rng.randf_range(-40, 40), rng.randf_range(12, 34), rng.randf_range(-40, 40)), 55); g.home = cais + Vector3(0, 22, 20)
	for i in 14: var g := add("gaivota", Vector3(-3350, 60, 560) + Vector3(rng.randf_range(-50, 50), rng.randf_range(0, 30), rng.randf_range(-50, 50)), 80); g.home = Vector3(-3350, 68, 560)
	for i in 6: var g := add("gaivota", Vector3(0, 30, 0), 26); g.mate = "barco"; g.p = Vector3(900 + i * 4, 16, 3000)
	for i in eagle.thermals.size(): if i % 2 == 0: var th: Dictionary = eagle.thermals[i]; for j in 2: var g := add("gaivota" if i % 4 else "corvo", Vector3(th.p.x + 20 * j, th.top - 130, th.p.y), th.r * 0.45); g.home = Vector3(th.p.x, th.top - 130 - j * 40, th.p.y); g.mate = "termica"
	for i in 4: var q: Dictionary = places.perches[(i * 5 + 3) % places.perches.size()]; if q.kind == 2 or q.name == "Cais": var g := add("gaivota", q.p, 40); g.g = "gaivota_p"; g.st = 1; g.home = q.p
	for c in [[200, 700], [1200, 300], [-1200, 1300]]: var near: Array = forest.near(Vector3(c[0], 0, c[1]), 160); if near.size() > 3: for j in 3: var tr: Array = near[(j * 7) % near.size()]; var q := add("corvo", tr[0] + Vector3(0, 0.05, 0), 60); q.g = "corvo_p"; q.st = 1
	for c in [[World.lake.x, 118.0, World.lake.z, 210.0], [cais.x + 60, 0.0, cais.z + 180, 200.0]]: var o := add("pescadora", Vector3(c[0] + 60, c[1] + 48, c[2]), c[3]); o.home = Vector3(c[0], c[1], c[2]); o.wl = c[1]; o.t = 12.0
	var rb := 0
	for i in range(30, World.river.size() - 30, 5):
		var r = World.river[i]; if r.z > 420 + rb * 520 and rb < 3 and r.y > 0.5: var s = World.river[i + 1] - r; var sd := Vector3(-s.z, 0, s.x).normalized(); var p = r + sd * (World.river_w[i] + 1.0) * (1 if rb % 2 else -1); p.y = World.height(p.x, p.z); add("urso", p, 16).home = p; rb += 1
	for i in 4: var o := add("orca", Vector3.ZERO, 0); o.a = -i * 0.0065; o.t = i * 2.7; o.dep = (i % 2) * 9.0 - 4.0; o.sc = 1.0 if i != 2 else 0.62
	var cd: Vector3 = World.poi.get("cais_dir", Vector3(0, 0, 1)); _man("pescador", cais + cd * 4.6 + Vector3(0, 0.0, 0), atan2(-cd.x, -cd.z)); _man("pescador", cais - cd * 9.0 + cd.cross(Vector3.UP) * 0.7, atan2(cd.z, -cd.x))
	var m: Vector3 = World.poi.mirante; _man("observador", _g(m.x + 6, m.z + 5), 0); _man("observador", _g(World.poi.vila.x + 2, World.poi.vila.z + 4), 0); _man("observador", _g(World.poi.acampamento.x + 5, World.poi.acampamento.z - 3), 1.0)
	for i in 5: var V: Vector3 = World.poi.vila if i < 3 else World.poi.vila2; var h := add("morador", _g(V.x + rng.randf_range(-18, 18), V.z + rng.randf_range(-18, 18)), 17); h.home = Vector3(V.x, 0, V.z)
	for i in 2: var c := add("filhote", places.nest_pos + Vector3(-0.26 + 0.5 * i, -0.02, 0.10 - 0.25 * i), 0); c.st = i
func _g(x: float, z: float) -> Vector3: return Vector3(x, World.height(x, z), z)
func _man(k: String, p: Vector3, yaw: float) -> void: var h := add(k, p, 0); h.yaw = yaw; h.st = 5
func _sea(x: float, z: float) -> Vector3:
	for r in range(0, 900, 20): for a in 12: var q := Vector3(x + cos(a * 0.52) * r, 0, z + sin(a * 0.52) * r); var h = World.height(q.x, q.z); if h < -3.0 and h > -26.0: return q
	return Vector3.INF

func scream(p: Vector3) -> void:
	scream_p = 1.0; if mob_t > 0.0: mob_t = 0.0; event.emit("mob_end", {})
	for a in L:
		var d := a.p.distance_to(p)
		if a.k == "pescadora" and d < 60.0 and a.mate != null and a.mate is Agent: _osprey_drop(a)
		elif a.k == "coelho" and d < 70.0 and a.st < 2: a.st = 1; a.t = 2.2
		elif a.k == "gaivota" and d < 45.0: a.v += (a.p - p).normalized() * 9.0
		elif a.k == "filhote" and d < 60.0: a.t = 0.0

func step(dt: float, cam: Vector3, look: Vector3, zoom: float, vis: float) -> void:
	fr += 1; for n in G: G[n].n = 0
	var ep := eagle.global_position; var fly: bool = eagle.flying(); mob_cd -= dt; mob_t = maxf(0.0, mob_t - dt); scream_p = maxf(0.0, scream_p - dt)
	for i in range(respawn.size() - 1, -1, -1):
		respawn[i].t -= dt; var a: Agent = respawn[i].a
		if respawn[i].t < 0.0:
			if a.k in ["coelho", "rato"]:
				var q := meadow(ep, 170, 420); if q == Vector3.INF: q = a.home
				a.p = q; a.home = q
			else: a.p = a.home
			if a.p.distance_to(ep) < 60.0: continue
			a.on = true; a.dead = false; a.st = 0; a.held = false; a.g = a.k; a.dep = 1.0; a.strug = 0.0; a.pitch = 0.0; a.roll = 0.0; respawn.remove_at(i)
	for i in L.size():
		var a := L[i]; if not a.on: continue
		var d := a.p.distance_to(ep); var dc := a.p.distance_to(cam); var R: float = VIS[a.g] * zoom; var seen := dc < R and (dc < 25.0 or (a.p - cam).dot(look) > -0.1 * dc)
		if not a.held:
			if d < 260.0 or seen or a.k in ["pescadora", "orca"]: _agent(a, dt + a.acc, d, ep, fly); a.acc = 0.0
			else:
				a.acc += dt; if (i + fr) % 14 == 0: _agent(a, a.acc, d, ep, fly); a.acc = 0.0
		if seen:
			var g: Dictionary = G[a.g]; if g.n >= g.cap: continue
			var bs := a.b if a.held or a.st == 9 else Basis(Vector3.UP, a.yaw) * Basis(Vector3.RIGHT, a.pitch) * Basis(Vector3(0, 0, 1), a.roll); g.mm.set_instance_transform(g.n, Transform3D(bs.scaled_local(Vector3.ONE * a.sc), a.p)); g.mm.set_instance_custom_data(g.n, Color(a.ph, a.am, a.ax, a.glow)); g.n += 1
	for n in G: G[n].mm.visible_instance_count = G[n].n
	if mob_cd < 0.0 and fly and eagle.agl < 130.0 and sky.night < 0.5:
		var c := 0; for a in L: if a.k == "corvo" and a.st == 1 and a.p.distance_to(ep) < 260.0 and c < 3: a.st = 3; a.g = "corvo"; c += 1
		if c > 0: mob_t = 24.0; mob_cd = randf_range(170, 320); event.emit("mob", {})
		else: mob_cd = 12.0

func _wander(a: Agent, dt: float, sp: float, rate: float) -> void:
	var to := a.home - a.p; to.y = 0; if to.length() > a.hr: a.a = lerp_angle(a.a, atan2(-to.x, -to.z), 1.0 - exp(-rate * 2.0 * dt))
	else: a.a += randf_range(-1, 1) * rate * dt * 3.0
	a.yaw = lerp_angle(a.yaw, a.a, 1.0 - exp(-3.0 * dt)); a.p += Vector3(-sin(a.yaw), 0, -cos(a.yaw)) * sp * dt

func _agent(a: Agent, dt: float, d: float, ep: Vector3, fly: bool) -> void:
	dt = minf(dt, 0.4); a.t -= dt; var espd: float = eagle.speed
	if a.st == 9: _fall(a, dt); return
	match a.k:
		"coelho", "rato":
			var small := a.k == "rato"; var see := (30.0 if espd < 17.0 else (20.0 if espd < 26.0 else 12.0)) * (0.5 if small else 1.0) * (1.0 if fly else 0.8)
			if a.dead: a.p.y = World.height(a.p.x, a.p.z) + 0.05; return
			var o0 := a.p
			if d < see and a.st != 2 and eagle.held != a: a.st = 2; a.t = randf_range(3.5, 6.0); a.a = atan2(ep.x - a.p.x, ep.z - a.p.z) + randf_range(-0.6, 0.6)
			elif d < see * 2.0 and a.st == 0 and randf() < dt * 0.8: a.st = 1; a.t = randf_range(1.0, 2.5)
			match a.st:
				0:
					a.ax = lerpf(a.ax, -0.75 if fmod(a.a * 7.0 + a.t, 3.0) < 1.6 else 0.0, 1.0 - exp(-6 * dt)); a.am = move_toward(a.am, 0.0, dt * 4.0)
					if a.t < 0.0: a.t = randf_range(1.2, 5.0); a.st = 4; a.dep = randf_range(0.35, 1.0); a.a += randf_range(-1.2, 1.2); var to := a.home - a.p; if Vector2(to.x, to.z).length() > a.hr: a.a = atan2(-to.x, -to.z)
				4: a.am = 0.7; a.ph += dt * 13.0; a.ax = 0.1; a.yaw = lerp_angle(a.yaw, a.a, 1.0 - exp(-8 * dt)); a.p += Vector3(-sin(a.yaw), 0, -cos(a.yaw)) * (1.9 if not small else 0.8) * dt; a.dep -= dt; if a.dep < 0.0: a.st = 0
				1: a.ax = lerpf(a.ax, 0.45, 1.0 - exp(-10 * dt)); a.am = move_toward(a.am, 0, dt * 5); if a.t < 0.0: a.st = 0; a.t = 2.0
				2:
					a.am = 1.05; a.ph += dt * 21.0; a.ax = 0.15; var zz := sin(a.t * 5.5) * 0.85; a.yaw = lerp_angle(a.yaw, a.a + zz, 1.0 - exp(-9 * dt)); var np := a.p + Vector3(-sin(a.yaw), 0, -cos(a.yaw)) * (8.8 if not small else 3.0) * dt
					if World.water(np.x, np.z) > -500.0 or World.normal(np.x, np.z).y < 0.7: a.a += 2.2
					else: a.p = np
					if a.t < 0.0: a.st = 0; a.t = 3.0; a.home = a.p
			a.p.y = World.height(a.p.x, a.p.z); a.v = ((a.p - o0) / maxf(dt, 0.001)).limit_length(10.0); var n = World.normal(a.p.x, a.p.z); a.pitch = lerpf(a.pitch, asin(clampf(n.x * -sin(a.yaw) + n.z * -cos(a.yaw), -0.6, 0.6)) * -1.0, 1.0 - exp(-8 * dt))
		"truta", "salmao", "salmaorei":
			if a.st == 3:   # salto
				a.v.y -= 9.8 * dt; a.p += a.v * dt; a.pitch = atan2(a.v.y, Vector2(a.v.x, a.v.z).length()); a.ph += dt * 25.0; a.am = 1.0
				if a.p.y < a.wl - 0.1 and a.v.y < 0.0: a.st = 0; a.dep = 0.4; a.dept = 0.4; a.pitch = 0.0; a.t = randf_range(8, 40); if d < 260.0: fx.splash(Vector3(a.p.x, a.wl, a.p.z), 0.5); if d < 120.0: Sfx.play3("agua%d" % (randi() % 3), a.p, -8, 1.3, 9)
				return
			var sp := 1.1 + 0.5 * sin(a.a * 3.0); if d < 11.0 and espd < 8.5 and fly and eagle.st > 2.0: a.dept = 1.9; sp = 4.5
			elif a.t < 0.0:
				a.t = randf_range(5, 22); a.dept = randf_range(0.10, 0.42) if randf() < 0.72 else randf_range(0.6, 1.4)
				if randf() < 0.30 and d < 320.0: fx.ring(Vector3(a.p.x, a.wl, a.p.z), 1.6)
				if randf() < 0.10 and a.dep < 0.7: a.st = 3; a.v = Vector3(-sin(a.yaw), 0, -cos(a.yaw)) * 2.6 + Vector3.UP * randf_range(3.4, 4.6); a.p.y = a.wl; if d < 260.0: fx.splash(a.p, 0.35)
			var o := a.p; _wander(a, dt, sp, 0.7); var bed = World.height(a.p.x, a.p.z); if bed > a.wl - 0.75: a.p = o; a.a += 1.4 * dt * 8.0
			a.dep = move_toward(a.dep, minf(a.dept, a.wl - bed - 0.35), dt * 0.8); a.p.y = a.wl - a.dep; a.ph += dt * (4.0 + sp * 3.0); a.am = 0.35 + 0.12 * sp; a.pitch = 0.0; a.roll = 0.0
		"pato":
			if a.st == 0:
				a.g = "pato_p"; _wander(a, dt, 0.35, 0.5); if World.height(a.p.x, a.p.z) > a.wl - 0.4: a.a += dt * 5.0
				a.p.y = a.wl - 0.015 + 0.012 * sin(a.t * 2.0); a.am = 0.0; a.pitch = 0.0; a.roll = 0.0
				if d < (26.0 if espd < 22.0 else 15.0) or (scream_p > 0.0 and d < 45.0): a.st = 1; a.t = randf_range(9, 15); a.v = (a.p - ep).normalized() * 6.0; a.v.y = 3.0; a.g = "pato"; fx.splash(a.p, 0.6); Sfx.play3("pato", a.p, -4, randf_range(0.9, 1.1), 14)
			else:
				var c := a.home + Vector3(cos(a.t * 0.5 + a.ph * 0.0) * 90.0, 26.0 if a.t > 3.0 else 0.3, sin(a.t * 0.5) * 70.0); var w := (c - a.p).normalized() * 13.0; if d < 16.0: w = (a.p - ep).normalized() * 15.0 + Vector3(0, 2, 0)
				_flap(a, w, dt, 2.2, 15.0, 0.85); a.p.y = maxf(a.p.y, World.ground(a.p.x, a.p.z) + 0.1); if a.t < 0.0 and a.p.y < a.wl + 1.2 and World.water(a.p.x, a.p.z) > -500.0: a.st = 0; a.g = "pato_p"; a.yaw = atan2(-a.v.x, -a.v.z); a.a = a.yaw; fx.splash(Vector3(a.p.x, a.wl, a.p.z), 0.7)
				elif a.t < -14.0: a.t = 5.0
		"gaivota", "corvo": _bird(a, dt, d, ep, fly)
		"pescadora": _osprey(a, dt, d, ep)
		"cervo", "corca":
			var near = d < (13.0 if eagle.speed < 16.0 else 9.0) and eagle.agl < 9.0
			if near and a.st != 2: a.st = 2; a.t = randf_range(3, 5); a.a = atan2(ep.x - a.p.x, ep.z - a.p.z)
			if a.st == 2:
				a.am = 0.85; a.ph += dt * 13.0; a.yaw = lerp_angle(a.yaw, a.a, 1.0 - exp(-5 * dt)); var np := a.p + Vector3(-sin(a.yaw), 0, -cos(a.yaw)) * 9.0 * dt; if World.water(np.x, np.z) < -500.0: a.p = np
				else: a.a += dt * 6.0
				a.ax = 0.15; if a.t < 0.0: a.st = 0; a.home = a.p
			elif a.st == 1:
				a.am = lerpf(a.am, 0.42, 1.0 - exp(-4 * dt)); a.ph += dt * 4.4; _wander(a, dt, 0.8, 0.5); a.ax = lerpf(a.ax, 0.0, 1.0 - exp(-3 * dt)); if a.t < 0.0: a.st = 0; a.t = randf_range(5, 14)
			else: a.am = lerpf(a.am, 0.0, 1.0 - exp(-4 * dt)); a.ax = lerpf(a.ax, 0.10 if d < 45.0 or a.t < 1.5 else -1.35 + 0.08 * sin(a.t * 3.0), 1.0 - exp(-2.5 * dt)); if a.t < 0.0: a.st = 1; a.t = randf_range(2, 6)
			a.p.y = World.height(a.p.x, a.p.z)
		"urso":
			if a.st == 1:
				a.am = lerpf(a.am, 0.40, 1.0 - exp(-3 * dt)); a.ph += dt * 3.2; _wander(a, dt, 0.7, 0.4); a.ax = 0.0; if a.t < 0.0: a.st = 0; a.t = randf_range(6, 16)
			else: a.am = lerpf(a.am, 0.0, 1.0 - exp(-3 * dt)); a.ax = lerpf(a.ax, -0.55 + 0.25 * sin(a.t * 0.9), 1.0 - exp(-2 * dt)); if a.t < 0.0: a.st = 1; a.t = randf_range(4, 9)
			a.p.y = maxf(World.height(a.p.x, a.p.z), World.water(a.p.x, a.p.z) - 0.55)
		"orca":
			a.a += dt * 0.0011; var c := Vector3(-3950, 0, 1500) if true else Vector3.ZERO; var r := 1050.0 + a.dep; var an := a.a * 4.0 + 2.2; a.p.x = c.x + cos(an) * r * 0.62; a.p.z = c.z + sin(an) * r * 1.35; var dv := Vector3(-sin(an) * 0.62, 0, cos(an) * 1.35); a.yaw = atan2(-dv.x, -dv.z)
			var cy := fmod(a.t * -1.0 + 1000.0, 9.5); var up := sin(clampf(cy / 3.4, 0, 1) * PI); var oy := a.p.y; a.p.y = -2.6 + 2.55 * up; a.pitch = lerpf(a.pitch, clampf((a.p.y - oy) / maxf(dt, 0.001) * 0.10, -0.4, 0.4), 1.0 - exp(-4 * dt)); a.ph += dt * 1.7; a.am = 0.5
			if up > 0.93 and a.strug <= 0.0: a.strug = 6.0; fx.spout(a.p + Vector3(0, 0.9, 0) - Vector3(sin(a.yaw), 0, cos(a.yaw)) * 1.6); if d < 700.0: Sfx.play3("baleia", a.p, 2, randf_range(0.9, 1.1), 40)
			a.strug -= dt
		"observador":
			if d < 170.0: a.yaw = lerp_angle(a.yaw, atan2(a.p.x - ep.x, a.p.z - ep.z), 1.0 - exp(-2.5 * dt)); a.ax = lerpf(a.ax, clampf(atan2(ep.y - a.p.y - 1.6, Vector2(ep.x - a.p.x, ep.z - a.p.z).length()), -0.5, 0.7) * 0.6, 1.0 - exp(-3 * dt))
		"morador":
			if a.st == 1:
				a.am = lerpf(a.am, 0.5, 1.0 - exp(-5 * dt)); a.ph += dt * 6.0; var o := a.p; _wander(a, dt, 1.25, 0.6); if World.water(a.p.x, a.p.z) > -500.0: a.p = o; if a.t < 0.0: a.st = 0; a.t = randf_range(3, 12)
			else: a.am = lerpf(a.am, 0.0, 1.0 - exp(-5 * dt)); if a.t < 0.0: a.st = 1; a.t = randf_range(4, 11)
			a.p.y = World.height(a.p.x, a.p.z)
		"filhote":
			a.sc = lerpf(a.sc, chick_scale, 1.0 - exp(-1.5 * dt)); var near := d < 9.0; var hungry: bool = near and eagle.held != null; a.yaw = lerp_angle(a.yaw, atan2(a.p.x - ep.x, a.p.z - ep.z) if near else a.yaw + sin(a.t * 0.4) * 0.3, 1.0 - exp(-3 * dt)); a.ax = lerpf(a.ax, 0.55 + 0.25 * absf(sin(a.t * 7.0)) if hungry else (0.2 if near else 0.0) + 0.12 * sin(a.t * 1.3), 1.0 - exp(-6 * dt)); a.roll = 0.05 * sin(a.t * (6.0 if hungry else 1.1)); a.p.y = places.nest_pos.y - 0.10 + 0.015 * absf(sin(a.t * 7.0)) * float(hungry)
			if a.t < 0.0: a.t = randf_range(1.0, 2.2) if hungry else randf_range(4, 12); if d < 60.0: Sfx.play3("filhote%d" % (randi() % 3), a.p, 0.0 if hungry else -8.0, randf_range(0.92, 1.12) / lerpf(1.0, 1.3, clampf(a.sc - 1.0, 0, 1)), 6)

func _flap(a: Agent, want: Vector3, dt: float, k: float, hz: float, amp: float) -> void:
	a.v = a.v.lerp(want, 1.0 - exp(-k * dt)); a.p += a.v * dt; var y0 := a.yaw; var h := Vector2(a.v.x, a.v.z).length(); if h > 0.5: a.yaw = lerp_angle(a.yaw, atan2(-a.v.x, -a.v.z), 1.0 - exp(-6 * dt))
	a.roll = lerpf(a.roll, clampf(wrapf(a.yaw - y0, -PI, PI) / maxf(dt, 0.001) * 0.45, -1.0, 1.0), 1.0 - exp(-4 * dt)); a.pitch = lerpf(a.pitch, atan2(a.v.y, maxf(h, 1.0)) * 0.7, 1.0 - exp(-4 * dt)); a.ph += dt * hz; a.am = lerpf(a.am, amp, 1.0 - exp(-4 * dt))
func _bird(a: Agent, dt: float, d: float, ep: Vector3, _fly: bool) -> void:
	if a.st == 1:
		a.am = 0; a.ax = 0.3 * sin(a.t); a.roll = 0; a.pitch = 0; if d < 11.0 or (scream_p > 0.0 and d < 40.0): a.st = 0; a.g = a.k; a.v = (a.p - ep).normalized() * 6.0 + Vector3.UP * 4.0; a.t = randf_range(14, 30); a.dep = 1.0; Sfx.play3(("corvo%d" % (randi() % 2)) if a.k == "corvo" else "gaivota0", a.p, -6, 1.0, 12)
		if a.k == "corvo" and randf() < dt * 0.03 and d < 160.0: Sfx.play3("corvo%d" % (randi() % 2), a.p, -8, randf_range(0.9, 1.1), 14)
		return
	if a.st == 3:   # corvos provocando
		if mob_t <= 0.0: a.st = 0; a.t = 6.0; return
		var off := Vector3(cos(a.t * 1.7 + a.a) * 5.0, 2.2 + 1.8 * sin(a.t * 2.3 + a.a), sin(a.t * 1.7 + a.a) * 5.0); var tg = ep + eagle.vel * 0.35 + off * (0.15 if sin(a.t * 0.9 + a.a * 3.0) > 0.75 else 1.0); _flap(a, (tg - a.p).limit_length(1.0) * minf(23.0, 4.0 + a.p.distance_to(tg) * 2.2) + eagle.vel * 0.6, dt, 3.5, 17.0, 0.8)
		if d < 1.3 and a.strug <= 0.0: a.strug = 3.0; event.emit("peck", {}); Sfx.play3("corvo%d" % (randi() % 2), a.p, 0, 1.1, 10)
		a.strug -= dt; if randf() < dt * 0.35: Sfx.play3("corvo%d" % (randi() % 2), a.p, -3, randf_range(0.95, 1.15), 14)
		return
	var c := a.home; if a.mate is String and a.mate == "barco": c = places.boats[3].n.position + Vector3(0, 13, 0)
	var to := c - a.p; var flat := Vector3(to.x, 0, to.z); var L_ := flat.length(); var tan := flat.cross(Vector3.UP).normalized() * (1.0 if fmod(a.a, 2.0) < 1.0 or a.mate != null else -1.0); var th: bool = a.mate is String and a.mate == "termica"
	var w := (tan * 1.0 + flat.normalized() * clampf((L_ - a.hr) / a.hr, -0.8, 1.2)).normalized() * (9.5 if not th else 8.0); w.y = clampf(to.y * 0.12, -2.0, 2.0) + sin(a.t * 0.7 + a.a) * 0.8; w += Vector3(sin(a.t * 0.9 + a.a * 5.0), 0, cos(a.t * 0.8 + a.a * 3.0)) * 2.0
	if d < 13.0: w = (a.p - ep).normalized() * 14.0; if a.strug <= 0.0: a.strug = 4.0; Sfx.play3("gaivota%d" % (randi() % 3) if a.k == "gaivota" else "corvo0", a.p, -4, randf_range(0.9, 1.1), 14)
	a.strug -= dt; var gl := 0.10 if th or sin(a.t * 0.8 + a.a) > 0.2 else 0.62; _flap(a, w, dt, 1.4, 12.0 if a.k == "gaivota" else 15.0, gl); a.p.y = maxf(a.p.y, World.ground(a.p.x, a.p.z) + 2.0)
	if a.k == "gaivota" and randf() < dt * 0.02 and d < 200.0: Sfx.play3("gaivota%d" % (randi() % 3), a.p, -7, randf_range(0.9, 1.12), 16)
	if a.dep > 0.0 and a.t < 0.0 and a.k == "corvo": var tr: Array = forest.near(a.p, 30.0); if tr.size() > 0: a.p = tr[0][0]; a.st = 1; a.g = "corvo_p"
func _osprey_drop(o: Agent) -> void: var f: Agent = o.mate; o.mate = null; o.st = 0; o.t = 22.0; f.held = false; f.st = 9; f.v = o.v * 0.8; f.fy = f.p.y; f.dead = true; f.hr = -1.0; Sfx.play3("pescadora", o.p, 2, 1, 26); event.emit("osprey_drop", {"p": f.p})
func _osprey(a: Agent, dt: float, d: float, ep: Vector3) -> void:
	match a.st:
		0:
			a.a += dt * 0.14; var c := a.home + Vector3(cos(a.a) * a.hr, 46 + 8 * sin(a.t * 0.3), sin(a.a) * a.hr * 0.6); _flap(a, (c - a.p).limit_length(1.0) * 11.0, dt, 1.2, 11.0, 0.55 if sin(a.t * 0.6) > 0.0 else 0.08)
			if a.t < 0.0 and World.water(a.p.x, a.p.z) > -500.0: a.st = 1; Sfx.play3("pescadora", a.p, -2, 1.0, 26)
		1:   # mergulho
			a.ax = 1.2; _flap(a, Vector3(-sin(a.yaw) * 5.0, -23.0, -cos(a.yaw) * 5.0), dt, 2.2, 4.0, 0.05)
			if a.p.y < a.wl + 0.4:
				a.p.y = a.wl + 0.4; a.v = Vector3(-sin(a.yaw) * 4, 3, -cos(a.yaw) * 4); fx.splash(Vector3(a.p.x, a.wl, a.p.z), 1.3); if d < 400.0: Sfx.play3("agua1", a.p, 0, 1, 20)
				a.st = 2; a.t = 34.0; a.ax = 0.0; var f: Agent = null
				for q in L: if q.k in ["truta", "salmao"] and q.on and not q.held and q.st != 9 and absf(q.wl - a.wl) < 0.5 and (f == null or q.p.distance_to(a.p) < f.p.distance_to(a.p)): f = q
				if f != null and f.p.distance_to(ep) > 25.0: a.mate = f; f.held = true; f.g = "truta"; f.strug = 1.0
				else: a.st = 0; a.t = 14.0
		2:
			a.a += dt * 0.16; var c := a.home + Vector3(cos(a.a) * a.hr * 0.9, 38, sin(a.a) * a.hr * 0.7); var w := (c - a.p).limit_length(1.0) * 11.5; if d < 30.0: w += (a.p - ep).normalized() * 7.0
			_flap(a, w, dt, 1.6, 15.0, 0.8); if a.mate != null: a.mate.carry(a.p - Vector3(0, 0.16, 0), Basis(Vector3.UP, a.yaw), a.v, dt)
			if d < 9.0: a.strug += dt
			else: a.strug = maxf(0.0, a.strug - dt * 0.4)
			if a.strug > 1.3 and a.mate != null: a.strug = 0.0; _osprey_drop(a)
			elif a.t < 0.0:
				if a.mate != null: consume(a.mate, 60.0); a.mate = null
				a.st = 0; a.t = randf_range(18, 34)
func _fall(a: Agent, dt: float) -> void:
	a.v.y -= 9.81 * dt; a.v *= 1.0 - 0.25 * dt; a.p += a.v * dt; a.ph += dt * 14.0; a.am = 0.7; a.b = (Basis(Vector3(0.6, 0.3, 0.7).normalized(), dt * 4.0) * a.b).orthonormalized(); var fish := a.k in ["truta", "salmao", "salmaorei"]; var wl = World.water(a.p.x, a.p.z); var gy = World.height(a.p.x, a.p.z); a.t += dt * 2.0
	if wl > gy and a.p.y < wl:
		fx.splash(Vector3(a.p.x, wl, a.p.z), 0.9); Sfx.play3("agua0", a.p, -2, 1.1, 14)
		if fish: a.st = 0; a.wl = wl; a.dep = 0.3; a.dept = 1.2; a.dead = false; a.hr = 30.0; a.g = a.k; a.home = Vector3(a.p.x, wl, a.p.z); a.pitch = 0; a.roll = 0
		else: consume(a, 50.0)
	elif a.p.y < gy + 0.06:
		a.p.y = gy + 0.06; if a.v.length() > 3.0: a.v = Vector3(a.v.x * 0.3, -a.v.y * 0.2, a.v.z * 0.3); Sfx.play3("baque", a.p, -8, 1.3, 8)
		else:
			a.v = Vector3.ZERO; if fish: a.am = 0.9 * maxf(0.0, 1.0 - a.t * 0.05); a.dead = true
			elif a.fy - gy > 7.0 or a.dead: a.dead = true; a.am = 0.0
			else: a.st = 2; a.t = 4.0; a.a = randf() * TAU; a.roll = 0
			if a.t > 140.0: consume(a, 5.0)
	elif a.k == "pato" and not a.dead: a.st = 1; a.t = 8.0; a.g = "pato"
func consume(a: Agent, delay := 60.0) -> void: a.on = false; a.held = false; respawn.append({"a": a, "t": delay})

## presa alcancavel pelas garras
func reach(p: Vector3, r: float) -> Agent:
	var b: Agent = null; var bd := r
	for a in L:
		if not PREY.has(a.k) or not a.on or a.held: continue
		var d := a.p.distance_to(p); if a.wl != 0.0 or a.k in ["salmao", "salmaorei", "truta"]: if a.st != 9 and a.k != "pato" and a.dep > 0.75: continue
		if a.k in ["truta", "salmao", "salmaorei"] and a.st == 0: d = Vector2(a.p.x - p.x, a.p.z - p.z).length() + maxf(0.0, p.y - a.wl - 0.5)
		if d < bd: bd = d; b = a
	return b
func aim_prey(p: Vector3, dir: Vector3, r: float) -> Agent:
	var b: Agent = null; var bs := 0.0
	for a in L:
		if not PREY.has(a.k) or not a.on or a.held or (a.dep > 0.75 and a.k in ["truta", "salmao", "salmaorei"] and a.st == 0): continue
		var v := a.p - p; var d := v.length(); if d > r or d < 0.3: continue
		var c := v.dot(dir) / d; if c < 0.86: continue
		var s := (c - 0.85) * 5.0 + 1.0 - d / r; if s > bs: bs = s; b = a
	return b
