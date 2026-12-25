shader_type sky;
render_mode use_half_res_pass;
#include "common.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler3D cloud_tex : filter_linear, repeat_enable;
uniform vec3 glow_col = vec3(1.0, 0.6, 0.3);
uniform vec3 moon_dir = vec3(0.0, 1.0, 0.0);
uniform int steps = 26;
const float BASE = 1550.0;
const float TOP = 2500.0;
float dens(vec3 p, bool fine) {
	float hf = clamp((p.y - BASE) / (TOP - BASE), 0.0, 1.0);
	float cov = cloud_map(noise_tex, p.xz);
	float prof = smoothstep(0.0, 0.10, hf) * smoothstep(1.0, 0.25 + 0.5 * cov, hf);
	float d = cov * prof; if (d < 0.02) return 0.0;
	vec3 q = vec3(p.x, p.y * 1.25, p.z) / 1500.0 + vec3(wind.x, 0.0, wind.z) * wtime * 0.0035;
	float n = texture(cloud_tex, q).r; d = clamp((d - (1.0 - n) * 0.72) / 0.42, 0.0, 1.0);
	if (fine && d > 0.0) d = clamp(d - (1.0 - texture(cloud_tex, q * 4.3 + 0.2).g) * 0.42 * (1.0 - d), 0.0, 1.0);
	return d;
}
vec4 clouds(vec3 dir, vec2 fc) {
	if (dir.y < 0.012) return vec4(0.0);
	vec3 o = cam_pos;
	float t0 = (BASE - o.y) / dir.y, t1 = min((TOP - o.y) / dir.y, t0 + 6500.0);
	if (t0 > 42000.0) return vec4(0.0);
	float dt = (t1 - t0) / float(steps);
	float t = t0 + dt * (0.2 + 0.6 * fract(52.9829189 * fract(dot(fc, vec2(0.06711056, 0.00583715)))));
	float T = 1.0; vec3 C = vec3(0.0);
	vec3 L = sun_dir.y > -0.09 ? normalize(vec3(sun_dir.x, max(sun_dir.y, 0.04), sun_dir.z)) : moon_dir;
	float mu = dot(dir, L);
	float ph = mix(0.62 / pow(1.36 - 1.2 * mu, 1.5), 0.55, 0.62) ;
	vec3 lc = sun_col * mix(1.0, 0.055, night);
	vec3 amb = mix(sky_hor, sky_zen, 0.45) * 0.95 + 0.04 * sun_col;
	for (int i = 0; i < steps; i++) {
		vec3 p = o + dir * t; float d = dens(p, true);
		if (d > 0.004) {
			float od = dens(p + L * 70.0, false) * 90.0 + dens(p + L * 190.0, false) * 150.0 + dens(p + L * 430.0, false) * 260.0;
			float bt = exp(-od * 0.0105) + 0.32 * exp(-od * 0.0024);
			float hf = (p.y - BASE) / (TOP - BASE);
			vec3 s = lc * bt * ph * 1.65 * (1.0 - 0.6 * exp(-d * 6.0)) + amb * (0.50 + 0.75 * hf);
			float a = 1.0 - exp(-d * dt * 0.017); C += T * a * s; T *= 1.0 - a;
			if (T < 0.02) break;
		}
		t += dt;
	}
	float fade = exp(-t0 / 15000.0) * smoothstep(0.012, 0.07, dir.y);
	return vec4(C * fade, (1.0 - T) * fade);
}
vec3 atmos(vec3 d) {
	float y = max(d.y, 0.0);
	float k = pow(1.0 - y, 4.2);
	vec3 c = mix(sky_zen, sky_hor, k * 0.92 + 0.02);
	float mu = max(dot(d, sun_dir), 0.0);
	float low = 1.0 - smoothstep(0.0, 0.45, sun_dir.y);
	c += glow_col * (pow(mu, 5.0) * 0.30 * low + pow(mu, 48.0) * 0.38 + pow(mu, 380.0) * 0.9) * (1.0 - night) * mix(1.0, k + 0.2, low * 0.6);
	if (d.y < 0.0) c = mix(c, sky_hor * 0.72, smoothstep(0.0, -0.25, d.y));
	return c;
}
void sky() {
	if (AT_HALF_RES_PASS) { COLOR = vec3(0.0); 
		vec4 q = clouds(EYEDIR, FRAGCOORD.xy); COLOR = q.rgb; ALPHA = q.a; }
	else {
		vec3 c = atmos(EYEDIR);
		if (!AT_CUBEMAP_PASS) {
			float sd = dot(EYEDIR, sun_dir); c += sun_col * smoothstep(0.99988, 0.99996, sd) * 40.0 * (1.0 - night);
			float md = dot(EYEDIR, moon_dir); vec3 mn = vec3(0.85, 0.88, 0.95) * smoothstep(0.99985, 0.99991, md); 
			float mt = texture(noise_tex, EYEDIR.xy * 14.0).r; c += mn * (0.35 + 0.9 * mt) * (0.08 + night * 1.1) + vec3(0.10, 0.13, 0.2) * pow(max(md, 0.0), 300.0) * night;
			if (night > 0.02 && EYEDIR.y > 0.0) {
				vec3 g = normalize(EYEDIR) * 190.0; vec3 id = floor(g); vec3 f = fract(g) - 0.5;
				float r = hash21(id.xy + id.z * 7.31); vec3 of = (vec3(hash21(id.yz), hash21(id.zx), hash21(id.xy)) - 0.5) * 0.6;
				float st = step(0.986, r) * smoothstep(0.17, 0.0, length(f - of)) * (0.65 + 0.35 * sin(wtime * (2.0 + r * 5.0) + r * 90.0));
				vec3 mw = normalize(vec3(0.5, 0.35, 0.8)); float b = exp(-pow(dot(EYEDIR, mw) * 3.4, 2.0));
				float mn2 = texture(noise_tex, EYEDIR.xz * 1.3).r * texture(noise_tex, EYEDIR.xy * 3.1).g;
				c += (vec3(0.8, 0.88, 1.0) * st * (1.0 + b * 2.0) * 1.4 + b * mn2 * vec3(0.085, 0.09, 0.125)) * night * smoothstep(0.0, 0.2, EYEDIR.y);
			}
		}
		#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		if (EYEDIR.y > 0.02) { vec2 p = cam_pos.xz + EYEDIR.xz * (1900.0 - cam_pos.y) / EYEDIR.y; float m = cloud_map(noise_tex, p) * exp(-length(p - cam_pos.xz) / 15000.0) * smoothstep(0.02, 0.10, EYEDIR.y);
			float m2 = cloud_map(noise_tex, p + sun_dir.xz * 260.0); c = mix(c, sun_col * mix(1.0, 0.05, night) * (1.15 - 0.55 * m2) + sky_zen * 0.35, m * 0.92); }
		#else
		if (AT_CUBEMAP_PASS) { if (EYEDIR.y > 0.02) { vec2 p = cam_pos.xz + EYEDIR.xz * 1900.0 / EYEDIR.y; float m = cloud_map(noise_tex, p) * exp(-length(p - cam_pos.xz) / 15000.0); c = mix(c, sun_col * mix(0.8, 0.05, night) + sky_zen * 0.3, m * 0.8); } }
		else { vec4 q = HALF_RES_COLOR; c = c * (1.0 - q.a) + q.rgb; }
		#endif
		COLOR = c;
	}
}
