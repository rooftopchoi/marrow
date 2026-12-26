shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D noise_t : repeat_enable, filter_nearest;
instance uniform vec4 tint = vec4(1.0);
instance uniform float prog = 0.0;
void fragment() {
	// smear frame: solid white-hot lip, flat colour body, torn dark tail
	float n = texture(noise_t, vec2(UV.x * 0.22 - prog * 0.25, UV.y * 0.16)).r;
	float head = prog * 2.6;
	float along = clamp((UV.x - (head - 1.6)) / 1.6, 0.0, 1.0) * step(UV.x, head);
	float ends = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.86, UV.x);
	float o = UV.y * (0.55 + 0.6 * along) * ends + (n - 0.5) * 0.7 - smoothstep(0.45, 1.0, prog) * 0.95;
	float lip = step(0.80, UV.y) * step(0.28, o);
	ALBEDO = lip > 0.5 || o > 0.72 ? vec3(1.5) : (o > 0.42 ? tint.rgb : tint.rgb * 0.30);
	ALPHA = step(0.24, o) * step(0.001, along);
}
