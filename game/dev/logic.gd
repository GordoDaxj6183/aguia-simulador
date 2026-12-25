extends RefCounted
## Teste de jogabilidade sem render: cada mecanica precisa acontecer de verdade.
var m: Node; var ok := 0; var bad := 0
func chk(n: String, c: bool, x := "") -> void:
	if c: ok += 1
	else: bad += 1
	print("  ", "ok    " if c else "FALHA ", n, "  ", x, "   [xp %d nv %d]" % [m.save.xp, m.save.level])
func sim(s: float, f := Callable()) -> void:
	for i in int(s * 60.0):
		if f.is_valid(): f.call()
		m._process(1.0 / 60.0)
func rel() -> void:
	for a in ["flap", "dive", "fwd", "back", "left", "right", "talons", "vision", "eat", "scream"]: Input.action_release(a)
func at(p: Vector3, yaw: float, pit: float, v: float) -> void:
	var E = m.eagle; E.global_position = p; E.state = E.FLY; E.st = 5.0; E.aim_yaw = yaw; E.aim_pitch = pit; E.vel = E.aim() * v; E.fwd = E.aim(); E.upv = Vector3.UP; E.tuckv = 0.0; E.takeoff = 0.0; m.piv = p
func run(main: Node, _a: PackedStringArray) -> void:
	m = main; var E = m.eagle; var L = m.life; m.start(); m.capture(false); sim(0.6); chk("comeca pousada no ninho", E.state == E.PERCH)
	Input.action_press("flap"); sim(3.0); rel(); chk("decola com Espaco", E.state == E.FLY and E.agl > 20.0, "agl %.0f" % E.agl)
	at(Vector3(560, 420, 500), 0.0, 0.0, 14.0); sim(6.0); chk("plana sem cair", E.state == E.FLY and E.global_position.y > 340.0, "y %.0f v %.1f" % [E.global_position.y, E.speed])
	at(Vector3(-650, 640, 1050), 0.0, -1.3, 15.0); Input.action_press("dive"); var mx := [0.0]; sim(6.5, func(): mx[0] = maxf(mx[0], E.speed)); rel(); chk("mergulho passa de 150 km/h", mx[0] * 3.6 > 150.0, "%d km/h" % int(mx[0] * 3.6)); E.aim_pitch = 0.35; sim(2.5); chk("sai do mergulho subindo", E.state == E.FLY and E.vel.y > 0.0, "vy %.1f agl %.0f" % [E.vel.y, E.agl]); sim(6.0); chk("missao do mergulho", "mergulho" in m.save.get("qd", []))
	var th: Dictionary = E.thermals[0]; at(Vector3(th.p.x, World.height(th.p.x, th.p.y) + 90, th.p.y), 0.0, 0.0, 12.0); var y0: float = E.global_position.y; sim(20.0, func(): E.aim_yaw += 0.62 / 60.0); chk("termica faz subir girando", E.global_position.y > y0 + 25.0, "+%.0f m" % (E.global_position.y - y0))
	# pousos
	var pl := {"n": 0, "ok": 0, "kinds": {}}
	for q in m.places.perches:
		if pl.n >= 24: break
		pl.n += 1; var a: float = pl.n * 0.9; var s: Vector3 = q.p + Vector3(cos(a) * 34, 9, sin(a) * 34); var d: Vector3 = (q.p - s).normalized(); at(s, atan2(-d.x, -d.z), asin(d.y), 13.0); E.begin_land(q); sim(7.0); if E.state == E.PERCH and E.perch.name == q.name: pl.ok += 1
		else: print("      nao pousou: ", q.name, " st ", E.state, " pos ", E.global_position, " alvo ", q.p)
	chk("pouso assistido", pl.ok >= pl.n - 1, "%d de %d" % [pl.ok, pl.n])
	var tr: Array = m.forest.near(Vector3(1200, 0, 300), 60); var tp: Vector3 = tr[3][0]; at(tp + Vector3(30, 12, 0), PI / 2, -0.35, 13.0); m._process(0.016); sim(0.3); chk("encontra poleiro na mira", not m.land_t.is_empty(), str(m.land_t.get("name", ""))); m._use(); sim(8.0); chk("pousa em arvore", E.state == E.PERCH, "st %d" % E.state)
	# captura de cada presa voando e mirando nela
	for k in ["truta", "salmao", "salmaorei", "coelho", "rato", "pato"]:
		var got := false; var tries := 0
		for a in L.L:
			if a.k != k or not a.on or a.held or a.st == 9: continue
			if a.wl != 0.0 or k in ["salmao", "salmaorei"]: a.dep = 0.35; a.dept = 0.35; a.t = 30.0
			tries += 1; if tries > 4: break
			var s: Vector3 = a.p + Vector3(17, 10, 13); s.y = maxf(s.y, World.ground(s.x, s.z) + 5.0); var d: Vector3 = (a.p - s).normalized(); at(s, atan2(-d.x, -d.z), asin(d.y), 17.0); E.stamina = 1.0; Input.action_press("talons")
			for i in 260:
				if E.held != null or E.state != E.FLY: break
				var dd: Vector3 = (a.p - E.global_position).normalized(); if E.global_position.distance_to(a.p) > 3.0: E.aim_yaw = atan2(-dd.x, -dd.z); E.aim_pitch = asin(dd.y)
				m._process(1.0 / 60.0)
			rel(); got = E.held != null; if got: break
			sim(0.2)
		chk("captura " + k, got, "tentativas %d st %d%s" % [tries, E.state, "" if E.held == null else " " + E.held.k])
		if k == "salmaorei" and got: chk("salmao-rei obriga a nadar", E.state == E.SWIM, "st %d" % E.state); var p0: Vector3 = E.global_position; Input.action_press("fwd"); sim(4.0); rel(); chk("rema com as asas", E.global_position.distance_to(p0) > 2.0, "%.1f m" % E.global_position.distance_to(p0))
		if got and k == "coelho":
			for q in m.places.perches: if q.name == "Torre de rádio": E.place(q, 0.0); break
			E.food = 0.4; Input.action_press("eat"); sim(6.0); rel(); chk("come pousada", E.held == null and E.food > 0.5, "energia %.2f" % E.food)
		if got and k == "truta":
			var n0: float = m.save.nest; for q in m.places.perches: if q.name == "Seu ninho": E.place(q, 0.0); break
			sim(0.3); m._use(); chk("alimenta os filhotes", m.save.nest > n0 and E.held == null, "%.1f kg" % m.save.nest)
		if E.held != null: E.drop(); sim(0.5)
	# roubo da aguia-pescadora
	var o = null; for a in L.L: if a.k == "pescadora": o = a; break
	at(o.p + Vector3(60, 20, 0), 0, 0, 14); o.t = 0.0; var phase := [0]; sim(9.0, func(): E.global_position = o.p + Vector3(60, 25, 0); E.vel = Vector3(0, 0, -12)); chk("pescadora pesca sozinha", o.mate != null, "st %d" % o.st)
	var f = o.mate; sim(2.6, func(): E.global_position = o.p + Vector3(0, 2.5, 5); E.vel = o.v); chk("solta o peixe quando perseguida", o.mate == null); if f != null: chk("peixe cai", f.st == 9 or f.p.y < o.p.y - 3.0 or not f.on)
	at(Vector3(560, 220, 500), 0, 0, 14); Input.action_press("scream"); sim(0.1); rel(); sim(0.1); chk("grito curto (chamado real)", Sfx.scream_t >= 0.0 and E.jaw > 0.0, "bico %.2f" % E.jaw); sim(3.0); Input.action_press("scream"); sim(0.5); rel(); chk("grito longo", Sfx.scream_t >= 0.0)
	# chao, colisao, visao, diario
	var mp := World.poi.mirante as Vector3; E.state = E.WALK; E.perch = {}; E.global_position = Vector3(mp.x + 8, World.height(mp.x + 8, mp.z + 8) + 0.22, mp.z + 8); E.vel = Vector3.ZERO; E.st = 2.0; E._plant(); var w0: Vector3 = E.global_position; Input.action_press("fwd"); sim(3.0); rel(); chk("anda no chao", E.global_position.distance_to(w0) > 1.5 and E.state == E.WALK, "%.1f m" % E.global_position.distance_to(w0)); Input.action_press("flap"); sim(1.2); rel(); chk("decola do chao", E.state == E.FLY and E.agl > 1.5, "agl %.1f" % E.agl)
	at(tp + Vector3(12, -8, 0), PI / 2, 0.0, 22.0); var hit := [false]; sim(1.2, func(): if E.state == E.TUMBLE: hit[0] = true); chk("bate no tronco sem travar", hit[0], "st %d" % E.state); sim(4.0); chk("se recupera da batida", E.state != E.TUMBLE, "st %d agl %.1f v %s t %.1f" % [E.state, E.agl, E.vel, E.st])
	for q in m.places.perches: if q.name == "Torre de rádio": E.place(q, 0.0); break
	var j0: int = m.save.journal.size(); Input.action_press("vision"); m.zoom_t = 5.0; var d2: Vector3 = (World.poi.pico + Vector3(0, 1, 0) - E.global_position).normalized(); E.aim_yaw = atan2(-d2.x, -d2.z); E.aim_pitch = asin(d2.y); sim(0.8); chk("zoom da visao", m.zoom > 4.0, "%.1fx fov %.1f" % [m.zoom, m.cam.fov]); sim(1.5); rel(); chk("descobre olhando", m.save.journal.size() > j0, str(m.save.journal))
	m.fpv = true; sim(0.6); chk("1a pessoa", m.fp_on); m.fpv = false; sim(0.6); m.pause(true); chk("pausa", m.mode == m.PAUSE); m.pause(false); m.gain(900); chk("sobe de nivel", m.save.level > 3, "nivel %d pontos %d" % [m.save.level, m.save.points]); m.spend(0); chk("melhora habilidade", m.save.perks[0] >= 1)
	m.sky.cover_t = 0.9; m.sky.cover = 0.9; m.sky.rain_t = 1.0; sim(12.0); chk("chuva", m.sky.rain > 0.3, "%.2f" % m.sky.rain); m.sky.hour = 18.0; sim(20.0); chk("anoitece", m.sky.hour > 18.2, "%.1f h" % m.sky.hour)
	print("RESULTADO: ", ok, " ok, ", bad, " falhas"); m.get_tree().quit()
