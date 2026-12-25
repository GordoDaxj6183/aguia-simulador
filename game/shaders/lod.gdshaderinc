uniform vec4 lod_r = vec4(-1.0, 0.0, 1e6, 1e7);
varying float v_fade;
uniform float shadow_all = 0.0;
float lod_fade(vec3 o, bool sh) { float d = distance(o, cam_pos) / tree_zoom; if (sh && shadow_all > 0.5) return 1.0 - step(lod_r.w, d); return min(sm(lod_r.x, lod_r.y, d), 1.0 - sm(lod_r.z, lod_r.w, d)); }
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
vec3 sway(vec3 wp, float w, float ph) { float g = sin(wtime * 0.55 + dot(wp.xz, wind.xz) * 0.035) * 0.5 + 0.5; float a = wind.w * 0.011 * (0.35 + g); return (wind.xyz * vec3(1, 0, 1) * (a * (1.2 + 0.8 * sin(wtime * 1.5 + ph * 6.28))) + vec3(sin(wtime * 3.1 + wp.x * 0.9 + ph * 9.0), 0.6 * sin(wtime * 3.7 + wp.z * 1.1), cos(wtime * 2.8 + wp.z * 0.8)) * a * 0.45) * w; }
