extends Node3D
## Construcoes, pontos de interesse e poleiros especiais.
var perches: Array = []   # {p, kind(0 poste,1 galho,2 plano), name}
var spots: Array = []     # observaveis do diario {id,p,r}
var smokes: Array = []; var fire_pos := Vector3.ZERO; var boats: Array = []; var beam: Node3D; var lamp: OmniLight3D; var fire: OmniLight3D
var pm: ShaderMaterial; var sm_: ShaderMaterial; var cache := {}
var nest_pos := Vector3.ZERO; var nest: Node3D
func put(n: String, p: Vector3, yaw := 0.0, s := 1.0) -> MeshInstance3D:
	if not cache.has(n): cache[n] = World.load_mesh(n, {"prop": pm, "stick": sm_})
	var m := MeshInstance3D.new(); m.mesh = cache[n]; m.position = p; m.rotation.y = yaw; m.scale = Vector3(s, s, s); add_child(m); return m
func perch(p: Vector3, kind: int, nm := "") -> void: perches.append({"p": p, "kind": kind, "name": nm})
func g(x: float, z: float) -> Vector3: return Vector3(x, World.height(x, z), z)
func spot(id: String, p: Vector3, r := 8.0) -> void: spots.append({"id": id, "p": p, "r": r})
func _ready() -> void:
	pm = World.mat("prop"); sm_ = World.mat("prop"); var W = World.poi
	var f: Vector3 = W.farol; put("farol", f, -2.2); perch(f + Vector3(0, 24.4, 0), 0, "Farol"); perch(f + Vector3(2.6, 20.27, 0), 0, "Farol"); spot("farol", f + Vector3(0, 12, 0), 12); put("casa2", g(f.x + 17, f.z - 9), 0.7)
	beam = Node3D.new(); beam.position = f + Vector3(0, 20.4, 0); add_child(beam)
	for i in 2: var sl := SpotLight3D.new(); sl.spot_range = 420.0; sl.spot_angle = 7.0; sl.light_energy = 0.0; sl.light_color = Color(1, 0.93, 0.75); sl.rotation.y = i * PI; sl.rotation.x = -0.03; sl.light_volumetric_fog_energy = 7.0; beam.add_child(sl)
	# vila
	var V: Vector3 = W.vila; var c := [["casa0", -28, -22, 0.4], ["casa1", 6, -34, -0.2], ["casa2", 34, -20, -0.7], ["cabana", -36, 14, 1.3], ["casa1", 38, 14, -1.5], ["casa0", -22, -14, 0.4, 1], ["casa2", 20, 2, -1.0, 1], ["cabana", 4, -34, 0.1, 1], ["casa1", -14, 26, 2.8, 1]]
	for h in c:
		var ce: Vector3 = W.vila2 if h.size() > 4 else V; var p := g(ce.x + h[1], ce.z + h[2]); put(h[0], p, h[3]); var b := Basis(Vector3.UP, h[3]); var w: float = {"casa0": 7.5, "casa1": 6.5, "casa2": 7.0, "cabana": 6.5}[h[0]]; var hh: float = {"casa0": 3.0, "casa1": 2.8, "casa2": 3.1, "cabana": 2.7}[h[0]]; var d: float = {"casa0": 8.5, "casa1": 7.5, "casa2": 9.0, "cabana": 7.0}[h[0]]
		perch(p + b * Vector3(0, 0.43 + hh + w * 0.42, d * 0.45), 2, "Telhado"); var ch := p + b * Vector3(-w * 0.24, hh + w * 0.42 * 1.55 + 0.45, -d * 0.18); perch(ch + b * Vector3(0.36, 0, 0.36), 2, "Chaminé"); smokes.append(ch)
	spot("vila", V + Vector3(0, 4, 0), 30); put("varal", g(V.x + 14, V.z + 2), 0.5); put("varal", g(W.vila2.x + 6, W.vila2.z + 14), -0.3)
	# cais: procura a linha d'agua mais proxima da vila
	var best := Vector3.ZERO; var bd := 1e9; var by := 0.0
	for a in 72:
		var t := a / 72.0 * TAU; var o := Vector2(cos(t), sin(t))
		for r in range(20, 170, 3):
			var x := V.x + 10 + o.x * r; var z := V.z + 20 + o.y * r
			if World.height(x, z) < 0.15:
				if World.height(x + o.x * 30, z + o.y * 30) < -2.5 and r < bd: bd = r; best = Vector3(x - o.x * 6, 0, z - o.y * 6); by = atan2(o.x, o.y)
				break
	put("cais", best, by); var db := Basis(Vector3.UP, by); perch(best + db * Vector3(6.6, 2.2, 29.9), 0, "Cais"); perch(best + db * Vector3(-6.5, 2.2, 32.1), 0, "Cais"); spot("cais", best + db * Vector3(0, 1.5, 28), 9)
	World.poi["cais"] = best + db * Vector3(0, 1.2, 26); World.poi["cais_dir"] = db.z
	for k in [["barco", Vector3(4.6, 0, 24), 0.1], ["barco2", Vector3(-9.5, 0, 28), 1.6], ["canoa", Vector3(-3.0, 0, 14), -0.2]]: var bt := put(k[0], best + db * k[1], by + k[2]); boats.append({"n": bt, "p": bt.position, "yaw": bt.rotation.y, "ph": randf() * 9.0, "kind": 0})
	var fb := put("barco", Vector3(900, 0, 3000), 0); boats.append({"n": fb, "p": fb.position, "yaw": 0.0, "ph": 0.0, "kind": 1}); 
	var cl: Vector3 = W.cabana_lago; put("cabana", cl, 1.9); smokes.append(cl + Basis(Vector3.UP, 1.9) * Vector3(-1.56, 4.7, -1.26)); perch(cl + Vector3(0, 5.86, 0), 2, "Cabana do lago"); spot("cabana", cl + Vector3(0, 2, 0), 7)
	var ca: Vector3 = W.acampamento; put("camp", ca, 0.6); fire_pos = ca + Basis(Vector3.UP, 0.6) * Vector3(3, 0.3, 2); spot("acampamento", ca + Vector3(0, 0.7, 0), 5)
	var to: Vector3 = W.torre; put("torre", to); perch(to + Vector3(0, 50.0, 0), 0, "Torre de rádio"); perch(to + Vector3(0.4, 46.05, 0.4), 2, "Torre de rádio"); spot("torre", to + Vector3(0, 24, 0), 14)
	var pk: Vector3 = W.pico; put("marco", pk - Vector3(0, 0.1, 0)); perch(pk + Vector3(0, 1.62, 0), 2, "Pico da ilha"); spot("pico", pk + Vector3(0, 1, 0), 10)
	# ponte onde a trilha encontra o vale: atravessa o rio
	for i in range(1, World.river.size() - 1):
		if World.river[i].z > 900.0:
			var a = World.river[i - 1]; var b = World.river[i + 1]; var yw := atan2(b.x - a.x, b.z - a.z) + PI / 2; var rp = World.river[i]; var s: float = (World.river_w[i] * 2 + 9.0) / 26.0; var m := put("ponte", rp + Vector3(0, 1.3, 0), yw); m.scale = Vector3(1, 1, s); perch(rp + Basis(Vector3.UP, yw) * Vector3(1.1, 3.48, 0), 1, "Ponte"); spot("ponte", rp + Vector3(0, 2, 0), 9); World.poi["ponte"] = rp; break
	# naufragio numa praia
	for t in range(0, 6000):
		var x := 1300.0 + (t / 100) * 14.0; var z := 1700.0 + (t % 100) * 13.0
		if absf(World.height(x, z) - 0.5) < 0.3 and World.normal(x, z, 8.0).y > 0.985: put("naufragio", Vector3(x, World.height(x, z) - 0.2, z), 0.9); perch(Vector3(x, World.height(x, z) - 0.2, z) + Basis(Vector3.UP, 0.9) * Vector3(1.7, 7.4, 2.6), 0, "Naufrágio"); spot("naufragio", Vector3(x, 2, z), 9); World.poi["naufragio"] = Vector3(x, 0, z); break
	# estacas de madeira ao longo da trilha (como a da foto) e no mirante
	var tr: Array = World.info.trail
	for i in range(2, tr.size(), 4): _post(tr[i][0] + 2.0, tr[i][1] + 1.2)
	var mi: Vector3 = W.mirante; World.poi["estaca"] = _post(mi.x, mi.z)
	for k in 7: _post(mi.x + cos(k * 0.9) * (30 + k * 9), mi.z + sin(k * 0.9) * (30 + k * 9))
	for k in 8: var a := k * 0.785; for r in range(200, 700, 6): var x: float = World.lake.x + cos(a) * r; var z: float = World.lake.z + sin(a) * r; if World.lake_d(x, z) > 0.03: _post(x, z); break
	_nest()
func _post(x: float, z: float) -> Vector3:
	var p := g(x, z); var s := randf_range(0.9, 1.15); put("estaca", p, randf() * TAU, s); p.y += 2.0 * s; perch(p, 0, "Estaca"); return p
func _nest() -> void:
	# o ninho fica no topo quebrado de um tronco gigante com vista pro lago
	var n: Vector3 = World.poi.ninho; var p := g(n.x, n.z); var mt = World.mat("bark", {"bark_a": World.tex.bark_a, "bark_n": World.tex.bark_n})
	var m := MeshInstance3D.new(); m.mesh = World.load_mesh("snag0", {"bark": mt}); m.position = p - Vector3(0, 0.4, 0); m.scale = Vector3(1.9, 1.63, 1.9); add_child(m)
	nest_pos = p + Vector3(0.95, 28.6, -0.4); nest = put("nest", nest_pos, 0.0, 1.25); World.poi["ninho"] = nest_pos
	perch(nest_pos + Vector3(1.05, 0.26, 0.55), 2, "Seu ninho"); perch(nest_pos + Vector3(-0.95, 0.26, 0.75), 2, "Seu ninho")
var t := 0.0
func step(dt: float, night: float) -> void:
	t += dt; beam.rotation.y += dt * 0.55
	for l in beam.get_children(): l.light_energy = night * 26.0; l.visible = night > 0.05
	for b in boats:
		var n: Node3D = b.n
		if b.kind == 1:  # barco de pesca dando a volta na baia
			var a := t * 0.011 + 1.2; var p := Vector3(700 + cos(a) * 1150, 0, 3260 + sin(a) * 420); var d := Vector3(-sin(a) * 1150, 0, cos(a) * 420).normalized(); b.p = p; b.yaw = atan2(-d.x, -d.z)
		n.position = b.p + Vector3(0, 0.12 + 0.10 * sin(t * 0.9 + b.ph), 0); n.rotation = Vector3(0.03 * sin(t * 0.8 + b.ph), b.yaw, 0.045 * sin(t * 1.05 + b.ph * 2.0))
