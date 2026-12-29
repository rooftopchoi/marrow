shader_type spatial;
render_mode unshaded, depth_draw_never, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;
#include "lamp.gdshaderinc"
#include "particle.gdshaderinc"
varying float age;
varying float rnd;
void vertex() { float a, r; place(VERTEX, MODEL_MATRIX, VIEW_MATRIX, INSTANCE_CUSTOM, a, r); age = a; rnd = r; }
void fragment() {
	// a flick of the pen: a slim leaf with an ink edge
	vec2 q = UV * 2.0 - 1.0;
	float d = abs(q.x) - (1.0 - q.y * q.y) * mix(1.0, 0.2, smoothstep(0.5, 1.0, age));
	ALBEDO = scr(d > -0.34 ? INK : lin(COLOR.rgb));
	ALPHA = step(d, 0.0);
}
