shader_type spatial;
render_mode unshaded, depth_draw_never, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;
#include "particle.gdshaderinc"
varying float age;
varying float rnd;
void vertex() { float a, r; place(VERTEX, MODEL_MATRIX, VIEW_MATRIX, INSTANCE_CUSTOM, a, r); age = a; rnd = r; }
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float lim = 1.0 - age * age * 0.7;
	ALBEDO = age < 0.35 && r < lim * 0.6 ? max(COLOR.rgb, vec3(1.3, 1.25, 1.1)) : COLOR.rgb * (age > 0.7 ? 0.45 : 1.0);
	ALPHA = step(r, lim);
}
