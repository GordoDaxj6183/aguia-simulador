extends Node3D
## Particulas, aneis na agua, cachoeira, fumaca, vortices das asas.
var rings: MultiMesh; var rd: Array = []; var softq: QuadMesh; var eagle: Node3D; var places: Node3D
var pool := {}; var pi := {}; var trail: MeshInstance3D; var im := ImmediateMesh.new(); var tr := [[], []]; var th: CPUParticles3D; var th_cd := 0.0; var rainp: CPUParticles3D; var conts: Array = []; var ringn := 0
func _soft(lit := 1.0, hard := 0.0, fade := 1.0, emit := Vector3.ZERO) -> ShaderMaterial: return World.mat("soft", {"lit": lit, "hard": hard, "fade": fade, "emit": emit})
func _ramp(cs: Array, of: Array) -> Gradient: var g := Gradient.new(); g.offsets = PackedFloat32Array(of); g.colors = PackedColorArray(cs); return g
func _curve(p: Array) -> Curve:
	var c := Curve.new(); c.max_value = 4.0
	for q in p: c.add_point(Vector2(q[0], q[1]))
	return c
func _p(n: int, life: float, m: Material, sz: float, one := true) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = n; p.lifetime = life; p.one_shot = one; p.emitting = false; p.explosiveness = 0.95 if one else 0.0; var q := QuadMesh.new(); q.size = Vector2(sz, sz); q.material = m; p.mesh = q; p.local_coords = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.angle_min = -180; p.angle_max = 180; p.color = Color.WHITE; add_child(p); return p
func setup() -> void:
	var q := PlaneMesh.new(); q.size = Vector2(2, 2); q.material = World.mat("ring"); rings = MultiMesh.new(); rings.transform_format = MultiMesh.TRANSFORM_3D; rings.use_colors = true; rings.use_custom_data = true; rings.mesh = q; rings.instance_count = 48; rings.custom_aabb = AABB(Vector3(-9000, -10, -9000), Vector3(18000, 400, 18000)); var ri := MultiMeshInstance3D.new(); ri.multimesh = rings; ri.custom_aabb = rings.custom_aabb; ri.sorting_offset = 50.0; ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ri)
	for i in 48: rings.set_instance_color(i, Color.WHITE); rd.append([Vector3.ZERO, 1.0, 1.0, 1.0]); rings.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var white := _ramp([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)], [0, 0.5, 1])
	pool["splash"] = []; pool["mist"] = []; pool["pena"] = []; pool["spout"] = []; pool["folha"] = []; pool["dust"] = []
	for i in 6:
		var s := _p(90, 0.95, _soft(1, 1, 0.10), 0.026); s.direction = Vector3.UP; s.spread = 34; s.initial_velocity_min = 1.6; s.initial_velocity_max = 5.4; s.gravity = Vector3(0, -9.8, 0); s.color_ramp = white; s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; s.emission_sphere_radius = 0.22; s.scale_amount_min = 0.4; s.scale_amount_max = 1.5; pool.splash.append(s)
		var m := _p(9, 1.1, _soft(1, 0, 0.5), 0.9); m.direction = Vector3.UP; m.spread = 60; m.initial_velocity_min = 0.4; m.initial_velocity_max = 1.5; m.gravity = Vector3(0, -0.8, 0); m.color_ramp = _ramp([Color(1, 1, 1, 0.26), Color(1, 1, 1, 0)], [0, 1]); m.scale_amount_curve = _curve([[0, 0.4], [1, 1.5]]); pool.mist.append(m)
	for i in 3:
		var f := _p(12, 3.6, null, 0.09); var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.34, 0.26, 0.19); sm.cull_mode = BaseMaterial3D.CULL_DISABLED; var fq := QuadMesh.new(); fq.size = Vector2(0.022, 0.085); fq.material = sm; f.mesh = fq; f.spread = 180; f.initial_velocity_min = 0.6; f.initial_velocity_max = 2.4; f.gravity = Vector3(0, -0.7, 0); f.damping_min = 1; f.damping_max = 2; f.angular_velocity_min = -200; f.angular_velocity_max = 200; f.particle_flag_rotate_y = true; f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; f.emission_sphere_radius = 0.2; f.scale_amount_curve = _curve([[0, 1], [0.8, 1], [1, 0]]); pool.pena.append(f)
		var l := _p(16, 1.8, null, 0.09); var lm := StandardMaterial3D.new(); lm.albedo_color = Color(0.10, 0.17, 0.07); lm.cull_mode = BaseMaterial3D.CULL_DISABLED; var lq := QuadMesh.new(); lq.size = Vector2(0.05, 0.07); lq.material = lm; l.mesh = lq; l.spread = 180; l.initial_velocity_min = 0.8; l.initial_velocity_max = 3; l.gravity = Vector3(0, -2.4, 0); l.angular_velocity_min = -400; l.angular_velocity_max = 400; l.particle_flag_rotate_y = true; l.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; l.emission_sphere_radius = 0.5; l.scale_amount_curve = _curve([[0, 1], [0.7, 1], [1, 0]]); pool.folha.append(l)
		var sp := _p(26, 2.4, _soft(1, 0, 1), 1.3); sp.direction = Vector3.UP; sp.spread = 11; sp.initial_velocity_min = 4; sp.initial_velocity_max = 8.5; sp.gravity = Vector3(0.6, -3.6, 0.3); sp.explosiveness = 0.75; sp.color_ramp = _ramp([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.30), Color(1, 1, 1, 0)], [0, 0.4, 1]); sp.scale_amount_curve = _curve([[0, 0.35], [1, 2.2]]); pool.spout.append(sp)
		var d := _p(10, 0.9, _soft(1, 0, 0.3), 0.5); d.direction = Vector3.UP; d.spread = 80; d.initial_velocity_min = 0.4; d.initial_velocity_max = 1.4; d.gravity = Vector3.ZERO; d.color_ramp = _ramp([Color(0.6, 0.52, 0.40, 0.35), Color(0.6, 0.52, 0.4, 0)], [0, 1]); d.scale_amount_curve = _curve([[0, 0.5], [1, 1.6]]); pool.dust.append(d)
	for k in pool: pi[k] = 0
	_fall(); _smokes(); _thermal()
	trail = MeshInstance3D.new(); trail.mesh = im; trail.material_override = World.mat("trail"); trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; trail.custom_aabb = AABB(Vector3(-9000, -100, -9000), Vector3(18000, 2500, 18000)); add_child(trail)
	rainp = _p(700, 0.75, null, 0.1, false); var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.albedo_color = Color(0.75, 0.82, 0.9, 0.24); rm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; var rq := QuadMesh.new(); rq.size = Vector2(0.012, 0.75); rq.material = rm; rainp.mesh = rq; rainp.angle_min = 0; rainp.angle_max = 0; rainp.direction = Vector3.DOWN; rainp.spread = 2; rainp.initial_velocity_min = 17; rainp.initial_velocity_max = 21; rainp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; rainp.emission_box_extents = Vector3(13, 5, 13)
func _fall() -> void:
	var f: Array = World.info.fall; var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var nn := PackedVector3Array(); var x0: float = f[0] + 1.0; var y0: float = f[1] + 0.05; var z0: float = f[2] - 1.5; var H: float = f[1] - f[3]; var cols := 13; var rows := 26
	for r in rows: var t := r / float(rows - 1); for c in cols: var u := c / float(cols - 1); var w := lerpf(11.0, 14.5, t); v.append(Vector3(x0 + (u - 0.5) * 2.0 * w + 2.0 * t, y0 - H * t * t * 0.35 - H * t * 0.65, z0 + 1.2 + 11.5 * sqrt(t) - 1.8 * absf(u - 0.5) * 2.0 + 0.8 * sin(u * 13.0) * t)); uv.append(Vector2(u, t)); nn.append(Vector3(0, 0.1, 1))
	for r in rows - 1: for c in cols - 1: var a := r * cols + c; ix.append_array([a, a + 1, a + cols, a + 1, a + cols + 1, a + cols])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix; arr[Mesh.ARRAY_NORMAL] = nn; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var mt = World.mat("fall")
	for k in 2: var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mt; mi.position = Vector3(0, 0, -0.8 * k); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.sorting_offset = 3.0 + k; add_child(mi)
	var mist := _p(46, 5.0, _soft(1, 0, 5), 11.0, false); mist.position = Vector3(x0 + 2, f[3] + 1.0, z0 + 14); mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; mist.emission_box_extents = Vector3(13, 0.5, 4); mist.direction = Vector3(0, 1, 0.5); mist.spread = 40; mist.initial_velocity_min = 1.2; mist.initial_velocity_max = 4.2; mist.gravity = Vector3(0.2, -0.25, 0.4); mist.color_ramp = _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 0.23), Color(1, 1, 1, 0)], [0, 0.25, 1]); mist.scale_amount_curve = _curve([[0, 0.4], [1, 1.7]]); conts.append([mist, 1600.0])
	World.poi["cachoeira"] = Vector3(x0, 90, z0 + 8)
func _smokes() -> void:
	for s in places.smokes: var p := _p(16, 7.0, _soft(1, 0, 1), 1.5, false); p.position = s; p.direction = Vector3.UP; p.spread = 9; p.initial_velocity_min = 0.9; p.initial_velocity_max = 1.5; p.gravity = Vector3(0.22, 0.05, 0.10); p.color_ramp = _ramp([Color(0.55, 0.56, 0.60, 0), Color(0.55, 0.56, 0.6, 0.30), Color(0.6, 0.62, 0.66, 0)], [0, 0.12, 1]); p.scale_amount_curve = _curve([[0, 0.35], [1, 2.3]]); conts.append([p, 1100.0])
	var f := _p(22, 0.75, _soft(0, 0, 0.2, Vector3(1.2, 0.35, 0.05)), 0.42, false); f.position = places.fire_pos; f.direction = Vector3.UP; f.spread = 12; f.initial_velocity_min = 0.6; f.initial_velocity_max = 1.5; f.gravity = Vector3(0, 0.6, 0); f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; f.emission_sphere_radius = 0.14; f.color_ramp = _ramp([Color(1, 0.75, 0.3, 0.8), Color(1, 0.35, 0.08, 0.6), Color(0.4, 0.1, 0.05, 0)], [0, 0.5, 1]); f.scale_amount_curve = _curve([[0, 1.1], [1, 0.25]]); conts.append([f, 400.0])
	var fs := _p(14, 6.0, _soft(1, 0, 1), 1.1, false); fs.position = places.fire_pos + Vector3(0, 0.6, 0); fs.direction = Vector3.UP; fs.spread = 8; fs.initial_velocity_min = 1.0; fs.initial_velocity_max = 1.7; fs.gravity = Vector3(0.18, 0.05, 0.1); fs.color_ramp = _ramp([Color(0.5, 0.5, 0.54, 0), Color(0.5, 0.5, 0.54, 0.26), Color(0.6, 0.6, 0.62, 0)], [0, 0.15, 1]); fs.scale_amount_curve = _curve([[0, 0.3], [1, 2.4]]); conts.append([fs, 900.0])
	places.fire = OmniLight3D.new(); places.fire.position = places.fire_pos + Vector3(0, 0.5, 0); places.fire.light_color = Color(1, 0.55, 0.22); places.fire.omni_range = 11; places.fire.light_energy = 2; add_child(places.fire)
func _thermal() -> void:
	th = _p(120, 9.0, null, 0.1, false); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.97, 0.86, 0.75); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; var q := QuadMesh.new(); q.size = Vector2(0.11, 0.11); q.material = m; th.mesh = q; th.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; th.direction = Vector3.UP; th.spread = 8; th.initial_velocity_min = 4; th.initial_velocity_max = 7; th.gravity = Vector3.ZERO; th.orbit_velocity_min = 0; th.color_ramp = _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)], [0, 0.3, 1]); th.randomness = 1.0
func _emit(k: String, p: Vector3) -> CPUParticles3D: var a: Array = pool[k]; pi[k] = (pi[k] + 1) % a.size(); var e: CPUParticles3D = a[pi[k]]; e.global_position = p; e.restart(); e.emitting = true; return e
func splash(p: Vector3, s := 1.0) -> void:
	var e := _emit("splash", p); e.scale = Vector3.ONE * s; e.initial_velocity_max = 5.4 * sqrt(s); e.initial_velocity_min = 1.6 * sqrt(s); e.scale_amount_max = 1.5 * lerpf(1.0, s, 0.6); if s > 0.6: _emit("mist", p).scale = Vector3.ONE * s
	ring(p, 1.5 + 2.6 * s)
func feathers(p: Vector3) -> void: _emit("pena", p)
func leaves(p: Vector3) -> void: _emit("folha", p)
func dust(p: Vector3) -> void: _emit("dust", p)
func spout(p: Vector3) -> void: _emit("spout", p)
func ring(p: Vector3, r: float, a := 1.0) -> void: ringn = (ringn + 1) % 48; rd[ringn] = [p + Vector3(0, 0.05, 0), 0.0, r, a]
func step(dt: float, cam: Vector3, rain: float, vis: float) -> void:
	for i in 48:
		var r: Array = rd[i]; if r[1] >= 1.0: continue
		r[1] = minf(1.0, r[1] + dt / (1.3 + r[2] * 0.22)); rings.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (r[2] if r[1] < 1.0 else 0.0)), r[0])); rings.set_instance_custom_data(i, Color(r[1], r[3], 0, 0))
	for c in conts: var on: bool = c[0].position.distance_to(cam) < c[1] * (1.0 + vis * 2.0); if c[0].emitting != on: c[0].emitting = on; c[0].visible = on
	if places.fire != null: places.fire.light_energy = 1.6 + 0.6 * sin(World.last_zoom + Time.get_ticks_msec() * 0.013) + 0.4 * sin(Time.get_ticks_msec() * 0.031)
	rainp.emitting = rain > 0.05; rainp.visible = rain > 0.05; rainp.global_position = cam + Vector3(0, 7, 0)
	th_cd -= dt
	if th_cd < 0.0:
		th_cd = 0.5; var b = null; var bd := 420.0
		for t in eagle.thermals: var d: float = Vector2(cam.x, cam.z).distance_to(t.p); if d < bd: bd = d; b = t
		if b == null: th.emitting = false
		else: var y := clampf(cam.y, World.height(b.p.x, b.p.y) + 12, b.top - 20); th.global_position = Vector3(b.p.x, y - 14, b.p.y); th.emission_box_extents = Vector3(b.r * 0.62, 22, b.r * 0.62); th.emitting = true
	# vortices nas pontas das asas em curva forte e no mergulho
	var g := clampf((eagle.gload - 1.7) * 0.55, 0, 1) * clampf((eagle.speed - 12.0) / 10.0, 0, 1) + clampf((eagle.speed - 30.0) / 22.0, 0, 1) * 0.8 if eagle.state == 0 else 0.0; im.clear_surfaces(); var any := false
	for s in 2:
		var a: Array = tr[s]; a.push_front([eagle.global_transform * eagle.rig.wing_tip[s], g]); if a.size() > 30: a.pop_back()
		var mx := 0.0; for q in a: mx = maxf(mx, q[1])
		if mx < 0.03 or a.size() < 3: continue
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in a.size(): var p: Vector3 = a[i][0]; var n: Vector3 = a[mini(i + 1, a.size() - 1)][0] - a[maxi(i - 1, 0)][0]; var sd := n.cross(cam - p); sd = sd.normalized() * (0.012 + 0.03 * i / 30.0) if sd.length() > 0.0001 else Vector3.ZERO; var al: float = a[i][1] * pow(1.0 - i / float(a.size()), 1.3) * 0.5; for k in 2: im.surface_set_color(Color(1, 1, 1, al)); im.surface_set_uv(Vector2(k, 0)); im.surface_add_vertex(p + sd * (1.0 if k == 0 else -1.0))
		im.surface_end()
