extends Node
## Piloto automatico de teste: roda a fisica sem render e imprime a telemetria.
func _ready() -> void:
	World.load_data(); var r := Node3D.new(); add_child(r); World.build(r)
	var sky = load("res://scripts/sky.gd").new(); r.add_child(sky); var fo = load("res://scripts/forest.gd").new(); r.add_child(fo); var pl = load("res://scripts/places.gd").new(); r.add_child(pl)
	var e = load("res://scripts/eagle.gd").new(); e.sky = sky; e.forest = fo; e.places = pl; r.add_child(e); e.event.connect(func(n, d): if n != "flap" and n != "step" and n != "rustle": print("   >", n, " ", d))
	var P: Dictionary = pl.perches[0]
	for q in pl.perches: if q.name == "Seu ninho": P = q
	print("poleiros ", pl.perches.size(), " ", World.poi.get("cais"), " ", World.poi.get("naufragio"), " ", World.poi.get("ponte")); e.place(P, 1.0); e.view_dir = e.aim()
	var plan := [[1.0, {}, 0.0], [6.0, {"flap": true}, 0.25], [8.0, {}, 0.0], [3.0, {"flap": true}, 0.35], [5.0, {"dive": true}, -1.2], [3.0, {}, 0.6], [6.0, {}, 0.0], [4.0, {"brake": true}, 0.0]]
	var t := 0.0; var dt := 1.0 / 60.0; var us := 0
	for p in plan:
		e.aim_pitch = p[2]; for k in ["flap", "dive", "brake", "talons"]: e.inp[k] = p[1].get(k, false)
		var n := int(p[0] / dt)
		for i in n:
			e.view_dir = e.aim(); var a := Time.get_ticks_usec(); e.step(dt); us += Time.get_ticks_usec() - a; t += dt
			if i % 60 == 59: print("%5.1fs st=%d v=%5.1f vy=%5.1f agl=%6.1f g=%4.2f stam=%.2f lift=%.1f %s" % [t, e.state, e.speed, e.vel.y, e.agl, e.gload, e.stamina, e.lift, p[1]])
	print("ms por passo: ", us / 1000.0 / (t / dt))
	e.inp.brake = false; var tg: Dictionary = e.find_target(Vector3(e.fwd.x, -0.3, e.fwd.z).normalized()); print("alvo ", tg)
	if not tg.is_empty():
		e.begin_land(tg); for i in 900: e.step(dt); if e.state != e.LAND: break
		print("pousou estado ", e.state, " em ", e.st, " pos ", e.global_position); for i in 60: e.step(dt)
	get_tree().quit()
