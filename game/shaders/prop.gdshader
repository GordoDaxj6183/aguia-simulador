shader_type spatial;
render_mode cull_disabled;
#include "common.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D shadow_tex : filter_linear, repeat_disable;
varying vec3 lp; varying float v_sun; varying float hash;
void vertex() { lp = VERTEX; vec3 o = MODEL_MATRIX[3].xyz; v_sun = terrain_sun(shadow_tex, o.xz) * cloud_shadow(noise_tex, o); hash = hash21(floor(o.xz)); }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)); int m = int(COLOR.a * 5.0 + 0.5); float r = 0.85; float n = texture(noise_tex, UV * 0.23).r, f = texture(noise_tex, UV * vec2(0.12, 2.1)).g, f2 = texture(noise_tex, UV * vec2(2.1, 0.12)).g; vec3 e = vec3(0.0);
	if (m == 0) { float g = abs(dFdx(UV.x)) + abs(dFdy(UV.x)); float pl = abs(fract(UV.y / 0.19) - 0.5); c *= (0.62 + 0.62 * mix(f, f2, 0.4)) * mix(1.0, 0.55, smoothstep(0.42, 0.5, pl) * 0.7) * (0.85 + 0.3 * n); }
	else if (m == 1) { vec2 u = UV / vec2(0.32, 0.26); u.x += 0.5 * mod(floor(u.y), 2.0); vec2 k = abs(fract(u) - 0.5); c *= (0.70 + 0.55 * hash21(floor(u) + 3.0)) * mix(1.0, 0.5, smoothstep(0.40, 0.5, max(k.x, k.y))); c = mix(c, vec3(0.10, 0.13, 0.05), sm(0.55, 0.75, n) * 0.6); }
	else if (m == 2) { c *= 0.84 + 0.24 * n; c = mix(c, c * 0.62, sm(0.60, 0.80, f2) * 0.6); }
	else if (m == 3) { c = vec3(0.035, 0.05, 0.06); r = 0.06; SPECULAR = 0.8; e = vec3(1.0, 0.62, 0.25) * sm(0.35, 0.9, night) * step(0.32, fract(hash * 7.0 + floor(lp.x * 0.7) * 0.37 + floor(lp.z * 0.7) * 0.61)) * 2.2; }
	else if (m == 4) { c *= 0.80 + 0.35 * n; r = 0.42; METALLIC = 0.35; }
	else { vec2 u = UV / 0.42; u.x += 0.5 * mod(floor(u.y), 2.0); vec2 k = abs(fract(u + (n - 0.5) * 0.35) - 0.5); c *= (0.62 + 0.6 * hash21(floor(u))) * mix(1.0, 0.45, smoothstep(0.38, 0.5, max(k.x, k.y))) * (0.75 + 0.5 * n); }
	ALBEDO = c; ROUGHNESS = mix(r, 0.3, wetness * 0.6); EMISSION = e; if (!FRONT_FACING) NORMAL = NORMAL;
}
void light() { float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0); float a = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0); DIFFUSE_LIGHT += nl * a * LIGHT_COLOR / PI; SPECULAR_LIGHT += pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(400.0, 12.0, ROUGHNESS)) * nl * a * LIGHT_COLOR * (1.1 - ROUGHNESS) * 0.5; }
