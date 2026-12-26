shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
void fragment() {
	// show the hero as an ember contour when something stands in front
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(dep, SCREEN_UV).r, 1.0);
	float hid = step(0.9, -VERTEX.z + p.z / p.w);
	float fr = 1.0 - dot(normalize(NORMAL), VIEW);
	ALBEDO = vec3(1.0, 0.36, 0.08);
	ALPHA = hid * (0.16 + 0.7 * smoothstep(0.35, 0.85, fr));
}
