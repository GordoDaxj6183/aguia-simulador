extends RefCounted
func run(m: Node, a: PackedStringArray) -> void:
	var v := m.get_viewport(); var t := Time.get_ticks_msec()
	for q in (a[1].split(",") if a.size() > 1 else ["1", "0", "3", "2"]):
		m.apply_quality(int(q)); if a.size() > 2: v.scaling_3d_mode = int(a[2])
		for i in 3: await RenderingServer.frame_post_draw; print("q", q, " quadro ", i, " ", Time.get_ticks_msec() - t, " ms  tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); t = Time.get_ticks_msec()
	print("QTEST FIM"); m.get_tree().quit()
