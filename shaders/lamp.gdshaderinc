// Shared by everything in the world. Colours come in as they look on screen; lin() makes them linear.
const vec3 INK = vec3(0.0033, 0.0021, 0.0033);        // 0b070b
const vec3 CREAM = vec3(1.0, 0.939, 0.791);           // fff8e6
const vec3 RED = vec3(1.0, 0.0284, 0.0116);           // ff2f1c
const vec3 SHADE = vec3(0.185, 0.095, 0.150);         // the one hard shadow: a deep plum
uniform vec4 lamps[16];                               // x, y, z, reach. Room sets them every frame
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
// The browser runs the Compatibility renderer. It wants colours as they look on screen, adds light on top of them in that form, and
// counts depth from -1. So scr() goes round everything that is written to ALBEDO or EMISSION. Light is worked out per vertex there
// (vertex_lighting, and force_vertex_shading.web for the engine's own material): per pixel, every material takes five seconds longer to load. So the browser has no light(): the normal is
// turned to the sun in vertex(), which leaves nothing of the engine's light but its shadow, and lamp() is what the sun adds to c * v.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 scr(vec3 c) { return mix(1.055 * pow(max(c, vec3(0.0)), vec3(0.4166667)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308))); }
vec3 lamp(vec3 c, vec3 v) {
	vec3 s = max(scr(c) - scr(c * v), vec3(0.0));
	return mix(pow((s + 0.055) / 1.055, vec3(2.4)), s / 12.92, lessThan(s, vec3(0.04045)));
}
float ndc(float d) { return d * 2.0 - 1.0; }
#else
vec3 scr(vec3 c) { return c; }
float ndc(float d) { return d; }
#endif
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5); }
float h1(float x) { return fract(sin(x * 91.73) * 4375.85); }
float ln(float d, float w, float aa) { return 1.0 - smoothstep(w - aa * 0.5, w + aa, abs(d)); }
// how much lamplight reaches a point, 0..1
float lamplight(vec3 p, vec3 n) {
	float l = 0.0;
	for (int i = 0; i < 16; i++) {
		if (lamps[i].w < 0.05) continue;
		vec3 d = lamps[i].xyz - p;
		vec3 e = d * vec3(1.0, 0.72, 1.0);
		float r = dot(e, e) / (lamps[i].w * lamps[i].w);
		if (r < 1.0) l = max(l, (1.0 - r) * (0.42 + 0.58 * max(dot(n, d) * inversesqrt(dot(d, d) + 0.0001), 0.0)));
	}
	return l;
}
// diagonal scratches. q is in metres along the screen, so they sit still when the camera moves
float strokes(vec2 q, float gap, float w) {
	float s = (q.x - q.y * 0.8) / gap;
	float aa = fwidth(s);
	return 1.0 - smoothstep(w - aa * 0.5, w + aa, abs(fract(s) - 0.5));
}
// light, then a band of scratches, then nothing at all
float lit_of(float l, float wob, vec2 q) {
	float a = l + wob;
	return a > 0.20 ? 1.0 : (a > 0.09 ? strokes(q, 0.17, mix(0.10, 0.36, (a - 0.09) / 0.11)) : 0.0);
}
// distance to the nearest crack between cells
float cracks(vec2 x, out vec2 id) {
	vec2 n = floor(x), f = fract(x), mg = vec2(0.0), mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 r = g + h2(n + g) * 0.86 + 0.07 - f;
		float d = dot(r, r);
		if (d < md) { md = d; mr = r; mg = g; }
	}
	id = n + mg;
	md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = mg + vec2(float(i), float(j));
		vec2 r = g + h2(n + g) * 0.86 + 0.07 - f;
		vec2 e = r - mr;
		if (dot(e, e) > 0.00001) md = min(md, dot(0.5 * (mr + r), normalize(e)));
	}
	return md;
}
