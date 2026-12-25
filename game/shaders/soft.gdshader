shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "common.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float lit = 1.0; uniform float hard = 0.0; uniform float fade = 1.0; uniform vec3 emit = vec3(0.0);
varying float rnd; varying float dz;
void vertex() {
	mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]); float an = INSTANCE_CUSTOM.x; mw = mw * mat4(vec4(cos(an), -sin(an), 0, 0), vec4(sin(an), cos(an), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1)) * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, length(MODEL_MATRIX[2].xyz), 0), vec4(0, 0, 0, 1)); MODELVIEW_MATRIX = VIEW_MATRIX * mw; rnd = fract(MODEL_MATRIX[3].x * 0.137 + an);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float r = dot(q, q); float n = texture(noise_tex, UV * 0.35 + rnd).r; float a = hard > 0.5 ? smoothstep(1.0, 0.5, r) : smoothstep(1.0, 0.0, r + (n - 0.5) * 0.9 * smoothstep(0.0, 1.0, r + 0.3)); if (r > 1.0) discard;
	float z = texture(depth_tex, SCREEN_UV).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 vp = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, z) * 2.0 - 1.0, 1.0);
	#else
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	#endif
	float sd = clamp((-(vp.z / vp.w) + VERTEX.z) / max(fade, 0.01), 0.0, 1.0); float nr = clamp((-VERTEX.z - 0.3) / 1.2, 0.0, 1.0);
	vec3 L = (sun_col * (0.25 + 0.8 * max(sun_dir.y, 0.0)) * (1.0 - night * 0.93) + sky_hor * 0.45); ALBEDO = COLOR.rgb * mix(vec3(1.0), L, lit) + emit; ALPHA = COLOR.a * a * sd * nr;
}
