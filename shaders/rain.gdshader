shader_type spatial;
render_mode unshaded, depth_draw_never, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 center;
uniform float embers = 0.0;
varying float f;
void vertex() {
	vec3 s = INSTANCE_CUSTOM.xyz;
	float t = fract(INSTANCE_CUSTOM.w + TIME * mix(1.7 + s.x * 0.6, -(0.10 + s.x * 0.12), embers));
	vec3 p = vec3((s.x - 0.5) * 26.0, (1.0 - t) * 13.0, (s.z - 0.5) * 26.0);
	p.xz = mod(p.xz - center.xz + 13.0, 26.0) - 13.0 + center.xz;
	vec3 wind = vec3(0.18, 0.0, -0.10);
	p += wind * p.y + embers * vec3(sin(TIME + s.x * 30.0), 0.0, cos(TIME * 0.8 + s.z * 30.0)) * 0.5;
	vec3 pv = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec2 d = normalize((VIEW_MATRIX * vec4(-wind.x, -1.0, -wind.z, 0.0)).xy);
	vec2 sz = mix(vec2(0.016, 0.62), vec2(0.040), embers);
	VERTEX = pv + vec3(d * VERTEX.y * sz.y + vec2(d.y, -d.x) * VERTEX.x * sz.x, 0.0);
	f = s.y;
}
void fragment() {
	ALBEDO = mix(vec3(0.22, 0.27, 0.40) * (0.5 + f), vec3(1.4, 0.5 + 0.4 * f, 0.1), embers);
	ALPHA = mix(0.42 * smoothstep(1.0, 0.2, abs(UV.y * 2.0 - 1.0)), smoothstep(0.5, 0.2, length(UV - 0.5)), embers);
}
