shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "lamp.gdshaderinc"
// The digger's own marks, one shape per skill. Drawn on a 2x2 plane; -Z is the front.
uniform sampler2D noise_t : repeat_enable, filter_linear;
instance uniform vec4 tint = vec4(1.0);      // a = random offset
instance uniform float prog = 0.0;
instance uniform int kind = 0;               // 0 lantern flash (E)  1 spade going round (R)  2 tear (Q, V)  3 where a blow lands
instance uniform float arg = 0.0;
// field of a ragged star: negative inside
float spikes(vec2 q, float n, float deep, float seed) {
	float a = atan(q.x, -q.y) / 6.2831853 * n + seed;
	float i = floor(a), f = abs(fract(a) - 0.5) * 2.0;
	float long_ = 0.62 + 0.38 * fract(sin(i * 12.9 + seed * 37.0) * 437.5);
	return length(q) - mix(long_, deep * long_, pow(f, 0.55));
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q), ang = atan(q.x, -q.y) / 6.2831853;
	float aa = max(fwidth(r), 0.001);
	vec3 t = lin(tint.rgb), c = t;
	float a = 0.0;
	if (kind == 0) {
		// the lantern thrown wide open: long flat blades of light, black between them
		float o = 1.0 - pow(1.0 - prog, 4.0);
		float g = mix(0.45, 1.0, o), gone = smoothstep(0.35, 1.0, prog);
		float black = spikes(q / g, 13.0, 0.34, floor(tint.a * 20.0)) + gone * 0.9;
		float blue = spikes(q / g * 1.18, 13.0, 0.30, floor(tint.a * 20.0)) + gone * 1.0;
		float white = spikes(q / g * 2.5, 9.0, 0.30, floor(tint.a * 33.0) + 2.0) + gone * 1.5;
		a = step(black, 0.0);
		c = white < 0.0 ? CREAM : (blue < 0.0 ? t : INK);
	} else if (kind == 1) {
		// three spade cuts chasing each other round
		float sp = TIME * 3.4;
		float k = fract((ang + sp * 0.9) * 3.0);                       // 0 tail .. 1 leading edge
		float mid = 0.80 + 0.05 * sin(ang * 31.0), w = 0.15 * pow(k, 0.8);
		float d = abs(r - mid) - w;
		float body = step(d, 0.0), pen = step(d, 0.030) * step(0.04, k);
		float in2 = step(abs(r - mid - w * 0.15) , w * 0.45);
		float lane = r * 9.0, lw = fwidth(lane);
		float speed = ln(fract(lane) - 0.5, 0.06, lw) * step(0.35 + 0.6 * fract(sin(floor(lane) * 41.3) * 97.1), k) * step(0.18, r) * step(r, 0.95);
		a = max(pen, speed) * step(prog, 0.96) * step(0.03, prog) * step(r, 1.0);
		c = body > 0.5 ? (in2 > 0.5 ? mix(t, CREAM, arg) : CREAM) : INK;
	} else if (kind == 2) {
		// the dark cut open from one end to the other
		float s = 0.5 - q.y * 0.5;
		float run = smoothstep(0.0, 0.14, prog) * 1.02;
		float w = pow(max(sin(3.14159 * clamp(s / max(run, 0.01), 0.0, 1.0)), 0.0), 0.6) * step(s, run);
		w *= 1.0 - smoothstep(0.10, 1.0, prog);
		float x = abs(q.x + (texture(noise_t, vec2(s * 1.3 + tint.a, 0.2)).r - 0.5) * 0.30 * w);
		float jag = texture(noise_t, vec2(s * 5.0 + tint.a, 0.6)).r;
		float W = w * 0.52;
		a = step(x, W + (0.06 + 0.22 * jag) * w) * step(0.01, w);
		c = x > W ? INK : (x > W * 0.52 ? t : CREAM);
	} else {
		// black splinters, a white star in them, and a coloured heart. A counter turns the splinters blue
		float o = smoothstep(0.0, 0.18, prog);
		float g = mix(0.55, 1.0, o);
		vec2 p = q / g;
		float gone = smoothstep(0.30, 1.0, prog);
		float seed = floor(tint.a * 20.0);
		float cold = step(t.r, t.b);
		float d = spikes(p, 12.0, 0.30, seed) + gone * 0.55;
		float in1 = spikes(p * 1.42, 9.0, 0.34, seed + 5.0) + gone * 1.0;
		float in2 = spikes(p * 2.7, 7.0, 0.42, seed + 2.0) + gone * 1.5;
		a = step(min(d, in1), 0.0);
		c = in2 < 0.0 ? mix(t, CREAM, cold) : (in1 < 0.0 ? (in1 > -0.035 / g ? mix(INK, t, 0.0) : CREAM) : mix(INK, t, cold));
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
