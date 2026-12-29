shader_type spatial;
render_mode unshaded, depth_draw_never, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;
#include "lamp.gdshaderinc"
// Ash coming down, and moths going round the digger's lantern.
uniform vec3 center;
uniform vec3 hero;
varying float f;
varying float life;
void vertex() {
	vec3 s = INSTANCE_CUSTOM.xyz;
	float t = fract(INSTANCE_CUSTOM.w + TIME * (0.07 + s.x * 0.05));
	f = step(s.y, 0.14);                                       // 1: a moth, 0: ash
	vec3 p = vec3((s.x - 0.5) * 30.0, 5.0 - t * 5.0, (fract(s.z * 7.3) - 0.5) * 30.0) + vec3(-0.7, 0.0, 0.4) * t * 5.0;
	p.xz = mod(p.xz - center.xz + 15.0, 30.0) - 15.0 + center.xz;
	p.x += sin(TIME * (0.7 + s.x) + s.z * 30.0) * 0.3;
	life = sin(t * 3.14159);
	float a = TIME * (1.6 + s.x * 2.0) + s.z * 40.0;
	vec3 mo = hero + vec3(cos(a) * (0.7 + s.x), 1.4 + sin(a * 2.3 + s.x * 9.0) * 0.5, sin(a * 1.13) * (0.7 + s.z));
	p = mix(p, mo, f);
	vec3 pv = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	float spin = TIME * 1.4 * (0.5 + s.x) + s.z * 40.0;
	vec2 d = vec2(cos(spin), sin(spin));
	vec2 sz = mix(vec2(0.028, 0.055), vec2(0.075 * abs(sin(TIME * 31.0 + s.z * 50.0)) + 0.02, 0.06), f);
	VERTEX = pv + vec3(d * VERTEX.y * sz.y + vec2(d.y, -d.x) * VERTEX.x * sz.x, 0.0);
}
void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0);
	ALBEDO = scr(f > 0.5 ? CREAM : vec3(0.34, 0.26, 0.22));
	ALPHA = f > 0.5 ? step(q.x + q.y, 1.0) : step(0.15, life) * step(q.x * q.x + q.y * q.y, 1.0);
}
