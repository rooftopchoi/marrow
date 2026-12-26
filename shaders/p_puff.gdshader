shader_type spatial;
render_mode unshaded, depth_draw_never, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;
#include "particle.gdshaderinc"
uniform sampler2D noise_t : repeat_enable, filter_linear;
varying float age;
varying float rnd;
void vertex() { float a, r; place(VERTEX, MODEL_MATRIX, VIEW_MATRIX, INSTANCE_CUSTOM, a, r); age = a; rnd = r; }
void fragment() {
	// painted billow: lit from the upper left, burns from white through ember to soot, then erodes
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float n = texture(noise_t, UV * 0.26 + rnd * 5.0 + vec2(0.0, age * 0.08)).r;
	float m = texture(noise_t, UV * 0.70 + rnd * 3.0 - vec2(0.0, age * 0.15)).r;
	float shape = r + (0.5 - n) * 0.95 + (0.5 - m) * 0.35;
	float hole = smoothstep(0.35, 1.0, age);
	float body = smoothstep(0.88, 0.62, shape) * smoothstep(hole * 0.80 - 0.04, hole * 0.80 + 0.14, n * 0.7 + m * 0.3 + (1.0 - r) * 0.22);
	float lite = -q.y * 0.45 - q.x * 0.25 + (n - 0.5) * 1.1 + (m - 0.5) * 0.6;
	vec3 c;
	float al = body;
	if (COLOR.a > 0.5) {
		float h = age * 1.55 + r * 0.50 - (n - 0.5) * 0.9;
		c = mix(vec3(1.6, 1.45, 1.15), COLOR.rgb * 1.7 + vec3(0.18, 0.12, 0.0), smoothstep(0.10, 0.40, h));
		c = mix(c, COLOR.rgb * 0.85, smoothstep(0.38, 0.72, h));
		c = mix(c, mix(vec3(0.014, 0.012, 0.020), vec3(0.075, 0.060, 0.070), smoothstep(-0.3, 0.5, lite)), smoothstep(0.66, 1.02, h));
		al *= mix(1.0, 0.72, smoothstep(0.7, 1.0, age));
	} else {
		c = COLOR.rgb * mix(0.50, 1.55, smoothstep(-0.45, 0.45, lite));
		al *= 0.80;
	}
	ALBEDO = c;
	ALPHA = al;
}
