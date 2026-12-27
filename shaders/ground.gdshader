shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "lamp.gdshaderinc"
// Everything drawn on the ground. Ink, bone white, and red only where it is about to hurt.
uniform sampler2D noise_t : repeat_enable, filter_linear;
uniform vec4 safe[2];                  // the candle rings while the lights are out: x, z, radius
instance uniform vec4 tint = vec4(1.0);
instance uniform float prog = 0.0;
instance uniform int kind = 0; // 0 shock 1 crack 2 rings 3 tele-circle 4 tele-cone 5 tele-line 6 blot 7 facing 8 candle ring 9 tele-donut 10 gash 11 lights out 12 heartbeat 13 the way through it
instance uniform float arg = 0.0;
const float GAP = 0.40;                // half the gap in a heartbeat, in radians. The same as Heart.GAP
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
// a row of teeth standing on a line. u runs along it in teeth, d is metres in from the line, l how long they are
float teeth(float u, float d, float l) {
	float i = floor(u), long_ = l * (0.62 + 0.38 * h1(i + 3.0));
	return step(abs(fract(u) - 0.5) * 2.0, 0.92 * (1.0 - d / long_)) * step(d, long_);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float ang = atan(q.x, -q.y); // 0 = forward
	float m = length(MODEL_MATRIX[0].xyz);                 // metres per unit
	float px = (fwidth(wp.x) + fwidth(wp.z)) * 0.5;
	float n = texture(noise_t, wp.xz * 0.35 + tint.a).r;
	float aa = max(fwidth(r), 0.001);
	float a = 0.0;
	vec3 t = lin(tint.rgb), c = t;
	if (kind == 0) {
		// shock: a white band with a coloured inside and black spikes thrown off it
		float o = 1.0 - pow(1.0 - prog, 3.0);
		float R = o * 0.84, w = mix(0.24, 0.015, o) * arg + 0.008;
		float gone = step(prog * 1.3 - 0.3, texture(noise_t, vec2(ang * 0.9 + tint.a, 0.3)).r);
		float body = step(R - w, r) * step(r, R);
		float k = 30.0;
		float sp = teeth(ang / 6.2831853 * k + tint.a * 9.0, r - R, 0.16 * (1.0 - o * 0.6)) * step(R, r);
		float pen = max(ln(r - R + w, 0.022 / m, aa), sp);
		a = max(body, pen) * gone * step(r, 1.0);
		c = mix(mix(t, CREAM, step(R - w * 0.5, r)), INK, pen * (1.0 - step(R - w * 0.98, r) * step(r, R)));
	} else if (kind == 1) {
		vec2 id;
		float v = cracks(q * m * 1.35 + tint.a * 40.0, id) / 1.35;
		float reach = 1.0 - smoothstep(0.50, 1.0, r + (n - 0.5) * 0.5);
		float w = 0.095 * reach * smoothstep(0.0, 0.05, prog) * (1.0 - smoothstep(0.75, 1.0, prog));
		a = (1.0 - smoothstep(w, w + px, v)) * step(0.02, reach);
		c = mix(INK, mix(t, CREAM, step(prog, 0.10)), step(v, w * 0.45) * step(prog, 0.30));
	} else if (kind == 2) {
		// growth rings of a tooth, and a cross where the grave goes
		float draw_ = step(abs(ang) / 3.14159, smoothstep(0.0, 0.18, prog) * 1.02) * step(prog, 0.95);
		float wob = (texture(noise_t, vec2(ang * 0.32 + tint.a, 0.7)).r - 0.5) * 0.10;
		float e = r + wob;
		float ring_ = max(ln(e - 0.90, 0.055 / sqrt(m), aa), ln(e - 0.72, 0.022 / sqrt(m), aa));
		ring_ = max(ring_, ln(e - 0.55, 0.018 / sqrt(m), aa) * step(0.35, fract(ang * 3.0 + tint.a)));
		float cr = max(step(abs(q.x), 0.045) * step(abs(q.y + 0.02), 0.36), step(abs(q.y + 0.10), 0.045) * step(abs(q.x), 0.20));
		float out_ = max(max(ln(e - 0.90, 0.10 / sqrt(m), aa), ln(e - 0.72, 0.06 / sqrt(m), aa)), max(step(abs(q.x), 0.085) * step(abs(q.y + 0.02), 0.40), step(abs(q.y + 0.10), 0.085) * step(abs(q.x), 0.24)));
		a = max(max(ring_, cr), out_) * draw_ * step(r, 1.0);
		c = mix(INK, t, max(ring_, cr));
	} else if (kind == 3 || kind == 4 || kind == 5 || kind == 9) {
		// danger: a mouth. White lip, white teeth pointing in, red scratches inside, and solid red that arrives with the hit
		float d, sweep, bite;                               // metres inside the edge; when the red gets here; teeth
		float l = clamp(m * 0.26, 0.10, 0.95);
		if (kind == 5) {
			float len = length(MODEL_MATRIX[2].xyz);
			d = min((1.0 - abs(q.x)) * m, (1.0 - abs(q.y)) * len);
			sweep = 0.5 - q.y * 0.5;
			bite = teeth(q.y * len * 2.6 + step(0.0, q.x) * 0.5, (1.0 - abs(q.x)) * m, min(l * 1.5, m * 0.62)) * step(0.3, m);
		} else if (kind == 9) {
			d = min(r - arg, 1.0 - r) * m;
			sweep = (r - arg) / (1.0 - arg);
			float cnt = 62.0;
			bite = max(teeth(ang / 6.2831853 * cnt, (1.0 - r) * m, 0.8), teeth(ang / 6.2831853 * 34.0, (r - arg) * m, 0.6) * step(arg, r));
		} else {
			d = (1.0 - r) * m;
			float cnt = max(14.0, floor(m * 13.0));
			bite = teeth(ang / 6.2831853 * min(cnt, 90.0), d, l);
			if (kind == 4) d = min(d, (arg - abs(ang)) * r * m);
			sweep = r;
		}
		float edge_w = min(0.10, m * 0.42);
		float in_ = smoothstep(-px, px, d);
		float edge = 1.0 - smoothstep(edge_w - px, edge_w, d);
		float hatch = step(0.5, fract((wp.x - wp.z) * 1.7));
		float full = step(sweep, prog);
		float white = max(edge, bite);
		float pen = ln(d - edge_w, 0.022, px) * (1.0 - bite);
		a = in_ * max(max(white, pen), max(full, hatch * 0.86));
		c = mix(RED * mix(0.42, 1.0, full), INK, pen);
		c = mix(c, CREAM, white * (1.0 - pen));
		if (kind == 5 && m < 0.3) c = mix(RED, CREAM, step(abs(q.x), 0.35) * full);                  // a bolt's path is only a line
	} else if (kind == 12) {
		// a heartbeat going out: a ring of teeth with one way through. tint.a 0: it has not left yet
		float w = (1.0 - arg) * m, side = (abs(ang) - GAP) * r * m;
		float d = min(min((r - arg) * m, (1.0 - r) * m), side);
		float bite = teeth(ang / 6.2831853 * 72.0, (1.0 - r) * m, w * 0.62);
		float in_ = smoothstep(-px, px, d);
		float white = max(1.0 - smoothstep(0.09 - px, 0.09, d), bite);
		float full = max(step(0.5, tint.a), step((r - arg) / (1.0 - arg), prog));
		float hatch = step(0.5, fract((wp.x - wp.z) * 1.7));
		float pen = ln(d - 0.09, 0.022, px) * (1.0 - bite);
		a = in_ * max(max(white, pen), max(full, hatch * 0.86));
		c = mix(mix(RED * mix(0.42, 1.0, full), INK, pen), CREAM, white * (1.0 - pen));
		float rim = step(-0.05, (r - arg) * m) * step(-0.05, (1.0 - r) * m) * step(-0.05, side);    // ink round all of it
		c = mix(INK, c, in_);
		a = max(a, rim * (1.0 - in_));
	} else if (kind == 13) {
		// and where that is: two chalk lines in lamp yellow, with arrows between them
		float side = (abs(ang) - GAP) * r * m, out_ = r * m;
		float on = step(2.6, out_) * step(r, min(1.0, prog * 7.0)) * step(prog, 0.97);
		float dash_ = step(fract(out_ * 0.62), 0.74);
		float across = abs(ang) * r * m;
		float v = fract((out_ + across * 0.9) * 0.42 - prog * 2.0);
		float arrow = step(v, 0.16) * step(across, 0.62), arrow_o = step(v, 0.22) * step(0.94, v + 1.0 - step(v, 0.22)) * step(across, 0.72);
		float chalk = max(ln(side, 0.075, px) * dash_, arrow);
		a = on * max(max(ln(side, 0.135, px) * step(fract(out_ * 0.62 + 0.03), 0.80), arrow_o), chalk);
		c = mix(INK, t, chalk);
	} else if (kind == 11) {
		// the god's nerves, once nobody is looking: red veins over everything the candles do not reach
		float far = 1e3;
		for (int i = 0; i < 2; i++) far = min(far, length(wp.xz - safe[i].xy) - safe[i].z);
		float v = texture(noise_t, wp.xz * 0.055 + vec2(TIME * 0.016, 0.0)).r * 1.5 + texture(noise_t, wp.xz * 0.15 - vec2(0.0, TIME * 0.02)).r * 0.40;
		float w = fwidth(v * 5.0) + 0.001;
		float e = abs(fract(v * 5.0 - TIME * 0.35) - 0.5);
		float th = mix(0.055, 0.34, pow(prog, 5.0)) + 0.02 * sin(TIME * 9.0);
		float near = step(0.0, far + (n - 0.5) * 0.4);
		float core = 1.0 - smoothstep(th * 0.5 - w, th * 0.5, e), skin = 1.0 - smoothstep(th - w, th, e);
		float in_time = step(1.0 - smoothstep(0.0, 0.14, prog), n + 0.2);
		a = near * in_time * mix(0.80 * smoothstep(0.0, 0.12, prog), 1.0, skin);
		c = mix(INK, mix(RED * 0.36, RED, core), skin);
	} else if (kind == 6) {
		// a blot, with drops thrown clear of it
		float lob = texture(noise_t, vec2(ang * 0.16 + tint.a * 5.0, tint.a)).r;
		float e = r + (0.5 - lob) * 1.5 - 0.50 * smoothstep(0.0, 0.05, prog);
		vec2 g = floor(q * 5.0 + tint.a * 7.0), f = fract(q * 5.0 + tint.a * 7.0) - 0.5;
		float drop_ = length(f - (h2(g) - 0.5) * 0.5) - 0.30 * h1(g.x * 7.0 + g.y) * step(0.62, h1(g.y * 3.0 + g.x));
		a = max(step(e, 0.0), step(drop_, 0.0) * step(r, 0.95));
		c = mix(t, INK, step(-0.10, e));
	} else if (kind == 7) {
		// which way it faces: an ink ring, blue teeth in front, a red-brown wedge behind
		float ba = step(2.25, abs(ang)), front = step(abs(ang), 0.96);
		float blink = arg * (0.75 + 0.25 * step(0.0, sin(TIME * 24.0)));
		float R = 0.93;
		float horn = front * ln(r - R + 0.05 * arg, 0.030 + 0.11 * blink * (1.0 - abs(ang) / 1.3), aa);
		horn = max(horn, front * arg * teeth(ang * 6.0, R - 0.08 - r, 0.34) * step(r, R));
		float back = ba * ln(r - 0.90, 0.050, aa);
		float out_ = max(front * ln(r - R + 0.05 * arg, 0.052 + 0.11 * blink * (1.0 - abs(ang) / 1.3), aa), ba * ln(r - 0.90, 0.072, aa));
		a = max(ln(r - R, 0.014, aa), max(out_, max(horn, back)));
		c = mix(INK, vec3(0.72, 0.47, 0.09), back);
		c = mix(c, mix(vec3(0.55, 0.50, 0.40), vec3(0.050, 0.527, 1.0), arg), horn);
	} else if (kind == 10) {
		// what the spade leaves behind: a trench
		float len = length(MODEL_MATRIX[2].xyz);
		float side = (q.x + (texture(noise_t, vec2(q.y * len * 0.12 + tint.a, 0.3)).r - 0.5) * 0.9 * arg) * m;
		float taper = 1.0 - pow(abs(q.y), 3.0);
		float run = smoothstep(0.0, 0.10, prog) * 2.2 - 1.0;
		float jag = 0.75 + 0.5 * texture(noise_t, vec2(q.y * len * 0.8, tint.a)).r;
		float w = 0.20 * m * taper * jag * (1.0 - smoothstep(0.60, 1.0, prog));
		a = step(-q.y, run) * smoothstep(w + px, w, abs(side));
		c = mix(INK, mix(t, CREAM, step(prog, 0.12)), step(abs(side), w * 0.50) * step(prog, 0.38));
	} else {
		a = max(ln(r - 0.95, 0.030, aa), ln(r - 0.86, 0.014, aa));
		c = mix(t, INK, 0.0);
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
