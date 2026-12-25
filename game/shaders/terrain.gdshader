shader_type spatial;
render_mode cull_back;
#include "common.gdshaderinc"
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D normal_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D control_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D shadow_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float range0 = 170.0;
uniform float snow_line = 470.0;
varying vec3 wp;
varying float v_sun;
varying float v_wet;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 g = VERTEX.xz;
	vec2 p = o.xz + g * s;
	float h = textureLod(height_tex, wuv(p), 0.0).r * HRANGE + HMIN;
	float d = distance(vec3(p.x, h, p.y), cam_pos) / lod_zoom;
	float r = range0 * s * 0.5;
	float m = clamp((d / r - 0.72) / 0.24, 0.0, 1.0);
	g -= fract(g * 0.5) * 2.0 * m;
	p = o.xz + g * s;
	h = textureLod(height_tex, wuv(p), 0.0).r * HRANGE + HMIN;
	wp = vec3(p.x, h, p.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
vec3 un(vec4 t) { vec2 n = t.xy * 2.0 - 1.0; return vec3(n, sqrt(max(0.05, 1.0 - dot(n, n)))); }
void fragment() {
	vec2 uv = wuv(wp.xz);
	vec2 nn = texture(normal_tex, uv).rg * 2.0 - 1.0;
	vec3 N = normalize(vec3(nn.x, sqrt(max(0.02, 1.0 - dot(nn, nn))), nn.y));
	vec4 c = texture(control_tex, uv);
	float dist = length(wp - cam_pos) / lod_zoom;
	vec4 ns = texture(noise_tex, wp.xz / 310.0);
	vec4 ns2 = texture(noise_tex, wp.xz / 37.0);
	vec4 ns3 = texture(noise_tex, wp.xz / 7.3);
	float far = sm(60.0, 520.0, dist);
	float slope = 1.0 - N.y;
	// ---- pesos ----
	float w_rock = sm(0.20, 0.36, slope + (ns2.r - 0.5) * 0.14 + (ns3.g - 0.5) * 0.05);
	float w_for = clamp(c.r * 1.35 + (ns2.g - 0.5) * 0.5, 0.0, 1.0) * (1.0 - w_rock);
	float shore = sm(3.4, 1.7, wp.y + (ns2.r - 0.5) * 2.4);
	float w_gra = clamp(max(sm(0.45, 0.85, c.g + (ns2.g - 0.5) * 0.35), max(shore, c.a * 0.9)), 0.0, 1.0);
	float alp = sm(330.0, 520.0, wp.y + (ns.r - 0.5) * 190.0);
	w_gra = max(w_gra, alp * sm(0.42, 0.66, ns2.r) * 0.85);
	float snow = sm(snow_line - 40.0, snow_line + 150.0, wp.y + (ns.g - 0.5) * 170.0 + (ns2.r - 0.5) * 60.0 + N.z * -90.0) * sm(0.62, 0.36, slope + (ns3.r - 0.5) * 0.12);
	// ---- amostras ----
	vec2 u1 = wp.xz / 3.1;
	vec2 u2 = vec2(wp.x * 0.8 - wp.z * 0.6, wp.x * 0.6 + wp.z * 0.8) / 19.0;
	vec4 g1 = texture(grass_a, u1), f1 = texture(forest_a, u1 * 0.9), v1 = texture(gravel_a, u1 * 1.15);
	vec3 g2 = texture(grass_a, u2).rgb, f2 = texture(forest_a, u2).rgb;
	float mixf = sm(6.0, 70.0, dist) * 0.6;
	vec3 gcol = mix(g1.rgb, g2, mixf), fcol = mix(f1.rgb, f2, mixf); fcol = mix(fcol, vec3(dot(fcol, vec3(0.35, 0.5, 0.15))), 0.30);
	vec3 bl = pow(abs(N), vec3(5.0)); bl /= bl.x + bl.y + bl.z;
	vec3 rp = wp / 9.0;
	vec4 r1 = texture(rock_a, rp.zy) * bl.x + texture(rock_a, rp.xz) * bl.y + texture(rock_a, rp.xy) * bl.z;
	vec3 rp2 = wp / 47.0;
	vec3 r2 = texture(rock_a, rp2.zy).rgb * bl.x + texture(rock_a, rp2.xz).rgb * bl.y + texture(rock_a, rp2.xy).rgb * bl.z;
	// variacao de campo: capim seco, verde vivo, flores
	vec3 dry = vec3(1.42, 1.16, 0.80), lush = vec3(0.80, 1.04, 0.74);
	gcol = mix(gcol, vec3(dot(gcol, vec3(0.35, 0.5, 0.15))), 0.22) * mix(lush, dry, sm(0.34, 0.70, ns.r * 0.65 + ns2.r * 0.35 + alp * 0.25));
	gcol *= 0.86 + 0.34 * ns2.g;
	fcol = mix(fcol, fcol * vec3(0.72, 0.98, 0.62) + vec3(0.0, 0.012, 0.0), sm(0.35, 0.65, ns.g));
	vec3 rcol = mix(r1.rgb, r2, 0.45) * mix(vec3(0.94, 0.95, 1.0), vec3(1.06, 1.0, 0.92), ns.r) * (0.80 + 0.45 * ns2.r);
	// musgo na rocha virada pra cima
	rcol = mix(rcol, gcol * 0.8, sm(0.36, 0.22, slope + (ns3.r - 0.5) * 0.2) * (1.0 - alp) * 0.75);
	vec3 vcol = v1.rgb * mix(vec3(1.0), vec3(1.22, 1.10, 0.88), max(shore, c.a));
	vcol = mix(vcol, vec3(0.62, 0.55, 0.43) * (0.85 + 0.3 * ns3.r), shore * sm(0.40, 0.62, ns.r) * 0.85);
	// mistura por altura
	float hr = r1.a * 0.7 + w_rock * 1.5, hg = g1.a * 0.5 + (1.0 - w_rock) * (1.0 - w_for) * (1.0 - w_gra) * 1.5, hf = f1.a * 0.5 + w_for * (1.0 - w_gra) * 1.5, hv = v1.a * 0.5 + w_gra * (1.0 - w_rock) * 1.5;
	float mx = max(max(hr, hg), max(hf, hv)) - 0.32;
	vec4 w = max(vec4(hr, hg, hf, hv) - mx, 0.0); w /= w.x + w.y + w.z + w.w;
	vec3 col = rcol * w.x + gcol * w.y + fcol * w.z + vcol * w.w;
	// de longe a floresta fecha a copa
	col = mix(col, vec3(0.040, 0.066, 0.034) * (0.75 + 0.6 * ns3.g), c.r * sm(700.0, 1600.0, dist) * 0.75 * (1.0 - w_rock));
	vec3 na = un(texture(rock_n, rp.zy)) * bl.x + un(texture(rock_n, rp.xz)) * bl.y + un(texture(rock_n, rp.xy)) * bl.z;
	vec3 td = na * w.x + un(texture(grass_n, u1)) * w.y + un(texture(forest_n, u1 * 0.9)) * w.z + un(texture(gravel_n, u1 * 1.15)) * w.w;
	float ao = mix(1.0, texture(rock_n, rp.xz).a, 0.6 * w.x);
	float rough = 0.94;
	// neve
	vec3 sn = vec3(0.86, 0.90, 0.96) * (0.90 + 0.12 * ns2.r);
	float snw = clamp(snow * 1.4 - (r1.a * 0.5) * (1.0 - snow), 0.0, 1.0);
	col = mix(col, sn, snw); td = mix(td, vec3(0.0, 0.0, 1.0), snw * 0.8); rough = mix(rough, 0.55, snw);
	// margem molhada
	float wet = sm(1.1, 0.25, abs(wp.y) + ns3.r * 0.5) * step(-3.0, wp.y);
	wet = max(wet, c.g * c.g * 0.35 * w.w);
	wet = max(wet, wetness * 0.7);
	col *= 1.0 - 0.45 * wet; rough = mix(rough, 0.32, wet);
	v_wet = wet;
	float dk = 1.0 - far;
	vec3 T = normalize(vec3(N.y, -N.x, 0.0)), B = cross(T, N);
	vec3 WN = normalize(N + (T * td.x - B * td.y) * 1.15 * dk);
	NORMAL = normalize((VIEW_MATRIX * vec4(WN, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	AO = mix(0.35, 1.0, c.b) * ao;
	AO_LIGHT_AFFECT = 0.45;
	v_sun = terrain_sun(shadow_tex, wp.xz) * cloud_shadow(noise_tex, wp);
	// visao de aguia: rastro UV das tocas e trilhas
	float uvt = sm(0.045, 0.0, abs(ns2.r - 0.52)) * sm(0.45, 0.65, ns.a) * sm(0.35, 0.8, ns3.g);
	EMISSION = vision * vec3(0.045, 0.030, 0.13) * uvt * w.y * sm(420.0, 60.0, dist) * (1.0 - night * 0.6);
}
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float a = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0);
	DIFFUSE_LIGHT += nl * a * LIGHT_COLOR / PI;
	vec3 hv = normalize(LIGHT + VIEW);
	float p = mix(120.0, 8.0, ROUGHNESS);
	SPECULAR_LIGHT += pow(clamp(dot(NORMAL, hv), 0.0, 1.0), p) * nl * a * LIGHT_COLOR * (0.02 + 0.35 * v_wet) / PI * (1.2 - ROUGHNESS);
}
