extends Node3D
## Fotografa as arvores em 8 elevacoes pra virar impostor (cor + normal).
func _ready() -> void:
	World.load_data(); const T := 256
	var sv := SubViewport.new(); sv.size = Vector2i(T * 2, T * 2); sv.transparent_bg = true; sv.own_world_3d = true; sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv)
	var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; var we := WorldEnvironment.new(); we.environment = e; sv.add_child(we)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.far = 200.0; sv.add_child(cam); cam.make_current()
	var src := "shader_type spatial; render_mode unshaded, cull_disabled; uniform sampler2D t : source_color, filter_linear_mipmap; uniform int mode; uniform float cut; varying vec3 c; void vertex(){ c = COLOR.rgb; } vec3 lin(vec3 s){ return mix(s/12.92, pow((s+0.055)/1.055, vec3(2.4)), step(0.04045, s)); } void fragment(){ vec4 q = texture(t, UV); if (q.a < cut) discard; ALBEDO = mode == 0 ? q.rgb * c * 1.28 : lin(normalize(NORMAL) * 0.5 + 0.5); }"
	var sh := Shader.new(); sh.code = src
	var A := Image.create(T * 8, T * 3, false, Image.FORMAT_RGBA8); var Nn := Image.create(T * 8, T * 3, false, Image.FORMAT_RGBA8)
	var sp := [["spruce0", 23.4, 11.0], ["fir0", 28.7, 13.5], ["broad0", 11.8, 5.4]]
	for s in 3:
		var ms := {}
		for k in [["bark", "bark_a", 0.0], ["leaf", "branch", 0.45], ["leaf2", "leaves", 0.45]]: var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("t", World.tex[k[1]]); m.set_shader_parameter("cut", k[2]); ms[k[0]] = m
		var mi := MeshInstance3D.new(); mi.mesh = World.load_mesh(sp[s][0], ms); sv.add_child(mi); cam.size = sp[s][1]
		for el in 8:
			var a := deg_to_rad(el * 90.0 / 7.0); var c := Vector3(0, sp[s][2], 0); cam.position = c + Vector3(0, sin(a), cos(a)) * 80.0; cam.look_at(c, Vector3.UP if el < 7 else Vector3(0, 0, -1))
			for md in 2:
				for k in ms: ms[k].set_shader_parameter("mode", md)
				for i in 3: await RenderingServer.frame_post_draw
				var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(T, T, Image.INTERPOLATE_LANCZOS); (A if md == 0 else Nn).blit_rect(im, Rect2i(0, 0, T, T), Vector2i(el * T, s * T))
		mi.queue_free()
	A.save_png("res://tex/imp_a.png"); Nn.save_png("res://tex/imp_n.png"); print("bake ok"); get_tree().quit()
