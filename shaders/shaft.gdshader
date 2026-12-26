shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
void fragment() {
	float ray = 0.75 + 0.25 * sin(UV.x * 34.0 + TIME * 0.3) * sin(UV.x * 13.0 - TIME * 0.2);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * 0.8 * ray * (0.85 + 0.15 * sin(TIME * 0.7 + UV.x * 20.0));
}
