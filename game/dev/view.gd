extends Node3D
## visualizador da aguia: godot dev/view.tscn -- lista.json
func _ready() -> void:
	World.load_data(); World.tex_shadow = World.tex.noise
	var rig = load("res://scripts/eagle_rig.gd").new(); add_child(rig)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.20, 0.33, 0.58); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.62, 0.72, 0.9); e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.3; e.ssao_enabled = true; e.ssao_radius = 0.06; e.ssao_intensity = 2.0
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var l := DirectionalLight3D.new(); l.light_energy = 2.0; l.light_color = Color(1, 0.94, 0.84); l.shadow_enabled = true; l.directional_shadow_max_distance = 5.0; l.shadow_bias = 0.01; l.shadow_normal_bias = 0.4; add_child(l); l.look_at_from_position(Vector3(-1.2, 1.5, -1.3), Vector3.ZERO)
	var c := Camera3D.new(); c.near = 0.02; add_child(c); c.make_current()
	get_viewport().msaa_3d = Viewport.MSAA_4X
	for s in JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])):
		for k in rig.NAMES: rig.T[k] = 0.0
		for k in s.get("T", {}): rig.T[k] = s.T[k]
		rig.phase = s.get("phase", 0.0); rig.look_yaw = s.get("yaw", 0.0); rig.look_pitch = s.get("pitch", 0.0); rig.look_roll = 0.0; rig.saccade = false
		var bp := deg_to_rad(s.get("body", 0.0)); rig.basis = Basis(Vector3.RIGHT, bp); rig.up_body = rig.basis.inverse() * Vector3.UP
		if s.get("stand", false):
			for i in 2: var w := Vector3((0.05 if i == 0 else -0.05), s.get("fy", -0.245), -0.02); rig.foot_t[i] = Transform3D(rig.basis.inverse() * Basis(Vector3.UP, (-0.2 if i == 0 else 0.2)), rig.basis.inverse() * w)
		rig.fp(s.get("fp", false)); rig.snap(); rig.pose(0.0)
		var p := Vector3(s.pos[0], s.pos[1], s.pos[2]); var q := Vector3(s.look[0], s.look[1], s.look[2])
		c.fov = s.get("fov", 40); c.look_at_from_position(p, q)
		for i in 4: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(s.name)
	get_tree().quit()
