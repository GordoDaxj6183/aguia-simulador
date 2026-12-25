shader_type spatial;
render_mode cull_disabled;
#include "common.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float first_person = 0.0;
varying vec4 cus;
varying vec3 lp;
void vertex() { cus = CUSTOM0; lp = VERTEX; if (first_person > 0.5 && cus.x > 0.5 && cus.x < 1.5 && !IN_SHADOW_PASS) VERTEX = vec3(0.0, 0.0, 1e6); }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)); float g = COLOR.a;
	float n = texture(noise_tex, UV * vec2(1.0, 0.13) + 0.3).g, n2 = texture(noise_tex, UV * vec2(3.0, 0.6)).r;
	float scale = 0.0;
	if (g > 0.3 && g < 0.5) { vec2 u = vec2(UV.x * 9.0, UV.y); float r = floor(u.y); u.x += mod(r, 2.0) * 0.5; vec2 f = abs(fract(u) - 0.5); scale = smoothstep(0.34, 0.5, max(f.x, f.y)); c *= mix(1.08, 0.62, scale) * (0.86 + 0.28 * n); }
	else if (g > 0.6 && g < 0.8) c *= 0.88 + 0.24 * n2;
	ALBEDO = c; ROUGHNESS = mix(0.92, 0.22, g) + scale * 0.2; SPECULAR = mix(0.15, 0.55, g);
	BACKLIGHT = c * 0.10 * step(0.3, g);
}
