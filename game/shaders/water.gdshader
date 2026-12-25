shader_type spatial;
render_mode cull_disabled, depth_draw_always, blend_mix;
#include "common.gdshaderinc"
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D shadow_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D waves_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripple_tex : filter_linear, repeat_disable;
uniform vec4 ripple_area = vec4(1e7, 1e7, 40.0, 0.0);
uniform float amp = 1.0;     // mar = 1, lago = 0.12
uniform float flow = 0.0;    // rio
uniform vec3 deep = vec3(0.010, 0.055, 0.075);
uniform vec3 shallow = vec3(0.055, 0.21, 0.20);
uniform float reflect_steps = 14.0;
varying vec3 wp;
varying float v_sun;
varying float crest;
vec3 gw(vec2 p, vec2 d, float L, float A, float sp) { float k = 6.28318 / L; float f = k * dot(d, p) - sqrt(9.8 * k) * wtime * sp; return vec3(d.x * A * cos(f) * 0.6, A * sin(f), d.y * A * cos(f) * 0.6); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	crest = 0.0;
	if (flow < 0.5) {
		float d = length(wp - cam_pos) / lod_zoom; float bed = wp.y - (textureLod(height_tex, wuv(wp.xz), 0.0).r * HRANGE + HMIN);
		float a = amp * sm(1400.0, 200.0, d) * sm(-0.5, 9.0, bed);
		if (a > 0.001) {
			vec2 w = normalize(wind.xz + 0.001);
			vec3 o = gw(wp.xz, w, 41.0, 0.34, 1.0) + gw(wp.xz, normalize(w + vec2(0.4, -0.5)), 23.0, 0.20, 1.0) + gw(wp.xz, normalize(w + vec2(-0.7, 0.2)), 12.7, 0.10, 1.0) + gw(wp.xz, normalize(w + vec2(0.1, 0.8)), 7.1, 0.055, 1.0);
			wp += o * a; crest = o.y * a;
		}
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec3 V = normalize(cam_pos - wp); float dist = length(cam_pos - wp); float dz = dist / lod_zoom;
	vec2 w = wind.xz * 0.7;
	vec2 fv = flow > 0.5 ? normalize(COLOR.rg * 2.0 - 1.0 + 0.0001) * COLOR.b * 6.0 : vec2(0.0);
	vec3 n;
	if (flow > 0.5) {
		float ph = fract(wtime * 0.35), ph2 = fract(ph + 0.5); float wm = abs(ph - 0.5) * 2.0;
		vec2 a = texture(waves_tex, (wp.xz - fv * ph * 2.8) / 7.0).rg * 2.0 - 1.0, b = texture(waves_tex, (wp.xz - fv * ph2 * 2.8) / 7.0 + 0.37).rg * 2.0 - 1.0;
		vec2 a2 = texture(waves_tex, (wp.xz - fv * ph * 2.8) / 2.3).ba * 2.0 - 1.0, b2 = texture(waves_tex, (wp.xz - fv * ph2 * 2.8) / 2.3 + 0.37).ba * 2.0 - 1.0;
		vec2 q = mix(a, b, wm) * 0.8 + mix(a2, b2, wm) * 0.55; n = vec3(q.x, 1.0, q.y);
	} else {
		vec2 q = (texture(waves_tex, wp.xz / 31.0 + w * wtime * 0.030).rg * 2.0 - 1.0) * 0.55 + (texture(waves_tex, wp.xz.yx / 13.0 - w.yx * wtime * 0.045).ba * 2.0 - 1.0) * 0.5 + (texture(waves_tex, wp.xz / 3.7 + w * wtime * 0.12).rg * 2.0 - 1.0) * 0.42 * sm(220.0, 20.0, dz) + (texture(waves_tex, wp.xz / 171.0 + w * wtime * 0.008).ba * 2.0 - 1.0) * 0.5;
		q *= mix(0.27, 0.62, amp) * mix(1.0, 0.09, pow(sm(15.0, 1100.0, dz), 0.6)); n = vec3(q.x, 1.0, q.y);
	}
	vec2 ru = (wp.xz - ripple_area.xy) / ripple_area.z + 0.5;
	float foam_r = 0.0;
	if (ru.x > 0.0 && ru.y > 0.0 && ru.x < 1.0 && ru.y < 1.0) { float e = 1.0 / 256.0; float c0 = texture(ripple_tex, ru).r; float cx = texture(ripple_tex, ru + vec2(e, 0.0)).r - texture(ripple_tex, ru - vec2(e, 0.0)).r; float cy = texture(ripple_tex, ru + vec2(0.0, e)).r - texture(ripple_tex, ru - vec2(0.0, e)).r; n.xz -= vec2(cx, cy) * 3.0; foam_r = sm(0.62, 0.9, c0); }
	n = normalize(n);
	// espessura da coluna d'agua
	float z = texture(depth_tex, SCREEN_UV).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 vp = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, z) * 2.0 - 1.0, 1.0);
	#else
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	#endif
	float thick = max(0.0, -(vp.z / vp.w) + VERTEX.z) ; thick *= length(VERTEX) / max(-VERTEX.z, 0.01);
	float bed = wp.y - (texture(height_tex, wuv(wp.xz)).r * HRANGE + HMIN);
	float col_d = min(thick, 60.0);
	float clar = mix(1.0, 0.22, vision);
	float ab = 1.0 - exp(-col_d * 0.42 * clar);
	vec3 nf = normalize(mix(vec3(0.0, 1.0, 0.0), n, 0.42)); float fr = 0.02 + 0.98 * pow(1.0 - clamp(dot(nf, V), 0.0, 1.0), 5.0);
	fr = min(fr, 0.85) * mix(1.0, 0.25, vision);
	// reflexo: ceu + raio curto no relevo
	vec3 R = reflect(-V, nf); R.y = abs(R.y);
	vec3 rc = mix(sky_hor, sky_zen, pow(clamp(R.y, 0.0, 1.0), 0.45)); float hit = 0.0;
	if (reflect_steps > 0.5 && dz < 2600.0) {
		float t = 14.0; vec3 Rm = normalize(vec3(R.x, max(R.y, 0.02), R.z));
		for (int i = 0; i < int(reflect_steps); i++) { vec3 p = wp + Rm * t; float h = textureLod(height_tex, wuv(p.xz), 0.0).r * HRANGE + HMIN; if (h + 9.0 > p.y) { hit = 1.0; break; } t *= 1.42; }
		if (hit > 0.5) { vec3 p = wp + Rm * t; float tr = terrain_sun(shadow_tex, p.xz); vec3 tc = mix(vec3(0.030, 0.052, 0.030), vec3(0.16, 0.16, 0.16), sm(260.0, 480.0, p.y)) * (0.35 * sky_zen + 0.10 + sun_col * tr * 0.55 * (1.0 - night)); rc = mix(tc, sky_hor, 1.0 - exp(-t / 5200.0)); }
	}
	v_sun = (dz < 6000.0 ? terrain_sun(shadow_tex, wp.xz) : 1.0) * cloud_shadow(noise_tex, wp);
	vec3 lightc = sun_col * max(sun_dir.y, 0.0) * v_sun * 0.9 + sky_zen * 0.55 + 0.02;
	vec3 body = mix(shallow, deep, sm(0.5, 9.0, col_d)) * lightc;
	body += shallow * sm(0.15, 0.75, crest) * 0.22 * lightc;
	// espuma
	float fn = texture(noise_tex, wp.xz / 5.0 + w * wtime * 0.02 - fv * 0.0).g, fn2 = texture(noise_tex, wp.xz / 2.1 - w * wtime * 0.03).b;
	float foam = 0.0;
	if (flow > 0.5) { float ph = fract(wtime * 0.35), ph2 = fract(ph + 0.5); float wm = abs(ph - 0.5) * 2.0; float k = mix(texture(noise_tex, (wp.xz - fv * ph * 2.8) / 6.0).g, texture(noise_tex, (wp.xz - fv * ph2 * 2.8) / 6.0 + 0.4).g, wm); float tb = COLOR.a * COLOR.a; foam = sm(0.62 - tb * 0.42, 0.88 - tb * 0.36, k) * (0.22 + 0.7 * tb); foam = max(foam, sm(0.5, 0.05, bed) * sm(0.42, 0.62, k) * 0.6); }
	else {
		float sw = sin(bed * 3.1 - wtime * 0.9 + fn * 5.0) * 0.5 + 0.5;
		foam = sm(1.7, 0.0, bed) * sm(0.35, 0.75, sw * 0.6 + fn * 0.6) * mix(0.35, 1.0, amp) + sm(0.28, 0.02, thick) * 0.5;
		foam += amp * sm(0.42, 0.72, crest + (fn - 0.5) * 0.5) * sm(0.42, 0.66, fn2) * 0.55;
	}
	foam = clamp(max(foam, foam_r) * sm(900.0, 200.0, dz), 0.0, 1.0);
	vec3 c = mix(body, rc, fr);
	c = mix(c, vec3(0.85, 0.89, 0.92) * (sun_col * max(sun_dir.y, 0.0) * v_sun + sky_hor * 0.5 + 0.02), foam * 0.85);
	float edge = sm(0.0, 0.16, thick);
	ALPHA = clamp(max(max(ab, fr), foam) * edge, 0.0, 1.0);
	// brilho do sol
	vec3 H = normalize(V + sun_dir); float sp = pow(max(dot(n, H), 0.0), mix(900.0, 260.0, sm(100.0, 2500.0, dz))) * 14.0 * (1.0 - vision * 0.8);
	EMISSION = c + sun_col * sp * v_sun * (1.0 - night) * (1.0 - foam);
	ALBEDO = vec3(0.0); ROUGHNESS = 1.0; SPECULAR = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
void light() { }
