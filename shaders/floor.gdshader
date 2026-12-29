shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode vertex_lighting;
#endif
#include "lamp.gdshaderinc"
// The ground: the hide of a dead god, paved where people live.
uniform sampler2D noise_t : repeat_enable, filter_linear_mipmap;
const float JOINT = 0.64;    // how dark the lines between stones are. The pen belongs to figures and houses: the ground must stay behind them
uniform float quiet = 0.0;   // 1 where people fight: the ground goes dark and flat, so that whatever moves stands out. Room sets it
uniform int mode = 0;       // 0 street, 1 square, 2 the Jaw, 3 title, 4 the Gullet, 5 the Fourth Chamber, 6 the town
varying vec3 wp;
uniform vec3 sun = vec3(0.0, 1.0, 0.0);      // see toon.gdshader
varying vec3 v_h;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	NORMAL = inverse(MODEL_NORMAL_MATRIX) * sun;
#endif
}
// one course of slabs. returns the distance to the joint in metres and an id
float slab(vec2 p, vec2 s, float shift, out vec2 id) {
	float row = floor(p.y / s.y);
	float x = p.x / s.x + fract(row * 0.5) * shift + h1(row) * 0.16;
	id = vec2(floor(x), row);
	vec2 f = vec2(fract(x), fract(p.y / s.y));
	return min(min(f.x, 1.0 - f.x) * s.x, min(f.y, 1.0 - f.y) * s.y);
}
float rings(vec2 p, float w, float n, out vec2 id) {
	float r = length(p);
	float i = floor(r / w);
	float m = max(5.0, floor((i + 0.5) * w * n));
	float a = (atan(p.y, p.x) / 6.2831853 + 0.5) * m + i * 0.37;
	id = vec2(mod(floor(a), m), i);
	float f = fract(a), g = fract(r / w);
	return i < 1.0 ? (1.0 - g) * w : min(min(f, 1.0 - f) / m * 6.2831853 * r, min(g, 1.0 - g) * w);
}
void fragment() {
	vec2 p = wp.xz;
	float px = (fwidth(wp.x) + fwidth(wp.z)) * 0.5;
	float n = texture(noise_t, p * 0.045).r, n2 = texture(noise_t, p * 0.16 + 0.3).r;
	// hide: blotches with a vein drawn round each
	float g = (textureLod(noise_t, p * 0.045, 2.6).r * 0.8 + textureLod(noise_t, p * 0.12 + 0.3, 2.6).r * 0.25) * 4.4;
	vec3 c = lin(vec3(0.541, 0.353, 0.314)) * (fract(g) > 0.62 ? 1.22 : (fract(g) > 0.30 ? 1.0 : 0.84));
	float gw = fwidth(g) + 1e-5;
	float e = min(min(abs(fract(g) - 0.62), abs(fract(g) - 0.30)), min(fract(g), 1.0 - fract(g)));
	float line = (1.0 - smoothstep(0.8, 1.7, e / gw)) * 0.36;
	float ghosts = 0.0;
	vec2 id = vec2(0.0);
	float d = -1.0;
	vec3 s1 = vec3(0.561, 0.439, 0.376), s2 = vec3(0.608, 0.486, 0.412);
	float gone = 0.0;
	vec3 calm = vec3(0.405, 0.318, 0.312), bare = vec3(0.300, 0.212, 0.226);   // a stone and the hide between stones, where it is quiet
	// where the first stone lies, how big one is, and for rings how many go round
	bool rows = mode == 0 || mode == 4;
	vec2 q = p, one = vec2(1.36, 0.46);
	if (mode == 0) { q = vec2(p.x, p.y - 0.6 - sin(p.x * 0.30) * 0.5); one = vec2(1.5, 1.28); }
	else if (mode == 1) { q = p - vec2(0.6, 0.6); one = vec2(1.42, 0.52); }
	else if (mode == 3) { q = p - vec2(3.0, -3.0); }
	else if (mode == 4) {                                                 // the lining of a throat: long folds, each as wide as a man is tall
		q = vec2(p.x - p.y, p.x + p.y) * 0.7071;
		q.y += sin(q.x * 0.42) * 0.55 + (n2 - 0.5) * 0.7;
		one = vec2(4.6, 1.15);
	} else if (mode == 5) { q = p + vec2(1.0) + (n2 - 0.5) * 0.35; one = vec2(1.70, 0.30); } // muscle, laid in rings round where the heart sits
	else if (mode == 6) { q = p + vec2(0.7); one = vec2(1.34, 0.56); }
	d = rows ? slab(q, one, 1.0, id) : rings(q, one.x, one.y, id);
	if (mode == 0) {
		gone = step(3.85, abs(q.y)) + step(0.90, h2(id).x) + step(2.55, abs(q.y)) * step(0.42, h2(id + 3.0).y);
		s1 = vec3(0.725, 0.624, 0.486); s2 = vec3(0.804, 0.722, 0.561);
	} else if (mode == 1) {
		gone = step(7.5, id.y) + step(5.5, id.y) * step(0.45, h2(id).x) + step(0.965, h2(id).x);
		if (id.y < 1.0) { s1 = vec3(0.788, 0.706, 0.557); s2 = s1; }
	} else if (mode == 6) {                                               // swept, and hardly a stone missing
		gone = step(9.5, id.y) + step(7.5, id.y) * step(0.55, h2(id).x);
		s1 = vec3(0.773, 0.671, 0.518); s2 = vec3(0.843, 0.757, 0.592);
		if (id.y < 1.0) { s1 = vec3(0.863, 0.800, 0.655); s2 = s1; }
	} else if (mode == 4) {
		gone = step(0.93, h2(id).x);
		calm = vec3(0.372, 0.262, 0.274);
		s1 = vec3(0.468, 0.318, 0.300); s2 = vec3(0.545, 0.385, 0.350);
	} else if (mode == 5) {
		gone = step(0.96, h2(id).x);
		calm = vec3(0.352, 0.250, 0.282); bare = vec3(0.268, 0.186, 0.216);
		s1 = vec3(0.420, 0.270, 0.286); s2 = vec3(0.500, 0.330, 0.330);
	} else {
		gone = step(7.5, id.y) + step(6.5, id.y) * step(0.40, h2(id).x) + step(0.95, h2(id).x);
		s1 = vec3(0.500, 0.380, 0.340); s2 = vec3(0.573, 0.451, 0.388);
	}
	if (quiet > 0.5) {
		bool stone = gone < 0.5 && d >= 0.03;
		c = stone ? lin(calm) * (0.93 + 0.14 * h2(id + 11.0).x) : lin(bare);
		line = stone ? ln(d - 0.045, 0.014, px) * 0.40 : 0.0;
		ghosts = stone ? ln(d - 0.045, 0.026, px) : 0.0;
		float own = length(p - lamps[0].xz) + (n2 - 0.5) * 0.10;      // he stands in a light of his own
		if (own < 1.55) c = mix(c * 1.75, lin(vec3(0.86, 0.74, 0.55)), 0.22);
		line = max(line, ln(own - 1.55, 0.016, px) * 0.5);
	} else if (gone < 0.5) {
		vec2 h = h2(id + 11.0);
		float edge = 0.035 + (n2 - 0.5) * 0.10;                       // worn edges
		vec3 st = lin(mix(s1, s2, h.x)) * (h.y > 0.86 ? 0.80 : 1.0);
		vec2 ci;
		float cr = h.y < 0.22 ? cracks(p * 0.9 + h * 7.0, ci) : 1.0;  // some are broken
		float chip = step(0.80, textureLod(noise_t, p * 0.42 + h, log2(max(px * 107.0, 1.0))).r + step(d, 0.16) * 0.10);
		st *= mix(1.0, 0.66, chip);
		ghosts = ln(d - edge, 0.026, px);
		line = max(ln(d - edge, 0.019, px) * JOINT, (1.0 - smoothstep(0.006, 0.006 + px, cr)) * JOINT * 0.6);
		c = d > edge ? st : mix(st, c, 0.45) * 0.74;
		// light from the top left picks out the near lip of every stone
		c = mix(c, st * 0.72, ln(d - edge - 0.055, 0.022, px) * 0.35);
	}
	c = mix(c, INK, clamp(line, 0.0, 1.0) * 0.86);
	float wob = (texture(noise_t, p * 0.17).r - 0.5) * 0.22;
	float lit = lit_of(lamplight(wp, vec3(0.0, 1.0, 0.0)), wob, vec2(dot(wp, INV_VIEW_MATRIX[0].xyz), dot(wp, INV_VIEW_MATRIX[1].xyz)));
	// in the dark only the joints between stones are left, as thin scratches
	float ghost = ghosts * step(gone, 0.5) * step(0.52, n2) * 0.05 * (1.0 - lit);
	v_h = SHADE * 1.25;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = scr(lamp(max(c * lit, vec3(0.0)), v_h));
#else
	ALBEDO = c * lit;
#endif
	ROUGHNESS = 1.0;
	EMISSION = scr(mix(INK + CREAM * ghost, c * v_h, lit));
}
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
void light() {
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += (vec3(1.0) - v_h) * smoothstep(0.40, 0.60, ATTENUATION);
}
#endif
