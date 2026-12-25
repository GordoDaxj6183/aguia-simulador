shader_type spatial;
render_mode cull_disabled;
#include "common.gdshaderinc"
#include "lod.gdshaderinc"
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D shadow_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float lod1 = 0.0;
varying vec3 tint; varying float v_sun; varying vec3 wp; varying float snowy;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; v_fade = lod_fade(o, IN_SHADOW_PASS);
	if (v_fade <= 0.0) VERTEX = vec3(0.0, -1e6, 0.0);
	else {
		wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float hh = (wp.y - o.y) * 0.05; wp += sway(wp, COLOR.a * 1.1 + hh * hh * 0.9, INSTANCE_CUSTOM.x);
		// a aguia passando agita as copas
		float e = 1.0 - sm(1.0, 7.0, distance(wp, eagle_pos)); wp += normalize(wp - eagle_pos + 0.01) * e * COLOR.a * 0.35 * sin(wtime * 16.0 + wp.x * 3.0);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
		float t = INSTANCE_CUSTOM.x; bool br = INSTANCE_CUSTOM.y > 1.5;
		tint = COLOR.rgb * (br ? mix(vec3(0.80, 0.98, 0.62), vec3(1.55, 1.18, 0.55), t * t) : mix(vec3(0.66, 0.82, 0.80), vec3(1.10, 1.06, 0.78), t));
		snowy = sm(430.0, 560.0, o.y + t * 60.0);
		v_sun = terrain_sun(shadow_tex, o.xz + sun_dir.xz * 12.0) * cloud_shadow(noise_tex, o);
	}
}
void fragment() {
	vec4 t = texture(leaf_tex, UV);
	if (v_fade < 0.999 && ign(FRAGCOORD.xy) > v_fade) discard;
	// preserva cobertura nos mips distantes
	vec2 dd = fwidth(UV * 512.0); float ml = max(0.0, log2(max(dd.x, dd.y)));
	ALPHA = t.a * (1.0 + ml * 0.28); ALPHA_SCISSOR_THRESHOLD = 0.45;
	vec3 c = t.rgb * tint * 1.28; vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	c = mix(c, vec3(0.80, 0.86, 0.94), snowy * sm(0.15, 0.7, wn.y) * 0.85);
	ALBEDO = c; ROUGHNESS = 0.9; SPECULAR = 0.12; NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	AO = 0.62 + 0.38 * sm(0.0, 0.6, 1.0 - UV.y); AO_LIGHT_AFFECT = 0.35;
}
void light() {
	float nl = dot(NORMAL, LIGHT); float a = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0);
	float w = clamp((nl + 0.35) / 1.35, 0.0, 1.0); float tr = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 4.0) * 0.8 + 0.12 * clamp(-nl, 0.0, 1.0);
	DIFFUSE_LIGHT += (w * w * 1.15 + tr * vec3(0.9, 1.0, 0.45)) * a * LIGHT_COLOR / PI;
}
