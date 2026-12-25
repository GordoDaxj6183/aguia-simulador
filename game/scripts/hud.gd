extends Control
## HUD desenhado a mao: some quando nao precisa.
const D = preload("res://scripts/data.gd")
const W := Color(0.965, 0.945, 0.91); const Y := Color(0.965, 0.70, 0.18); const K := Color(0.03, 0.05, 0.085); const B := Color(0.56, 0.74, 0.90)
var m: Node; var f1: Font; var f2: Font; var f3: Font; var fi: Font
var toasts: Array = []; var xpf := 0.0; var xpn := 0; var disc: Array = []; var qdt := 0.0; var a_st := 0.0; var a_lift := 0.0; var a_all := 0.0; var land_a := 0.0; var land_p := Vector2.ZERO
func txt(f: Font, p: Vector2, s: String, sz: int, c: Color, al := 0, w := -1.0) -> void:
	var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; if al == 1: p.x -= tw * 0.5
	elif al == 2: p.x -= tw
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, w, sz, maxi(3, sz / 6), Color(K.r, K.g, K.b, 0.42 * c.a)); draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, w, sz, c)
func key(p: Vector2, s: String, a := 1.0) -> float:
	var w := maxf(26.0, f2.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16.0); var r := Rect2(p.x, p.y - 19, w, 26); draw_rect(r, Color(K.r, K.g, K.b, 0.55 * a)); draw_rect(r, Color(W.r, W.g, W.b, 0.75 * a), false, 1.5); draw_string(f2, Vector2(p.x + 8 if s.length() > 1 else p.x + (w - f2.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x) * 0.5, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(W.r, W.g, W.b, a)); return w
func arc(c: Vector2, r: float, v: float, col: Color, w: float, a0 := -PI * 0.5, sweep := TAU) -> void:
	draw_arc(c, r, a0, a0 + sweep, 48, Color(K.r, K.g, K.b, 0.45 * col.a), w + 2.0, true); if v > 0.003: draw_arc(c, r, a0, a0 + sweep * clampf(v, 0, 1), 48, col, w, true)
func _draw() -> void:
	if m == null or m.mode != m.PLAY or not m.cfg.hud: return
	var S := size; var c := S * 0.5; var E: Node3D = m.eagle; var dt := get_process_delta_time() / maxf(Engine.time_scale, 0.05); var cam: Camera3D = m.cam; var vis: float = m.vis
	# ---- bussola
	var yaw: float = -atan2(-m.look.x, -m.look.z); var cw := 230.0; var cy := 40.0; draw_line(Vector2(c.x - cw, cy + 9), Vector2(c.x + cw, cy + 9), Color(W.r, W.g, W.b, 0.30), 1.0)
	for i in 24:
		var a := i * PI / 12.0; var d := wrapf(a - yaw, -PI, PI); var x := d / 1.25 * cw; if absf(x) > cw: continue
		var al := 1.0 - pow(absf(x) / cw, 3.0); if i % 3 == 0: txt(f2, Vector2(c.x + x, cy), ["N", "NE", "L", "SE", "S", "SO", "O", "NO"][i / 3], 20 if i % 6 == 0 else 14, Color(W.r, W.g, W.b, al * (0.95 if i % 6 == 0 else 0.6)), 1)
		else: draw_line(Vector2(c.x + x, cy + 3), Vector2(c.x + x, cy + 9), Color(W.r, W.g, W.b, 0.5 * al), 1.0)
	var np: Vector3 = m.places.nest_pos - E.global_position; _mark(c.x, cy, cw, yaw, np, Y, "%d m" % int(np.length()) if np.length() < 9000.0 else "")
	var h: float = m.sky.hour; txt(f1, Vector2(c.x + cw + 18, cy + 4), "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)], 16, Color(W.r, W.g, W.b, 0.65))
	# ---- vitais
	var v := Vector2(82, S.y - 84); draw_circle(v, 46, Color(K.r, K.g, K.b, 0.30)); a_st = lerpf(a_st, E.stamina, 1.0 - exp(-10.0 * dt)); arc(v, 48, a_st, W if E.stamina > 0.22 else Color(1, 0.45, 0.3), 6.0, PI * 0.80, PI * 1.40); arc(v, 38, E.food, Y if E.food > 0.2 else Color(1, 0.4, 0.25), 5.0, PI * 0.80, PI * 1.40); arc(v, 29, m.save.xp / float(m.need()), B, 3.0, PI * 0.80, PI * 1.40)
	txt(f3, v + Vector2(0, 11), str(m.save.level), 32, W, 1); txt(f1, v + Vector2(66, -18), "Fôlego", 16, Color(W.r, W.g, W.b, 0.8)); txt(f1, v + Vector2(66, 3), "Fome" if E.food < 0.2 else "Energia", 16, Color(Y.r, Y.g, Y.b, 0.95)); txt(f1, v + Vector2(66, 24), "Nível", 16, Color(B.r, B.g, B.b, 0.9))
	if m.save.points > 0: 
		for i in 4: var p := Vector2(v.x + 140, v.y - 42 + i * 28); var w := key(p, str(i + 1)); txt(f1, p + Vector2(w + 9, -1), "%s  %d/5" % [D.PERK[i][0], m.save.perks[i]], 17, W if m.save.perks[i] < 5 else Color(1, 1, 1, 0.4))
	# ---- velocimetro e altitude
	var q := S - Vector2(48, 58); txt(f3, q + Vector2(-46, 0), str(int(E.speed * 3.6)), 54, W, 2); txt(f1, q + Vector2(-40, 0), "km/h", 17, Color(W.r, W.g, W.b, 0.7)); txt(f2, q + Vector2(-46, 26), "%d" % int(maxf(0.0, E.global_position.y)), 22, Color(W.r, W.g, W.b, 0.85), 2); txt(f1, q + Vector2(-40, 26), "m", 17, Color(W.r, W.g, W.b, 0.6))
	a_lift = lerpf(a_lift, E.lift if E.state == E.FLY else 0.0, 1.0 - exp(-4.0 * dt))
	if a_lift > 0.7: for i in mini(4, int(a_lift) + 1): var o := fmod(m.sky.wtime * 1.6, 1.0); var y := q.y - 78 - i * 13 - o * 6; draw_polyline([Vector2(q.x - 92, y + 7), Vector2(q.x - 80, y), Vector2(q.x - 68, y + 7)], Color(Y.r, Y.g, Y.b, clampf(a_lift - i, 0.0, 1.0) * 0.95), 3.0, true)
	if a_lift > 0.7: txt(f1, q + Vector2(-58, -70), "ar subindo", 16, Color(Y.r, Y.g, Y.b, clampf(a_lift - 0.6, 0, 1)))
	# ---- mira, vetor de voo, foco
	if E.flying() and vis < 0.5:
		draw_circle(c, 2.4, Color(W.r, W.g, W.b, 0.75)); if E.speed > 3.0: var vp: Vector3 = E.global_position + E.vel.normalized() * 60.0; if not cam.is_position_behind(vp): var s := _un(cam, vp); if s.distance_to(c) > 12: draw_arc(s, 9, 0, TAU, 24, Color(W.r, W.g, W.b, 0.55), 1.8, true); draw_line(s + Vector2(-17, 0), s + Vector2(-9, 0), Color(1, 1, 1, 0.5), 1.8); draw_line(s + Vector2(9, 0), s + Vector2(17, 0), Color(1, 1, 1, 0.5), 1.8)
	if vis > 0.05:
		var ca := Color(W.r, W.g, W.b, vis * 0.85); for s in [-1, 1]: draw_arc(c, 64, -0.5 + (0.0 if s > 0 else PI), 0.5 + (0.0 if s > 0 else PI), 24, ca, 1.6, true)
		txt(f2, c + Vector2(78, 6), "%.1fx" % m.zoom, 19, ca); if E.flying(): arc(c, 72, m.focus_e, Color(B.r, B.g, B.b, vis * 0.8), 2.0, PI * 0.5 - 0.4, 0.8)
		if m.foc != null: _foc(cam, vis)
	# ---- alvo de pouso
	var lt: Dictionary = m.land_t if E.state == E.FLY and vis < 0.4 else {}; land_a = move_toward(land_a, 1.0 if not lt.is_empty() else 0.0, dt * 5.0)
	if not lt.is_empty() and not cam.is_position_behind(lt.p): land_p = _un(cam, lt.p); 
	if land_a > 0.02 and vis < 0.4: var r := 15.0 + 3.0 * sin(m.sky.wtime * 4.0); draw_arc(land_p, r, 0, TAU, 28, Color(Y.r, Y.g, Y.b, land_a * 0.9), 2.2, true); draw_line(land_p + Vector2(0, -r - 10), land_p + Vector2(0, -r - 2), Color(Y.r, Y.g, Y.b, land_a), 2.0); var w := key(land_p + Vector2(24, 6), "E", land_a); if not lt.is_empty(): txt(f2, land_p + Vector2(32 + w, 6), lt.name, 18, Color(W.r, W.g, W.b, land_a))
	# ---- combo
	if m.combo.size() > 0:
		var k := clampf(m.combo_t / 0.6, 0, 1); var o := Vector2(S.x - 56, c.y - 60); for i in m.combo.size(): var e: Array = m.combo[m.combo.size() - 1 - i]; txt(f2, o + Vector2(0, -i * 27), "%s  +%d" % [e[0], int(e[1])], 21 if i == 0 else 18, Color(W.r, W.g, W.b, k * (1.0 - i * 0.15)), 2)
		txt(f3, o + Vector2(0, 48), "%d" % int(m.combo_pts * m.mult()), 44, Color(Y.r, Y.g, Y.b, k), 2); if m.mult() > 1.0: txt(f2, o + Vector2(0, 74), "x%.1f" % m.mult(), 22, Color(W.r, W.g, W.b, k), 2)
		draw_rect(Rect2(o.x - 120, o.y + 84, 120, 3), Color(1, 1, 1, 0.18 * k)); draw_rect(Rect2(o.x - 120 * m.combo_t / 5.0, o.y + 84, 120 * m.combo_t / 5.0, 3), Color(Y.r, Y.g, Y.b, k))
	xpf = maxf(0.0, xpf - dt * 0.6); if xpf > 0.0 and xpn > 0: txt(f2, v + Vector2(66, -48 - (1.0 - xpf) * 14), "+%d XP" % xpn, 21, Color(B.r, B.g, B.b, minf(1.0, xpf * 2.0)))
	else: xpn = 0
	# ---- missao
	if m.save.quest < D.Q.size() and vis < 0.5: var s: String = D.Q[m.save.quest][1]; draw_rect(Rect2(36, 34, 3, 34), Y); txt(f1, Vector2(50, 48), "Objetivo %d de %d" % [m.save.quest + 1, D.Q.size()], 15, Color(Y.r, Y.g, Y.b, 0.95)); txt(f2, Vector2(50, 68), s, 19, W)
	qdt = maxf(0.0, qdt - dt)
	# ---- avisos
	for i in range(toasts.size() - 1, -1, -1):
		var t: Array = toasts[i]; t[2] -= dt; if t[2] <= 0.0: toasts.remove_at(i)
	if toasts.size() > 0: var t: Array = toasts[-1]; var a := clampf(t[2] * 1.6, 0, 1) * clampf((t[3] - t[2]) * 5.0, 0, 1); txt(f3, Vector2(c.x, 122), t[0], 34, Color(W.r, W.g, W.b, a), 1); if t[1] != "": txt(f1, Vector2(c.x, 150), t[1], 20, Color(W.r, W.g, W.b, a * 0.88), 1)
	if disc.size() > 0: _card(disc[0], dt, S)
	_hints(E, S)
	# ---- progresso ao comer
	if E.eat > 0.0: arc(c + Vector2(0, 120), 22, E.eat, Y, 5.0)
func _un(cam: Camera3D, p: Vector3) -> Vector2: return cam.unproject_position(p)
func _mark(x: float, y: float, cw: float, yaw: float, d: Vector3, col: Color, s: String) -> void:
	var a := wrapf(-atan2(-d.x, -d.z) - yaw, -PI, PI); var k := clampf(a / 1.25, -1, 1) * cw; var p := Vector2(x + k, y + 15); draw_colored_polygon([p + Vector2(-9, 1), p + Vector2(0, -3), p + Vector2(9, 1), p + Vector2(6, 8), p + Vector2(-6, 8)], col); if absf(a) < 0.35: txt(f1, p + Vector2(0, 25), s, 15, Color(col.r, col.g, col.b, 0.9), 1)
func _foc(cam: Camera3D, a: float) -> void:
	var f: Dictionary = m.foc; if cam.is_position_behind(f.p): return
	var s := _un(cam, f.p); var j: Array = D.J[f.id]; var kn: bool = f.id in m.save.journal; var r := 26.0; for i in 4: var g := Vector2(1 if i % 2 else -1, 1 if i > 1 else -1); draw_polyline([s + g * r - Vector2(g.x * 9, 0), s + g * r, s + g * r - Vector2(0, g.y * 9)], Color(Y.r, Y.g, Y.b, a), 2.0, true)
	if not kn: arc(s, 36, m.foc_t / 0.9, Color(Y.r, Y.g, Y.b, a), 3.0)
	var p := s + Vector2(48, -8); txt(f2, p, j[0] if kn else "?", 24, Color(W.r, W.g, W.b, a)); var ln: String = ("%s  ·  %d m" % [j[1], int(f.d)]) if kn else "%d m" % int(f.d); txt(fi if kn else f1, p + Vector2(0, 21), ln, 17, Color(W.r, W.g, W.b, a * 0.8)); if f.a != null and m.life.PREY.has(f.a.k) and kn: txt(f1, p + Vector2(0, 42), "presa  ·  %.1f kg" % f.a.mass if f.a.mass > 0.1 else "presa  ·  50 g", 16, Color(Y.r, Y.g, Y.b, a))
func _card(d: Array, dt: float, S: Vector2) -> void:
	d[1] -= dt; if d[1] <= 0.0: disc.pop_front(); return
	var j: Array = D.J[d[0]]; var a := smoothstep(0.0, 0.5, d[1]) * smoothstep(6.0, 5.5, d[1]); var w := 400.0; var p := Vector2(S.x - 36 - w + (1.0 - a) * 60, 92); draw_rect(Rect2(p, Vector2(w, 142)), Color(K.r, K.g, K.b, 0.66 * a)); draw_rect(Rect2(p, Vector2(4, 142)), Color(Y.r, Y.g, Y.b, a)); draw_string(f1, p + Vector2(22, 28), "Nova descoberta  ·  %d de %d" % [m.save.journal.size(), D.ORDER.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Y.r, Y.g, Y.b, a)); draw_string(f3, p + Vector2(22, 58), j[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(W.r, W.g, W.b, a)); draw_string(fi, p + Vector2(22, 80), j[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(W.r, W.g, W.b, 0.75 * a)); draw_multiline_string(f1, p + Vector2(22, 104), j[2], HORIZONTAL_ALIGNMENT_LEFT, w - 40, 17, 2, Color(W.r, W.g, W.b, 0.92 * a))
func _hints(E: Node3D, S: Vector2) -> void:
	var l := []
	if E.held != null and E.state in [E.PERCH, E.WALK]:
		if E.state == E.PERCH and E.perch.name == "Seu ninho": l.append(["E", "alimentar filhotes"])
		l.append(["F", "comer"])
	if E.held != null: l.append(["G", "soltar"])
	if E.state == E.PERCH and E.st > 1.5:
		l.append(["Espaço", "decolar"]); if m.vis < 0.3: l.append(["Botão dir.", "visão de águia"])
	elif E.state == E.SWIM: l.append(["W", "remar"]); l.append(["Espaço", "decolar"])
	elif E.state == E.WALK: l.append(["WASD", "andar"]); l.append(["Espaço", "decolar"])
	elif E.state == E.FLY and m.save.level < 3 and E.held == null: l.append(["Espaço", "bater asas"]); l.append(["Shift", "mergulhar"]); l.append(["Botão esq.", "garras"])
	if m.vis > 0.5: l = [["Roda", "zoom"]]
	if l.is_empty(): return
	var tw := 0.0; for e in l: tw += maxf(26.0, f2.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16.0) + 9 + f1.get_string_size(e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 26
	var x := S.x * 0.5 - tw * 0.5 + 13; for e in l: x += key(Vector2(x, S.y - 42), e[0], 0.9) + 9; txt(f1, Vector2(x, S.y - 43), e[1], 18, Color(W.r, W.g, W.b, 0.88)); x += f1.get_string_size(e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 26
