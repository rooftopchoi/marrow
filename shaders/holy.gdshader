shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// The hero's signature shapes, one per skill. Drawn on a 2x2 plane; -Z is the front.
uniform sampler2D noise_t : repeat_enable, filter_linear;
instance uniform vec4 tint = vec4(1.0);      // a = random offset
instance uniform float prog = 0.0;
instance uniform int kind = 0;               // 0 nailed halo (E)  1 saw disc (R)  2 rip (Q, V)
instance uniform float arg = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q), ang = atan(q.x, -q.y) / 6.2831853;
	float aa = max(fwidth(r), 0.001);
	vec3 white = vec3(1.55, 1.50, 1.38), c = tint.rgb;
	float a = 0.0;
	if (kind == 0) {
		float o = 1.0 - pow(1.0 - prog, 4.0);
		float R = mix(0.22, 0.66, o), fade = 1.0 - smoothstep(0.35, 1.0, prog);
		float w = mix(0.17, 0.035, o);
		float band = 1.0 - smoothstep(w - aa, w + aa, abs(r - R));
		float n = texture(noise_t, vec2(ang * 3.0 + tint.a, r * 0.5 - prog * 0.3)).r;
		band *= smoothstep(prog * 0.62, prog * 0.62 + 0.10, n + 0.22);
		float k = fract(ang * 12.0) - 0.5, long_ = step(0.5, fract(floor(ang * 12.0) * 0.5));
		float len = mix(0.10, mix(0.20, 0.32, long_), o);
		float x = (r - R) / len;                                         // nails driven outward through the ring
		float nail = 1.0 - smoothstep(0.0, aa * 1.5, abs(k) * r * 0.52 - 0.045 * (1.0 - x) * (1.0 - prog * 0.6));
		nail *= step(-0.25, x) * step(x, 1.0);
		float glow = exp(-abs(r - R) * 9.0) * 0.45 * step(r, 1.0) * smoothstep(1.0, 0.8, r);
		float core = max(1.0 - smoothstep(w * 0.35, w * 0.6, abs(r - R)), nail * smoothstep(0.7, 0.0, x));
		a = max(max(band, nail), glow) * fade;
		c = mix(tint.rgb, white, core * (1.0 - prog * 0.7));
	} else if (kind == 1) {
		float sp = TIME * 3.4;
		float tooth = 0.875 + 0.115 * fract(ang * 18.0 + sp * 5.0);
		float in_ = 1.0 - smoothstep(tooth - aa, tooth + aa, r);
		float st = texture(noise_t, vec2(ang * 1.0 + sp, r * 1.7)).r;
		float fine = texture(noise_t, vec2(ang * 2.0 + sp * 1.4, r * 4.1 + 0.3)).r;
		float rim = smoothstep(tooth - 0.085, tooth - 0.03, r);
		float arc = smoothstep(0.50, 0.66, st) * smoothstep(0.42, 0.92, r);
		float sweep = pow(fract(ang + sp * 0.9), 3.0) * smoothstep(0.30, 0.85, r);   // the blade itself, smeared
		a = in_ * clamp(rim + arc * 0.55 + sweep * (0.55 + 0.45 * fine), 0.0, 1.0);
		a *= smoothstep(0.0, 0.07, prog) * (1.0 - smoothstep(0.94, 1.0, prog));
		c = mix(tint.rgb * mix(0.35, 1.0, fine), white, clamp(rim * (0.35 + 0.5 * arg) + smoothstep(0.80, 1.0, sweep) * 0.9, 0.0, 1.0));
	} else {
		float s = 0.5 - q.y * 0.5;                                       // 0 where the cut begins
		float run = smoothstep(0.0, 0.14, prog) * 1.02;
		float w = pow(max(sin(3.14159 * clamp(s / max(run, 0.01), 0.0, 1.0)), 0.0), 0.6) * step(s, run);
		w *= 1.0 - smoothstep(0.10, 1.0, prog) * 0.92;
		float ax = max(fwidth(q.x), 0.002), x = abs(q.x);
		float n = texture(noise_t, vec2(s * 0.7 + tint.a, q.x * 0.35 + tint.a)).r;
		float f = texture(noise_t, vec2(s * 0.25 - prog * 0.2, q.x * 1.6 + tint.a)).r;
		float body = 1.0 - smoothstep(w * 0.55, w * 0.95 + ax, x + (n - 0.5) * 0.75 * w * (0.4 + prog));
		float core = 1.0 - smoothstep(w * 0.16, w * 0.16 + ax * 1.5, x);
		a = max(body * mix(0.35, 0.95, smoothstep(0.35, 0.60, f)), core) * step(0.01, w) * (1.0 - smoothstep(0.7, 1.0, prog));
		c = mix(mix(tint.rgb * 0.35, tint.rgb * 1.1, smoothstep(0.9, 0.1, x / max(w, 0.01)) * (0.4 + f)), white, core);
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
