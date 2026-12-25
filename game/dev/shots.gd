extends RefCounted
## json: [{name, wait, do:[...]}] comandos: start, aim y p, keys {}, pos x y z, state, fpv, vis z, hour h, cover c, run s, hold kind
var m: Node; var hz := 30.0
func run(main: Node, a: PackedStringArray) -> void:
	m = main; main.set_meta("dev", self); var l: Array = JSON.parse_string(FileAccess.get_file_as_string(a[1])); m.ui.fa = 0.0; m.apply_quality(int(OS.get_environment("QQ")) if OS.has_environment("QQ") else 1); m.get_viewport().scaling_3d_mode = int(OS.get_environment("SM")) if OS.has_environment("SM") else 0; m.get_viewport().scaling_3d_scale = float(OS.get_environment("SS")) if OS.has_environment("SS") else 1.0; print("modo ", m.get_viewport().scaling_3d_mode); await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	for s in l:
		for c in s.do: await _do(c)
		if s.has("name"): m.get_viewport().get_texture().get_image().save_png(s.name); print("ok ", s.name.get_file(), " st=", m.eagle.state, " v=%.1f agl=%.1f fps_tris=%d draws=%d" % [m.eagle.speed, m.eagle.agl, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	m.get_tree().quit()
func _do(c: Array) -> void:
	var E: Node3D = m.eagle
	match c[0]:
		"start": m.start(); m.ui.fa = 0.0; m.capture(false)
		"menu": m.ui.show_menu(c[1])
		"aim": E.aim_yaw = c[1]; E.aim_pitch = c[2]
		"at":
			var p := Vector3(c[1], c[2], c[3]); if c.size() > 4: p.y += World.ground(p.x, p.z)
			E.global_position = p; E.state = E.FLY; E.fwd = E.dir(E.aim_yaw, 0); E.vel = E.aim() * 15.0; E.upv = Vector3.UP; E.takeoff = 0.0; E.tuckv = 0.0; E.st = 5.0; m.piv = p
		"speed": E.vel = E.aim() * c[1]
		"perch": 
			for q in m.places.perches: if q.name == c[1]: E.place(q, c[2]); m.piv = E.global_position; break
		"fpv": m.fpv = c[1]; m.fpk = 1.0 if c[1] else 0.0
		"hour": m.sky.hour = c[1]; m.sky.step(0.0)
		"cover": m.sky.cover = c[1]; m.sky.cover_t = c[1]; m.sky.rain = c[2]; m.sky.rain_t = c[2]
		"q": m.apply_quality(c[1])
		"zoom": m.zoom_t = c[1]
		"key":
			if c[2]: Input.action_press(c[1])
			else: Input.action_release(c[1])
		"use": m._use()
		"cam": m.dev_cam = Vector3(c[1], c[2], c[3]); m.cfg.hud = false
		"hudon": m.cfg.hud = true; m.dev_cam = Vector3.ZERO
		"walk": E.state = E.WALK; var p := Vector3(c[1], 0, c[2]); p.y = World.height(p.x, p.z) + 0.22; E.global_position = p; E.perch = {}; E.vel = Vector3.ZERO; E.st = 2.0; E.body_yaw = E.aim_yaw; E._plant()
		"land":
			for q in m.places.perches: if q.name == c[1]: E.begin_land(q); break
		"wait":
			for i in int(c[1]): await RenderingServer.frame_post_draw
		"hold": for a in m.life.L: if a.k == c[1] and a.on and not a.held: m._catch(a); break
		"near": for a in m.life.L: if a.k == c[1] and a.on: E.global_position = a.p + Vector3(c[2], c[3], c[4]); var d: Vector3 = (a.p - E.global_position).normalized(); E.aim_yaw = atan2(-d.x, -d.z); E.aim_pitch = asin(d.y); E.state = E.FLY; E.vel = E.aim() * c[5]; E.fwd = E.aim(); m.piv = E.global_position; break
		"face": for a in m.life.L: if a.k == c[1] and a.on and (c.size() < 3 or a.p.distance_to(E.global_position) > c[2]): var d: Vector3 = (a.p + Vector3(0, c[3] if c.size() > 3 else 0.2, 0) - m.cam.global_position).normalized(); E.aim_yaw = atan2(-d.x, -d.z); E.aim_pitch = asin(d.y); break
		"lookat": var d: Vector3 = (Vector3(c[1], c[2], c[3]) - E.global_position).normalized(); E.aim_yaw = atan2(-d.x, -d.z); E.aim_pitch = asin(d.y)
		"poi": var d: Vector3 = (World.poi[c[1]] + Vector3(0, c[2], 0) - E.global_position).normalized(); E.aim_yaw = atan2(-d.x, -d.z); E.aim_pitch = asin(d.y)
		"sim":   # avanca a logica sem renderizar: rapido
			RenderingServer.render_loop_enabled = false; var n := int(c[1] * 60.0); for i in n: m.ui.fa = 0.0; m._process(1.0 / 60.0)
			RenderingServer.render_loop_enabled = true
		"frames":
			var v := m.get_viewport(); var t := Time.get_ticks_msec(); m.forest.flush(); v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; v.scaling_3d_scale = 0.3
			for i in int(c[1]): await RenderingServer.frame_post_draw; m.forest.flush()
			v.scaling_3d_scale = 1.0; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; print("   quadros ", Time.get_ticks_msec() - t, " ms")
		"log": print("log st=%d v=%.1f agl=%.1f p=%s held=%s q=%d xp=%d jr=%d" % [E.state, E.speed, E.agl, E.global_position, E.held.k if E.held != null else "-", m.save.quest, m.save.xp, m.save.journal.size()])
