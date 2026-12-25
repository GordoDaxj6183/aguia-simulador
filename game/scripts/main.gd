extends Node3D
const D = preload("res://scripts/data.gd")
enum {LOADING, MENU, PLAY, PAUSE}
var mode := LOADING
var sky: Node3D; var cam: Camera3D; var forest: Node3D; var places: Node3D; var eagle: Node3D; var life: Node3D; var fx: Node3D; var ui: CanvasLayer; var post: ShaderMaterial
# camera
var fpv := false; var fpk := 0.0; var vis := 0.0; var zoom_t := 4.0; var zoom := 1.0; var piv := Vector3.ZERO; var free_y := 0.0; var free_p := 0.0; var freelook := false; var shake := 0.0; var fov_s := 72.0; var focus_e := 1.0; var hit_slow := 0.0; var cam_roll := 0.0; var fp_on := false; var cam_hint := 0.0
var look := Vector3.FORWARD; var gaze := Vector3.ZERO; var mouse_cap := false; var q_hold := -1.0; var q_was := false; var v_was := false; var forest_d := 0.0; var menu_t := 0.0; var hurt := 0.0
# progresso
var save := {"xp": 0, "level": 1, "points": 0, "perks": [0, 0, 0, 0], "journal": [], "nest": 0.0, "season": 1, "quest": 0, "stats": {"peixes": 0, "presas": 0, "roubos": 0, "vmax": 0.0, "dist": 0.0, "altmax": 0.0, "combo": 0}, "hour": 8.6, "food": 0.85}
var combo := []; var combo_t := 0.0; var combo_pts := 0.0; var skim_acc := 0.0; var dive_v := 0.0; var near_cd := 0.0; var therm_h := 0.0; var therm_y := 0.0; var land_t := {}; var land_cd := 0.0; var foc = null; var foc_t := 0.0; var foc_name := ""; var autosave := 30.0; var tried := {}; var last_p := Vector3.ZERO
var cfg := {"q": -1, "fs": true, "vsync": true, "sens": 1.0, "inv": false, "vg": 0.9, "vm": 0.55, "va": 0.9, "shake": 1.0, "fov": 72.0, "scale": 1.0, "hud": true}
var dev_ref = null; var dev_cam := Vector3.ZERO; var gpu_ms := 0.0; var bench := 0.0; var auto_scale := 1.0; var shot_args := []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; _inputs(); _load_settings(); _load_save()
	ui = load("res://scripts/ui.gd").new(); ui.main = self; add_child(ui); var t0 := Time.get_ticks_msec(); var ar := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and ar.is_empty(): _apply_window()
	await _tick("Erguendo as montanhas", 0.05); World.load_data(); World.build(self); await _tick("Enchendo o mar", 0.25); sky = load("res://scripts/sky.gd").new(); add_child(sky); World.build_water(); sky.hour = save.hour; _gfx(_q0())   # antes das malhas: evita impasse na compilacao de shaders
	cam = Camera3D.new(); cam.near = 0.05; cam.far = 24000.0; cam.fov = 60; cam.position = Vector3(0, 300, 0); add_child(cam); cam.make_current()
	await _tick("Plantando 270 mil árvores", 0.4); forest = load("res://scripts/forest.gd").new(); add_child(forest); await _tick("Construindo a vila", 0.6); places = load("res://scripts/places.gd").new(); add_child(places)
	await _tick("Penteando as penas", 0.72); eagle = load("res://scripts/eagle.gd").new(); eagle.sky = sky; eagle.forest = forest; eagle.places = places; add_child(eagle); eagle.event.connect(_on_eagle)
	fx = load("res://scripts/fx.gd").new(); fx.eagle = eagle; fx.places = places; add_child(fx); fx.setup(); await _tick("Soltando os bichos", 0.85); life = load("res://scripts/life.gd").new(); life.eagle = eagle; life.places = places; life.sky = sky; life.forest = forest; life.fx = fx; add_child(life); life.setup(); life.event.connect(_on_life); eagle.life = life
	places.spot("cachoeira", World.poi.cachoeira, 24); places.spot("ninho", places.nest_pos, 3)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_perks(); eagle.food = save.food; _chicks(true); apply_quality(_q0()); _volumes()
	if DisplayServer.get_name() != "headless": await _warm()
	_to_menu(); print("carregado em ", Time.get_ticks_msec() - t0, " ms | ", RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_current_rendering_method())
	await _tick("Pronto", 1.0); ui.loaded(); if ar.size() > 0: _dev(ar)
## Desenha alguns lugares atras da tela de carregamento: compila os shaders antes do voo, nao durante.
func _warm() -> void:
	var l := [[places.nest_pos + Vector3(2.5, 1.2, 3.0), places.nest_pos], [Vector3(330, 40, 2420), World.poi.vila], [Vector3(800, 90, 470), World.poi.cachoeira], [World.poi.mirante + Vector3(3, 2.5, 3), World.poi.mirante]]
	for i in l.size():
		cam.global_position = l[i][0]; cam.look_at(l[i][1]); look = -cam.global_basis.z; eagle.global_position = l[i][0] + look * 3.0; sky.step(0.0); RenderingServer.global_shader_parameter_set("cam_pos", cam.global_position); World.update_lod(cam.global_position, 1.0); World.sea.global_position = Vector3(cam.global_position.x, 0, cam.global_position.z)
		forest.last = Vector3(1e9, 0, 0); forest.update(cam.global_position, look, 1.0, 70.0, cam.global_position + look * 20.0, 0.0); forest.flush(); life.step(0.016, cam.global_position, look, 1.0, 0.0); fx.splash(l[i][0] + look * 6.0, 1.0); fx.step(0.016, cam.global_position, 0.0, 0.0); eagle.rig.pose(0.016)
		await _tick("Aquecendo as asas", 0.9 + 0.025 * i)
func _tick(s: String, k: float) -> void: ui.loading(s, k); await get_tree().process_frame; await get_tree().process_frame
func _inputs() -> void:
	var m := {"flap": [KEY_SPACE, JOY_BUTTON_A], "dive": [KEY_SHIFT, "t5"], "fwd": [KEY_W, "a1-"], "back": [KEY_S, "a1+"], "left": [KEY_A, "a0-"], "right": [KEY_D, "a0+"], "talons": ["m1", JOY_BUTTON_X], "vision": ["m2", "t4"], "scream": [KEY_Q, JOY_BUTTON_Y], "use": [KEY_E, JOY_BUTTON_B], "eat": [KEY_F, JOY_BUTTON_DPAD_DOWN], "drop": [KEY_G, JOY_BUTTON_DPAD_LEFT], "camera": [KEY_C, JOY_BUTTON_RIGHT_STICK], "free": [KEY_ALT, "m3", JOY_BUTTON_LEFT_SHOULDER], "journal": [KEY_TAB, JOY_BUTTON_BACK], "roll": [KEY_R, JOY_BUTTON_RIGHT_SHOULDER], "zin": ["m4", JOY_BUTTON_DPAD_UP], "zout": ["m5", JOY_BUTTON_DPAD_RIGHT], "pause": [KEY_ESCAPE, JOY_BUTTON_START], "hud": [KEY_H], "full": [KEY_F11]}
	for a in m:
		InputMap.add_action(a, 0.25)
		for k in m[a]:
			var e: InputEvent
			if k is String:
				if k[0] == "m": e = InputEventMouseButton.new(); e.button_index = int(k.substr(1))
				elif k[0] == "t": e = InputEventJoypadMotion.new(); e.axis = int(k.substr(1)); e.axis_value = 1.0
				else: e = InputEventJoypadMotion.new(); e.axis = int(k[1]); e.axis_value = -1.0 if k[2] == "-" else 1.0
			elif k is int and k in [KEY_SPACE, KEY_SHIFT, KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E, KEY_F, KEY_G, KEY_C, KEY_ALT, KEY_TAB, KEY_R, KEY_ESCAPE, KEY_H, KEY_F11]: e = InputEventKey.new(); e.physical_keycode = k
			else: e = InputEventJoypadButton.new(); e.button_index = k
			InputMap.action_add_event(a, e)

# ---------------------------------------------------------------- modos
func _to_menu() -> void:
	mode = MENU; menu_t = 0.0; get_tree().paused = false; var p := {}
	for q in places.perches: if q.kind == 0 and q.p.distance_to(World.poi.estaca) < 0.5: p = q
	sky.freeze = true; sky.hour = 9.4; sky.cover = 0.36; sky.cover_t = 0.36; sky.rain = 0; sky.rain_t = 0; sky.wtime = 40.0; if eagle.held != null: eagle.drop()
	eagle.eat = 0.0; eagle.place(p, 2.35); eagle.rig.snap(); vis = 0; fpk = 0; zoom = 1.0; Engine.time_scale = 1.0; capture(false); Sfx.track("trilha_menu"); ui.show_menu("menu"); _fp(false)
func start() -> void:
	mode = PLAY; sky.freeze = false; sky.hour = save.hour; ui.show_menu(""); capture(true); var p := {}
	for q in places.perches: if q.name == "Seu ninho": p = q; break
	eagle.place(p, 0.35); eagle.aim_pitch = -0.08; eagle.rig.snap(); piv = eagle.global_position; last_p = piv; ui.fade_in(); Sfx.track("trilha_noite" if sky.night > 0.5 else "trilha_dia")
	ui.toast("Seu ninho", "Dois filhotes com fome. O lago logo ali está cheio de peixe."); cam_hint = 1.0
func pause(on: bool) -> void:
	if on and mode == PLAY: mode = PAUSE; get_tree().paused = true; capture(false); ui.show_menu("pause"); store()
	elif not on and mode == PAUSE: mode = PLAY; get_tree().paused = false; ui.show_menu(""); capture(true)
func capture(on: bool) -> void: mouse_cap = on; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST: store()
	elif w == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == PLAY and shot_args.is_empty(): pause(true)
func _input(e: InputEvent) -> void:
	if e.is_action_pressed("full"): cfg.fs = not cfg.fs; _apply_window(); return
	if e.is_action_pressed("pause"):
		if mode == PLAY: pause(true)
		elif mode == PAUSE: ui.back()
		elif mode == MENU: ui.back()
		return
	if mode != PLAY: return
	if e is InputEventMouseMotion and mouse_cap: _look(e.relative * 0.0021 * cfg.sens)
	elif e.is_action_pressed("camera"): fpv = not fpv; ui.toast("1ª pessoa" if fpv else "3ª pessoa", "")
	elif e.is_action_pressed("journal"): pause(true); ui.show_menu("journal")
	elif e.is_action_pressed("zin"): zoom_t = minf(zoom_t * 1.22, 6.0 + 1.6 * save.perks[0])
	elif e.is_action_pressed("zout"): zoom_t = maxf(zoom_t / 1.22, 1.6)
	elif e.is_action_pressed("use"): _use()
	elif e.is_action_pressed("drop"): eagle.drop()
	elif e.is_action_pressed("hud"): cfg.hud = not cfg.hud
	elif e.is_action_pressed("roll") and eagle.state == eagle.FLY and eagle.roll_trick <= 0.0 and eagle.speed > 9.0:
		eagle.roll_trick = 1.0; eagle.roll_dir = -1.0 if eagle.inp.l > 0.1 else 1.0; trick("Parafuso", 15); if life.mob_t > 0.0: life.scream(eagle.global_position)
	elif e is InputEventKey and e.pressed and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_4: spend(e.physical_keycode - KEY_1)
func _look(r: Vector2) -> void:
	var k := 1.0 / maxf(zoom * (1.0 if vis > 0.2 else 1.0), 1.0); var iy: float = -1.0 if cfg.inv else 1.0
	if freelook: free_y -= r.x * k; free_p = clampf(free_p - r.y * k * iy, -1.4, 1.4); return
	eagle.aim_yaw = wrapf(eagle.aim_yaw - r.x * k, -PI, PI); eagle.aim_pitch = clampf(eagle.aim_pitch - r.y * k * iy, -1.48, 1.40)
func _use() -> void:
	if eagle.state == eagle.PERCH and eagle.perch.name == "Seu ninho" and eagle.held != null: _feed(); return
	if eagle.state == eagle.LAND: eagle.state = eagle.FLY
	elif eagle.state == eagle.FLY:
		if land_t.is_empty(): ui.toast("Nenhum poleiro na mira", "Olhe para um topo de árvore, telhado, estaca ou chão aberto")
		else: eagle.begin_land(land_t)
	elif eagle.state in [eagle.PERCH, eagle.WALK]: eagle.leap()

# ---------------------------------------------------------------- quadro
func _process(dt: float) -> void:
	if mode == LOADING: return
	var rdt := dt / maxf(Engine.time_scale, 0.05); if mode != PAUSE: sky.step(dt); places.step(dt, sky.night)
	if mode == PLAY: _play(dt, rdt)
	elif mode == MENU: _menu_cam(rdt)
	if mode != PAUSE:
		eagle.jaw = maxf(eagle.jaw, Sfx.jaw(rdt)); eagle.step(minf(dt, 0.05)); life.chick_scale = [1.0, 1.32, 1.7, 2.1, 2.5][_stage()]; life.step(minf(dt, 0.05), cam.global_position, look, zoom, vis); fx.step(dt, cam.global_position, sky.rain, vis)
		if mode == PLAY: _camera(rdt)
		if dev_cam != Vector3.ZERO: var o: Vector3 = Basis(Vector3.UP, eagle.body_yaw) * dev_cam; cam.global_position = eagle.global_position + o; cam.look_at(eagle.global_position + Vector3(0, 0.02, 0)); cam.fov = 32; look = -cam.global_basis.z
	RenderingServer.global_shader_parameter_set("cam_pos", cam.global_position); RenderingServer.global_shader_parameter_set("lod_zoom", maxf(zoom, 1.0)); RenderingServer.global_shader_parameter_set("vision", vis * vis); RenderingServer.global_shader_parameter_set("eagle_pos", eagle.global_position)
	var tz := pow(maxf(zoom, 1.0), 0.55); RenderingServer.global_shader_parameter_set("tree_zoom", tz); sky.fogd = lerpf(1.0, 0.28, vis); World.update_lod(cam.global_position, maxf(zoom, 1.0)); World.sea.global_position = Vector3(cam.global_position.x, 0, cam.global_position.z)
	var gc := cam.global_position + Vector3(look.x, 0, look.z).normalized() * 30.0; if vis > 0.25 and zoom > 1.8: gc = gaze
	forest.update(cam.global_position, look, tz, cam.fov, gc, clampf(eagle.rig.V.flap, 0, 1) if eagle.agl < 6.0 else 0.0); sky.sun.directional_shadow_max_distance = sky.shadow_dist * clampf(zoom, 1.0, 6.0)
	if Engine.get_process_frames() % 20 == 0: forest_d = World.ctl(cam.global_position.x, cam.global_position.z).r
	Sfx.ambient(rdt, cam.global_position, eagle.speed if mode == PLAY else 3.0, eagle.agl if eagle.state != eagle.PERCH else 4.0, eagle.tuckv, fpk > 0.5, sky.night, sky.rain, forest_d, places.fire_pos)
	post.set_shader_parameter("vis", vis); post.set_shader_parameter("spd", clampf((eagle.speed - 24.0) / 34.0, 0, 1) * (1.0 - vis) if mode == PLAY else 0.0); post.set_shader_parameter("memb", clampf(eagle.blink * 1.6, 0, 1) if fpk > 0.6 and vis < 0.4 and mode == PLAY else 0.0); post.set_shader_parameter("drops", clampf(eagle.wet - 0.35, 0, 1) * fpk if mode == PLAY else 0.0); post.set_shader_parameter("t", fmod(sky.wtime, 1000.0)); hurt = maxf(0.0, hurt - rdt * 0.8); post.set_shader_parameter("hurt", hurt + (0.6 * smoothstep(0.12, 0.0, eagle.food) if mode == PLAY else 0.0)); var vs := get_viewport().get_visible_rect().size; post.set_shader_parameter("aspect", vs.x / vs.y)
	_perf(rdt); ui.refresh(rdt)

func _play(dt: float, rdt: float) -> void:
	var E := eagle; var js := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if js.length() > 0.15: _look(js * js.length() * rdt * 2.6)
	freelook = Input.is_action_pressed("free") and E.flying(); if not freelook: free_y = lerpf(free_y, 0.0, 1.0 - exp(-7.0 * rdt)); free_p = lerpf(free_p, 0.0, 1.0 - exp(-7.0 * rdt))
	var W := Input.is_action_pressed("fwd"); E.inp.f = Input.get_action_strength("fwd") - Input.get_action_strength("back"); E.inp.l = Input.get_action_strength("right") - Input.get_action_strength("left"); E.inp.flap = Input.is_action_pressed("flap") or (W and E.flying()); E.inp.dive = Input.is_action_pressed("dive"); E.inp.brake = Input.is_action_pressed("back"); E.inp.talons = Input.is_action_pressed("talons") and E.held == null
	# grito: toque = chamado real; segurar = grito longo
	var qp := Input.is_action_pressed("scream"); if qp and not q_was: q_hold = 0.0
	q_was = qp
	if q_hold >= 0.0:
		q_hold += rdt
		if q_hold > 0.30: _scream("filme"); q_hold = -1.0
		elif not qp: _scream("real"); q_hold = -1.0
	# visao
	var wv := Input.is_action_pressed("vision"); vis = move_toward(vis, 1.0 if wv else 0.0, rdt * 4.5); if wv and not v_was: Sfx.play("foco", -12)
	v_was = wv
	zoom = exp(lerpf(log(maxf(zoom, 1.0)), log(zoom_t) if wv else 0.0, 1.0 - exp(-9.0 * rdt))); var sl = wv and E.flying() and focus_e > 0.0; focus_e = clampf(focus_e + (-rdt / 7.0 if sl else rdt / 9.0), 0.0, 1.0); hit_slow = maxf(0.0, hit_slow - rdt); Engine.time_scale = lerpf(Engine.time_scale, 0.28 if hit_slow > 0.0 else (0.42 if sl else 1.0), 1.0 - exp(-12.0 * rdt))
	# garras
	E.assist_w = 0.0
	if E.inp.talons and E.state == E.FLY:
		var t = life.aim_prey(E.global_position, E.aim(), 48.0)
		if t != null: var tt: float = E.global_position.distance_to(t.p) / maxf(E.speed, 8.0); var q: Vector3 = t.p + t.v * tt * 0.8 + Vector3(0, 0.30 if t.wl == 0.0 and not t.k in ["salmao", "salmaorei"] else 0.5 + maxf(0, t.dep), 0); E.assist = (q - E.global_position).normalized(); E.assist_w = 0.62
	if E.inp.talons and (E.flying() or E.state == E.WALK):
		var gp: Vector3 = E.global_transform * E.rig.grab_pos; var a = life.reach(gp, 1.10 + 0.14 * save.perks[1] + E.speed * 0.012)
		if a != null: _catch(a)
	E.view_dir = look if not freelook else E.dir(E.aim_yaw + free_y, clampf(E.aim_pitch + free_p, -1.4, 1.4))
	# comer
	if Input.is_action_pressed("eat") and E.held != null and E.state in [E.PERCH, E.WALK]:
		if E.eat <= 0.0: E.eat = 0.001
		var n: float = 2.4 + E.held.mass * 0.55; var o: float = E.eat; E.eat += dt / n; if int(o * n * 1.6) != int(E.eat * n * 1.6): Sfx.play("come", -6, randf_range(0.9, 1.15)); if E.held.k in ["pato", "coelho"]: fx.feathers(E.held.p)
		if E.eat >= 1.0: var m: float = E.held.mass; var h = E.held; E.held = null; life.consume(h, 50.0); E.eat = 0.0; E.food = minf(1.0, E.food + 0.14 + m * 0.17); gain(int(12 + m * 10)); ui.toast("Barriga cheia" if E.food > 0.9 else "Comeu", "+%d XP" % int(12 + m * 10))
	else: E.eat = 0.0
	# alvo de pouso
	land_cd -= rdt; if land_cd < 0.0: land_cd = 0.12; land_t = E.find_target(look) if E.state == E.FLY else {}
	_tricks(dt, rdt); _focus(rdt)
	var st: Dictionary = save.stats; st.dist += E.global_position.distance_to(last_p) if E.flying() else 0.0; last_p = E.global_position; st.vmax = maxf(st.vmax, E.speed * 3.6); st.altmax = maxf(st.altmax, E.global_position.y); save.food = E.food; save.hour = sky.hour
	autosave -= rdt; if autosave < 0.0: autosave = 45.0; store()
	Sfx.track("trilha_noite" if sky.night > 0.55 else "trilha_dia"); quest_check()
func _scream(k: String) -> void:
	Sfx.scream(k); eagle.scream_t = 2.0; life.scream(eagle.global_position); done("grito"); shake = maxf(shake, 0.06)

# ---------------------------------------------------------------- camera
func _fp(on: bool) -> void: if on != fp_on: fp_on = on; eagle.rig.fp(on)
func _camera(dt: float) -> void:
	var E := eagle; var k := 1.0 if (fpv or vis > 0.35) else 0.0; fpk = move_toward(fpk, k, dt * (6.5 if vis > 0.1 or fpk > 0.0 else 4.0)); var e := smoothstep(0.0, 1.0, fpk); look = E.dir(E.aim_yaw + free_y, clampf(E.aim_pitch + free_p, -1.5, 1.45))
	var fly: bool = E.flying(); var tgt: Vector3 = E.global_position + Vector3.UP * (0.30 if fly else 0.20); piv = piv.lerp(tgt, 1.0 - exp(-(15.0 if fly else 10.0) * dt)); if piv.distance_to(tgt) > 6.0: piv = tgt + (piv - tgt).limit_length(6.0)
	var ds: float = (2.05 + 0.010 * E.speed) if fly else (1.75 if E.eat <= 0.0 else 1.3); var up := Vector3.UP * (0.27 if fly else 0.16); var p3 := piv - look * ds + up; var side := look.cross(Vector3.UP).normalized(); p3 += side * (0.0 if fly else 0.22)
	p3.y = maxf(p3.y, World.ground(p3.x, p3.z) + 0.30); var rg: Node3D = E.rig; var p1: Vector3 = E.global_transform * rg.eye_xf.origin; var sp := clampf(E.speed / 55.0, 0, 1)
	_fp(fpk > 0.55); var p := p3.lerp(p1, e); shake = maxf(0.0, shake - dt * 0.35); var sh: float = (shake + 0.010 * pow(sp, 2.0) + 0.02 * E.brush) * cfg.shake * (1.0 - 0.8 * vis); var t := Time.get_ticks_msec() * 0.001; var j := Vector3(sin(t * 47.0) + sin(t * 31.0 + 1.0), sin(t * 41.0 + 2.0) + sin(t * 27.0), 0) * sh * 0.5
	var l := look if fpk > 0.5 or fly else (piv + up * 0.6 + look * 3.0 - p3).normalized(); cam_roll = lerpf(cam_roll, -E.bank * lerpf(0.24, 0.46, e) * (1.0 - vis * 0.7) if fly else 0.0, 1.0 - exp(-6.0 * dt)); if E.state == E.TUMBLE: cam_roll += sin(t * 9.0) * 0.05
	var bs := Basis.looking_at(l, Vector3.UP if absf(l.y) < 0.995 else E.global_basis.y) * Basis(Vector3(0, 0, 1), cam_roll) * Basis.from_euler(j * 0.4); cam.global_transform = Transform3D(bs, p + bs * j * 0.25 * (1.0 - e)); cam.near = lerpf(0.10, 0.022, e) if RenderingServer.get_current_rendering_method() != "gl_compatibility" else lerpf(0.12, 0.05, e)
	fov_s = lerpf(fov_s, cfg.fov + 20.0 * pow(sp, 1.2) + (6.0 if fpv else 0.0), 1.0 - exp(-4.0 * dt)); cam.fov = clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(fov_s * 0.5)) / maxf(zoom, 1.0))), 2.0, 120.0)
	gaze = _ray(cam.global_position, look, 3200.0)
func _ray(p: Vector3, d: Vector3, mx: float) -> Vector3:
	var t := 0.5; for i in 90:
		var q := p + d * t; var h := World.ground(q.x, q.z); if q.y < h + 0.02 * minf(t, 30.0): return Vector3(q.x, h, q.z)
		t += clampf((q.y - h) * 0.45, 0.25 + t * 0.004, 160.0); if t > mx: break
	return p + d * mx
func _sees(a: Vector3, b: Vector3) -> bool:
	for i in range(1, 26): var q := a.lerp(b, i / 26.0); if World.height(q.x, q.z) > q.y + 0.25: return false
	return true
func _menu_cam(dt: float) -> void:
	menu_t += dt; var E := eagle; var m := get_viewport().get_mouse_position() / get_viewport().get_visible_rect().size - Vector2(0.5, 0.5); var a := 2.35 + 0.42 + sin(menu_t * 0.07) * 0.10; var c: Vector3 = E.global_position + Vector3(0, 0.10, 0); var d = E.dir(a, 0.055 + 0.02 * sin(menu_t * 0.11))
	var p = c - d * -1.95; p.y = maxf(p.y, World.height(p.x, p.z) + 0.4); cam.fov = 34; cam.near = 0.05; var l = (c - p).normalized(); var b := Basis.looking_at(l); cam.global_transform = Transform3D(b, p + b.x * -0.42); look = l; E.view_dir = (-l + b.x * m.x * 1.5 + b.y * (-m.y * 0.7 - 0.05)).normalized(); zoom = 1.0; piv = E.global_position; E.aim_yaw = 2.35

# ---------------------------------------------------------------- acoes
func _catch(a) -> void:
	var E := eagle; var fish: bool = a.k in ["truta", "salmao", "salmaorei"]; var air: bool = a.st == 9 and a.hr < 0.0; a.held = true; a.strug = 1.0; a.glow = 0.0; a.dead = false; a.st = 0; E.held = a; if a.k == "pato": a.g = "pato"
	Sfx.play("garra", -1, randf_range(0.92, 1.08)); shake = 0.35; hit_slow = 0.16; var kmh := int(E.speed * 3.6); var pts := 40 + int(a.mass * 26); var nm: String = D.J[a.k][0]
	if fish and not air: fx.splash(Vector3(a.p.x, a.wl, a.p.z), 1.5); Sfx.play("agua%d" % (randi() % 3), -3); E.wet = minf(1.0, E.wet + 0.4)
	elif a.k == "pato": fx.feathers(a.p)
	else: fx.dust(a.p)
	if air: trick("Ladrão dos céus", 220); done("roubo"); save.stats.roubos += 1
	elif E.speed > 20.0:
		trick("Captura em mergulho", pts + kmh); if a.k == "coelho": done("coelho")
	else: trick("Captura", pts)
	if fish: done("peixe"); save.stats.peixes += 1
	save.stats.presas += 1; discover(a.k); E.stamina = maxf(E.stamina, 0.35); ui.toast(nm, "%.1f kg  ·  %s" % [a.mass, "leve ao ninho ou pouse e segure F para comer" if a.mass < 5.0 else "pesado demais! nade até a margem"])
	if a.mass > 5.0 + save.perks[1] * 0.8 and World.water(E.global_position.x, E.global_position.z) > -500.0 and E.agl < 3.0: E._enter_swim(World.water(E.global_position.x, E.global_position.z), 6.0)
func _stage() -> int:
	var n := 0; for s in D.STAGE: if save.nest >= s: n += 1
	return n
func _chicks(_i := false) -> void: life.chick_scale = [1.0, 1.32, 1.7, 2.1, 2.5][_stage()]
func _feed() -> void:
	var h = eagle.held; var s0 := _stage(); eagle.held = null; life.consume(h, 45.0); save.nest += h.mass; Sfx.play("ninho", -5); for i in 3: Sfx.play3("filhote%d" % i, places.nest_pos, 0, randf_range(0.9, 1.1), 8)
	gain(60 + int(h.mass * 45)); done("ninho"); discover("filhote"); var s1 := _stage()
	if s1 >= 4: done("voaram"); save.season += 1; save.nest = 0.0; gain(800); Sfx.play("nivel", -3); ui.toast("Os filhotes voaram!", "Uma nova ninhada chega: temporada %d" % save.season); _chicks()
	elif s1 > s0: Sfx.play("descoberta", -4); ui.toast("Os filhotes cresceram", "Faltam %.1f kg para a próxima fase" % (D.STAGE[s1] - save.nest)); _chicks()
	else: ui.toast("Filhotes alimentados", "Faltam %.1f kg para crescerem" % (D.STAGE[s1] - save.nest))
	store()
func _on_eagle(n: String, d: Dictionary) -> void:
	match n:
		"flap": Sfx.play("asa%d" % (randi() % 5), lerpf(-19.0, -7.0, d.a) + (2.0 if fpk > 0.5 else 0.0), randf_range(0.9, 1.1)); if eagle.agl < 2.5: var wl := World.water(eagle.global_position.x, eagle.global_position.z); if wl > -500.0: fx.ring(Vector3(eagle.global_position.x, wl, eagle.global_position.z), 2.2, 0.7)
		"land":
			shake = maxf(shake, clampf(d.get("v", 3.0) * 0.02, 0.05, 0.3)); Sfx.play("pousa", -7, randf_range(0.9, 1.1)); if d.kind == 3: fx.dust(eagle.global_position - Vector3(0, 0.2, 0))
			if d.kind != 3: done("pousar"); if d.name != "Seu ninho" or eagle.held == null: ui.toast(d.name, "")
			if d.get("name", "") == "Farol": done("farol")
			elif d.get("name", "") == "Pico da ilha": done("pico")
			if d.kind == 1: fx.leaves(eagle.global_position)
			_bank()
		"takeoff":
			Sfx.play("asa0", -4, 0.85); done("decolar"); if d.get("water", false): fx.splash(eagle.global_position, 1.2); Sfx.play("agua0", -6)
			elif eagle.agl < 2.0: fx.dust(eagle.global_position - Vector3(0, 0.2, 0))
		"crash": Sfx.play("baque", 0); fx.feathers(eagle.global_position); shake = 0.8; hurt = 0.8; combo.clear(); combo_t = 0; combo_pts = 0; ui.toast("Ai!", "")
		"thud": Sfx.play("baque", -5, 0.9)
		"splash": Sfx.play("agua2", 0, 0.8); fx.splash(eagle.global_position, clampf(d.v * 0.12, 0.8, 2.6)); shake = 0.3; _bank(); ui.toast("Na água", "Segure W para remar com as asas; Espaço para decolar")
		"skim_hit": Sfx.play("agua0", -7, 1.2); fx.splash(eagle.global_position - Vector3(0, 0.15, 0), 0.8); shake = maxf(shake, 0.12)
		"scrape": Sfx.play("raspa", -8); fx.dust(eagle.global_position - Vector3(0, 0.15, 0)); shake = maxf(shake, 0.15)
		"rustle": Sfx.play("folha%d" % (randi() % 3), -8, randf_range(0.9, 1.1)); fx.leaves(eagle.global_position)
		"step": Sfx.play("passo", -20, randf_range(0.85, 1.2))
		"row": Sfx.play("agua%d" % (randi() % 3), -14, 1.2); fx.ring(eagle.global_position, 1.8)
		"rouse", "shake": Sfx.play("sacode", -15 if n == "rouse" else -8); if n == "shake": fx.splash(eagle.global_position, 0.7)
		"edge": ui.toast("Mar aberto", "Não há nada além daqui. Voltando para a ilha.")
		"drop": Sfx.play("ui_tique", -14)
func _on_life(n: String, _d: Dictionary) -> void:
	match n:
		"mob": ui.toast("Corvos!", "Grite (Q) ou faça um parafuso (R) para espantar"); discover("corvo")
		"mob_end": trick("Corvos espantados", 60)
		"peck": eagle.stamina = maxf(0.0, eagle.stamina - 0.12); shake = 0.3; hurt = 0.35; fx.feathers(eagle.global_position)
		"osprey_drop": ui.toast("Ela soltou o peixe!", "Pegue no ar antes de cair")

# ---------------------------------------------------------------- manobras, XP, diario
func trick(n: String, p: float, merge := false) -> void:
	if merge and combo.size() > 0 and combo[-1][0] == n: combo[-1][1] += p
	else: combo.append([n, p]); Sfx.play("combo", -15, pow(2.0, mini(combo.size() - 1, 12) / 12.0)); if combo.size() > 6: combo.pop_front()
	combo_pts += p; combo_t = 5.0
func mult() -> float: return 1.0 + 0.5 * maxi(0, tried.size() - 1)
func _bank() -> void:
	if combo.is_empty(): return
	var p := int(combo_pts * mult()); save.stats.combo = maxi(save.stats.combo, p); gain(p); combo.clear(); combo_pts = 0.0; combo_t = 0.0; tried.clear()
func _tricks(dt: float, _rdt: float) -> void:
	var E := eagle; for c in combo: tried[c[0]] = true
	if combo_t > 0.0: combo_t -= dt; if combo_t <= 0.0: _bank()
	if E.state != E.FLY: skim_acc = 0.0; dive_v = 0.0; therm_h = 0.0; return
	if E.skim > 0.35 and E.speed > 12.0:
		skim_acc += dt; if fmod(skim_acc, 0.09) < dt: var wl := World.water(E.global_position.x, E.global_position.z); fx.ring(Vector3(E.global_position.x, wl, E.global_position.z) + E.global_basis.x * randf_range(-0.8, 0.8), 0.9, 0.6)
		if skim_acc > 0.8: trick("Rasante", dt * 26.0, true)
	else: skim_acc = 0.0
	if E.tuckv > 0.5 and E.vel.y < -10.0:
		dive_v = maxf(dive_v, E.speed); if E.speed > 33.4: done("mergulho")
	elif dive_v > 0.0:
		if dive_v > 25.0: trick("Mergulho %d km/h" % int(dive_v * 3.6), dive_v * 3.0)
		dive_v = 0.0
	near_cd -= dt; if near_cd < 0.0 and E.speed > 14.0 and E.brush <= 0.0:
		for t in E.near_trees: var q: Vector3 = t[0]; var d := Vector2(q.x - E.global_position.x, q.z - E.global_position.z).length(); var y: float = (q.y - E.global_position.y) / maxf(q.y - t[1], 1.0); if y > 0.0 and y < 1.0 and d < t[2] * minf(1.0, y * 1.5) + 1.5: near_cd = 0.35; trick("Raspão", 14, true); break
	if E.lift > 1.2 and E.rig.T.flap < 0.05:
		therm_h += maxf(0.0, E.global_position.y - therm_y); if therm_h > 150.0: done("termica"); therm_h -= 100.0; trick("Térmica", 45)
	elif E.lift < 0.4: therm_h = maxf(0.0, therm_h - dt * 10.0)
	therm_y = E.global_position.y
func need() -> int: return 150 + 110 * int(save.level)
func gain(x: int) -> void:
	save.xp += x; ui.xp_flash(x)
	while save.xp >= need(): save.xp -= need(); save.level += 1; save.points += 1; Sfx.play("nivel", -6); ui.toast("Nível %d" % save.level, "Escolha uma habilidade: teclas 1 a 4")
func spend(i: int) -> void:
	if save.points > 0 and save.perks[i] < 5: save.points -= 1; save.perks[i] += 1; _perks(); Sfx.play("ui_ok", -4); ui.toast("%s %d" % [D.PERK[i][0], save.perks[i]], D.PERK[i][1]); store()
func _perks() -> void: eagle.perk_talon = save.perks[1]; eagle.perk_wing = save.perks[2]; eagle.perk_lung = save.perks[3]; eagle.perk_talon = save.perks[1] * 0.35
func discover(id: String) -> void:
	if id == "corca": id = "cervo"
	if not D.J.has(id) or id in save.journal: return
	save.journal.append(id); Sfx.play("descoberta", -5); ui.discovery(id); gain(40)
func _focus(dt: float) -> void:
	if vis < 0.6: foc = null; foc_t = 0.0; foc_name = ""; return
	var p := cam.global_position; var best := ""; var bs := 1e9; var bp := Vector3.ZERO; var tol := deg_to_rad(cam.fov) * 0.085; var ag = null
	for a in life.L:
		if not a.on or a.held: continue
		var v: Vector3 = a.p + Vector3(0, 0.3 if a.k != "cervo" and a.k != "corca" and a.k != "urso" else 0.8, 0) - p; var d := v.length(); if d > life.VIS[a.g] * zoom: continue
		var an := look.angle_to(v / d) - 0.5 / d; if an < tol and an < bs: bs = an; best = a.k; bp = a.p + Vector3(0, 0.4, 0); ag = a
	if best == "":
		for s in places.spots:
			var v: Vector3 = s.p - p; var d := v.length(); if d > 5200.0 or d < 3.0: continue
			var an := look.angle_to(v / d) - atan(s.r * 0.6 / d); if an < tol and an < bs: bs = an; best = s.id; bp = s.p
	if best != "" and not _sees(p, bp): best = ""
	if best == "corca": best = "cervo"
	if best != foc_name: foc_name = best; foc_t = 0.0
	foc = ({"id": best, "p": bp, "d": p.distance_to(bp), "a": ag} if best != "" else null)
	if best != "": foc_t += dt; if foc_t > 0.9: discover(best); done("olhar")
func done(id: String) -> void:
	if mode != PLAY or save.quest >= D.Q.size(): return
	if not save.has("qd"): save.qd = []
	if not id in save.qd: save.qd.append(id)
func quest_check() -> void:
	if save.quest >= D.Q.size(): return
	if save.journal.size() >= 20: done("diario")
	if D.Q[save.quest][0] in save.get("qd", []): save.quest += 1; ui.quest_done(); Sfx.play("ui_ok", -5); gain(70)

# ---------------------------------------------------------------- salvar, qualidade
func store() -> void:
	if not shot_args.is_empty(): return
	var f := FileAccess.open("user://save.json", FileAccess.WRITE); if f: f.store_string(JSON.stringify(save))
func _load_save() -> void:
	if FileAccess.file_exists("user://save.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://save.json")); if d is Dictionary: for k in d: save[k] = d[k]
		save.quest = int(save.quest); save.level = int(save.level); save.points = int(save.points); save.season = int(save.season); for i in 4: save.perks[i] = int(save.perks[i])
func reset_save() -> void: DirAccess.remove_absolute("user://save.json"); get_tree().paused = false; Engine.time_scale = 1.0; get_tree().reload_current_scene()
func _load_settings() -> void:
	if FileAccess.file_exists("user://config.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://config.json")); if d is Dictionary: for k in d: cfg[k] = d[k]
		cfg.q = int(cfg.q)
func store_settings() -> void: var f := FileAccess.open("user://config.json", FileAccess.WRITE); if f: f.store_string(JSON.stringify(cfg))
func _volumes() -> void: Sfx.vol("Master", cfg.vg); Sfx.vol("Musica", cfg.vm); Sfx.vol("Amb", cfg.va); Sfx.vol("SFX", cfg.va)
func _apply_window() -> void: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.fs else DisplayServer.WINDOW_MODE_WINDOWED); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if cfg.vsync else DisplayServer.VSYNC_DISABLED)
var cur_q := 2
func _gfx(q: int) -> void:
	cur_q = q; var v := get_viewport(); var env: Environment = sky.env; var c := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048, 4096, 4096][q], true); RenderingServer.directional_soft_shadow_filter_set_quality([1, 2, 3, 4][q]); sky.shadow_dist = [130.0, 200.0, 300.0, 420.0][q]; sky.sun.shadow_enabled = true; sky.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	env.ssao_enabled = q >= 2 and not c; env.ssao_radius = 1.2; env.ssao_intensity = 1.8; env.volumetric_fog_enabled = q >= 2 and not c; env.volumetric_fog_length = 260.0; env.volumetric_fog_sky_affect = 0.0; env.volumetric_fog_gi_inject = 0.0; env.volumetric_fog_anisotropy = 0.55; env.glow_enabled = true
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][q]; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if not c else Viewport.SCALING_3D_MODE_BILINEAR; v.fsr_sharpness = 0.4; _scale()
func apply_quality(q: int) -> void:
	_gfx(q); forest.set_grass([70, 130, 190, 270][q]); forest.set_dist([38.0, 48.0, 62.0, 85.0][q], [85.0, 125.0, 175.0, 270.0][q], [160.0, 240.0, 330.0, 480.0][q])
	World.terrain_mat.set_shader_parameter("range0", [100.0, 135.0, 170.0, 230.0][q]); World.range0 = [100.0, 135.0, 170.0, 230.0][q]; World.last_zoom = -1.0; sky.smat.set_shader_parameter("steps", [14, 22, 30, 44][q]); for m in World.water_mats: m.set_shader_parameter("reflect_steps", [0.0, 9.0, 14.0, 18.0][q])
func _scale() -> void: get_viewport().scaling_3d_scale = clampf(cfg.scale * auto_scale * (0.82 if cur_q == 0 else 1.0), 0.45, 1.0)
func _perf(dt: float) -> void:
	if not shot_args.is_empty(): return
	var g := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); if g <= 0.01: g = minf(dt * 1000.0, 60.0) * 0.6
	gpu_ms = lerpf(gpu_ms, g, 0.05); bench += dt
	if cfg.q < 0 and bench > 3.5 and mode == MENU:   # mede a placa e escolhe sozinho
		bench = 0.0
		if gpu_ms > 14.5 and cur_q > 0: went_down = true; _auto(cur_q - 1)
		elif not went_down and ((gpu_ms < 6.0 and cur_q < 2) or (gpu_ms < 3.6 and cur_q == 2)): _auto(cur_q + 1)
	elif bench > 1.5 and mode == PLAY:
		bench = 0.0; var o := auto_scale
		if gpu_ms > 16.5: auto_scale = maxf(0.6, auto_scale - 0.06)
		elif gpu_ms < 11.5: auto_scale = minf(1.0, auto_scale + 0.04)
		if auto_scale <= 0.6 and gpu_ms > 18.0 and cfg.q < 0 and cur_q > 0: auto_scale = 0.85; went_down = true; _auto(cur_q - 1)
		elif absf(o - auto_scale) > 0.001: _scale()
var went_down := false
func _q0() -> int: return cfg.q if cfg.q >= 0 else int(cfg.get("aq", 1))
func _auto(q: int) -> void: apply_quality(q); cfg["aq"] = q; gpu_ms = 10.0; store_settings()

# ---------------------------------------------------------------- capturas de teste
func _dev(a: PackedStringArray) -> void: shot_args = Array(a); dev_ref = load("res://dev/%s.gd" % a[0]).new(); dev_ref.run(self, a)
