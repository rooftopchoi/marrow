shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D scr : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D nrm : hint_normal_roughness_texture, filter_nearest, repeat_disable;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float z(vec2 uv, mat4 ip) {
	vec4 p = ip * vec4(uv * 2.0 - 1.0, texture(dep, uv).r, 1.0);
	return -p.z / p.w;
}
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec2 u = SCREEN_UV;
	float d = z(u, INV_PROJECTION_MATRIX);
	vec3 n = texture(nrm, u).rgb * 2.0 - 1.0;
	float ink = 0.0, lit = 0.0;
	vec2 o[4] = {vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1)};
	for (int i = 0; i < 4; i++) {
		vec2 v = u + o[i] * px;
		float dd = z(v, INV_PROJECTION_MATRIX) - d;
		vec3 m = texture(nrm, v).rgb * 2.0 - 1.0;
		ink = max(ink, step(0.30, dd));
		// crease: brighten the upper lip, like a pixel artist picking out top edges
		lit = max(lit, step(abs(dd), 0.12) * step(0.35, n.y - m.y));
	}
	vec3 c = texture(scr, u).rgb;
	c = mix(c, c * 1.55 + 0.004, lit);
	c = mix(c, c * 0.10, ink);
	ALBEDO = c;
}
