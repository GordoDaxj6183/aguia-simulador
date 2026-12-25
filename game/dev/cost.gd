extends RefCounted
## custo relativo de cada efeito numa vista tipica de voo
var m: Node
func t(n: String) -> void:
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	var a := Time.get_ticks_msec(); for i in 3: await RenderingServer.frame_post_draw
	print("%-34s %6.0f ms" % [n, (Time.get_ticks_msec() - a) / 3.0])
func run(main: Node, _a: PackedStringArray) -> void:
	m = main; var E = m.eagle; await RenderingServer.frame_post_draw; m.start(); m.capture(false); E.aim_yaw = 0.6; E.global_position = Vector3(560, 140, 250); m.sky.hour = 10.0; m.sky.freeze = true; m.sky.cover = 0.42
	var pr := func(): E.state = E.PERCH; E.perch = {"p": Vector3(560, 140, 250), "kind": 0, "name": "x"}; m._process(0.016)
	pr.call(); m.forest.flush(); m.apply_quality(1); pr.call(); m.forest.flush(); await t("MEDIA completa"); await t("MEDIA completa (2a)")
	var v := m.get_viewport(); var env: Environment = m.sky.env
	v.msaa_3d = 0; await t("  sem MSAA 2x"); v.msaa_3d = 1
	m.sky.sun.shadow_enabled = false; await t("  sem sombras"); m.sky.sun.shadow_enabled = true
	env.background_mode = Environment.BG_COLOR; await t("  sem ceu/nuvens"); env.background_mode = Environment.BG_SKY
	m.forest.visible = false; await t("  sem arvores/rochas"); m.forest.visible = true
	RenderingServer.instance_set_visible(m.forest.grass, false); await t("  sem grama"); RenderingServer.instance_set_visible(m.forest.grass, true)
	for w in World.root.get_children(): if w is MeshInstance3D: w.visible = false
	await t("  sem agua")
	for w in World.root.get_children(): if w is MeshInstance3D: w.visible = true
	env.glow_enabled = false; await t("  sem glow"); env.glow_enabled = true
	m.ui.get_child(0).visible = false; await t("  sem pos-processo"); m.ui.get_child(0).visible = true
	env.ssao_enabled = true; await t("  COM ssao"); env.ssao_enabled = false
	env.volumetric_fog_enabled = true; await t("  COM neblina volumetrica"); env.volumetric_fog_enabled = false
	m.apply_quality(0); pr.call(); m.forest.flush(); await t("BAIXA completa")
	print("CUSTO FIM"); m.get_tree().quit()
