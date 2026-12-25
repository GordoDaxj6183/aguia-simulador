shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform sampler2D tuft_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D control_tex : filter_linear, repeat_disable;
uniform sampler2D normal_tex : filter_linear, repeat_disable;
uniform sampler2D shadow_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform int count = 200; uniform float cell = 0.48; uniform vec3 center = vec3(0.0); uniform float downwash = 0.0;
varying vec3 tint; varying float v_sun; varying float hgt; varying flat float kind;
void vertex() {
	ivec2 id = ivec2(INSTANCE_ID % count, INSTANCE_ID / count); vec2 base = floor(center.xz / cell) + vec2(id) - float(count) * 0.5; vec2 wid = mod(base, 8192.0);
	vec2 h = hash22(wid * 0.731 + 3.1), h2 = hash22(wid * 1.37 + 9.7); vec2 p = (base + h) * cell; vec2 uv = wuv(p);
	float R = float(count) * cell * 0.5; float d = distance(p, center.xz) / R; float y = textureLod(height_tex, uv, 0.0).r * HRANGE + HMIN; vec4 c = textureLod(control_tex, uv, 0.0); vec2 nn = textureLod(normal_tex, uv, 0.0).rg * 2.0 - 1.0; float ny = 1.0 - dot(nn, nn);
	vec4 n1 = textureLod(noise_tex, p / 37.0, 0.0), n2 = textureLod(noise_tex, p / 310.0, 0.0), n3 = textureLod(noise_tex, p / 7.3, 0.0);
	float dens = (1.0 - sm(0.35, 0.7, c.a)) * (1.0 - sm(0.45, 0.8, c.g)) * sm(0.62, 0.80, ny) * sm(2.6, 4.2, y) * sm(440.0, 330.0, y + n2.r * 60.0);
	float fo = sm(0.25, 0.7, c.r); dens *= mix(1.0, 0.16 + 0.5 * sm(0.5, 0.7, n1.r), fo);
	float keep = step(h2.x, dens) * sm(1.0, 0.72, d);
	if (keep <= 0.01) VERTEX = vec3(0.0, -1e6, 0.0);
	else {
		kind = fo > 0.5 ? 3.0 : (n3.b * n1.g > 0.36 && h2.y < 0.30 ? 2.0 : (h2.y > 0.80 ? 1.0 : 0.0));
		float a = h.x * 43.0; mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); float s = mix(0.62, 1.25, h2.y) * (0.72 + 0.55 * n1.r) * (kind == 3.0 ? 1.15 : 0.80) * keep;
		vec3 v = VERTEX * vec3(1.15, 0.62, 1.15) * s; v.xz = r * v.xz; float t = UV.y < 0.5 ? 1.0 : 0.0;
		float g = sin(wtime * 1.4 + p.x * 0.21 + p.y * 0.17) * 0.5 + 0.5; v.xz += wind.xz * t * s * (0.03 + 0.016 * wind.w * g + 0.03 * sin(wtime * 5.0 + a));
		vec2 e = p - eagle_pos.xz; float ed = length(vec3(e.x, y - eagle_pos.y, e.y)); v.xz += normalize(e + 0.001) * t * s * downwash * sm(5.0, 0.6, ed) * (0.42 + 0.14 * sin(wtime * 24.0 + a)); v.y *= 1.0 - 0.35 * downwash * sm(4.0, 0.5, ed);
		VERTEX = vec3(p.x, y - 0.03, p.y) + v; hgt = t; UV.x = (UV.x + kind) * 0.25;
		vec3 dry = vec3(1.42, 1.16, 0.80), lush = vec3(0.80, 1.04, 0.74); tint = mix(lush, dry, sm(0.34, 0.70, n2.r * 0.65 + n1.r * 0.35)) * (0.86 + 0.34 * n1.g) * (0.86 + 0.28 * h.y);
		v_sun = terrain_sun(shadow_tex, p) * cloud_shadow(noise_tex, vec3(p.x, y, p.y)); vec3 gn = normalize(vec3(nn.x, sqrt(max(0.02, ny)), nn.y)); NORMAL = normalize(gn + vec3(v.x, 0.0, v.z) * 0.35);
	}
}
void fragment() {
	vec4 t = texture(tuft_tex, UV); ALPHA = t.a * 1.25; ALPHA_SCISSOR_THRESHOLD = 0.38; vec3 gc = mix(t.rgb, vec3(dot(t.rgb, vec3(0.35, 0.5, 0.15))), 0.20); ALBEDO = gc * tint * (kind == 3.0 ? 0.80 : 1.22); ROUGHNESS = 0.9; SPECULAR = 0.1; NORMAL = FRONT_FACING ? NORMAL : NORMAL; AO = mix(0.60, 1.0, sm(0.0, 0.8, 1.0 - UV.y)); AO_LIGHT_AFFECT = 0.55;
	EMISSION = vision * vec3(0.05, 0.02, 0.10) * (1.0 - UV.y) * 0.5;
}
void light() { float nl = clamp((dot(NORMAL, LIGHT) + 0.2) / 1.2, 0.0, 1.0); DIFFUSE_LIGHT += (nl + pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 4.0) * vec3(0.7, 0.8, 0.3)) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0) * LIGHT_COLOR / PI; }
