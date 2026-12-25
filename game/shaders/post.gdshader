shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float vis = 0.0; uniform float zoomk = 0.0; uniform float spd = 0.0; uniform float memb = 0.0; uniform float drops = 0.0; uniform float t = 0.0; uniform float hurt = 0.0; uniform float fadeb = 0.0; uniform float slow = 0.0; uniform float aspect = 1.777;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV; vec2 c = uv - 0.5; c.x *= aspect; float r = length(c); vec2 off = vec2(0.0);
	if (drops > 0.01) { for (int l = 0; l < 2; l++) { float sc = 7.0 + float(l) * 6.0; vec2 g = vec2(c.x, c.y) * sc; g.y -= t * 0.05 * (1.0 + float(l)); vec2 id = floor(g); vec2 f = fract(g) - 0.5; float k = h(id + float(l) * 7.0); vec2 o = (vec2(h(id + 1.3), h(id + 2.7)) - 0.5) * 0.6; float R = 0.10 + 0.20 * k; float dd = length((f - o) * vec2(1.0, 0.85)); float m = smoothstep(R, R * 0.5, dd) * step(1.0 - drops * 0.55, k); off += (f - o) * m * 0.10; } }
	vec2 u2 = uv + off; vec2 px = SCREEN_PIXEL_SIZE; vec3 col;
	float per = smoothstep(0.52, 1.0, r) * vis;
	col = textureLod(scr, u2, per * 1.7).rgb;
	if (spd > 0.01) { vec3 b = vec3(0.0); float k = spd * 0.030 * smoothstep(0.12, 0.9, r); for (int i = 1; i <= 5; i++) b += textureLod(scr, u2 - (uv - 0.5) * k * float(i) / 5.0, 0.0).rgb; col = mix(col, b / 5.0, clamp(spd * 1.4 * smoothstep(0.18, 0.55, r), 0.0, 0.85)); }
	if (vis > 0.01) {
		vec3 bl = (texture(scr, uv + px * vec2(1.3, 0.0)).rgb + texture(scr, uv - px * vec2(1.3, 0.0)).rgb + texture(scr, uv + px * vec2(0.0, 1.3)).rgb + texture(scr, uv - px * vec2(0.0, 1.3)).rgb) * 0.25; float ctr = vis * smoothstep(0.55, 0.15, r);
		col += (col - bl) * 1.15 * ctr; float lum = dot(col, vec3(0.30, 0.58, 0.12)); col = mix(vec3(lum), col, 1.0 + 0.22 * vis);  col = (col - 0.5) * (1.0 + 0.10 * vis) + 0.5;
		col *= 1.0 - vis * 0.50 * smoothstep(0.58, 1.10, length(c * vec2(0.80, 1.18)));
	}
	if (spd > 0.05) { float an = atan(c.y, c.x); float s = h(vec2(floor(an * 46.0), floor(t * 14.0))); float l = smoothstep(0.972 - spd * 0.05, 1.0, s) * smoothstep(0.42, 0.95, r) * smoothstep(0.0, 0.02, abs(fract(an * 46.0) - 0.5) - 0.12); col += l * spd * 0.10; }
	if (memb > 0.01) { float e = (1.0 - smoothstep(memb * 1.9 - 0.35, memb * 1.9, uv.x * 0.8 + uv.y * 0.35)) * step(0.01, memb); vec3 b = textureLod(scr, uv, 3.2).rgb; col = mix(col, b * 0.75 + vec3(0.10, 0.12, 0.13), e * 0.72); }
	col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(1.0, 0.94, 0.86), hurt * 0.45); col *= 1.0 - 0.22 * smoothstep(0.55, 1.15, r); col *= 1.0 - fadeb;
	COLOR = vec4(col, 1.0);
}
