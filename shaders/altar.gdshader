shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// The skill altar: one forged piece holding health, Q W E R, the Wrath halo, dashes and flasks.
// Everything is a distance field in HUD units (y down, x = 0 at the centre), so it stays sharp at any size.
uniform vec2 size = vec2(272.0, 64.0);
uniform sampler2D noise_t : repeat_enable, filter_linear;
uniform bool bake = false;          // true: paint only the cold iron, once, into iron_t
uniform sampler2D iron_t : repeat_disable, filter_linear_mipmap;
uniform vec4 cd = vec4(0.0);        // fraction of cooldown left: Q W E R
uniform vec4 pop = vec4(0.0);       // 1 -> 0 just after a skill is ready again
uniform float vpop = 0.0;
uniform float wrath = 0.0;
uniform float blue = 0.0;           // counter window open and E ready
uniform float hp = 1.0;
uniform float lag = 1.0;
uniform float dash = 2.0;           // whole charges plus recharge fraction
uniform int dash_max = 2;           // a third charge hangs outside the iron
uniform float flask = 3.0;
uniform float low = 0.0;            // health is low

const vec2 V_AT = vec2(0.0, 27.0);
const float V_R = 15.5;

float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
// tapered spike from a (half-width w) to a point at b
float spike(vec2 p, vec2 a, vec2 b, float w) {
	vec2 d = b - a; float l = length(d); d /= l;
	vec2 q = vec2(dot(p - a, d), abs(dot(p - a, vec2(-d.y, d.x))));
	float t = clamp(q.x / l, 0.0, 1.0);
	return max(q.y - w * (1.0 - t), max(-q.x, q.x - l));
}
// pointed arch above, blade point below
float mandorla(vec2 p, float w, float ht, float hb) {
	float h = p.y < 0.0 ? ht : hb;
	float r = (w * w + h * h) / (2.0 * w);
	return length(vec2(abs(p.x) + r - w, p.y)) - r;
}
vec2 slot_at(int i) { return i == 0 ? vec2(-62.0, 32.0) : i == 1 ? vec2(-33.0, 30.0) : i == 2 ? vec2(33.0, 30.0) : vec2(62.0, 32.0); }
float slot(vec2 p) { return mandorla(p, 11.5, 14.5, 15.5); }
float channel(vec2 p) {
	float y = p.y - 54.0 - 1.6 * (p.x * p.x) / 7000.0;
	float x = abs(p.x);
	return max(abs(y) - 3.6 * (1.0 - smoothstep(70.0, 92.0, x)), x - 91.0);
}
vec2 dash_at(int i) { return vec2(-86.0 - 10.0 * float(i), 35.0 + 2.5 * float(i)); }
vec2 vial_at(int i) { return vec2(86.0 + float(i) * 9.0, 35.0 + float(i) * 1.2); }
float shard(vec2 p) { p.x += p.y * 0.18; return mandorla(p, 3.0, 9.0, 5.5); }
float vial(vec2 p) { return min(length(p - vec2(0.0, 1.8)) - 3.1, max(abs(p.x) - 1.1, abs(p.y + 3.0) - 2.6)); }

// x: outside of the iron, y: distance into the hollows
vec2 iron(vec2 p) {
	float o = 1e3, h = 1e3;
	for (int i = 0; i < 4; i++) {
		vec2 q = p - slot_at(i);
		float s = slot(q);
		h = min(h, s);
		o = smin(o, s - 2.5, 2.0);
		o = min(o, spike(q, vec2(0.0, -14.0), vec2(0.0, -22.5), 1.9));
	}
	vec2 v = p - V_AT;
	float m = length(v) - V_R;
	h = min(h, m);
	o = smin(o, m - 3.0, 2.5);
	float c = channel(p);
	h = min(h, c);
	float x = abs(p.x);
	o = smin(o, max(abs(p.y - 54.0 - 1.6 * (p.x * p.x) / 7000.0) - 5.8 * (1.0 - smoothstep(66.0, 112.0, x)), x - 112.0), 3.5);
	// shoulders between the settings, sagging like chain
	float ar = 36.0 + 3.0 * cos(x * 0.21);
	o = smin(o, max(abs(p.y - ar) - 2.0 * (1.0 - smoothstep(70.0, 112.0, x)), x - 112.0), 3.0);
	for (int i = 0; i < 2; i++) { float s = shard(p - dash_at(i)); h = min(h, s); o = smin(o, s - 1.3, 1.2); }
	for (int i = 0; i < 3; i++) { float s = vial(p - vial_at(i)); h = min(h, s); o = smin(o, s - 1.1, 1.0); }
	return vec2(o, h);
}
// nails round the halo; returns distance, writes the nail's index from the bottom up
float nails(vec2 p, out float id) {
	vec2 v = p - V_AT;
	float a = atan(v.x, -v.y);
	float n = 15.0;
	float k = clamp(floor(a / 6.28318 * n + 0.5), -4.0, 4.0);
	float t = k / n * 6.28318;
	vec2 d = vec2(sin(t), -cos(t));
	id = 1.0 - abs(k) / 4.0;
	float l = mod(abs(k), 2.0) < 0.5 ? 9.5 : 6.5;
	return spike(v, d * (V_R + 1.5), d * (V_R + 2.0 + l), 1.55);
}
float relief(vec2 p) {
	vec2 d = iron(p);
	float t = clamp(min(-d.x, d.y) / 1.5, 0.0, 1.0);
	return sqrt(t * (2.0 - t)) * 1.5 + (texture(noise_t, p * 0.021).r - 0.5) * 0.9;
}
float icon(int i, vec2 p) {
	if (i == 0) { // Gutter Reaper: a saw-edged blade thrown forward, wind torn behind it
		vec2 q = mat2(vec2(0.62, -0.785), vec2(0.785, 0.62)) * p;  // up and to the right
		q = vec2(dot(p, normalize(vec2(0.62, -0.785))), dot(p, normalize(vec2(0.785, 0.62))));
		float t = clamp((q.x + 7.0) / 19.0, 0.0, 1.0);
		float teeth = abs(fract(q.x / 2.6) - 0.5) * 1.7 * step(0.0, q.y) * (1.0 - t);
		float b = max(abs(q.y + 0.25 * sin(q.x * 0.2)) - 2.7 * (1.0 - t * t) + teeth * 0.7, max(-q.x - 7.0, q.x - 12.0));
		b = min(b, max(abs(q.x + 7.6) - 0.8, abs(q.y) - 3.4));
		b = min(b, seg(q, vec2(-11.0, 0.0), vec2(-8.0, 0.0)) - 0.8);
		b = min(b, spike(q, vec2(5.0, 4.6), vec2(-9.0, 5.6), 0.8));
		return min(b, spike(q, vec2(3.0, -4.6), vec2(-10.0, -5.6), 0.8));
	} else if (i == 1) { // Grave Riser: three blades standing like grave crosses
		float d = 1e3;
		for (int k = -1; k <= 1; k++) {
			float f = float(k);
			vec2 q = p - vec2(f * 5.0, 9.5 - abs(f) * 1.0);
			q.x -= -q.y * f * 0.10;
			float h = 19.5 - abs(f) * 5.5;
			d = min(d, max(abs(q.x) - 1.35 * smoothstep(-h, -h + 5.0, q.y), max(q.y, -q.y - h)));
			d = min(d, max(abs(q.y + h * 0.60) - 0.75, abs(q.x) - 2.7));
		}
		return d;
	} else if (i == 2) { // Saint's Rebuke: an iron fist inside a nailed halo
		vec2 q = p - vec2(0.0, 1.0);
		float k = 1e3;
		for (int j = 0; j < 4; j++) k = min(k, length(max(abs(q - vec2(-4.2 + float(j) * 2.8, -2.2 + 0.3 * abs(float(j) - 1.4))) - vec2(0.55, 1.9), 0.0)) - 0.62);
		k = min(k, length(max(abs(q - vec2(0.0, 2.7)) - vec2(4.1, 1.5), 0.0)) - 0.9);
		k = max(k, -(seg(q, vec2(-4.0, 1.4), vec2(2.0, 1.4)) - 0.28));
		float r = length(p - vec2(0.0, -0.5)), a = atan(p.x, -p.y - 0.5);
		float ha = max(abs(r - 8.6) - 0.45, -(p.y - 4.5) - 1e3);
		float s = (fract(a / 6.28318 * 12.0) - 0.5) / 12.0 * 6.28318 * r;
		ha = min(ha, max(abs(s) - 0.7 * (1.0 - clamp((r - 8.6) / 3.0, 0.0, 1.0)), abs(r - 10.0) - 1.5));
		return min(k, max(ha, p.y - 5.5));
	} else if (i == 3) { // Engine Requiem: the spinning saw
		float r = length(p), a = atan(p.y, p.x) / 6.28318 * 9.0;
		float t = fract(a + r * 0.045);
		float b = r - 6.4 - 3.4 * t * t;
		b = max(b, 2.0 - r);
		return max(b, 0.32 - abs(r - 4.6));
	}
	// Last Rites: the sword as an inverted cross
	float d = max(abs(p.x) - 1.75 * (1.0 - smoothstep(5.0, 13.5, p.y)), max(-p.y - 8.5, p.y - 13.5));
	d = min(d, max(abs(p.y + 4.0) - 1.05 - abs(p.x) * 0.10, abs(p.x) - 7.4));
	d = min(d, length(p - vec2(0.0, -10.2)) - 1.9);
	return min(d, max(max(abs(length(p) - 11.8) - 0.35, -abs(abs(p.x) - 0.0) + 3.4), -0.0));
}
void over(inout vec4 o, vec3 c, float a) { o = vec4(mix(o.rgb, c, a), mix(o.a, 1.0, a)); }

void fragment() {
	vec2 p = UV * size - vec2(size.x * 0.5, 0.0);
	float aa = fwidth(p.x) * 0.75;
	vec4 o = vec4(0.0);
	float n = texture(noise_t, p * 0.013 + 0.2).r;
	float f = texture(noise_t, p * 0.060).r;
	if (bake) {
		vec2 d = iron(p);
		float nid; float nd = nails(p, nid);
		float body = min(d.x, nd);
		// soft grounding shadow and an ink edge, so it holds on any floor
		o.a = 0.62 * (1.0 - smoothstep(0.0, 5.5, body)) * (1.0 - smoothstep(0.0, 5.5, body));
		over(o, vec3(0.012, 0.010, 0.018), 1.0 - smoothstep(0.7 - aa, 0.7 + aa, body));
		float e = 0.35;
		float h0 = relief(p);
		vec3 N = normalize(vec3(h0 - relief(p + vec2(e, 0.0)), h0 - relief(p + vec2(0.0, e)), e * 0.9));
		vec3 L = normalize(vec3(-0.35, -0.80, 0.55));
		float lam = max(dot(N, L), 0.0);
		float sp = pow(max(dot(N, normalize(L + vec3(0.0, 0.0, 1.0))), 0.0), 26.0);
		vec3 fe = mix(vec3(0.090, 0.088, 0.112), vec3(0.185, 0.178, 0.205), f);
		fe = mix(fe, vec3(0.230, 0.095, 0.045), smoothstep(0.52, 0.70, n) * 0.75);
		fe = mix(fe, vec3(0.160, 0.012, 0.018), smoothstep(0.60, 0.66, texture(noise_t, p * vec2(0.030, 0.006) + 0.6).r) * smoothstep(38.0, 52.0, p.y) * 0.8);
		vec3 metal = fe * (0.32 + 1.75 * lam) + vec3(0.62, 0.60, 0.58) * sp * 0.75;
		metal += vec3(0.55, 0.16, 0.04) * max(dot(N, normalize(vec3(V_AT - p, 9.0))), 0.0) * exp(-length(p - V_AT) * 0.045) * 0.14;
		over(o, metal, (1.0 - smoothstep(-aa, aa, d.x)) * smoothstep(-aa, aa, d.y));
		COLOR = o;
	} else {
	o = texture(iron_t, UV);
	vec2 rv = p - V_AT;
	float near = length(rv);
	o.rgb += o.rgb * vec3(2.6, 0.9, 0.3) * wrath * exp(-near * 0.055);                       // ember light on the iron
	if (blue > 0.0) o.rgb += (o.rgb * 2.0 + 0.03 * o.a) * vec3(0.3, 0.9, 2.2) * blue * exp(-max(slot(p - slot_at(2)), 0.0) * 0.16);

	if (near > V_R && near < V_R + 26.0 && p.y < V_AT.y + 14.0) {
	float nid; float nd = nails(p, nid);
	// the halo: nails catch fire one by one as Wrath fills
	float lit = smoothstep(nid * 0.8, nid * 0.8 + 0.2, wrath);
	float nl = clamp(0.55 - nd * 0.45, 0.0, 1.0);
	vec3 nc = mix(mix(vec3(0.24, 0.12, 0.07), vec3(0.34, 0.33, 0.37), f) * (0.45 + nl), mix(vec3(0.95, 0.22, 0.03), vec3(1.0, 0.80, 0.36), nl), lit);
	float clear_ = smoothstep(V_R + 2.0, V_R + 3.4, near) * step(1.0, min(slot(p - slot_at(1)), slot(p - slot_at(2))));
	over(o, nc, (1.0 - smoothstep(-aa, aa, nd)) * clear_);
	o.rgb += vec3(0.80, 0.20, 0.03) * lit * exp(-max(nd, 0.0) * 0.75) * 0.40 * clear_;
	}

	// settings for Q W E R
	for (int i = 0; i < 4; i++) {
		vec2 q = p - slot_at(i);
		float s = slot(q);
		if (s > 11.0) continue;
		float c = cd[i], cold = step(0.0001, c), b = i == 2 ? blue : 0.0, isE = i == 2 ? 1.0 : 0.0;
		vec3 hot = mix(vec3(1.0, 0.44, 0.08), vec3(0.36, 0.68, 1.0), isE);
		vec3 deep = mix(vec3(0.36, 0.055, 0.020), vec3(0.030, 0.085, 0.230), isE);
		float lvl = mix(-14.5, 15.5, c);                       // heat climbs back up the setting
		float warm = mix(1.0, smoothstep(lvl - 0.4, lvl + 0.4, q.y), cold);
		float inside = 1.0 - smoothstep(-aa, aa, s);
		vec3 g = vec3(0.020, 0.017, 0.028);
		g += deep * warm * (cold > 0.5 ? 0.50 : 1.0) * (0.25 + 0.75 * smoothstep(-14.0, 14.0, q.y)) * (0.75 + 0.5 * f);
		g += vec3(0.10, 0.34, 0.95) * b * (0.55 + 0.45 * exp(-length(q) * 0.14));
		g *= 0.42 + 0.58 * smoothstep(0.0, -4.5, s);             // deep-set
		float k = icon(i, q * 1.02);
		g = mix(g, vec3(0.008, 0.006, 0.012), (1.0 - smoothstep(0.0, 1.5, k)) * 0.85);
		float up = clamp(0.5 - q.y * 0.045, 0.0, 1.0);
		vec3 rdy = mix(mix(hot * vec3(0.92, 0.55, 0.45), hot * 1.05 + vec3(0.0, 0.22, 0.12), up), vec3(1.0, 0.90, 0.66), smoothstep(-0.9, -0.15, k) * up * 0.8);
		rdy = mix(rdy, mix(rdy, vec3(0.86, 0.95, 1.0), 0.45), isE);
		vec3 dead = mix(vec3(0.115, 0.110, 0.140), vec3(0.24, 0.23, 0.27), smoothstep(-0.9, -0.1, k) * up);
		vec3 kc = mix(rdy, mix(dead, hot * 0.42 + dead * 0.4, warm), cold);
		kc = mix(kc, vec3(0.93, 0.98, 1.0), b * 0.85);
		g = mix(g, kc, 1.0 - smoothstep(-aa, aa, k));
		g += hot * cold * exp(-abs(q.y - lvl) * 1.5) * 0.85;
		g += (hot * 0.6 + 0.4) * pop[i] * pop[i] * 1.1;
		over(o, g, inside);
		// ready again: the shape itself rings outward once
		float ring = exp(-abs(s - (1.0 - pop[i]) * 8.0) * 1.3) * pop[i] * step(0.0, s);
		o.rgb += (hot + 0.15) * ring * 1.1;
		float rim = exp(-abs(s - 0.2) * 1.6);
		o.rgb += hot * rim * (1.0 - cold) * 0.26;
		o.rgb += vec3(0.22, 0.58, 1.25) * b * (rim * 0.9 + exp(-max(s, 0.0) * 0.42) * 0.60 * step(0.0, s));
	}

	// Wrath: the medallion fills, the sword stands in it
	vec2 v = p - V_AT;
	float m = length(v) - V_R;
	if (m < 1.0) {
		float full = step(0.999, wrath);
		float beat = full * (0.5 + 0.5 * sin(TIME * 5.0));
		float lv = mix(V_R, -V_R - 0.6, wrath) + (n - 0.5) * 2.0;
		float wet = smoothstep(lv - 0.3, lv + 0.3, v.y);
		vec3 g = vec3(0.022, 0.018, 0.028) + vec3(0.050, 0.012, 0.012) * smoothstep(0.0, V_R, v.y);
		vec3 bl = mix(vec3(0.52, 0.050, 0.030), vec3(0.20, 0.010, 0.018), smoothstep(-6.0, 14.0, v.y)) * (0.65 + 0.8 * f);
		bl = mix(bl, mix(vec3(0.95, 0.30, 0.04), vec3(1.0, 0.70, 0.22), f * 0.7 + beat * 0.4), full * (0.70 + 0.30 * beat));
		g = mix(g, bl, wet);
		g += vec3(1.0, 0.36, 0.10) * exp(-abs(v.y - lv) * 1.8) * 0.65 * step(0.005, wrath) * (1.0 - full);
		g *= 0.40 + 0.60 * smoothstep(0.0, -5.0, m);
		float k = icon(4, v * 1.02);
		g = mix(g, vec3(0.010, 0.006, 0.010), (1.0 - smoothstep(0.0, 1.4, k)) * 0.8);
		float up = clamp(0.5 - v.y * 0.04, 0.0, 1.0);
		vec3 kc = mix(mix(vec3(0.17, 0.16, 0.19), vec3(0.42, 0.40, 0.42), up * smoothstep(-1.0, -0.2, k)), vec3(0.62, 0.22, 0.10), wet * 0.6);
		kc = mix(kc, vec3(1.0, 0.95, 0.78), full);
		g = mix(g, kc, 1.0 - smoothstep(-aa, aa, k));
		g += vec3(1.0, 0.75, 0.45) * vpop * vpop;
		over(o, g, 1.0 - smoothstep(-aa, aa, m));
	}
	o.rgb += vec3(1.0, 0.45, 0.12) * exp(-abs(m - (1.0 - vpop) * 14.0) * 0.9) * vpop * step(0.0, m);

	// health: blood in an iron channel
	float c = channel(p);
	if (c < 1.0) {
		float x = (p.x + 88.0) / 176.0;
		float y = (p.y - 54.0 - 1.6 * (p.x * p.x) / 7000.0) / 3.6;
		vec3 g = vec3(0.026, 0.014, 0.020);
		g = mix(g, vec3(0.62, 0.52, 0.38), 1.0 - smoothstep(lag - 0.002, lag + 0.002, x));
		vec3 b = mix(vec3(0.66, 0.055, 0.050), vec3(0.24, 0.010, 0.020), smoothstep(-0.7, 1.0, y)) * (0.72 + 0.6 * f);
		b += vec3(0.65, 0.35, 0.30) * exp(-abs(y + 0.52) * 7.0) * (0.35 + 0.5 * smoothstep(0.4, 0.65, n));
		b *= 1.0 + low * (0.45 + 0.45 * sin(TIME * 7.0));
		g = mix(g, b, 1.0 - smoothstep(hp - 0.002, hp + 0.002, x));
		g += vec3(0.95, 0.30, 0.18) * exp(-abs(x - hp) * 260.0) * 0.7 * step(0.01, hp) * step(hp, 0.995);
		g *= 0.55 + 0.45 * smoothstep(0.0, -1.6, c);
		over(o, g, 1.0 - smoothstep(-aa, aa, c));
	}
	for (int i = 0; i < dash_max; i++) {
		vec2 q = p - dash_at(i);
		float s = shard(q);
		if (i > 1) over(o, mix(vec3(0.012, 0.010, 0.018), vec3(0.20, 0.19, 0.22), smoothstep(1.7, 0.9, s)), 1.0 - smoothstep(1.8 - aa, 1.8 + aa, s));
		if (s > 1.0) continue;
		float fl = clamp(dash - float(i), 0.0, 1.0);
		float w = smoothstep(-0.4, 0.4, q.y - mix(5.5, -9.2, fl));
		vec3 g = mix(vec3(0.024, 0.022, 0.034), mix(vec3(0.40, 0.44, 0.46), vec3(0.93, 0.92, 0.82), clamp(0.5 - q.y * 0.07, 0.0, 1.0)) * (fl > 0.99 ? 1.0 : 0.38), w);
		over(o, g * (0.55 + 0.45 * smoothstep(0.0, -1.2, s)), 1.0 - smoothstep(-aa, aa, s));
	}
	for (int i = 0; i < 3; i++) {
		vec2 q = p - vial_at(i);
		float s = vial(q);
		if (s > 1.0) continue;
		float on = step(float(i) + 0.5, flask);
		vec3 g = vec3(0.028, 0.024, 0.036);
		g = mix(g, mix(vec3(0.92, 0.34, 0.05), vec3(0.50, 0.08, 0.02), smoothstep(-2.0, 4.5, q.y)), on * smoothstep(-1.6, -1.0, q.y));
		g += vec3(0.9, 0.75, 0.55) * exp(-length(q - vec2(-1.1, 0.8)) * 1.9) * (0.15 + 0.6 * on);
		over(o, g, 1.0 - smoothstep(-aa, aa, s));
	}
	COLOR = o;
	}
}
