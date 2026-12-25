shader_type spatial;
render_mode cull_back;
#include "common.gdshaderinc"
uniform sampler2D shadow_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform int kind = 0; // 0 quadrupede 1 ave 2 peixe 3 baleia 4 gente
uniform float gait = 0.0; uniform float len = 1.0; uniform vec3 glow_col = vec3(1.0, 0.55, 0.12); uniform float shine = 0.0;
varying float v_sun; varying float glow; varying vec3 lp;
void rx(inout vec3 p, inout vec3 n, vec2 pv, float a) { float c = cos(a), s = sin(a); float y = p.y - pv.x, z = p.z - pv.y; p.y = pv.x + y * c - z * s; p.z = pv.y + y * s + z * c; n = vec3(n.x, n.y * c - n.z * s, n.y * s + n.z * c); }
void vertex() {
	int q = int(COLOR.a * 10.0 + 0.5); float ph = INSTANCE_CUSTOM.x, am = INSTANCE_CUSTOM.y, ax = INSTANCE_CUSTOM.z; glow = INSTANCE_CUSTOM.w; vec3 p = VERTEX, n = NORMAL; float w = UV2.x; vec2 pv = UV;
	if (kind == 0 || kind == 4) {
		if (q >= 1 && q <= 4) { float o = gait > 0.5 ? (q <= 2 ? 0.0 : 2.4) : ((q == 1 || q == 4) ? 0.0 : 3.1416); if (kind == 4 && q == 3) o = 3.1416; if (kind == 4 && q == 4) o = 0.0; rx(p, n, pv, sin(ph + o) * am * w); }
		if (q == 5) rx(p, n, pv, ax * w);
		if (kind == 0 && gait > 0.5) p.y += max(0.0, sin(ph + 0.6)) * am * 0.09 * len;
		if (kind == 0 && gait > 0.5) rx(p, n, vec2(0.0, 0.0), cos(ph + 0.6) * am * 0.22);
		if (q == 9) rx(p, n, vec2(1.38, 0.0), sin(wtime * 0.7 + ph) * 0.03);
		p *= 1.0 + 0.006 * sin(wtime * 2.4 + ph);
	} else if (kind == 1) {
		if (q == 6 || q == 7) { float a = sin(ph - w * 1.1) * am * (0.55 + 0.75 * w) + 0.08 + ax * 0.25; float x = abs(p.x); float s = sign(p.x); p.x = s * (x * cos(a)); p.y += x * sin(a) - 0.0; n = normalize(vec3(-s * sin(a) * n.y, n.y * cos(a), n.z)); p.z += x * 0.10 * max(0.0, -cos(ph)) * am; }
		else if (q == 0 || q == 5 || q == 8) p.y -= sin(ph) * am * 0.03 * len;
	} else if (kind == 2) { float t = p.z / len + 0.5; p.x += len * (0.012 + 0.13 * t * t) * am * sin(ph - t * 4.2); n.x += 0.0; }
	else { float t = p.z / 6.5 + 0.5; p.y += (0.03 + 0.55 * t * t) * am * sin(ph - t * 2.6); }
	VERTEX = p; NORMAL = normalize(n); lp = p; vec3 o = MODEL_MATRIX[3].xyz; v_sun = terrain_sun(shadow_tex, o.xz) * cloud_shadow(noise_tex, o);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)); float n = texture(noise_tex, (lp.xz + lp.yy * 0.7) / len * 2.6).g; c *= 0.80 + 0.40 * n;
	ALBEDO = c; ROUGHNESS = mix(0.85, 0.24, shine); SPECULAR = mix(0.15, 0.6, shine);
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6); EMISSION = glow_col * vision * glow * (0.10 + 1.1 * r) * (0.75 + 0.25 * sin(wtime * 4.0));
}
void light() { float nl = clamp((dot(NORMAL, LIGHT) + 0.12) / 1.12, 0.0, 1.0); float a = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0); DIFFUSE_LIGHT += nl * a * LIGHT_COLOR / PI; SPECULAR_LIGHT += pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(8.0, 60.0, shine)) * nl * a * LIGHT_COLOR * shine * 0.4; }
