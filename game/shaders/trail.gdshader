shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
#include "common.gdshaderinc"
void fragment() { ALBEDO = mix(sky_hor, vec3(1.0), 0.5) * (1.0 - night * 0.8); ALPHA = COLOR.a * smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x); }
