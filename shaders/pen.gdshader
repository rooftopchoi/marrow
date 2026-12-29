shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "lamp.gdshaderinc"
// Fat ink round every shape in the light. In the dark the same edges turn into thin bone-white scratches.
// Depth only: under the orthographic camera a flat surface has zero curvature.
uniform sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D noise_t : repeat_enable, filter_linear;
uniform float range = 89.0;      // camera far - near
uniform float width = 1.9;       // pixels at 720 lines
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float bend(vec2 u, vec2 o, float d) {
	float l = d - texture(dep, u - vec2(o.x, 0.0)).r, r = d - texture(dep, u + vec2(o.x, 0.0)).r;
	float t = d - texture(dep, u - vec2(0.0, o.y)).r, b = d - texture(dep, u + vec2(0.0, o.y)).r;
	return max(abs(l + r), abs(t + b)) * range;
}
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float size = 2.0 / PROJECTION_MATRIX[1][1];
	vec3 cp = INV_VIEW_MATRIX[3].xyz;
	vec2 at = vec2(dot(cp, INV_VIEW_MATRIX[0].xyz), dot(cp, INV_VIEW_MATRIX[1].xyz)) + (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, -1.0) * size;
	vec2 wob = vec2(texture(noise_t, at * 0.30).r, texture(noise_t, at * 0.30 + 0.5).r) - 0.5;
	float k = VIEWPORT_SIZE.y / 720.0;
	vec2 u = SCREEN_UV + wob * px * 5.0 * k;
	float w = max(1.0, width * k * (0.65 + 0.7 * texture(noise_t, at * 0.13 + 0.2).r));
	float d = texture(dep, u).r;
	float far = bend(u, px * w, d);
	float e = max(smoothstep(0.10, 0.16, far), smoothstep(1.15, 1.70, far / (size * px.y * w)) * 0.95) * step(far, 80.0);
	vec3 col = INK;
	if (e > 0.01) {
		vec4 v = INV_PROJECTION_MATRIX * vec4(u * 2.0 - 1.0, ndc(d), 1.0);
		vec3 p = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
		float l = lamplight(p, vec3(0.0, 1.0, 0.0));
		if (l < 0.07) {                                              // nobody has lit this yet
			float thin = bend(u, px * max(1.0, 0.9 * k), d);
			float broken = step(0.40, texture(noise_t, at * 0.75).r);
			e = smoothstep(0.12, 0.20, thin) * step(thin, 80.0) * broken;
			col = mix(vec3(0.20, 0.105, 0.09), vec3(0.62, 0.50, 0.36), smoothstep(0.60, 0.15, length((SCREEN_UV - 0.5) * vec2(1.2, 1.0))));
		}
	}
	ALPHA = e;
	ALBEDO = scr(col);
}
