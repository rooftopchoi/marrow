shader_type spatial;
render_mode unshaded, depth_draw_never, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;
#include "particle.gdshaderinc"
varying float age;
varying float rnd;
void vertex() { float a, r; place(VERTEX, MODEL_MATRIX, VIEW_MATRIX, INSTANCE_CUSTOM, a, r); age = a; rnd = r; }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float body = smoothstep(1.0, 0.45, r);
	float core = smoothstep(0.60, 0.10, r) * (1.0 - smoothstep(0.25, 0.75, age));
	ALBEDO = mix(COLOR.rgb * mix(1.15, 0.5, smoothstep(0.4, 1.0, age)), max(COLOR.rgb, vec3(1.4, 1.3, 1.1)), core);
	ALPHA = body * (1.0 - smoothstep(0.70, 1.0, age));
}
