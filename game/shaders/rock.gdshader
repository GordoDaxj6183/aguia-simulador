shader_type spatial;
#include "common.gdshaderinc"
#include "lod.gdshaderinc"
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shadow_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp; varying vec3 wn; varying float v_sun;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; v_fade = lod_fade(o, IN_SHADOW_PASS); if (v_fade <= 0.0) VERTEX = vec3(0.0, -1e6, 0.0); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); v_sun = terrain_sun(shadow_tex, o.xz) * cloud_shadow(noise_tex, o); }
void fragment() {
	if (v_fade < 0.999 && ign(FRAGCOORD.xy) > v_fade) discard;
	vec3 bl = pow(abs(normalize(wn)), vec3(4.0)); bl /= bl.x + bl.y + bl.z; vec3 p = wp / 2.7;
	vec4 r = texture(rock_a, p.zy) * bl.x + texture(rock_a, p.xz) * bl.y + texture(rock_a, p.xy) * bl.z; float n = texture(noise_tex, wp.xz / 1.7).r;
	vec3 c = r.rgb * (0.75 + 0.4 * n); c = mix(c, vec3(0.13, 0.17, 0.06) * (0.6 + n), sm(0.55, 0.95, wn.y + (n - 0.5) * 0.7) * sm(3.0, 9.0, wp.y) * sm(430.0, 300.0, wp.y) * 0.85);
	c = mix(c, vec3(0.85, 0.90, 0.96), sm(0.35, 0.75, wn.y + (n - 0.5) * 0.3) * sm(470.0, 560.0, wp.y)); float wet = sm(0.9, 0.1, wp.y) * step(-3.0, wp.y); c *= 1.0 - 0.5 * wet;
	ALBEDO = c; ROUGHNESS = mix(0.92, 0.3, max(wet, wetness * 0.6)); SPECULAR = 0.3;
}
void light() { float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0); DIFFUSE_LIGHT += nl * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0) * LIGHT_COLOR / PI; }
