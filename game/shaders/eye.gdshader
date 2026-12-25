shader_type spatial;
render_mode cull_back;
#include "common.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float first_person = 0.0;
uniform float blink = 0.0;
uniform float pupil = 0.40;
void vertex() { if (first_person > 0.5 && !IN_SHADOW_PASS) VERTEX = vec3(0.0, 0.0, 1e6); }
void fragment() {
	float r = length(UV), a = atan(UV.y, UV.x);
	float st = texture(noise_tex, vec2(a * 0.95, r * 0.22)).g;
	vec3 iris = mix(vec3(0.86, 0.60, 0.12), vec3(0.93, 0.76, 0.30), sm(0.35, 0.75, r)) * (0.62 + 0.62 * st);
	iris *= sm(0.86, 0.60, r) * 0.88 + 0.12; iris *= 0.55 + 0.45 * sm(0.75, -0.35, UV.y);
	vec3 c = mix(vec3(0.004), iris, sm(pupil, pupil + 0.05, r));
	c = mix(c, vec3(0.02, 0.016, 0.012), sm(0.74, 0.88, r));
	float m = sm(blink * 2.4 - 1.2 + 0.08, blink * 2.4 - 1.2 - 0.08, UV.x) * step(0.01, blink);
	c = mix(c, vec3(0.46, 0.50, 0.52) * (0.8 + 0.3 * st), m * 0.88);
	ALBEDO = c; ROUGHNESS = mix(0.06, 0.4, m); SPECULAR = 0.65; CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.03; EMISSION = c * 0.04;
}
