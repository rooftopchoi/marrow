shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
uniform sampler2D noise_t : repeat_enable, filter_linear;
instance uniform vec4 tint = vec4(1.0);
instance uniform float prog = 0.0;
void fragment() {
	float f = abs(dot(normalize(NORMAL), VIEW));
	float n = texture(noise_t, vec2(UV.x * 0.8, UV.y * 0.12 + TIME * 0.8)).r;
	float grow = smoothstep(0.0, 0.08, prog);
	float thin = smoothstep(0.25, 1.0, prog);
	float o = f - thin * 1.05 + (n - 0.5) * 0.55 * (0.4 + thin);
	float core = smoothstep(0.62, 0.90, o);
	float body = smoothstep(0.12, 0.70, o);
	ALBEDO = mix(tint.rgb * 0.8, vec3(1.7, 1.6, 1.4), core);
	ALPHA = clamp(body * 0.75 + core, 0.0, 1.0) * grow * smoothstep(0.0, 0.35, UV.y + 0.10);
}
