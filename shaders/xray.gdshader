shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "lamp.gdshaderinc"
uniform sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
void fragment() {
	// the digger shows through whatever stands in front, as yellow scratches
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, ndc(texture(dep, SCREEN_UV).r), 1.0);
	float hid = step(1.7, -VERTEX.z + p.z / p.w);
	float fr = 1.0 - dot(normalize(NORMAL), VIEW);
	float s = fract((FRAGCOORD.x - FRAGCOORD.y) * 0.14);
	float on = max(step(0.60, fr), step(s, 0.5));
	ALBEDO = scr(mix(INK, lin(vec3(0.949, 0.706, 0.090)), on));
	ALPHA = hid * max(on, 0.55);
}
