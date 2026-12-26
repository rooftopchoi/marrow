shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D noise_t : repeat_enable, filter_nearest;
instance uniform vec4 tint = vec4(1.0);
instance uniform float prog = 0.0;
instance uniform int kind = 0; // 0 shock 1 crack 2 sigil 3 tele-circle 4 tele-cone 5 tele-line 6 blood 7 facing 8 hero ring 9 tele-donut
instance uniform float arg = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float ang = atan(q.x, -q.y); // 0 = forward
	float n = texture(noise_t, UV * 0.4 + tint.a * 3.0).r;
	float chk = mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0);
	float a = 0.0;
	vec3 c = tint.rgb;
	if (kind == 0) {
		float R = 1.0 - pow(1.0 - prog, 3.0);
		float w = mix(0.36, 0.03, prog) * (0.5 + n) * arg;
		a = step(abs(r - R * 0.93), w * 0.5) * step(r, 1.0);
		c = abs(r - R * 0.93) < w * 0.16 ? vec3(1.5) : tint.rgb * (prog > 0.6 ? 0.4 : 1.0);
	} else if (kind == 1) {
		float cr = abs(texture(noise_t, UV * 0.55 + tint.a).r - 0.5);
		a = step(cr, 0.045 * (1.0 - r)) * step(r, 0.95) * step(prog, 0.98);
		c = prog < 0.25 ? vec3(1.5, 1.3, 0.8) : (prog < 0.55 ? tint.rgb : (prog < 0.8 ? tint.rgb * 0.35 : vec3(0.01)));
	} else if (kind == 2) {
		float s1 = step(abs(r - 0.94), 0.022) + step(abs(r - 0.70), 0.014);
		float f = fract((ang / 6.28318 + TIME * 0.05) * 4.0);
		float cross_ = step(abs(f - 0.5) * r, 0.010 + 0.014 * step(0.55, r)) * step(r, 0.94);
		float g = step(0.45, fract(floor((ang / 6.28318 - TIME * 0.04) * 28.0) * 0.618)) * step(0.35, fract((ang / 6.28318 - TIME * 0.04) * 28.0)) * step(0.77, r) * step(r, 0.86);
		a = min(1.0, s1 + cross_ + g) * step(0.04, prog) * step(prog, 0.92);
	} else if (kind == 3 || kind == 4 || kind == 5 || kind == 9) {
		float inside, edge, fill;
		if (kind == 5) { inside = 1.0; edge = step(0.90, abs(q.x)) + step(0.985, abs(q.y)); fill = step(-q.y * 0.5 + 0.5, prog); }
		else if (kind == 9) { inside = step(arg, r) * step(r, 1.0); edge = step(abs(r - arg), 0.012) + step(0.98, r); fill = step(r, mix(arg, 1.0, prog)); }
		else {
			inside = step(r, 1.0) * (kind == 4 ? step(abs(ang), arg) : 1.0);
			edge = step(0.965, r) + (kind == 4 ? step(arg - 0.03 / max(r, 0.05), abs(ang)) : 0.0);
			fill = step(r, prog);
		}
		a = inside * clamp(step(0.5, edge) + chk * 0.5 + fill * 0.40, 0.0, 0.85);
		c = edge > 0.5 ? tint.rgb * 1.5 : tint.rgb * (fill > 0.5 ? 0.9 : 0.4);
	} else if (kind == 6) {
		float lob = texture(noise_t, vec2(ang * 0.10 + tint.a * 5.0, tint.a)).r;
		float e = r + (0.5 - lob) * 1.3 + (0.5 - n) * 0.5;
		a = step(e, 0.62 * smoothstep(0.0, 0.03, prog)) * 0.88;
		c = e < 0.34 ? tint.rgb : tint.rgb * 0.55;
	} else if (kind == 7) {
		// Lost-Ark-style facing ring: bright horns in front, red wedge at the back
		float back = step(2.25, abs(ang)), front = step(abs(ang), 0.96);
		float hotb = arg * step(0.35, fract(TIME * 6.0)); // counter window: the front horn blazes
		a = step(abs(r - 0.93), 0.030) * 0.8 + front * step(abs(r - 0.93), 0.05 + 0.12 * arg) + back * step(abs(r - 0.88), 0.10) * (chk * 0.6 + 0.4);
		c = back > 0.5 ? vec3(1.0, 0.16, 0.10) : (front > 0.5 ? mix(vec3(0.45, 0.75, 1.2), vec3(1.2, 1.4, 1.6), hotb) : vec3(0.35, 0.33, 0.42));
	} else {
		a = step(abs(r - 0.88), 0.07) * step(0.3, fract(ang / 6.28318 * 4.0 + TIME * 0.2));
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
