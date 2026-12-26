shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
uniform sampler2D noise_t : repeat_enable, filter_nearest;
instance uniform vec4 tint = vec4(1.0);
instance uniform float prog = 0.0;
void fragment() {
	float f = abs(dot(normalize(NORMAL), VIEW));
	float n = texture(noise_t, vec2(UV.x * 0.8, UV.y * 0.25 + TIME * 1.3)).r;
	float o = f + (n - 0.5) * 0.7 - smoothstep(0.35, 1.0, prog) * 1.1 - (1.0 - smoothstep(0.0, 0.06, prog));
	o *= smoothstep(0.0, 0.5, UV.y + 0.15);
	ALBEDO = o > 0.78 ? vec3(1.6) : (o > 0.5 ? tint.rgb : tint.rgb * 0.35);
	ALPHA = step(0.30, o);
}
