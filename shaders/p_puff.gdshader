shader_type spatial;
render_mode unshaded, depth_draw_never, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;
#include "lamp.gdshaderinc"
#include "particle.gdshaderinc"
varying float age;
varying float rnd;
void vertex() { float a, r; place(VERTEX, MODEL_MATRIX, VIEW_MATRIX, INSTANCE_CUSTOM, a, r); age = a; rnd = r; }
void fragment() {
	// a drawn cloud: five round lobes, a pen line, one flat shadow. It does not fade, it is eaten away.
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q) - 0.52;
	for (int i = 0; i < 5; i++) {
		float a = (float(i) + rnd * 5.0) * 1.2566;
		d = min(d, length(q - vec2(cos(a), sin(a)) * 0.45) - 0.36 - 0.10 * fract(rnd * 7.0 + float(i) * 0.37));
	}
	float hole = length(q - vec2(-0.25, -0.30)) - smoothstep(0.35, 1.0, age) * 1.75;
	d = max(d, -hole);
	float pen = step(-0.12, d);
	vec3 c = lin(COLOR.rgb);
	c = mix(c, c * SHADE * 2.2, step(0.10, q.x * 0.55 + q.y));
	ALBEDO = scr(mix(c, INK, pen));
	ALPHA = step(d, 0.0);
}
