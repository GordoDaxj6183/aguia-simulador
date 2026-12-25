shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "common.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D shadow_tex : filter_linear, repeat_disable;
varying float v_sun;
void vertex() { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = UV.y; VERTEX.z += sin(w.x * 1.7 + wtime * 5.0 + t * 9.0) * 0.18 * t; v_sun = cloud_shadow(noise_tex, w) * terrain_sun(shadow_tex, w.xz + vec2(0.0, 14.0)); }
void fragment() {
	float t = UV.y; float sp = wtime * 0.52; vec2 u = vec2(UV.x * 2.2, sqrt(t + 0.02) * 1.5 - sp); float a = texture(noise_tex, u * vec2(1.6, 0.42)).r, b = texture(noise_tex, u * vec2(4.6, 0.75) + 0.4).g, c = texture(noise_tex, vec2(UV.x * 6.0, t * 0.9 - sp * 1.9)).g;
	float d = a * 0.5 + b * 0.35 + c * 0.3; float e = smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x);
	float al = smoothstep(0.34 + 0.10 * t, 0.64, d + 0.22 * e) * e; vec3 lit = sun_col * max(sun_dir.y, 0.05) * v_sun * (1.0 - night * 0.9) + sky_hor * 0.55;
	ALBEDO = vec3(0.0); EMISSION = mix(vec3(0.30, 0.42, 0.45), vec3(0.93, 0.96, 0.98), smoothstep(0.38, 0.72, d)) * lit * 0.95; ALPHA = clamp(al * mix(0.95, 0.72, t), 0.0, 1.0); ROUGHNESS = 1.0; SPECULAR = 0.0;
}
