shader_type spatial;
render_mode unshaded, skip_vertex_transform, fog_disabled;
uniform float now = 0.0;
void vertex() {
	vec3 p0 = MODEL_MATRIX[3].xyz;
	vec3 a = MODEL_MATRIX[0].xyz;
	float g = MODEL_MATRIX[1].x;
	float t = now - INSTANCE_CUSTOM.w;
	float age = t / max(a.y, 0.001);
	if (age < 0.0 || age >= 1.0) { VERTEX = vec3(0.0); }
	else {
		vec3 vel = INSTANCE_CUSTOM.xyz;
		float land = (vel.y + sqrt(max(vel.y * vel.y + 2.0 * g * p0.y, 0.0))) / g;
		float tt = min(t, land);
		float ang = tt * (8.0 + 9.0 * fract(p0.x * 5.1 + vel.z));
		vec3 ax = normalize(vec3(vel.z, 0.4, -vel.x) + 0.001);
		float c = cos(ang), s = sin(ang);
		vec3 v = VERTEX * vec3(1.0, 0.65, 1.5);
		v = v * c + cross(ax, v) * s + ax * dot(ax, v) * (1.0 - c);
		vec3 nn = NORMAL * c + cross(ax, NORMAL) * s + ax * dot(ax, NORMAL) * (1.0 - c);
		vec3 p = p0 + vel * tt - vec3(0.0, 0.5 * g * tt * tt, 0.0);
		VERTEX = (VIEW_MATRIX * vec4(p + v * a.x * (1.0 - smoothstep(0.85, 1.0, age)), 1.0)).xyz;
		NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	}
}
#include "lamp.gdshaderinc"
void fragment() {
	vec3 c = lin(COLOR.rgb);
	float up = dot(NORMAL, normalize((VIEW_MATRIX * vec4(0.66, 0.72, -0.21, 0.0)).xyz));
	ALBEDO = scr(c * mix(SHADE, vec3(1.0), step(0.22, up)));
}
