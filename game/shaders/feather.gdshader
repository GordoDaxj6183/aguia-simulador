shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#include "common.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float first_person = 0.0;
uniform float bend = 0.05;
uniform float flutter = 0.0;
uniform float ruffle = 0.0;
uniform float wet = 0.0;
varying vec4 cus;
varying float rnd;
varying vec3 base_col;
varying float edge;
varying float vlen;
void vertex() {
	cus = CUSTOM0; rnd = UV2.y; vlen = UV2.x;
	base_col = pow(COLOR.rgb, vec3(2.2)); edge = COLOR.a;
	if (first_person > 0.5 && cus.x > 0.5 && cus.x < 1.5 && !IN_SHADOW_PASS) { VERTEX = vec3(0.0, 0.0, 1e6); }
	else {
		float t = wtime * 21.0 + rnd * 40.0;
		// flexao das rêmiges sob carga + vibracao no vento
		if (cus.x > 1.5) VERTEX += NORMAL * (cus.x < 2.5 ? cus.y * (bend + flutter * 0.010 * sin(t + UV2.x * 5.0)) : cus.y * (bend * 0.35 + flutter * 0.006 * sin(t)));
		VERTEX += NORMAL * vlen * cus.z * (ruffle * (0.012 + 0.010 * rnd) + flutter * 0.0016 * sin(t * 1.3 + rnd * 9.0));
	}
}
void fragment() {
	vec4 t = texture(atlas, UV);
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42;
	vec3 c = base_col * (0.62 + 0.76 * t.r);
	vec3 buff = base_col * 1.35 + vec3(0.075, 0.052, 0.030);
	c = mix(c, buff, clamp(t.b * edge * 0.75, 0.0, 1.0));
	c = mix(c, c * 1.5 + 0.015, t.g * 0.55);
	c *= 0.55 + 0.45 * sm(0.0, 0.30, vlen) ;
	if (!FRONT_FACING && cus.x > 1.5 && cus.x < 2.5) c = c * 1.12 + 0.010;
	c *= 1.0 - 0.45 * wet;
	ALBEDO = c; ROUGHNESS = mix(0.62, 0.35, wet); SPECULAR = 0.28;
	AO = 0.45 + 0.55 * sm(0.0, 0.45, vlen); AO_LIGHT_AFFECT = 0.3;
	BACKLIGHT = c * (cus.x > 1.5 ? 0.55 : 0.12);
	RIM = 0.10; RIM_TINT = 0.6;
}
