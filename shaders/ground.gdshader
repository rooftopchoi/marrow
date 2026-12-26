shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D noise_t : repeat_enable, filter_linear;
instance uniform vec4 tint = vec4(1.0);
instance uniform float prog = 0.0;
instance uniform int kind = 0; // 0 shock 1 crack 2 sigil 3 tele-circle 4 tele-cone 5 tele-line 6 blood 7 facing 8 hero ring 9 tele-donut 10 scorch cut
instance uniform float arg = 0.0;
float ln(float d, float w, float aa) { return 1.0 - smoothstep(w - aa * 0.5, w + aa, abs(d)); }
vec2 h2(vec2 p) { p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3))); return fract(sin(p) * 43758.5453); }
// distance to the nearest cell wall: reads as split stone
float cells(vec2 p) {
	vec2 g = floor(p), f = fract(p), mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 o = vec2(float(i), float(j));
		vec2 r = o + h2(g + o) - f;
		float d = dot(r, r);
		if (d < md) { md = d; mr = r; }
	}
	float e = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 o = vec2(float(i), float(j));
		vec2 r = o + h2(g + o) - f;
		if (dot(mr - r, mr - r) > 0.0001) e = min(e, dot(0.5 * (mr + r), normalize(r - mr)));
	}
	return e;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float ang = atan(q.x, -q.y); // 0 = forward
	float n = texture(noise_t, UV * 0.4 + tint.a * 3.0).r;
	float aa = max(fwidth(r), 0.001);
	float a = 0.0;
	vec3 c = tint.rgb;
	if (kind == 0) {
		// shock front: one thin bright lip, dust dragged out behind it
		float R = (1.0 - pow(1.0 - prog, 3.0)) * 0.95;
		float streak = texture(noise_t, vec2(ang * 0.55 + tint.a, r * 0.10)).r;
		float w = mix(0.30, 0.10, prog) * arg;
		float tail = smoothstep(R - w, R, r) * step(r, R) * (0.25 + 1.1 * smoothstep(0.35, 0.65, streak));
		float lip = ln(r - R, 0.012 + 0.020 * arg * (1.0 - prog), aa);
		float fade = 1.0 - smoothstep(0.45, 1.0, prog);
		a = max(lip * (0.6 + 0.4 * fade), tail * 0.55) * fade * step(r, 1.0);
		c = mix(tint.rgb * 0.75, vec3(1.35, 1.25, 1.1), lip * (1.0 - prog));
	} else if (kind == 1) {
		vec2 wp = q + (vec2(n, texture(noise_t, UV * 0.4 + 0.5).r) - 0.5) * 0.35;
		float e = cells(wp * (2.6 + 0.5 * arg) + tint.a * 37.0);
		float reach = smoothstep(0.98, 0.25, r + (n - 0.5) * 0.7);
		float open_ = smoothstep(0.0, 0.05, prog);
		float w = 0.055 * reach * open_;
		float core = 1.0 - smoothstep(w * 0.35, w + 0.012, e);
		float halo = (1.0 - smoothstep(0.0, 0.20, e)) * reach;
		float heat = 1.0 - smoothstep(0.02, 0.62, prog + r * 0.20);
		float gone = 1.0 - smoothstep(0.80, 1.0, prog);
		a = max(core * step(0.02, reach), max(halo * 0.45, reach * 0.40) * (0.5 + 0.5 * heat)) * gone;
		c = mix(vec3(0.008, 0.006, 0.010), mix(tint.rgb * 0.9, vec3(1.6, 1.35, 0.9), smoothstep(0.55, 1.0, heat)) * core + tint.rgb * 0.30 * halo * heat, clamp(heat * 1.4, 0.0, 1.0) * max(core, halo * 0.6));
	} else if (kind == 2) {
		float t = ang / 6.28318;
		float s1 = max(ln(r - 0.955, 0.012, aa), max(ln(r - 0.915, 0.003, aa), ln(r - 0.70, 0.006, aa)));
		float f = fract((t + TIME * 0.03) * 4.0) - 0.5;
		float cr = ln(f * r, 0.004 + 0.022 * smoothstep(0.70, 0.0, r) , aa) * step(r, 0.915);
		float fl = ln(abs(f) * r - 0.05, 0.012 * (1.0 - abs(r - 0.52) * 8.0), aa) * step(abs(r - 0.52), 0.12);
		float k = (t - TIME * 0.02) * 36.0;
		vec2 gl = vec2(fract(k) - 0.5, (r - 0.81) / 0.20);
		float hsh = fract(floor(k) * 0.6180339);
		float ru = max(ln(gl.x, 0.07, 0.06), max(ln(gl.x * 0.9 + gl.y * (hsh > 0.5 ? 0.7 : -0.7) - 0.05, 0.07, 0.06), ln(gl.y - 0.28 + hsh * 0.5, 0.05, 0.04) * step(abs(gl.x), 0.33)));
		ru *= smoothstep(0.42, 0.36, abs(gl.y)) * step(0.22, hsh) * step(abs(gl.x), 0.40);
		float glow_ = smoothstep(0.14, 0.0, abs(r - 0.93)) * 0.28 + smoothstep(1.0, 0.3, r) * 0.10;
		float draw_ = smoothstep(0.0, 0.10, prog) * (1.0 - smoothstep(0.86, 1.0, prog));
		float sweep_ = step(abs(t) * 2.0, smoothstep(0.0, 0.14, prog) * 1.02);
		a = clamp(max(max(s1, cr * 0.85), max(ru * 0.9, fl)) + glow_, 0.0, 1.0) * draw_ * sweep_ * step(r, 0.99);
		c = tint.rgb * (0.85 + 0.55 * max(s1, ru));
	} else if (kind == 3 || kind == 4 || kind == 5 || kind == 9) {
		// danger zones: same meaning everywhere, a bright rim plus a fill that arrives with the hit
		float inside, edge, fill;
		if (kind == 5) {
			vec2 ww = fwidth(q);
			inside = 1.0;
			edge = max(smoothstep(0.88 - ww.x, 0.90, abs(q.x)), smoothstep(0.985 - ww.y, 0.987, abs(q.y)));
			fill = smoothstep(prog + 0.004, prog, -q.y * 0.5 + 0.5);
		} else if (kind == 9) {
			inside = smoothstep(arg - aa, arg, r) * smoothstep(1.0, 1.0 - aa, r);
			edge = max(ln(r - arg - 0.008, 0.008, aa), smoothstep(0.982 - aa, 0.984, r));
			fill = smoothstep(aa, 0.0, r - mix(arg, 1.0, prog));
		} else {
			inside = smoothstep(1.0, 1.0 - aa, r);
			edge = smoothstep(0.970 - aa, 0.972, r);
			if (kind == 4) {
				float sd = (arg - abs(ang)) * r;
				inside *= smoothstep(-aa, aa, sd);
				edge = max(edge, 1.0 - smoothstep(0.022, 0.022 + aa * 2.0, sd));
			}
			fill = smoothstep(aa, 0.0, r - prog);
		}
		float hatch = smoothstep(0.35, 0.65, abs(fract((q.x + q.y) * 9.0 * max(1.0, 0.0)) - 0.5) * 2.0);
		float front = (kind == 5) ? 0.0 : ln(r - prog, 0.012, aa) * 0.5;
		a = inside * clamp(edge * 0.95 + front + 0.26 + 0.10 * hatch + fill * 0.26, 0.0, 0.95);
		c = mix(tint.rgb * mix(0.42, 0.85, fill), tint.rgb * 1.55 + vec3(0.10, 0.05, 0.03), max(edge, front));
	} else if (kind == 6) {
		float lob = texture(noise_t, vec2(ang * 0.10 + tint.a * 5.0, tint.a)).r;
		float e = r + (0.5 - lob) * 1.3 + (0.5 - n) * 0.5;
		float lim = 0.62 * smoothstep(0.0, 0.03, prog);
		a = smoothstep(lim, lim - 0.05, e) * 0.90;
		c = mix(tint.rgb * 0.42, tint.rgb * 0.95, smoothstep(0.48, 0.20, e));
		c += vec3(0.16, 0.10, 0.11) * smoothstep(0.62, 0.70, texture(noise_t, UV * 0.9 + tint.a).r) * smoothstep(0.40, 0.20, e); // wet shine
	} else if (kind == 7) {
		// Lost-Ark-style facing ring: bright horns in front, red wedge at the back
		float ba = smoothstep(2.23, 2.27, abs(ang)), front = smoothstep(0.98, 0.94, abs(ang));
		float hotb = arg * (0.65 + 0.35 * sin(TIME * 22.0)); // counter window: the front horn blazes
		float horn = front * ln(r - 0.93 + 0.05 * arg, 0.035 + 0.10 * arg * (1.0 - abs(ang) / 1.3), aa);
		a = max(ln(r - 0.93, 0.014, aa) * 0.7, max(horn, ba * ln(r - 0.90, 0.055, aa) * 0.75));
		c = ba > 0.5 ? vec3(1.0, 0.16, 0.10) : mix(vec3(0.35, 0.33, 0.42), mix(vec3(0.45, 0.75, 1.2), vec3(1.1, 1.45, 1.8), hotb), front);
	} else if (kind == 10) {
		// a blade's furrow: long molten cut that cools to a scar
		float side = q.x + (texture(noise_t, vec2(q.y * 0.35 + tint.a, 0.3)).r - 0.5) * 0.9 * arg;
		float taper = 1.0 - pow(abs(q.y), 3.0);
		float run = smoothstep(0.0, 0.10, prog) * 2.2 - 1.0;
		float cut = step(-q.y, run);
		float w = 0.16 * taper;
		float core = 1.0 - smoothstep(w * 0.4, w, abs(side));
		float scar = 1.0 - smoothstep(w, 0.80 * taper + 0.01, abs(side) * (0.7 + n * 0.7));
		float heat = 1.0 - smoothstep(0.05, 0.75, prog + abs(q.y) * 0.12);
		a = max(core, scar * 0.60) * cut * (1.0 - smoothstep(0.78, 1.0, prog));
		c = mix(vec3(0.008, 0.006, 0.010), mix(tint.rgb, vec3(1.7, 1.45, 1.0), smoothstep(0.6, 1.0, heat)), core * heat) + tint.rgb * 0.35 * scar * heat * heat;
	} else {
		a = ln(r - 0.92, 0.035, aa) * smoothstep(0.25, 0.32, fract(ang / 6.28318 * 4.0 + TIME * 0.2));
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
