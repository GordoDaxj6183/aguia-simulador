shader_type spatial;
#include "common.gdshaderinc"
#include "lod.gdshaderinc"
uniform sampler2D bark_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shadow_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying float v_sun; varying float hy;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; v_fade = lod_fade(o, IN_SHADOW_PASS); hy = VERTEX.y;
	if (v_fade <= 0.0) VERTEX = vec3(0.0, -1e6, 0.0);
	else { vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float hh = (wp.y - o.y) * 0.05; wp += sway(wp, hh * hh * 0.9, INSTANCE_CUSTOM.x); VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; v_sun = terrain_sun(shadow_tex, o.xz) * cloud_shadow(noise_tex, o); }
}
void fragment() {
	if (v_fade < 0.999 && ign(FRAGCOORD.xy) > v_fade) discard;
	vec3 c = texture(bark_a, UV).rgb * COLOR.rgb; float moss = sm(3.5, 0.0, hy) * texture(noise_tex, UV * 0.5).r; c = mix(c, vec3(0.10, 0.14, 0.05), moss * 0.7);
	ALBEDO = c; ROUGHNESS = 0.95; SPECULAR = 0.1; AO = texture(bark_n, UV).a * sm(-1.0, 3.0, hy) ; 
}
void light() { DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0) * LIGHT_COLOR / PI; }
