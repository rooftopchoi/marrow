shader_type spatial;
render_mode unshaded, depth_draw_never, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;
#include "particle.gdshaderinc"
uniform sampler2D noise_t : repeat_enable, filter_nearest;
varying float age;
varying float rnd;
void vertex() { float a, r; place(VERTEX, MODEL_MATRIX, VIEW_MATRIX, INSTANCE_CUSTOM, a, r); age = a; rnd = r; }
void fragment() {
	// arcade fireball: hard-edged billow whose colour bands cool from white to soot
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float n = texture(noise_t, UV * 0.30 + rnd * 5.0 + vec2(0.0, age * 0.10)).r;
	float shape = r + (0.5 - n) * 1.1;
	float hole = smoothstep(0.45, 1.0, age);
	float a = step(shape, 0.86) * step(hole * 0.75 + 0.12, n + (1.0 - r) * 0.22);
	float lite = q.y * -0.35 + q.x * -0.2 + (n - 0.5) * 0.8; // lit from upper left
	vec3 c;
	if (COLOR.a > 0.5) {
		float h = age * 1.75 + r * 0.45 - lite * 0.5;
		c = h < 0.30 ? vec3(1.5, 1.45, 1.2) : h < 0.55 ? mix(vec3(1.0, 0.72, 0.16), COLOR.rgb * 1.6, 0.4) : h < 0.85 ? COLOR.rgb : h < 1.15 ? COLOR.rgb * 0.38 : (lite > 0.0 ? vec3(0.055, 0.045, 0.06) : vec3(0.018, 0.015, 0.024));
	} else {
		c = COLOR.rgb * (lite > 0.12 ? 1.5 : lite > -0.12 ? 1.0 : 0.55);
	}
	ALBEDO = c;
	ALPHA = a;
}
