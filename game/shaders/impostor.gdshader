shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
#include "lod.gdshaderinc"
uniform sampler2D imp_a : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D imp_n : filter_linear_mipmap, repeat_disable;
uniform sampler2D shadow_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sizes = vec3(23.4, 28.7, 11.8);
uniform vec3 cent = vec3(11.0, 13.5, 5.4);
varying flat vec4 fr; varying vec3 tint; varying float v_sun; varying vec3 vr; varying vec3 vu; varying vec3 vf; varying float snowy; varying float hv;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; v_fade = lod_fade(o, IN_SHADOW_PASS); int sp = int(INSTANCE_CUSTOM.y + 0.5);
	if (v_fade <= 0.0 || sp > 2) VERTEX = vec3(0.0, -1e6, 0.0);
	else {
		float s = INSTANCE_CUSTOM.w; float S = sizes[sp] * s; vec3 c = o + vec3(0.0, cent[sp] * s, 0.0);
		vec3 f = normalize(cam_pos - c); vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), f + vec3(0.0001, 0.0, 0.0))); vec3 u = cross(f, r);
		float fl = INSTANCE_CUSTOM.z > 0.5 ? -1.0 : 1.0; float el = clamp(asin(clamp(f.y, 0.0, 1.0)) / 1.5708 * 7.0, 0.0, 6.999);
		fr = vec4(floor(el), fract(el), float(sp), fl); vec3 wp = c + (r * VERTEX.x + u * VERTEX.y) * S;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; vr = r * fl; vu = u; vf = f; UV = vec2(UV.x, UV.y); hv = VERTEX.y;
		float t = INSTANCE_CUSTOM.x; tint = sp == 2 ? mix(vec3(0.80, 0.98, 0.62), vec3(1.55, 1.18, 0.55), t * t) : mix(vec3(0.66, 0.82, 0.80), vec3(1.10, 1.06, 0.78), t);
		snowy = sm(430.0, 560.0, o.y + t * 60.0); v_sun = terrain_sun(shadow_tex, o.xz + sun_dir.xz * 12.0) * cloud_shadow(noise_tex, o);
	}
}
void fragment() {
	if (v_fade < 0.999 && 1.0 - ign(FRAGCOORD.xy) > v_fade) discard;
	vec2 q = clamp(UV, 0.004, 0.996); if (fr.w < 0.0) q.x = 1.0 - q.x;
	vec2 a = (vec2(fr.x, fr.z) + q) / vec2(8.0, 3.0), b = (vec2(fr.x + 1.0, fr.z) + q) / vec2(8.0, 3.0);
	vec2 dx = dFdx(UV) / vec2(8.0, 3.0), dy = dFdy(UV) / vec2(8.0, 3.0);
	vec4 ca = mix(textureGrad(imp_a, a, dx, dy), textureGrad(imp_a, b, dx, dy), fr.y); if (ca.a < 0.36) discard;
	vec3 n = mix(textureGrad(imp_n, a, dx, dy), textureGrad(imp_n, b, dx, dy), fr.y).rgb * 2.0 - 1.0;
	vec3 wn = normalize(vr * n.x + vu * n.y + vf * n.z);
	vec3 c = ca.rgb * tint; c = mix(c, vec3(0.80, 0.86, 0.94), snowy * sm(0.15, 0.7, wn.y) * 0.8);
	ALBEDO = c; ROUGHNESS = 1.0; SPECULAR = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz); AO = 0.35 + 0.65 * sm(1.05, 0.35, UV.y); AO_LIGHT_AFFECT = 0.45;
}
void light() {
	float nl = dot(NORMAL, LIGHT); float w = clamp((nl + 0.35) / 1.35, 0.0, 1.0);
	DIFFUSE_LIGHT += (w * w * 1.0 + pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 4.0) * 0.35) * v_sun * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : 0.0);
}
