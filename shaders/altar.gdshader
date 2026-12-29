shader_type canvas_item;
render_mode unshaded;
#include "plate.gdshaderinc"
#include "icons.gdshaderinc"
// Health over a row of five plates, teeth for the dashes, bottles for the flasks. Positions match Altar.AT.
uniform vec2 size = vec2(304.0, 64.0);
uniform float cd[6];
uniform float pop[6];
uniform int who[6];                     // which skill lies in each place: Q W E R F V
uniform float vpop = 0.0;
uniform float wrath = 0.0;
uniform float blue = 0.0;
uniform float hp = 1.0;
uniform float lag = 1.0;
uniform float dash = 2.0;
uniform float dash_max = 2.0;
uniform vec3 flask = vec3(1.0);
uniform float dig = 0.0;                // 1: the hammer is in the ground, held. 2: let go now
uniform float low = 0.0;
uniform int lifted = -1;                // whose icon the player has in his hand: 0-5 the plates from the left, 6 the dash, 7-9 the bottles
uniform int onto = -1;                  // and what he holds it over
const float AT[6] = {-75.0, -45.0, -15.0, 15.0, 45.0, 75.0};
const float ROW = 42.0;
const float SIDE = 110.0;
// splinters behind a plate that wants to be pressed
float burst(vec2 q, float r, float seed) {
	float a = atan(q.y, q.x) / 6.28318 * 15.0 + seed;
	float i = floor(a), f = abs(fract(a) - 0.5) * 2.0;
	return length(q) - mix(r * (0.80 + 0.35 * fract(sin(i * 12.9 + seed) * 437.5)), r * 0.62, f);
}
void fragment() {
	vec2 p = UV * size;
	float aa = fwidth(p.x);
	float cx = size.x * 0.5;
	vec4 c = vec4(0.0);
	float full = step(0.999, wrath);
	// what is behind the plates, and may reach under the next one: E when it is time to counter, F while he holds it, V when it is full
	vec2 qe = vec2(99.0), qf = vec2(99.0), qv = vec2(99.0);
	for (int at = 0; at < 6; at++) {
		vec2 q = p - vec2(cx + AT[at], ROW);
		if (who[at] == 2) qe = q / (1.0 + pop[at] * 0.20);
		else if (who[at] == 4) qf = q / (1.0 + pop[at] * 0.20);
		else if (who[at] == 5) qv = q / (1.0 + vpop * 0.20);
		if (at == onto) {
			float d = cutbox(q, vec2(12.6), 4.4);
			put(c, INK, fill(d - 3.8, aa));
			put(c, YEL, fill(d - 2.6, aa));
		}
	}
	{
		if (blue > 0.0) {
			vec2 q = qe;
			put(c, INK, fill(burst(q, 24.0 * blue, 2.0) - 1.4, aa));
			put(c, BLUE, fill(burst(q, 24.0 * blue, 2.0), aa));
			put(c, vec3(1.0), fill(burst(q, 18.5 * blue, 5.0), aa));
		}
		if (full + vpop > 0.0) {
			vec2 q = qv;
			float s = 21.0 + 1.6 * sin(TIME * 6.0) + vpop * 5.0;
			put(c, INK, fill(burst(q, s, floor(TIME * 7.0)) - 1.4, aa));
			put(c, FLAME, fill(burst(q, s, floor(TIME * 7.0)), aa));
		}
		if (dig > 0.5) {
			vec2 q = qf;
			float mo = dig;
			float s = (mo > 1.5 ? 25.0 : 18.5) + 1.2 * sin(TIME * 12.0), sd = floor(TIME * (mo > 1.5 ? 16.0 : 7.0));
			put(c, INK, fill(burst(q, s, sd) - 1.4, aa));
			put(c, mo > 1.5 ? vec3(1.0) : YEL, fill(burst(q, s, sd), aa));
		}
	}
	{                                                                    // the plate this pixel is on, and no other: icons are dear
		int at = clamp(int(floor((p.x - cx) / 30.0)) + 3, 0, 5), i = who[at];
		float rest = i < 5 ? cd[at] : 0.0, pp = i < 5 ? pop[at] : vpop, mo = i == 4 ? dig : 0.0;
		vec2 q = (p - vec2(cx + AT[at], ROW)) / (1.0 + pp * 0.20);
		float d = cutbox(q, vec2(12.6), 4.4);
		put(c, INK, fill(d - 1.2, aa));
		put(c, mo > 0.5 ? YEL : BONE, fill(d, aa));
		vec3 k = i == 2 ? vec3(0.055, 0.302, 0.451) : PLATE;
		vec3 ic = i == 2 ? vec3(0.561, 0.878, 1.0) : BONE;
		if (i == 5) {                                                    // fills like a grave does
			float lev = 11.0 - 22.0 * wrath + sin(q.x * 0.9 + TIME * 3.0) * 0.7 * (1.0 - full);
			k = q.y > lev ? (full > 0.5 ? vec3(0.62, 0.10, 0.08) : vec3(0.42, 0.075, 0.075)) : PLATE;
			k = mix(k, YEL, step(abs(q.y - lev), 0.6) * step(0.02, wrath) * (1.0 - full));
			ic = full > 0.5 ? FLAME : mix(BONE, PLATE, 0.35);
		}
		if (i == 1) k = mix(k, BLOOD * 0.55, step(6.6, q.y));
		if (rest > 0.0) { k = mix(k, INK, 0.45); ic = mix(ic, PLATE, 0.66); }
		if (mo > 1.5) { k = YEL; ic = INK; }
		if (at == lifted) ic = mix(ic, PLATE, 0.80);
		k = mix(k, ic, fill(icon(i, q), aa));
		float down = 11.4 - 22.8 * (1.0 - rest);                         // red scratches, rubbed out from the top as it comes back
		if (rest > 0.0) k = mix(k, BLOOD, step(-down, -q.y + 0.0) * step(0.62, fract((q.y + q.x * 0.35) * 0.30)) * step(-11.4, q.y));
		k = mix(k, vec3(1.0), pp * 0.85);
		put(c, k, fill(d + 1.4, aa));
	}
	// dashes: teeth
	for (int i = 0; i < int(dash_max); i++) {
		vec2 o = p - vec2(cx - SIDE + (float(i) - (dash_max - 1.0) * 0.5) * 13.0, ROW - 2.0);
		float d = tooth(o);
		float f = clamp(dash - float(i), 0.0, 1.0);
		if (onto == 6) put(c, YEL, fill(d - 2.8, aa));
		put(c, INK, fill(d - 1.4, aa));
		put(c, f >= 1.0 ? BONE : (o.y > 7.4 - 14.8 * f ? mix(BONE, PLATE, 0.62) : PLATE), fill(d, aa));
		if (f >= 1.0) put(c, INK, fill(seg(o, vec2(3.4, 0.0), vec2(2.6, 5.0)) - 0.35, aa) * 0.7);
	}
	// flasks: bottles
	for (int i = 0; i < 3; i++) {
		vec2 o = p - vec2(cx + SIDE + (float(i) - 1.0) * 11.6, ROW - 1.0);
		float d = bottle(o);
		bool on = flask[i] > 0.5;
		if (onto == 7 + i) put(c, vec3(1.0), fill(d - 2.6, aa));
		put(c, INK, fill(d - 1.4, aa));
		put(c, on ? (o.y < -5.6 ? BONE : YEL) : PLATE, fill(d, aa));
		if (on) put(c, vec3(1.0, 0.95, 0.75), fill(seg(o, vec2(-2.2, 0.4), vec2(-2.2, 4.0)) - 0.6, aa));
	}
	bar(c, p, 33.0, size.x - 33.0, 16.0, 5.2, hp, lag, low > 0.0 && fract(TIME * 2.5) < 0.5 ? vec3(1.0, 0.36, 0.26) : BLOOD, INK, aa);
	COLOR = c;
}
