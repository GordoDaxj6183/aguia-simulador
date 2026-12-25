global uniform vec3 cam_pos;
global uniform float lod_zoom;
global uniform float tree_zoom;
global uniform vec3 sun_dir;
global uniform vec3 sun_col;
global uniform vec3 sky_hor;
global uniform vec3 sky_zen;
global uniform vec4 wind; // xz direcao, w forca
global uniform float wtime;
global uniform float vision;
global uniform float cloud_cover;
global uniform vec3 eagle_pos;
global uniform float night;
global uniform vec4 gaze;
global uniform float wetness;
const float WS = 8192.0;
const float HMIN = -100.0;
const float HRANGE = 1300.0;
vec2 wuv(vec2 p) { return (p + WS * 0.5) / WS + 0.5 / 4096.0; }
float sm(float a, float b, float x) { float t = clamp((x - a) / (b - a), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }
float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 hash22(vec2 p) { return vec2(hash21(p), hash21(p + 17.17)); }
// nuvens: cobertura 2D compartilhada entre o ceu e as sombras no chao
float cloud_map(sampler2D nt, vec2 p) {
	vec2 q = p * 0.000105 + wind.xz * wtime * 0.00045;
	float a = texture(nt, q).r * 0.62 + texture(nt, q * 3.1 + 0.3).r * 0.28 + texture(nt, q * 9.7).g * 0.10;
	return smoothstep(1.02 - cloud_cover * 0.95, 1.02 - cloud_cover * 0.95 + 0.26, a + 0.17);
}
float cloud_shadow(sampler2D nt, vec3 p) {
	vec3 s = normalize(vec3(sun_dir.x, max(sun_dir.y, 0.12), sun_dir.z));
	return 1.0 - 0.72 * cloud_map(nt, p.xz + s.xz * (1700.0 - p.y) / s.y);
}
float terrain_sun(sampler2D st, vec2 p) { return textureLod(st, wuv(p), 0.0).r; }
