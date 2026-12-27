shader_type canvas_item;
render_mode unshaded;
#include "plate.gdshaderinc"
// Health over a row of five plates, teeth for the dashes, bottles for the flasks. Positions match Altar.AT.
uniform vec2 size = vec2(272.0, 64.0);
uniform vec4 cd;
uniform vec4 pop;
uniform float vpop = 0.0;
uniform float wrath = 0.0;
uniform float blue = 0.0;
uniform float hp = 1.0;
uniform float lag = 1.0;
uniform float dash = 2.0;
uniform float dash_max = 2.0;
uniform vec3 flask = vec3(1.0);
uniform vec4 more;                      // 1: press it again. 2: now
uniform float low = 0.0;
const float AT[5] = {-60.0, -30.0, 0.0, 30.0, 60.0};
const float ROW = 42.0;
// splinters behind a plate that wants to be pressed
float burst(vec2 q, float r, float seed) {
	float a = atan(q.y, q.x) / 6.28318 * 15.0 + seed;
	float i = floor(a), f = abs(fract(a) - 0.5) * 2.0;
	return length(q) - mix(r * (0.80 + 0.35 * fract(sin(i * 12.9 + seed) * 437.5)), r * 0.62, f);
}
float icon(int i, vec2 q) {
	if (i == 0) {                                                       // one long cut
		vec2 e = q - vec2(1.5, 0.5);
		return max(length(e - vec2(1.6, 1.6)) - 9.0, 8.4 - length(e - vec2(6.0, 5.4)));
	}
	if (i == 1) {                                                       // ribs coming up
		float d = 1e3;
		for (int j = -1; j <= 1; j++) {
			float h = j == 0 ? 13.0 : 8.6;
			vec2 e = q - vec2(float(j) * 5.0, 6.6);
			d = min(d, max(abs(e.x + float(j) * e.y * 0.06) - 2.7 * clamp(1.0 + e.y / h, 0.0, 1.0), max(e.y, -e.y - h)));
		}
		return d;
	}
	if (i == 2) {                                                       // the lantern
		float d = cutbox(q - vec2(0.0, 1.8), vec2(4.6, 5.0), 1.6);
		d = max(d, -box(q - vec2(0.0, 1.6), vec2(0.7, 6.0)) * step(abs(q.y - 1.6), 3.6));
		d = min(d, max(abs(q.x) - 6.0 * clamp((q.y + 8.2) / 3.4, 0.0, 1.0), max(q.y + 4.4, -q.y - 8.2)));
		return min(d, max(abs(length(q - vec2(0.0, -8.0)) - 2.0) - 0.7, q.y + 8.0));
	}
	if (i == 3) {                                                       // round and round
		float d = 1e3;
		for (int j = 0; j < 2; j++) {
			vec2 e = j == 0 ? q : -q;
			d = min(d, max(max(length(e) - 8.6, 7.0 - length(e - vec2(1.4, 3.2))), -e.y * 1.0 - e.x * 0.25 - 0.4 + 0.0) );
		}
		return d;
	}
	float d = max(box(q - vec2(0.0, 1.6), vec2(5.8, 6.6)), 0.0);        // a stone with a cross on it
	d = min(max(abs(q.x) - 5.8, max(q.y - 8.2, -q.y - 2.6)), length(q - vec2(0.0, -2.6)) - 5.8);
	return max(d, -min(box(q - vec2(0.0, 0.6), vec2(1.1, 5.4)), box(q - vec2(0.0, -1.2), vec2(3.4, 1.1))));
}
void fragment() {
	vec2 p = UV * size;
	float aa = fwidth(p.x);
	float cx = size.x * 0.5;
	vec4 c = vec4(0.0);
	float full = step(0.999, wrath);
	for (int i = 0; i < 5; i++) {
		float rest = i < 4 ? cd[i] : 0.0, pp = i < 4 ? pop[i] : vpop;
		vec2 q = (p - vec2(cx + AT[i], ROW)) / (1.0 + pp * 0.20);
		if (i == 2 && blue > 0.0) {
			put(c, INK, fill(burst(q, 24.0 * blue, 2.0) - 1.4, aa));
			put(c, BLUE, fill(burst(q, 24.0 * blue, 2.0), aa));
			put(c, vec3(1.0), fill(burst(q, 18.5 * blue, 5.0), aa));
		}
		if (i == 4 && full + vpop > 0.0) {
			float s = 21.0 + 1.6 * sin(TIME * 6.0) + vpop * 5.0;
			put(c, INK, fill(burst(q, s, floor(TIME * 7.0)) - 1.4, aa));
			put(c, FLAME, fill(burst(q, s, floor(TIME * 7.0)), aa));
		}
		float mo = i < 4 ? more[i] : 0.0;
		if (mo > 0.5) {
			float s = (mo > 1.5 ? 25.0 : 18.5) + 1.2 * sin(TIME * 12.0), sd = floor(TIME * (mo > 1.5 ? 16.0 : 7.0));
			put(c, INK, fill(burst(q, s, sd) - 1.4, aa));
			put(c, mo > 1.5 ? vec3(1.0) : YEL, fill(burst(q, s, sd), aa));
		}
		float d = cutbox(q, vec2(12.6), 4.4);
		put(c, INK, fill(d - 1.2, aa));
		put(c, mo > 0.5 ? YEL : BONE, fill(d, aa));
		vec3 k = i == 2 ? vec3(0.055, 0.302, 0.451) : PLATE;
		vec3 ic = i == 2 ? vec3(0.561, 0.878, 1.0) : BONE;
		if (i == 4) {                                                    // fills like a grave does
			float lev = 11.0 - 22.0 * wrath + sin(q.x * 0.9 + TIME * 3.0) * 0.7 * (1.0 - full);
			k = q.y > lev ? (full > 0.5 ? vec3(0.62, 0.10, 0.08) : vec3(0.42, 0.075, 0.075)) : PLATE;
			k = mix(k, YEL, step(abs(q.y - lev), 0.6) * step(0.02, wrath) * (1.0 - full));
			ic = full > 0.5 ? FLAME : mix(BONE, PLATE, 0.35);
		}
		if (i == 1) k = mix(k, BLOOD * 0.55, step(6.6, q.y));
		if (rest > 0.0) { k = mix(k, INK, 0.45); ic = mix(ic, PLATE, 0.66); }
		if (mo > 1.5) { k = YEL; ic = INK; }
		k = mix(k, ic, fill(icon(i, q), aa));
		float down = 11.4 - 22.8 * (1.0 - rest);                         // red scratches, rubbed out from the top as it comes back
		if (rest > 0.0) k = mix(k, BLOOD, step(-down, -q.y + 0.0) * step(0.62, fract((q.y + q.x * 0.35) * 0.30)) * step(-11.4, q.y));
		k = mix(k, vec3(1.0), pp * 0.85);
		put(c, k, fill(d + 1.4, aa));
	}
	// dashes: teeth
	for (int i = 0; i < int(dash_max); i++) {
		vec2 o = p - vec2(cx - 92.0 + (float(i) - (dash_max - 1.0) * 0.5) * 13.0, ROW - 2.0);
		float w = mix(5.6, 3.9, smoothstep(-6.0, 7.0, o.y));
		float d = max(max(abs(o.x) - w, abs(o.y + 0.6 * cos(o.x * 1.3)) - 7.4), length(o * vec2(1.0, 0.72)) - 6.6);
		d = max(d, -(length(o - vec2(0.0, 8.6)) - 2.5));
		float f = clamp(dash - float(i), 0.0, 1.0);
		put(c, INK, fill(d - 1.4, aa));
		put(c, f >= 1.0 ? BONE : (o.y > 7.4 - 14.8 * f ? mix(BONE, PLATE, 0.62) : PLATE), fill(d, aa));
		if (f >= 1.0) put(c, INK, fill(seg(o, vec2(3.4, 0.0), vec2(2.6, 5.0)) - 0.35, aa) * 0.7);
	}
	// flasks: bottles
	for (int i = 0; i < 3; i++) {
		vec2 o = p - vec2(cx + 95.0 + (float(i) - 1.0) * 11.6, ROW - 1.0);
		float d = min(cutbox(o - vec2(0.0, 1.8), vec2(4.3, 5.2), 2.6), box(o - vec2(0.0, -5.4), vec2(1.7, 2.6)));
		bool on = flask[i] > 0.5;
		put(c, INK, fill(d - 1.4, aa));
		put(c, on ? (o.y < -5.6 ? BONE : YEL) : PLATE, fill(d, aa));
		if (on) put(c, vec3(1.0, 0.95, 0.75), fill(seg(o, vec2(-2.2, 0.4), vec2(-2.2, 4.0)) - 0.6, aa));
	}
	bar(c, p, 33.0, size.x - 33.0, 16.0, 5.2, hp, lag, low > 0.0 && fract(TIME * 2.5) < 0.5 ? vec3(1.0, 0.36, 0.26) : BLOOD, INK, aa);
	COLOR = c;
}
