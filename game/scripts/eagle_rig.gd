extends Node3D
## Rig 100% procedural da aguia: nenhuma animacao gravada. Cada osso e calculado por quadro.
var mesh: ArrayMesh
var mi := MeshInstance3D.new()
var sk: RID
var rinv: Array[Transform3D] = []
var rest: Array[Transform3D] = []
var idx := {}
var ex: Dictionary
var mf: ShaderMaterial; var mh: ShaderMaterial; var me: ShaderMaterial
var SH: Vector3; var LH: float; var LU: float; var LM: float
var w_id := [PackedInt32Array(), PackedInt32Array()]  # R,L
var w_t := PackedFloat32Array(); var w_ty := PackedInt32Array(); var w_i := PackedInt32Array(); var w_lay := PackedFloat32Array(); var w_g := PackedFloat32Array()
var arm_id := []; var gr_id := []; var gr_seg := PackedInt32Array(); var gr_t := PackedFloat32Array()
var tr_id := PackedInt32Array(); var tr_o := PackedVector3Array()
var leg_id := []; var toe_id := []
var hip: Vector3; var lf: float; var lt: float; var lr: float
var neck_rel := PackedVector3Array(); var neck_id := PackedInt32Array()
var jaw_rel: Vector3; var eye_rel: Vector3; var beak_rel: Vector3
# ----- parametros de pose (alvos definidos pelo controlador; suavizados aqui) -----
const NAMES := ["fold", "tuck", "flare", "flap", "elev", "sweep", "twist_l", "twist_r", "bend", "tail_spread", "tail_pitch", "tail_yaw", "tail_roll", "leg_out", "grip", "ruffle", "jaw", "crouch", "neck_up", "flutter", "asym", "stance", "blink", "droop"]
const RATE := [7.0, 7.0, 8.0, 6.0, 6.0, 6.0, 9.0, 9.0, 10.0, 6.0, 7.0, 7.0, 7.0, 8.5, 14.0, 3.0, 22.0, 12.0, 6.0, 5.0, 6.0, 9.0, 40.0, 5.0]
var T := {}  # alvos
var V := {}  # valores
var phase := 0.0
var flap_hz := 2.6
var stroke := 0.0      # elevacao instantanea (-1..1)
var down := 0.0        # 1 durante a batida pra baixo
var look_yaw := 0.0; var look_pitch := 0.0; var look_roll := 0.0
var hy := 0.0; var hp := 0.0; var hr := 0.0
var saccade := true
var head_q := Quaternion.IDENTITY; var hq := Quaternion.IDENTITY; var head_direct := 0.0
# pes: alvo no espaco do corpo (junta do pe), base de orientacao
var foot_t := [Transform3D(), Transform3D()]
var foot_out := [Vector3.ZERO, Vector3.ZERO]
var eye_xf := Transform3D(); var beak_xf := Transform3D(); var grab_pos := Vector3.ZERO
var up_body := Vector3.UP   # cima do mundo no espaco do corpo
var breath := 0.0
var time := 0.0
var bob := 0.0
var wing_tip := [Vector3.ZERO, Vector3.ZERO]
const MIR := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))

func _ready() -> void:
	mf = World.mat("feather", {"atlas": World.tex.feathers}); mh = World.mat("hard"); me = World.mat("eye")
	mesh = World.load_mesh("eagle", {"feather": mf, "hard": mh, "eye": me}); ex = mesh.get_meta("extra")
	mi.mesh = mesh; mi.custom_aabb = AABB(Vector3(-1.3, -1.1, -1.0), Vector3(2.6, 2.2, 2.0)); add_child(mi)
	sk = RenderingServer.skeleton_create(); RenderingServer.skeleton_allocate_data(sk, ex.bones.size()); RenderingServer.instance_attach_skeleton(mi.get_instance(), sk)
	for i in ex.bones.size():
		var b: Dictionary = ex.bones[i]; var m: Array = b.b
		var t := Transform3D(Basis(Vector3(m[0], m[1], m[2]), Vector3(m[3], m[4], m[5]), Vector3(m[6], m[7], m[8])), _v(b.o)); rest.append(t); rinv.append(t.affine_inverse()); idx[b.n] = i
	SH = _v(ex.sh); LH = ex.len[0]; LU = ex.len[1]; LM = ex.len[2]
	for w in ex.wing:
		w_id[0].append(idx[w.n + "R"]); w_id[1].append(idx[w.n + "L"]); w_t.append(w.t); w_ty.append({"p": 0, "s": 1, "t": 2}[w.ty]); w_i.append(int(w.i)); w_lay.append(w.lay); w_g.append((78.0 - rad_to_deg(w.psi)) / 65.0)
	for s in "RL":
		arm_id.append([idx["hum" + s], idx["uln" + s], idx["han" + s], idx["alu" + s]]); leg_id.append([idx["fem" + s], idx["tib" + s], idx["tar" + s], idx["foo" + s]])
		var gi := PackedInt32Array()
		for g in ex.grp.size(): gi.append(idx["g%d%s" % [g, s]])
		gr_id.append(gi)
		var a := []
		for t in ex.toes: a.append([idx["t%s0%s" % [t.n, s]], idx["t%s1%s" % [t.n, s]], idx["t%s2%s" % [t.n, s]]])
		toe_id.append(a)
	for g in ex.grp: gr_seg.append({"hum": 0, "uln": 1, "han": 2}[g.par]); gr_t.append(g.t)
	for i in 12: tr_id.append(idx["tr%d" % i]); tr_o.append(rest[tr_id[i]].origin - rest[idx.tail].origin)
	hip = _v(ex.leg.hip); lf = hip.distance_to(_v(ex.leg.knee)); lt = _v(ex.leg.knee).distance_to(_v(ex.leg.ank)); lr = _v(ex.leg.ank).distance_to(_v(ex.leg.foot))
	var prev := Vector3.ZERO
	for n in ["neck1", "neck2", "neck3", "neck4", "head"]: neck_id.append(idx[n]); neck_rel.append(rest[idx[n]].origin - prev); prev = rest[idx[n]].origin
	jaw_rel = rest[idx.jaw].origin - prev; eye_rel = Vector3(0, 0.061, -0.302) - prev; beak_rel = Vector3(0, -0.016, -0.386) - prev
	for i in NAMES.size(): T[NAMES[i]] = 0.0; V[NAMES[i]] = 0.0
	pose(0.0)

func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _exit_tree() -> void: if sk.is_valid(): RenderingServer.free_rid(sk)
func snap() -> void:
	for k in NAMES: V[k] = T[k]
	hy = look_yaw; hp = look_pitch; hr = look_roll
func fp(on: bool) -> void:
	for m in [mf, mh, me]: m.set_shader_parameter("first_person", 1.0 if on else 0.0)
func _sb(i: int, t: Transform3D) -> void: RenderingServer.skeleton_bone_set_transform(sk, i, t * rinv[i])
static func rz(a: float) -> Basis: return Basis(Vector3(0, 0, 1), a)

func pose(dt: float) -> void:
	time += dt
	for i in NAMES.size(): var k: String = NAMES[i]; V[k] = lerpf(V[k], T[k], 1.0 - exp(-RATE[i] * dt))
	if V.flap > 0.01 or T.flap > 0.01: phase = fposmod(phase + dt * flap_hz, 1.0)
	breath = sin(time * 2.6) * 0.5 + 0.5
	# batida: descida ocupa 54% do ciclo
	var ph := phase; var p2 := ph / 0.54 * 0.5 if ph < 0.54 else 0.5 + (ph - 0.54) / 0.46 * 0.5
	stroke = cos(p2 * TAU); down = maxf(0.0, sin(p2 * TAU)); var upk := maxf(0.0, -sin(p2 * TAU)); var lag := cos((p2 - 0.085) * TAU)
	var A: float = V.flap; var fold: float = V.fold; var tuck: float = V.tuck; var flare: float = V.flare; var opn := 1.0 - fold
	var body := Transform3D.IDENTITY; bob = -stroke * 0.022 * A * opn; body.origin.y = bob
	var br := 1.0 + 0.012 * breath * (0.4 + 0.6 * fold)
	_sb(0, Transform3D(Basis.from_scale(Vector3(br, br, 1.0)), body.origin))
	# ---------------- asas
	var ff := smoothstep(0.0, 1.0, fold)
	for s in 2:
		var tw: float = V.twist_r if s == 0 else V.twist_l; var asy: float = V.asym * (1.0 if s == 0 else -1.0)
		var flex := A * upk * 0.62 + 0.0
		var hs := lerpf(lerpf(lerpf(13.0 + V.sweep * 22.0, 52.0, tuck), 4.0, flare), 80.0, ff) - A * (down * 9.0 - upk * 12.0) * opn
		var eb := lerpf(lerpf(lerpf(-29.0 - V.sweep * 34.0, -104.0, tuck), -30.0, flare), -156.0, ff) - flex * 44.0 * opn
		var wb := lerpf(lerpf(lerpf(24.0 + V.sweep * 36.0, 96.0, tuck), 20.0, flare), 161.0, ff) + flex * 46.0 * opn
		var tel: float = V.elev
		var el := lerpf(lerpf(lerpf(tel, tel * 0.5 + 0.02, tuck), 0.42, flare) + stroke * A * lerpf(0.60, 0.78, flare) - 0.05 * A + asy * 0.16, -1.36, ff)
		var el2 := lerpf(lerpf(tel * 0.75, tel * 0.3 - 0.06, tuck) + lerpf(0.0, 0.36, flare) + (stroke * 0.55 + lag * 0.24) * A - 0.05 * A + asy * 0.16 - V.droop * 0.10, -1.38, ff)
		var el3 := lerpf(lerpf(tel * 0.55 - 0.04, -0.10, tuck) + lerpf(0.0, 0.30, flare) + (stroke * 0.15 + lag * 0.80) * A - flex * 0.30 + asy * 0.16 - V.droop * 0.22, -1.40, ff)
		var tws := lerpf(tw + A * (-down * 0.20 + upk * 0.30) + flare * 0.30 - tuck * 0.05, 0.0, ff)
		var pl1 := rz(el) * Basis(Vector3.RIGHT, tws * 0.6); var pl2 := rz(el2) * Basis(Vector3.RIGHT, tws * 0.85); var pl3 := rz(el3) * Basis(Vector3.RIGHT, tws * 1.35)
		var a1 := deg_to_rad(hs); var a2 := deg_to_rad(hs + eb); var a3 := deg_to_rad(hs + eb + wb)
		var f1 := pl1 * Basis(Vector3(cos(a1), 0, sin(a1)), Vector3.UP, Vector3(-sin(a1), 0, cos(a1)))
		var f2 := pl2 * Basis(Vector3(cos(a2), 0, sin(a2)), Vector3.UP, Vector3(-sin(a2), 0, cos(a2)))
		var f3 := pl3 * Basis(Vector3(cos(a3), 0, sin(a3)), Vector3.UP, Vector3(-sin(a3), 0, cos(a3)))
		var o1 := SH + body.origin + Vector3(0.010 * ff + V.droop * 0.008, -0.004 * ff, 0.006 * ff); var o2 := o1 + f1.x * LH + pl1.y * 0.010 * ff; var o3 := o2 + f2.x * LU - pl2.y * 0.004 * ff; 
		var ids: Array = arm_id[s]
		_ws(ids[0], f1, o1, s); _ws(ids[1], f2, o2, s); _ws(ids[2], f3, o3, s)
		var al := deg_to_rad(20.0 - 46.0 * maxf(flare, A * down * 0.3) + 0.0); var fa := f3 * Basis(Vector3(cos(al), sin(flare * 0.5) * 0.28, sin(al)).normalized(), Vector3.UP, Vector3(-sin(al), 0, cos(al))).orthonormalized()
		_ws(ids[3], fa, o3 + f3 * Vector3(0.004, 0.006, -0.006), s)
		wing_tip[s] = o3 + f3 * Vector3(0.62, 0, 0.10)
		if s == 1: wing_tip[1].x = -wing_tip[1].x
		var g3 := rad_to_deg(a3); var g2 := rad_to_deg(a2)
		var s0 := lerpf(78.0 + (g2 + 16.0) * 0.12 + (g3 - 8.0) * 0.16, 88.5, ff); s0 = minf(s0, 90.0); var s13 := lerpf(92.0, 93.5, ff); var p9 := minf(g3 + 5.0, 89.5); p9 = lerpf(p9, 88.0, ff)
		for g in gr_t.size():
			var sg: int = gr_seg[g]; var gp: Basis; var go: Vector3; var ga: float
			if sg == 0: gp = pl1; go = o1 + f1.x * gr_t[g] * LH + pl1.y * 0.003 * ff; ga = lerpf(90.0, 91.0, ff)
			elif sg == 1: gp = pl2; go = o2 + f2.x * gr_t[g] * LU + pl2.y * (0.012 - 0.006 * gr_t[g]) * ff - f2.z * 0.012 * ff; ga = lerpf(90.0 + (g2 + 16.0) * 0.30, 96.0 - 10.0 * gr_t[g], ff)
			else: gp = pl3; go = o3 + f3.x * gr_t[g] * LM * (1.0 - 0.3 * ff) - pl3.y * 0.002 * ff; ga = lerpf(90.0 + (g3 - 8.0) * 0.55, 88.0, ff)
			var gq := deg_to_rad(ga); var gz := gp * Vector3(cos(gq), 0, sin(gq)); var gy := gp.y; var gh := 0.09 * ff
			if gh > 0.0: var z3 := gz * cos(gh) - gy * sin(gh); gy = gy * cos(gh) + gz * sin(gh); gz = z3
			_ws(gr_id[s][g], Basis(gy.cross(gz), gy, gz), go, s)
		var spread_k := lerpf(1.0, 0.9, A * upk)
		var roll := deg_to_rad(lerpf(4.5, 2.2, ff)) - A * upk * 0.32 * opn; var hug := lerpf(0.0, 0.10, ff) + flex * 0.10
		var sl := 1.0 + 0.25 * ff
		for k in w_t.size():
			var ty := w_ty[k]; var pl: Basis; var o: Vector3; var psi: float; var rl := roll; var hg := hug
			if ty == 0:
				psi = lerpf(s0 - 2.0, p9, w_g[k] * spread_k + (1.0 - spread_k) * 0.0) if ff < 0.999 else lerpf(s0, p9, w_g[k]); pl = pl3 if w_i[k] > 2 else Basis(pl2.get_rotation_quaternion().slerp(pl3.get_rotation_quaternion(), 0.55 + 0.15 * w_i[k]))
				o = o3 + f3 * Vector3(w_t[k] * LM, w_lay[k] * sl, 0.008)
			elif ty == 1:
				var u := w_i[k] / 13.0; psi = lerpf(s0, s13, u); pl = pl2 if w_i[k] < 9 else Basis(pl2.get_rotation_quaternion().slerp(pl1.get_rotation_quaternion(), (w_i[k] - 8) * 0.11 * opn)); o = o2 + f2 * Vector3(w_t[k] * LU, w_lay[k] * sl, 0.008); rl *= 0.45; hg += 0.05 * ff * (1.0 - u)
			else:
				psi = 94.0 + w_i[k] * 1.5 * opn; pl = pl1; o = o1 + f1 * Vector3(w_t[k] * LH, w_lay[k] * sl + 0.004 * ff, 0.008); rl *= 0.3; hg += 0.03 * ff
				if ff > 0.0: o = o.lerp(o2 + f2 * Vector3(-0.004 + 0.006 * w_i[k], 0.018 + 0.0012 * w_i[k], 0.012 + 0.006 * w_i[k]), ff)
			var r := deg_to_rad(psi); var z := pl * Vector3(cos(r), 0, sin(r)); var y := pl.y
			if hg != 0.0: var c := cos(hg); var sn := sin(hg); var z2 := z * c - y * sn; y = y * c + z * sn; z = z2
			var x := y.cross(z); 
			if rl != 0.0: var c2 := cos(rl); var s2 := sin(rl); var x2 := x * c2 + y * s2; y = y * c2 - x * s2; x = x2
			_ws(w_id[s][k], Basis(x, y, z), o, s)
	# ---------------- cauda
	var tb := Basis(Vector3.UP, V.tail_yaw * 0.35) * Basis(Vector3(0, 0, 1), V.tail_roll) * Basis(Vector3.RIGHT, V.tail_pitch); var to := rest[idx.tail].origin + body.origin
	_sb(idx.tail, Transform3D(tb, to))
	var sp := deg_to_rad(lerpf(3.0, 56.0, clampf(V.tail_spread, 0, 1)))
	for i in 12:
		var k := (i - 5.5) / 5.5; var o := tr_o[i]; o.x *= lerpf(0.45, 1.0, clampf(V.tail_spread * 2.0, 0, 1))
		_sb(tr_id[i], Transform3D(tb * Basis(Vector3.UP, k * sp) * rz(-k * (0.10 + 0.05 * V.tail_spread)), to + tb * o))
	# ---------------- pescoco e cabeca: estabilizada em relacao ao mundo, com sacadas de ave
	var ey := wrapf(look_yaw - hy, -PI, PI)
	if saccade and dt > 0.0:
		var e := maxf(absf(ey), maxf(absf(look_pitch - hp), absf(look_roll - hr))); var q := 1.0 - exp(-(26.0 if e > 0.10 else 9.0) * dt); hy += ey * q; hp = lerpf(hp, look_pitch, q); hr = lerpf(hr, look_roll, q)
	else: hy = look_yaw; hp = look_pitch; hr = look_roll
	hy = clampf(hy, -2.9, 2.9)
	var hd := head_direct
	if dt > 0.0: hq = hq.slerp(head_q, 1.0 - exp(-14.0 * dt)).normalized()
	else: hq = head_q
	if hq.w < 0: hq = -hq
	var u := up_body.normalized(); var fw := Vector3(0, 0, -1); fw = (fw - u * fw.dot(u)); 
	if fw.length() < 0.05: fw = Vector3(0, -1, 0) - u * -u.y
	fw = fw.normalized(); var lvl := Basis(fw.cross(u), u, -fw); var qb := (lvl * Basis(Vector3.RIGHT, hp) * rz(hr)).orthonormalized().get_rotation_quaternion()
	if qb.w < 0: qb = -qb
	var pos := body.origin; var nu: float = V.neck_up
	const CY := [0.10, 0.30, 0.54, 0.80, 1.0]
	var hb := Basis.IDENTITY; var prevb := Basis.IDENTITY
	var qv := Quaternion(Vector3(0, 0, -1), (u * 0.97 + fw * 0.24).normalized()) if nu > 0.01 else Quaternion.IDENTITY
	for i in 5:
		pos += prevb * neck_rel[i] * (1.0 + (0.05 * nu if i > 0 else 0.0))
		var cp: float = [lerpf(0.05, 0.02, nu), lerpf(0.22, 0.10, nu), lerpf(0.48, 0.32, nu), lerpf(0.78, 0.68, nu), 1.0][i]
		var qf := Quaternion.IDENTITY.slerp(qb, cp)
		if nu > 0.01 and i < 4: qf = qf.slerp(Quaternion.IDENTITY.slerp(qv, [0.45, 0.85, 1.0, 1.0][i]).slerp(qb, [0.0, 0.0, 0.12, 0.42][i]), nu)
		var q1 := Quaternion(u, hy * CY[i]) * qf
		if hd > 0.001: q1 = q1.normalized().slerp(Quaternion.IDENTITY.slerp(hq, [0.06, 0.24, 0.5, 0.8, 1.0][i]), hd)
		hb = Basis(q1.normalized())
		_sb(neck_id[i], Transform3D(hb, pos)); prevb = hb
	_sb(idx.jaw, Transform3D(hb * Basis(Vector3.RIGHT, -V.jaw * 0.62), pos + hb * jaw_rel))
	eye_xf = Transform3D(hb, pos + hb * eye_rel); beak_xf = Transform3D(hb, pos + hb * beak_rel)
	# ---------------- pernas
	grab_pos = Vector3.ZERO
	for s in 2:
		var sg := 1.0 if s == 0 else -1.0; var lo: float = V.leg_out; var st: float = V.stance; var ids: Array = leg_id[s]
		# recolhida (sob a cauda) -> estendida (ataque)
		var fpos := Vector3(0.036, -0.082, 0.165).lerp(Vector3(0.052, -0.235, -0.135), lo); var tar := Vector3(0.0, 0.25, -1.0).lerp(Vector3(0.0, 0.93, 0.62), lo).normalized()
		var fb := Basis(Vector3.RIGHT, lerpf(-2.3, 0.55, lo)); fpos.x *= sg; fpos += body.origin
		var ft: Transform3D = foot_t[s]
		if st > 0.001:
			fpos = fpos.lerp(ft.origin, st); fb = Basis(fb.get_rotation_quaternion().slerp(ft.basis.orthonormalized().get_rotation_quaternion(), st)); tar = tar.lerp((up_body * 0.90 + ft.basis.z * 0.42).normalized(), st).normalized()
		var h := Vector3(hip.x * sg, hip.y, hip.z) + body.origin; var ank := fpos + tar * lr; var d := ank - h; var L := d.length(); var mx := (lf + lt) * 0.992; var mn := absf(lt - lf) * 1.08
		if L > mx: ank = h + d * (mx / L); var nf := (fpos - ank); fpos = ank + nf.normalized() * lr if st < 0.5 else fpos; d = ank - h; L = mx
		elif L < mn: ank = h + d * (mn / L); d = ank - h; L = mn
		var dn := d / L; var ca := (lf * lf + L * L - lt * lt) / (2.0 * lf * L); var pole := (Vector3(sg * 0.35, 0.25, -1.0)); pole = (pole - dn * pole.dot(dn)).normalized(); var kn := h + dn * lf * ca + pole * lf * sqrt(maxf(0.0, 1.0 - ca * ca))
		_sb(ids[0], _seg(h, kn, pole)); _sb(ids[1], _seg(kn, ank, pole)); _sb(ids[2], _seg(ank, fpos, -fb.z if st > 0.5 else (fb * Vector3(0, 0, -1)))); _sb(ids[3], Transform3D(fb, fpos)); foot_out[s] = fpos
		var g: float = V.grip; var cl := lerpf(0.95, -0.22, lo); cl = lerpf(cl, 0.0, st) + g * 1.0
		for t in 4:
			var td: Dictionary = ex.toes[t]; var yaw := deg_to_rad(-td.yaw * sg); var B := fb * Basis(Vector3.UP, yaw); var o := fpos + B * (Vector3(0, -0.003, -0.010) if t != 3 else Vector3(0, -0.002, -0.006))
			var k := 1.0 if t != 3 else 1.1; var b0 := B * Basis(Vector3.RIGHT, -cl * 0.62 * k); _sb(toe_id[s][t][0], Transform3D(b0, o)); o += b0 * Vector3(0, 0, -td.ph[0])
			var b1 := b0 * Basis(Vector3.RIGHT, -cl * 0.85 * k); _sb(toe_id[s][t][1], Transform3D(b1, o)); var cw := -maxf(cl, 0.0) * 0.30 + 0.32 * st * (1.0 - g); _sb(toe_id[s][t][2], Transform3D(b1 * Basis(Vector3.RIGHT, cw), o))
		grab_pos += fpos * 0.5 + fb * Vector3(0, -0.018, -0.02) * 0.5
	mf.set_shader_parameter("bend", V.bend + A * (down * 0.10 - upk * 0.035)); mf.set_shader_parameter("flutter", V.flutter); mf.set_shader_parameter("ruffle", V.ruffle); me.set_shader_parameter("blink", V.blink)

func _ws(i: int, b: Basis, o: Vector3, s: int) -> void:
	if s == 0: RenderingServer.skeleton_bone_set_transform(sk, i, Transform3D(b, o) * rinv[i])
	else: RenderingServer.skeleton_bone_set_transform(sk, i, Transform3D(MIR * b * MIR, Vector3(-o.x, o.y, o.z)) * rinv[i])
func _seg(a: Vector3, b: Vector3, fwd: Vector3) -> Transform3D:
	var y := (a - b).normalized(); var z := -fwd; z = (z - y * z.dot(y)); z = z.normalized() if z.length() > 0.01 else y.cross(Vector3.RIGHT).normalized(); return Transform3D(Basis(y.cross(z), y, z), a)
