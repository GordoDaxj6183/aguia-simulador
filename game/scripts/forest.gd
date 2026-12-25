extends Node3D
## Arvores (3 LODs), rochas e grama. O LOD segue o zoom: a visao de aguia "carrega" detalhe onde ela olha.
var B: PackedFloat32Array; var I: PackedInt32Array
var RB: PackedFloat32Array; var RI: PackedInt32Array
var m0 := []; var m1 := []; var rk := []
var cells := {}      # id -> Array[MultiMeshInstance3D]
var near0 := {}      # blocos com LOD0
var rcells := {}
var D0 := 60.0; var D1 := 175.0; var DR := 330.0
var mats := []; var imp_mat: ShaderMaterial
var grass: RID; var grass_mm: RID; var grass_mat: ShaderMaterial; var grass_mesh: ArrayMesh; var g_n := 200; var g_cell := 0.48
var last := Vector3(1e9, 0, 0); var last_z := 0.0; var last_dir := Vector3.ZERO
var queue: Array = []
const HT := [22.0, 27.0, 9.9, 17.0]
const RAD := [3.2, 2.3, 3.2, 0.5]

func _ready() -> void:
	B = World.bin("trees.bin", 272000 * 80 * 2).to_float32_array(); I = World.bin("trees_idx.bin").to_int32_array()
	RB = World.bin("rocks.bin", 40000 * 80).to_float32_array(); RI = World.bin("rocks_idx.bin").to_int32_array()
	for l in 2:
		var r := Vector4(-1, 0, D0, D0 + 14) if l == 0 else Vector4(D0, D0 + 14, D1, D1 + 40)
		var e := {"lod_r": r, "bark_a": World.tex.bark_a, "bark_n": World.tex.bark_n}
		var bk := World.mat("bark", e); var lf := World.mat("leaf", {"lod_r": r, "leaf_tex": World.tex.branch}); var l2 := World.mat("leaf", {"lod_r": r, "leaf_tex": World.tex.leaves}); mats.append([bk, lf, l2])
		for m in mats[-1]: m.set_shader_parameter("shadow_all", float(l))
		var md := {"bark": bk, "leaf": lf, "leaf2": l2}
		for n in ["spruce", "fir", "broad", "snag"]: (m0 if l == 0 else m1).append(World.load_mesh(n + str(l), md))
	imp_mat = World.mat("impostor", {"imp_a": load("res://tex/imp_a.png"), "imp_n": load("res://tex/imp_n.png"), "lod_r": Vector4(D1, D1 + 40, 9000, 9900)})
	var q := QuadMesh.new(); q.size = Vector2.ONE; q.material = imp_mat
	for cz in 32: for cx in 32:   # blocos de 256 m
		var buf := PackedFloat32Array(); var n := 0; var lo := 1e9; var hi := -1e9
		for a in 2: for b in 2:
			var c := (cz * 2 + a) * 64 + cx * 2 + b; var s := I[c * 5]; var k := I[c * 5 + 1] + I[c * 5 + 2] + I[c * 5 + 3]
			if k > 0: buf.append_array(B.slice(s * 20, (s + k) * 20)); n += k
		if n == 0: continue
		for i in range(7, buf.size(), 20 * 7): lo = minf(lo, buf[i]); hi = maxf(hi, buf[i])
		var im := _inst(q, buf, n, AABB(Vector3(cx * 256 - 4096 - 12, lo - 25, cz * 256 - 4096 - 12), Vector3(280, hi - lo + 90, 280))); im.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for l in ["rock", "rockl"]:
		var a := []; var m := World.mat("rock", {"rock_a": World.tex.rock_a, "lod_r": Vector4(-1, 0, 70, 80) if l == "rock" else Vector4(70, 80, DR, DR * 1.25)}); mats.append([m])
		for i in 3: a.append(World.load_mesh(l + str(i), {"rock": m}))
		rk.append(a)
	_grass()

func _inst(mesh: Mesh, buf: PackedFloat32Array, n: int, box: AABB) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = n; mm.buffer = buf; mm.custom_aabb = box
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.custom_aabb = box; add_child(i); return i

func _grass() -> void:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var nn := PackedVector3Array()
	for k in 3:
		var a := k * PI / 3.0; var d := Vector3(cos(a), 0, sin(a)) * 0.5; var o := v.size()
		v.append_array([-d, d, -d + Vector3.UP, d + Vector3.UP]); uv.append_array([Vector2(0.02, 1), Vector2(0.98, 1), Vector2(0.02, 0), Vector2(0.98, 0)]); ix.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2]); for q in 4: nn.append(Vector3.UP)
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix; arr[Mesh.ARRAY_NORMAL] = nn
	grass_mat = World.mat("grass", {"tuft_tex": World.tex.tufts, "control_tex": World.tex.control, "normal_tex": World.tex.terrain_n}); grass_mesh = ArrayMesh.new(); grass_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); grass_mesh.surface_set_material(0, grass_mat)
	set_grass(g_n)

func set_grass(n: int) -> void:
	if grass.is_valid(): RenderingServer.free_rid(grass); RenderingServer.free_rid(grass_mm)
	grass = RID(); g_n = n
	if n == 0: return
	grass_mm = RenderingServer.multimesh_create(); RenderingServer.multimesh_allocate_data(grass_mm, n * n, RenderingServer.MULTIMESH_TRANSFORM_3D); RenderingServer.multimesh_set_mesh(grass_mm, grass_mesh.get_rid())
	var b := PackedFloat32Array(); b.resize(n * n * 12); b.fill(0.0)
	for i in n * n: b[i * 12] = 1.0; b[i * 12 + 5] = 1.0; b[i * 12 + 10] = 1.0
	RenderingServer.multimesh_set_buffer(grass_mm, b); RenderingServer.multimesh_set_custom_aabb(grass_mm, AABB(Vector3(-5000, -100, -5000), Vector3(10000, 1300, 10000)))
	grass = RenderingServer.instance_create2(grass_mm, get_world_3d().scenario); RenderingServer.instance_geometry_set_cast_shadows_setting(grass, RenderingServer.SHADOW_CASTING_SETTING_OFF); grass_mat.set_shader_parameter("count", n); grass_mat.set_shader_parameter("cell", g_cell)
func _exit_tree() -> void:
	if grass.is_valid(): RenderingServer.free_rid(grass); RenderingServer.free_rid(grass_mm)

func set_dist(d0: float, d1: float, dr: float) -> void:
	D0 = d0; D1 = d1; DR = dr
	for l in 2:
		for m in mats[l]: m.set_shader_parameter("lod_r", Vector4(-1, 0, D0, D0 + 14) if l == 0 else Vector4(D0, D0 + 14, D1, D1 + 40))
	imp_mat.set_shader_parameter("lod_r", Vector4(D1, D1 + 40, 9000, 9900)); mats[3][0].set_shader_parameter("lod_r", Vector4(70, 80, DR, DR * 1.25)); last = Vector3(1e9, 0, 0)

func update(cam: Vector3, dir: Vector3, zoom: float, fov: float, gc: Vector3, dw: float) -> void:
	if grass.is_valid(): grass_mat.set_shader_parameter("center", gc); grass_mat.set_shader_parameter("downwash", dw)
	# cria poucos blocos por quadro pra nao engasgar
	var budget := 5
	while queue.size() > 0 and budget > 0: _make(queue.pop_front()); budget -= 1
	if cam.distance_squared_to(last) < 64.0 and absf(zoom - last_z) < 0.08 * zoom and (zoom < 1.3 or dir.dot(last_dir) > 0.9995): return
	last = cam; last_z = zoom; last_dir = dir; queue.clear()
	var want := {}; var rwant := {}; var rng := (D1 + 45.0) * zoom; var cone := cos(minf(deg_to_rad(fov) * 0.95 + 0.12, PI)) if zoom > 1.3 else -2.0
	var c0 := int((cam.x - rng + 4096) / 128.0); var c1 := int((cam.x + rng + 4096) / 128.0); var z0 := int((cam.z - rng + 4096) / 128.0); var z1 := int((cam.z + rng + 4096) / 128.0)
	for cz in range(maxi(z0, 0), mini(z1, 63) + 1):
		for cx in range(maxi(c0, 0), mini(c1, 63) + 1):
			var id := cz * 64 + cx
			if I[id * 5 + 1] + I[id * 5 + 2] + I[id * 5 + 3] + I[id * 5 + 4] == 0: continue
			var x := cx * 128.0 - 4096.0; var z := cz * 128.0 - 4096.0; var y: float = B[I[id * 5] * 20 + 7]
			var dx := maxf(maxf(x - cam.x, cam.x - x - 128.0), 0.0); var dz := maxf(maxf(z - cam.z, cam.z - z - 128.0), 0.0); var dy := maxf(absf(cam.y - y - 10.0) - 45.0, 0.0); var d := sqrt(dx * dx + dy * dy + dz * dz)
			if d > rng: continue
			if cone > -1.5 and d > 130.0:
				var v := Vector3(x + 64, y + 8, z + 64) - cam; var L := v.length(); if v.dot(dir) / L < cone - 100.0 / L: continue
			want[id] = d
	var want0 := {}
	for id in want: if want[id] < (D0 + 24.0) * zoom: want0[id] = want[id]
	var rr := DR * 1.25 * zoom
	for cz in range(maxi(int((cam.z - rr + 4096) / 256.0), 0), mini(int((cam.z + rr + 4096) / 256.0), 31) + 1):
		for cx in range(maxi(int((cam.x - rr + 4096) / 256.0), 0), mini(int((cam.x + rr + 4096) / 256.0), 31) + 1):
			var id := cz * 32 + cx; if RI[id + 1] <= RI[id]: continue
			var v := Vector3(cx * 256 - 3968, 0, cz * 256 - 3968) - Vector3(cam.x, 0, cam.z); var L := v.length()
			if L - 182.0 > rr or (cone > -1.5 and L > 260.0 and v.dot(Vector3(dir.x, 0, dir.z).normalized()) / L < cone - 190.0 / L): continue
			rwant[id] = L
	for id in cells.keys():
		if not want.has(id): _free(cells, id)
	for id in near0.keys():
		if not want0.has(id): _free(near0, id)
	for id in rcells.keys():
		if not rwant.has(id): _free(rcells, id)
	var l := []
	for id in want: if not cells.has(id): l.append([want[id], id, 0])
	for id in want0: if not near0.has(id): l.append([want0[id] - 1000.0, id, 2])
	for id in rwant: if not rcells.has(id): l.append([rwant[id], id, 1])
	l.sort_custom(func(a, b): return a[0] < b[0]); queue = l
	if last_z == 0.0 or cells.is_empty(): while queue.size() > 0: _make(queue.pop_front())

func flush() -> void:
	while queue.size() > 0: _make(queue.pop_front())
func _free(d: Dictionary, id: int) -> void:
	for n in d[id]: n.queue_free()
	d.erase(id)
func _make(e: Array) -> void:
	var id: int = e[1]; var out := []
	if e[2] != 1:
		var hi: bool = e[2] == 2; if (near0 if hi else cells).has(id): return
		var s := I[id * 5]; var x := (id % 64) * 128.0 - 4096.0; var z := (id / 64) * 128.0 - 4096.0; var y: float = B[s * 20 + 7]; var bx := AABB(Vector3(x - 6, y - 110, z - 6), Vector3(140, 270, 140))
		for sp in 4:
			var k := I[id * 5 + 1 + sp]
			if k > 0:
				var im := _inst((m0 if hi else m1)[sp], B.slice(s * 20, (s + k) * 20), k, bx); out.append(im); s += k
				if hi: im.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(near0 if hi else cells)[id] = out
	else:
		if rcells.has(id): return
		var a := RI[id]; var b := RI[id + 1]; var x := (id % 32) * 256.0 - 4096.0; var z := (id / 32) * 256.0 - 4096.0; var y: float = RB[a * 20 + 7]
		var sets := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
		for i in range(a, b): sets[int(RB[i * 20 + 17])].append_array(RB.slice(i * 20, i * 20 + 20))
		for k in 3: if sets[k].size() > 0: for l in 2: out.append(_inst(rk[l][k], sets[k], sets[k].size() / 20, AABB(Vector3(x - 5, y - 250, z - 5), Vector3(266, 500, 266))))
		rcells[id] = out

## Arvores ate 'r' metros: [topo, base, raio, escala, especie]
func near(p: Vector3, r: float) -> Array:
	var out := []
	for cz in range(maxi(int((p.z - r + 4096) / 128.0), 0), mini(int((p.z + r + 4096) / 128.0), 63) + 1):
		for cx in range(maxi(int((p.x - r + 4096) / 128.0), 0), mini(int((p.x + r + 4096) / 128.0), 63) + 1):
			var c := (cz * 64 + cx) * 5; var s := I[c] * 20; var e := s + (I[c + 1] + I[c + 2] + I[c + 3] + I[c + 4]) * 20
			while s < e:
				var dx := B[s + 3] - p.x; var dz := B[s + 11] - p.z
				if dx * dx + dz * dz < r * r:
					var sp := int(B[s + 17]); var k := B[s + 5]; out.append([Vector3(B[s + 3], B[s + 7] + HT[sp] * k, B[s + 11]), B[s + 7], RAD[sp] * k, k, sp])
				s += 20
	return out
