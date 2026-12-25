shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
varying flat vec4 ic;
void fragment() { float t = ic.x; vec2 q = UV * 2.0 - 1.0; float r = length(q); float a = 0.0; for (int i = 0; i < 3; i++) { float R = t * (0.95 - float(i) * 0.22); a += smoothstep(0.055, 0.0, abs(r - R)) * (1.0 - float(i) * 0.3) * step(0.02, R); } ALBEDO = mix(sky_hor, vec3(1.0), 0.45) * (0.25 + 0.9 * max(sun_dir.y, 0.0) * (1.0 - night)); ALPHA = clamp(a * (1.0 - t) * 0.55 * ic.y, 0.0, 1.0) * smoothstep(1.0, 0.9, r); }
void vertex() { ic = INSTANCE_CUSTOM; }
