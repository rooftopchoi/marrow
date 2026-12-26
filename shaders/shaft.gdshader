shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
void fragment() {
	float chk = mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * (0.6 + 0.4 * chk) * (0.85 + 0.15 * sin(TIME * 0.7 + UV.x * 20.0));
}
