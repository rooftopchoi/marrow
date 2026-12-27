shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Forged iron around any rectangle: kind 0 is a panel, kind 1 a tapered channel of liquid (see scripts/forge.gd).
uniform int kind = 0;
uniform vec2 size = vec2(200.0, 40.0);   // whole control, in HUD units
uniform float pad = 9.0;                 // room round the inner rectangle for iron, thorns and shadow
uniform int thorns = 2;                  // 0 none, 1 corners only, 2 corners and the middle of each long side
uniform float hollow = 0.0;              // 1 leaves the inside empty
uniform sampler2D noise_t : repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(0.0);        // panel: rim colour, a = strength
uniform float value = 1.0;
uniform float lag = 1.0;
uniform vec3 deep : source_color = vec3(0.30, 0.02, 0.03);
uniform vec3 fill : source_color = vec3(0.75, 0.10, 0.08);
uniform vec3 under : source_color = vec3(0.04, 0.03, 0.05);

float spike(vec2 p, vec2 a, vec2 b, float w) {
	vec2 d = b - a; float l = length(d); d /= l;
	vec2 q = vec2(dot(p - a, d), abs(dot(p - a, vec2(-d.y, d.x))));
	return max(q.y - w * (1.0 - clamp(q.x / l, 0.0, 1.0)), max(-q.x, q.x - l));
}
vec2 iron(vec2 p) {                      // x outside of the iron, y distance into the hollow
	vec2 h = size * 0.5 - pad;
	p = abs(p);
	if (kind == 1) {
		float taper = 1.0 - smoothstep(h.x - h.y * 2.4, h.x + h.y * 1.2, p.x);
		float c = max(p.y - h.y * min(1.0, taper * 1.25), p.x - h.x);
		float o = max(p.y - (h.y + 2.3) * (1.0 - smoothstep(h.x - h.y * 1.4, h.x + pad, p.x)), p.x - h.x - pad + 1.0);
		return vec2(o, c);
	}
	vec2 q = p - h;
	float box = max(q.x, q.y);
	float bite = 5.0 - length(q);                       // corners scooped like a reliquary door
	float c = max(box, bite);
	float o = max(box, bite - 2.6) - 2.6;
	if (thorns > 0) o = min(o, spike(p, h - 3.4, h + 6.5, 2.2));
	if (thorns > 1) o = min(o, spike(p, vec2(0.0, h.y + 1.5), vec2(0.0, h.y + 6.5), 3.0));
	return vec2(o, c);
}
float relief(vec2 p) {
	vec2 d = iron(p);
	float t = clamp(min(-d.x, d.y) / 1.2, 0.0, 1.0);
	return sqrt(t * (2.0 - t)) * 1.3 + (texture(noise_t, p * 0.021).r - 0.5) * 0.9;
}
void over(inout vec4 o, vec3 c, float a) { o = vec4(mix(o.rgb, c, a), mix(o.a, 1.0, a)); }
void fragment() {
	vec2 p = UV * size - size * 0.5;
	float aa = fwidth(p.x) * 0.75;
	vec2 d = iron(p);
	vec4 o = vec4(0.0);
	float n = texture(noise_t, p * 0.011 + 0.2).r;
	float f = texture(noise_t, p * 0.060).r;
	float sh = 1.0 - smoothstep(0.0, 5.0, d.x);
	o.a = 0.6 * sh * sh * (1.0 - hollow);
	over(o, vec3(0.012, 0.010, 0.018), (1.0 - smoothstep(0.7 - aa, 0.7 + aa, d.x)) * (1.0 - hollow));
	if (d.x < 1.0 && d.y > -1.0) {
		float e = 0.35, h0 = relief(p);
		vec3 N = normalize(vec3(h0 - relief(p + vec2(e, 0.0)), h0 - relief(p + vec2(0.0, e)), e * 0.9));
		vec3 L = normalize(vec3(-0.35, -0.80, 0.55));
		float lam = max(dot(N, L), 0.0), sp = pow(max(dot(N, normalize(L + vec3(0.0, 0.0, 1.0))), 0.0), 26.0);
		vec3 fe = mix(vec3(0.090, 0.088, 0.112), vec3(0.185, 0.178, 0.205), f);
		fe = mix(fe, vec3(0.230, 0.095, 0.045), smoothstep(0.52, 0.70, n) * 0.75);
		vec3 metal = fe * (0.32 + 1.75 * lam) + vec3(0.62, 0.60, 0.58) * sp * 0.75;
		metal = mix(metal, tint.rgb * (0.25 + 1.1 * lam + sp), tint.a * 0.65);
		over(o, metal, (1.0 - smoothstep(-aa, aa, d.x)) * smoothstep(-aa, aa, d.y));
	}
	if (d.y < 1.0) {
		vec2 h = size * 0.5 - pad;
		vec3 g;
		if (kind == 1) {
			float x = (p.x + h.x) / (2.0 * h.x), y = p.y / h.y;
			g = mix(under, vec3(0.62, 0.52, 0.38), 1.0 - smoothstep(lag - 0.001, lag + 0.001, x));
			vec3 b = mix(fill, deep, smoothstep(-0.7, 1.0, y)) * (0.72 + 0.6 * f);
			b += (fill * 0.6 + 0.25) * exp(-abs(y + 0.52) * 7.0) * (0.35 + 0.5 * smoothstep(0.4, 0.65, n));
			g = mix(g, b, 1.0 - smoothstep(value - 0.001, value + 0.001, x));
			g += (fill + 0.2) * exp(-abs(x - value) * h.x * 1.4) * 0.7 * step(0.002, value) * step(value, 0.998);
			g *= 0.50 + 0.50 * smoothstep(0.0, -1.8, d.y);
			over(o, g, 1.0 - smoothstep(-aa, aa, d.y));
		} else {
			g = mix(vec3(0.030, 0.025, 0.040), vec3(0.058, 0.044, 0.060), n) * (0.8 + 0.4 * f);
			g += vec3(0.060, 0.022, 0.012) * smoothstep(0.0, 1.0, p.y / h.y) + tint.rgb * tint.a * 0.10 * smoothstep(0.2, -1.0, p.y / h.y);
			g *= 0.45 + 0.55 * smoothstep(0.0, -7.0, d.y);
			over(o, g, (1.0 - smoothstep(-aa, aa, d.y)) * 0.95 * (1.0 - hollow));
		}
	}
	COLOR = o;
}
