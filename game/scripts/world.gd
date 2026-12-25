extends Node
## Dados do mundo: relevo, agua, materiais e LOD do terreno (quadtree continuo).
const N := 4096
const HALF := 4096.0
const HMIN := -100.0
const HK := 1300.0 / 65535.0
var info: Dictionary
var hb: PackedByteArray
var tex_h: ImageTexture
var tex_shadow: Texture2D
var tex := {}
var poi := {}
var root: Node3D
var scenario: RID
# rio
var river: PackedVector3Array
var river_w: PackedFloat32Array
var river_grid := {}
var lake: Dictionary
# quadtree
var mm: Array[PackedFloat32Array] = []
var patch_mesh: ArrayMesh
var terrain_mat: ShaderMaterial
var pool: Array[RID] = []
var used := 0
var last_cam := Vector3(1e9, 0, 0)
var last_zoom := -1.0
var range0 := 170.0
var shadow_vp: SubViewport
var shadow_mat: ShaderMaterial
var last_sun := Vector3.ZERO

func bin(path: String, size := 0) -> PackedByteArray:
	var b := FileAccess.get_file_as_bytes("res://data/" + path)
	return b.decompress(size, FileAccess.COMPRESSION_DEFLATE) if size > 0 else b

func load_data() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	hb = bin("height.bin", N * N * 2)
	tex_h = ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_R16, hb))
	for n in ["rock_a", "rock_n", "grass_a", "grass_n", "forest_a", "forest_n", "gravel_a", "gravel_n", "noise", "waves", "terrain_n", "control", "bark_a", "bark_n", "branch", "leaves", "tufts", "feathers"]:
		tex[n] = load("res://tex/" + n + ".png")
	var ci: Image = tex.control.get_image(); ci.clear_mipmaps(); ci.convert(Image.FORMAT_RGBA8); cb = ci.get_data()
	var mmb := bin("minmax.bin").to_float32_array()
	var o := 0; var s := 128
	while s >= 1:
		mm.append(mmb.slice(o, o + s * s * 2)); o += s * s * 2; s /= 2
	for k in info.poi:
		var a: Array = info.poi[k]
		poi[k] = Vector3(a[0], a[1], a[2])
	lake = info.lake
	for r in info.river:
		river.append(Vector3(r[0], r[1], r[2])); river_w.append(r[3])
	for i in river.size():
		var p := river[i]; var w: float = river_w[i] + 8.0
		for gx in range(int(floor((p.x - w) / 16.0)), int(floor((p.x + w) / 16.0)) + 1):
			for gz in range(int(floor((p.z - w) / 16.0)), int(floor((p.z + w) / 16.0)) + 1):
				var key := Vector2i(gx, gz)
				if not river_grid.has(key): river_grid[key] = PackedInt32Array()
				river_grid[key].append(i)

func height(x: float, z: float) -> float:
	var fx := clampf((x + HALF) * 0.5, 0.0, 4094.99); var fz := clampf((z + HALF) * 0.5, 0.0, 4094.99)
	var ix := int(fx); var iz := int(fz); fx -= ix; fz -= iz
	var i := (iz * N + ix) * 2
	var a := hb.decode_u16(i) * (1.0 - fx) + hb.decode_u16(i + 2) * fx
	var b := hb.decode_u16(i + N * 2) * (1.0 - fx) + hb.decode_u16(i + N * 2 + 2) * fx
	return (a * (1.0 - fz) + b * fz) * HK + HMIN

func normal(x: float, z: float, e := 1.5) -> Vector3:
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()

func lake_d(x: float, z: float) -> float:
	var dx: float = x - lake.x; var dz: float = z - lake.z
	var c := cos(lake.rot); var s := sin(lake.rot)
	var u: float = (dx * c + dz * s) / lake.rx; var v: float = (-dx * s + dz * c) / lake.rz
	var a := atan2(v, u)
	return Vector2(u, v).length() - (1.0 + 0.13 * sin(3 * a + 0.6) + 0.08 * sin(5 * a + 2.1) + 0.05 * sin(9 * a))

## Nivel da agua naquele ponto, ou -1000 se for terra firme.
func water(x: float, z: float) -> float:
	var h := height(x, z)
	if h < 0.0: return 0.0
	if h < 118.0 and x > -250.0 and x < 1200.0 and z > -800.0 and z < 90.0 and lake_d(x, z) < 0.10: return 118.0
	var l = river_grid.get(Vector2i(int(floor(x / 16.0)), int(floor(z / 16.0))))
	if l != null:
		var bd := 1e9; var bi := -1
		for i in l:
			var d := Vector2(river[i].x - x, river[i].z - z).length_squared()
			if d < bd: bd = d; bi = i
		if bi >= 0 and sqrt(bd) < river_w[bi] + 2.0 and h < river[bi].y: return river[bi].y
	return -1000.0

var cb: PackedByteArray
## Mapa de controle na CPU: R floresta, G cascalho/umidade, B oclusao, A trilha
func ctl(x: float, z: float) -> Color:
	var ix := clampi(int((x + HALF) * 0.25), 0, 2047); var iz := clampi(int((z + HALF) * 0.25), 0, 2047); var i := (iz * 2048 + ix) * 4
	return Color8(cb[i], cb[i + 1], cb[i + 2], cb[i + 3])
func ground(x: float, z: float) -> float:
	return maxf(height(x, z), water(x, z))

func mat(sh: String, extra := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/" + sh + ".gdshader")
	m.set_shader_parameter("height_tex", tex_h); m.set_shader_parameter("shadow_tex", tex_shadow)
	m.set_shader_parameter("noise_tex", tex.noise)
	for k in extra: m.set_shader_parameter(k, extra[k])
	return m

func build(r: Node3D) -> void:
	root = r; scenario = r.get_world_3d().scenario
	# sombras de longa distancia (montanhas) numa textura
	shadow_vp = SubViewport.new(); shadow_vp.size = Vector2i(1024, 1024); shadow_vp.disable_3d = true
	shadow_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cr := ColorRect.new(); cr.size = Vector2(1024, 1024); shadow_mat = ShaderMaterial.new(); shadow_mat.shader = load("res://shaders/sunshadow.gdshader")
	shadow_mat.set_shader_parameter("height_tex", tex_h); cr.material = shadow_mat; shadow_vp.add_child(cr); r.add_child(shadow_vp)
	tex_shadow = shadow_vp.get_texture()
	terrain_mat = mat("terrain", {"normal_tex": tex.terrain_n, "control_tex": tex.control, "range0": range0})
	for k in ["rock_a", "rock_n", "grass_a", "grass_n", "forest_a", "forest_n", "gravel_a", "gravel_n"]: terrain_mat.set_shader_parameter(k, tex[k])
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var ix := PackedInt32Array()
	for z in 33: for x in 33: v.append(Vector3(x, 0, z)); nn.append(Vector3.UP)
	for z in 32: for x in 32:
		var a := z * 33 + x
		if (x + z) & 1: ix.append_array([a, a + 1, a + 33, a + 1, a + 34, a + 33])
		else: ix.append_array([a, a + 1, a + 34, a, a + 34, a + 33])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_INDEX] = ix
	patch_mesh = ArrayMesh.new(); patch_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); patch_mesh.surface_set_material(0, terrain_mat)

func set_sun(d: Vector3) -> void:
	if d.distance_to(last_sun) > 0.012:
		last_sun = d; shadow_mat.set_shader_parameter("sd", d); shadow_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func update_lod(cam: Vector3, zoom: float) -> void:
	if cam.distance_squared_to(last_cam) < 2.0 and absf(zoom - last_zoom) < 0.02 * zoom: return
	last_cam = cam; last_zoom = zoom; used = 0
	_sel(7, 0, 0, cam, zoom)
	for i in range(used, pool.size()): RenderingServer.instance_set_visible(pool[i], false)

func _dist(l: int, ix: int, iz: int, cam: Vector3) -> float:
	var s := 64.0 * (1 << l); var x0 := -HALF + ix * s; var z0 := -HALF + iz * s
	var g := mm[l]; var k := (iz * (128 >> l) + ix) * 2
	var dx := maxf(maxf(x0 - cam.x, cam.x - x0 - s), 0.0); var dz := maxf(maxf(z0 - cam.z, cam.z - z0 - s), 0.0); var dy := maxf(maxf(g[k] - cam.y, cam.y - g[k + 1]), 0.0)
	return sqrt(dx * dx + dy * dy + dz * dz)

func _sel(l: int, ix: int, iz: int, cam: Vector3, zoom: float) -> void:
	var g := mm[l]; var k := (iz * (128 >> l) + ix) * 2
	if g[k + 1] < -12.0: return
	var split := l > 0 and _dist(l, ix, iz, cam) / zoom < range0 * (1 << (l - 1))
	if split:
		for a in 2: for b in 2: _sel(l - 1, ix * 2 + b, iz * 2 + a, cam, zoom)
		return
	var s := 64.0 * (1 << l)
	if used >= pool.size():
		var r := RenderingServer.instance_create2(patch_mesh.get_rid(), scenario); pool.append(r)
	var q := pool[used]; used += 1
	var sc := s / 32.0
	RenderingServer.instance_set_transform(q, Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), Vector3(-HALF + ix * s, 0, -HALF + iz * s)))
	RenderingServer.instance_set_custom_aabb(q, AABB(Vector3(0, g[k] / sc - 1.0, 0), Vector3(32, (g[k + 1] - g[k]) / sc + 2.0, 32)))
	RenderingServer.instance_set_visible(q, true)

func _exit_tree() -> void:
	for r in pool: RenderingServer.free_rid(r)

# ------------------------------------------------------------------ agua
var sea: MeshInstance3D
var water_mats: Array[ShaderMaterial] = []
func build_water() -> void:
	var wp := {"waves_tex": tex.waves}
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var seg := 128; var rings := 120
	v.append(Vector3.ZERO)
	for r in rings:
		var rad := 1.2 * pow(1.0845, r) + r * 0.55
		for a in seg: var t := TAU * (a + 0.5 * (r & 1)) / seg; v.append(Vector3(cos(t) * rad, 0, sin(t) * rad))
	for a in seg: ix.append_array([0, 1 + a, 1 + (a + 1) % seg])
	for r in rings - 1:
		for a in seg:
			var p := 1 + r * seg + a; var q := 1 + r * seg + (a + 1) % seg; var u := p + seg; var w := q + seg
			ix.append_array([p, u, q, q, u, w])
	sea = MeshInstance3D.new(); sea.mesh = _mesh(v, ix); sea.material_override = mat("water", wp); sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.custom_aabb = AABB(Vector3(-20000, -5, -20000), Vector3(40000, 10, 40000)); root.add_child(sea); water_mats.append(sea.material_override)
	# lago
	v = PackedVector3Array(); ix = PackedInt32Array(); v.append(Vector3(lake.x, lake.level, lake.z)); var c := cos(lake.rot); var s := sin(lake.rot)
	var R := 26; seg = 120
	for r in range(1, R + 1):
		for a in seg:
			var t := TAU * a / seg; var k := (1.10 + 0.13 * sin(3 * t + 0.6) + 0.08 * sin(5 * t + 2.1) + 0.05 * sin(9 * t)) * r / R
			var u: float = cos(t) * k * lake.rx; var w: float = sin(t) * k * lake.rz
			v.append(Vector3(lake.x + u * c - w * s, lake.level, lake.z + u * s + w * c))
	for a in seg: ix.append_array([0, 1 + a, 1 + (a + 1) % seg])
	for r in R - 1:
		for a in seg:
			var p := 1 + r * seg + a; var q := 1 + r * seg + (a + 1) % seg; ix.append_array([p, p + seg, q, q, p + seg, q + seg])
	var lm := MeshInstance3D.new(); lm.mesh = _mesh(v, ix); lm.material_override = mat("water", {"waves_tex": tex.waves, "amp": 0.12, "deep": Vector3(0.008, 0.045, 0.055), "shallow": Vector3(0.05, 0.17, 0.14)}); lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lm); water_mats.append(lm.material_override)
	# rio
	v = PackedVector3Array(); ix = PackedInt32Array(); var col := PackedColorArray(); var cols := 7; var n := 0; var fy: float = info.fall[1]; var by: float = info.fall[3]
	for i in river.size():
		var p := river[i]
		if lake_d(p.x, p.z) < 0.03 or p.y < 0.02: continue
		var a := river[maxi(i - 1, 0)]; var b := river[mini(i + 1, river.size() - 1)]; var d := Vector3(b.x - a.x, 0, b.z - a.z); var len := d.length(); d /= len
		var grad := (a.y - b.y) / len; var turb := clampf(grad * 3.0, 0.0, 0.55) + clampf(1.0 - absf(p.z - 334.0) / 46.0, 0.0, 1.0) * (0.95 if p.y < by + 1.0 else 0.0)
		if p.y > by + 0.8 and p.y < fy - 0.5: turb = 1.0
		var side := Vector3(-d.z, 0, d.x)
		for k in cols:
			var u := (k / float(cols - 1)) * 2.0 - 1.0
			v.append(p + side * u * river_w[i] * 1.12 - Vector3(0, 0.03, 0)); col.append(Color(d.x * 0.5 + 0.5, d.z * 0.5 + 0.5, clampf(0.25 + grad * 6.0, 0.2, 1.0) * (1.0 - 0.5 * u * u), clampf(turb, 0, 1)))
		if n > 0:
			for k in cols - 1: var q := (n - 1) * cols + k; ix.append_array([q, q + cols, q + 1, q + 1, q + cols, q + cols + 1])
		n += 1
	var rm := MeshInstance3D.new(); rm.mesh = _mesh(v, ix, col); rm.material_override = mat("water", {"waves_tex": tex.waves, "flow": 1.0, "amp": 0.0, "deep": Vector3(0.012, 0.055, 0.055), "shallow": Vector3(0.06, 0.17, 0.14)}); rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rm.sorting_offset = 1.0; root.add_child(rm); water_mats.append(rm.material_override)

func _mesh(v: PackedVector3Array, ix: PackedInt32Array, col := PackedColorArray()) -> ArrayMesh:
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_INDEX] = ix
	var nn := PackedVector3Array(); nn.resize(v.size()); nn.fill(Vector3.UP); arr[Mesh.ARRAY_NORMAL] = nn
	if col.size() > 0: arr[Mesh.ARRAY_COLOR] = col
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m

## Le malhas .bmesh geradas pelo Python.
func load_mesh(name: String, mats := {}) -> ArrayMesh:
	var b := FileAccess.get_file_as_bytes("res://data/" + name + ".bmesh"); var e := b.find(10)
	var hd: Dictionary = JSON.parse_string(b.slice(0, e).get_string_from_utf8()); var o := e + 1; o += (4 - o % 4) % 4
	var m := ArrayMesh.new()
	for s in hd.surfaces:
		var n := int(s.vc); var arr := []; arr.resize(Mesh.ARRAY_MAX); var fl := 0
		for at in s.attrs:
			match at:
				"pos": arr[Mesh.ARRAY_VERTEX] = b.slice(o, o + n * 12).to_vector3_array(); o += n * 12
				"nrm": arr[Mesh.ARRAY_NORMAL] = b.slice(o, o + n * 12).to_vector3_array(); o += n * 12
				"tan": arr[Mesh.ARRAY_TANGENT] = b.slice(o, o + n * 16).to_float32_array(); o += n * 16
				"uv": arr[Mesh.ARRAY_TEX_UV] = b.slice(o, o + n * 8).to_vector2_array(); o += n * 8
				"uv2": arr[Mesh.ARRAY_TEX_UV2] = b.slice(o, o + n * 8).to_vector2_array(); o += n * 8
				"col": arr[Mesh.ARRAY_COLOR] = b.slice(o, o + n * 16).to_color_array(); o += n * 16
				"cus": arr[Mesh.ARRAY_CUSTOM0] = b.slice(o, o + n * 16).to_float32_array(); o += n * 16; fl |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
				"bon": arr[Mesh.ARRAY_BONES] = b.slice(o, o + n * 16).to_int32_array(); o += n * 16
				"wei": arr[Mesh.ARRAY_WEIGHTS] = b.slice(o, o + n * 16).to_float32_array(); o += n * 16
		arr[Mesh.ARRAY_INDEX] = b.slice(o, o + int(s.ic) * 4).to_int32_array(); o += int(s.ic) * 4
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fl)
		var i := m.get_surface_count() - 1; m.surface_set_name(i, s.mat)
		if mats.has(s.mat): m.surface_set_material(i, mats[s.mat])
	if hd.has("extra"): m.set_meta("extra", hd.extra)
	return m
