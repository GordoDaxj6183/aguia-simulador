extends Node3D
func _ready() -> void:
	World.load_data(); World.tex_shadow = ImageTexture.create_from_image(Image.create_from_data(1, 1, false, Image.FORMAT_L8, PackedByteArray([255])))
	RenderingServer.global_shader_parameter_set("cloud_cover", 0.0)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.45, 0.55, 0.6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.7, 0.75, 0.85); e.ambient_light_energy = 0.6; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.3
	var we := WorldEnvironment.new(); we.environment = e; add_child(we); var l := DirectionalLight3D.new(); l.light_energy = 1.8; add_child(l); l.look_at_from_position(Vector3(-1.2, 1.5, 1.3), Vector3.ZERO)
	var c := Camera3D.new(); add_child(c); c.make_current(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 6.4; c.position = Vector3(3.6, 3.0, 10); c.near = 0.01; c.look_at(Vector3(3.6, -0.2, 0)); get_viewport().msaa_3d = Viewport.MSAA_4X
	var S := [["coelho", 0, 3.2, 1.0, 0.4], ["rato", 0, 9.0, 1.0, 0.1], ["truta", 2, 2.2, 0, 0.46], ["salmao", 2, 1.4, 0, 0.74], ["salmaorei", 2, 1.1, 0, 1.0], ["gaivota", 1, 0.9, 0, 0.5], ["gaivota_p", 1, 1.8, 0, 0.5], ["corvo", 1, 0.95, 0, 0.5], ["corvo_p", 1, 1.8, 0, 0.5], ["pescadora", 1, 0.75, 0, 0.5], ["pescadora_p", 1, 1.6, 0, 0.5], ["pato", 1, 1.0, 0, 0.5], ["pato_p", 1, 1.8, 0, 0.5], ["cervo", 0, 0.62, 0.0, 1.5], ["corca", 0, 0.62, 0.0, 1.5], ["urso", 0, 0.5, 0.0, 1.8], ["orca", 3, 0.17, 0, 6.0], ["pescador", 4, 0.5, 0, 1.8], ["observador", 4, 0.6, 0, 1.8], ["morador", 4, 0.6, 0, 1.8], ["filhote", 0, 3.4, 0, 0.3]]
	for i in S.size():
		var s: Array = S[i]; var m = World.mat("animal", {"kind": s[1], "gait": s[3], "len": s[4], "shine": 0.8 if s[1] in [2, 3] else 0.0}); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = World.load_mesh(s[0], {"animal": m}); mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, -2.1).scaled(Vector3.ONE * s[2]), Vector3((i % 7) * 1.25, 1.9 - (i / 7) * 1.55, 0))); mm.set_instance_custom_data(0, Color(1.0, 0.5, 0.0, 0.0)); var n := MultiMeshInstance3D.new(); n.multimesh = mm; add_child(n)
	for i in 5: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); get_tree().quit()
