extends RefCounted
func run(m: Node, a: PackedStringArray) -> void:
	m.start(); m.capture(false); var E = m.eagle; var P := {}
	Input.action_press("flap"); E.aim_pitch = 0.2
	for i in 60: m._process(1.0 / 60.0)
	E.aim_pitch = 0.0
	var tot := 0
	for i in 600:
		if i % 120 == 0: E.aim_yaw += 0.8
		var t := Time.get_ticks_usec(); m._process(1.0 / 60.0); tot += Time.get_ticks_usec() - t
	print("quadro completo: %.2f ms  st=%d v=%.1f agl=%.1f p=%s" % [tot / 600000.0, E.state, E.speed, E.agl, E.global_position])
	var c := func(n: String, f: Callable):
		var t := Time.get_ticks_usec()
		for i in 200: f.call()
		print("  %-14s %.3f ms" % [n, (Time.get_ticks_usec() - t) / 200000.0])
	c.call("sky", func(): m.sky.step(0.016)); c.call("places", func(): m.places.step(0.016, 0.0)); c.call("eagle", func(): E.step(0.016)); c.call("rig.pose", func(): E.rig.pose(0.016)); c.call("life", func(): m.life.step(0.016, m.cam.global_position, m.look, 1.0, 0.0)); c.call("fx", func(): m.fx.step(0.016, m.cam.global_position, 0.0, 0.0)); c.call("world.lod", func(): World.last_zoom = -1.0; World.update_lod(m.cam.global_position, 1.0)); c.call("forest", func(): m.forest.last = Vector3(1e9, 0, 0); m.forest.update(m.cam.global_position, m.look, 1.0, 70.0, m.gaze, 0.0)); c.call("camera", func(): m._camera(0.016)); c.call("find_target", func(): E.find_target(m.look)); c.call("focus", func(): m.vis = 1.0; m._focus(0.016)); c.call("ambient", func(): Sfx.ambient(0.016, m.cam.global_position, 10, 10, 0, false, 0, 0, 0.5, Vector3.ZERO)); c.call("play", func(): m._play(0.016, 0.016))
	m.get_tree().quit()
