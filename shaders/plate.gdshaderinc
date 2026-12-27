// Interface drawing: black plates in bone frames with their corners cut off. Colours are as they look on screen.
const vec3 INK = vec3(0.043, 0.027, 0.043);
const vec3 PLATE = vec3(0.110, 0.063, 0.086);
const vec3 BONE = vec3(0.937, 0.890, 0.776);
const vec3 BLOOD = vec3(0.788, 0.141, 0.110);
const vec3 YEL = vec3(0.949, 0.706, 0.090);
const vec3 FLAME = vec3(1.0, 0.761, 0.227);
const vec3 BLUE = vec3(0.247, 0.753, 1.0);
void put(inout vec4 c, vec3 col, float m) {
	m = clamp(m, 0.0, 1.0);
	float a = c.a + m * (1.0 - c.a);
	c = vec4(mix(c.rgb, col, m / max(a, 0.0001)), a);
}
float fill(float d, float aa) { return 1.0 - smoothstep(-aa, aa, d); }
float box(vec2 q, vec2 b) { vec2 d = abs(q) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
// a box with its corners cut at 45 degrees
float cutbox(vec2 q, vec2 b, float k) { vec2 d = abs(q) - b; return max(max(d.x, d.y), (d.x + d.y + k) * 0.707); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
float tri(vec2 q, float w, float h) { return max(-q.y - h, max(abs(q.x) * h - w * (q.y + h), (q.y)) ); }
mat2 rot(float a) { return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); }
// a trough of something thick, scratched along the bottom. x0..x1, middle y, half height r
void bar(inout vec4 c, vec2 p, float x0, float x1, float y, float r, float v, float lag, vec3 col, vec3 under, float aa) {
	vec2 q = p - vec2((x0 + x1) * 0.5, y);
	float d = cutbox(q, vec2((x1 - x0) * 0.5 + 3.4, r + 3.0), 4.0);
	put(c, INK, fill(d - 1.0, aa));
	put(c, BONE, fill(d, aa));
	put(c, INK, fill(d + 1.3, aa));
	float u = (p.x - x0) / (x1 - x0);
	float in_ = box(q, vec2((x1 - x0) * 0.5, r));
	vec3 k = u < v ? col : (u < lag ? vec3(1.0, 0.973, 0.902) : under);
	float h = q.y / r;                                                    // -1 top, 1 bottom
	float tooth = abs(fract((p.x + q.y * 0.9) / 4.4) - 0.5) * 2.0;
	float scratch = smoothstep(0.0, 0.25, h * 0.75 + 0.18 - tooth);
	k = mix(k, INK, scratch * (u < v ? 0.72 : 0.25) * step(-0.05, h));
	k = mix(k, INK, (1.0 - smoothstep(0.5, 0.5 + aa * 2.0, abs(u - v) * (x1 - x0))) * step(0.004, v) * step(v, 0.996));
	put(c, k, fill(in_, aa));
}
