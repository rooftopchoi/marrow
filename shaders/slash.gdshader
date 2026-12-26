shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D noise_t : repeat_enable, filter_linear;
instance uniform vec4 tint = vec4(1.0);
instance uniform float prog = 0.0;
void fragment() {
	// one stroke of steel: razor lip, brushed streaks along the swing, a tail that tears apart
	float head = smoothstep(0.0, 0.42, prog) * 1.25;
	float tail = smoothstep(0.18, 1.0, prog) * 1.15 - 0.10;
	float along = clamp((UV.x - tail) / max(head - tail, 0.02), 0.0, 1.0) * step(UV.x, head);
	float ends = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.90, UV.x);
	float st = texture(noise_t, vec2(UV.x * 0.16 - prog * 0.10 + tint.a, UV.y * 1.15)).r;
	float fine = texture(noise_t, vec2(UV.x * 0.30 + tint.a, UV.y * 3.1)).r;
	float thick = along * ends;                                  // the stroke fattens toward the blade
	float inner = 1.0 - UV.y;
	float body = smoothstep(thick * 0.95 + 0.02, thick * 0.30, inner + (st - 0.5) * 0.75 * (0.35 + prog));
	float aa = fwidth(UV.y);
	float lip = smoothstep(0.90 - aa, 0.94, UV.y) * smoothstep(0.05, 0.45, thick);
	float rim = smoothstep(0.55, 1.0, UV.y);
	vec3 c = mix(tint.rgb * 0.22, tint.rgb, smoothstep(0.15, 0.85, UV.y * (0.55 + 0.75 * fine)));
	c = mix(c, tint.rgb * 1.5 + 0.25, rim * smoothstep(0.52, 0.68, fine) * 0.8);
	c = mix(c, vec3(1.55, 1.48, 1.32), lip);
	ALBEDO = c;
	ALPHA = clamp(max(body * mix(0.35, 0.95, rim), lip) * (1.0 - smoothstep(0.75, 1.0, prog)), 0.0, 1.0) * step(0.004, along);
}
