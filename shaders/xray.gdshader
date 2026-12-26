shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
void fragment() {
	// show the hero as a dithered ember silhouette when something stands in front
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(dep, SCREEN_UV).r, 1.0);
	float hid = step(0.9, -VERTEX.z + p.z / p.w);
	ALBEDO = vec3(1.0, 0.36, 0.08);
	ALPHA = hid * step(dot(normalize(NORMAL), VIEW), 0.72) * mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0);
}
