shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Ink pass: dark contour where depth jumps, a softer line in creases, a thin lit lip on top edges.
// Depth only: with an orthographic camera depth is linear, so flat surfaces have zero curvature and
// no normal buffer or screen copy is needed.
uniform sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
uniform float range = 89.0;      // camera far - near
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float d = texture(dep, SCREEN_UV).r;
	float l = (d - texture(dep, SCREEN_UV - vec2(px.x, 0.0)).r) * range;
	float r = (d - texture(dep, SCREEN_UV + vec2(px.x, 0.0)).r) * range;
	float t = (d - texture(dep, SCREEN_UV - vec2(0.0, px.y)).r) * range;
	float b = (d - texture(dep, SCREEN_UV + vec2(0.0, px.y)).r) * range;
	float ink = smoothstep(0.16, 0.42, max(max(l, r), max(t, b)));
	float cx = l + r, cy = t + b;                      // curvature: + ridge, - valley
	float valley = smoothstep(0.012, 0.05, -min(cx, cy)) * step(max(abs(cx), abs(cy)), 0.16);
	float ridge = smoothstep(0.012, 0.05, max(cx, cy)) * step(max(abs(cx), abs(cy)), 0.16);
	ALPHA = max(ink * 0.92, valley * 0.45);
	ALBEDO = vec3(0.050, 0.058, 0.075) * ridge * (1.0 - ink) * 0.7;
}
