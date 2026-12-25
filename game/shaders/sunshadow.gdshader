shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform vec3 sd = vec3(0.4, 0.5, 0.4);
void fragment() {
	vec2 uv = UV; float h = textureLod(height_tex, uv, 0.0).r * 1300.0 - 100.0 + 1.5;
	h = max(h, 0.0);
	vec2 dir = normalize(sd.xz + 1e-5); float tn = max(sd.y, 0.005) / max(length(sd.xz), 1e-4);
	float t = 10.0; float s = 1.0;
	for (int i = 0; i < 72; i++) {
		vec2 q = uv + dir * t / 8192.0;
		if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) break;
		float y = h + t * tn; if (y > 990.0) break;
		float g = textureLod(height_tex, q, 0.0).r * 1300.0 - 100.0;
		s = min(s, (y - g) / t * 26.0 + 0.5);
		if (s < 0.0) break;
		t *= 1.075; t += 3.0;
	}
	COLOR = vec4(vec3(clamp(s, 0.0, 1.0)), 1.0);
}
