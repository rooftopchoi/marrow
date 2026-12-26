shader_type canvas_item;
// Runs once at start-up: paints a tileable masonry texture (albedo or normal) for Art.
uniform int pass_ = 0;          // 0 albedo, 1 normal, 2 crack distance for ground marks
uniform float rows = 28.0;
uniform float cols = 19.0;
uniform float bevel = 0.22;     // how round each stone is, in stone heights
uniform float joint = 0.055;     // half-width of the mortar
uniform float crack = 0.0;
uniform float seed = 1.0;
uniform vec3 c0; uniform vec3 c1; uniform vec3 c2; uniform vec3 c3;
uniform vec3 gap;
uniform vec3 moss;

float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1130) + seed * 0.017); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float vn(vec2 p, float per) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(mod(i, per)), h1(mod(i + vec2(1, 0), per)), f.x), mix(h1(mod(i + vec2(0, 1), per)), h1(mod(i + vec2(1, 1), per)), f.x), f.y);
}
float fbm(vec2 uv, float per) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { s += a * vn(uv * per, per); per *= 2.0; a *= 0.5; }
	return s / 0.97;
}
// returns height; id = stone hash, e = distance to the mortar in stone heights
float stone(vec2 uv, out float id, out float e) {
	vec2 w = vec2(fbm(uv, 24.0), fbm(uv + 0.37, 24.0)) - 0.5;
	uv += w * 0.010 * min(28.0 / rows, 1.6);
	float ry = uv.y * rows;
	float row = mod(floor(ry), rows);
	float x = uv.x * cols + h1(vec2(row, 7.0));
	float i = floor(x);
	float a = i + (h1(vec2(mod(i, cols), row + 31.0)) - 0.5) * 0.62;
	float b = i + 1.0 + (h1(vec2(mod(i + 1.0, cols), row + 31.0)) - 0.5) * 0.62;
	if (x < a) { b = a; i -= 1.0; a = i + (h1(vec2(mod(i, cols), row + 31.0)) - 0.5) * 0.62; }
	else if (x > b) { a = b; i += 1.0; b = i + 1.0 + (h1(vec2(mod(i + 1.0, cols), row + 31.0)) - 0.5) * 0.62; }
	id = h1(vec2(mod(i, cols) + 3.0, row + 11.0));
	float k = rows / cols;
	vec2 d = vec2(min(x - a, b - x) * k, min(fract(ry), 1.0 - fract(ry)));
	float rad = bevel * 1.3;
	vec2 q = max(vec2(rad) - d, 0.0);
	e = min(min(d.x, d.y), rad - length(q)) - joint;
	float dome = smoothstep(0.0, bevel, e);
	float g = fbm(uv + id, 32.0);
	float hh = dome * (0.72 + 0.28 * id) + (g - 0.5) * 0.34 * step(0.0, e);
	if (crack > 0.0) {
		float c = abs(fbm(uv + id * 3.1, 9.0) - 0.5);
		hh -= (1.0 - smoothstep(0.0, 0.012, c)) * crack * step(0.45, id);
	}
	hh -= smoothstep(0.62, 0.72, fbm(uv + 0.61, 40.0)) * 0.22;   // chips
	return max(hh, 0.0);
}
// distance to the nearest wall of an 8x8 tileable cell pattern: reads as split stone
float cells(vec2 uv) {
	uv += (vec2(fbm(uv, 8.0), fbm(uv + 0.37, 8.0)) - 0.5) * 0.11;
	vec2 p = uv * 8.0, g = floor(p), f = fract(p), mr = vec2(0.0);
	float md = 8.0, e = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 o = vec2(float(i), float(j)), c = mod(g + o, 8.0);
		vec2 r = o + vec2(h1(c + 3.0), h1(c + 19.0)) - f;
		if (dot(r, r) < md) { md = dot(r, r); mr = r; }
	}
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
		vec2 o = vec2(float(i), float(j)), c = mod(g + o, 8.0);
		vec2 r = o + vec2(h1(c + 3.0), h1(c + 19.0)) - f;
		if (dot(mr - r, mr - r) > 0.0001) e = min(e, dot(0.5 * (mr + r), normalize(r - mr)));
	}
	return e;
}
void fragment() {
	if (pass_ == 2) COLOR = vec4(vec3(cells(UV) * 2.0), 1.0);
	else {
	float id, e;
	float h = stone(UV, id, e);
	if (pass_ == 1) {
		float t = 1.0 / 1024.0, a, b;
		vec2 g = vec2(stone(UV + vec2(t, 0.0), a, b) - stone(UV - vec2(t, 0.0), a, b), stone(UV + vec2(0.0, t), a, b) - stone(UV - vec2(0.0, t), a, b));
		vec3 n = normalize(vec3(-g * 2.6, 1.0));
		COLOR = vec4(n * 0.5 + 0.5, 1.0);
	} else {
		vec3 c = id < 0.25 ? c0 : id < 0.5 ? c1 : id < 0.75 ? c2 : c3;
		if (fract(id * 17.0) < 0.06) c *= 0.55;
		float g = fbm(UV + id, 16.0), fine = fbm(UV + 0.2, 128.0);
		c *= 0.70 + 0.60 * g;
		c *= 0.86 + 0.28 * fine;
		c *= mix(0.62, 1.12, smoothstep(0.0, bevel * 1.2, e));      // worn crown, dirty shoulders
		c = mix(c, c * 1.35, smoothstep(0.02, 0.10, e) * (1.0 - smoothstep(0.10, 0.20, e)) * smoothstep(0.45, 0.7, fine));
		vec3 m = gap * (0.7 + 0.6 * fine);
		c = mix(m, c, smoothstep(-0.02, 0.035, e));
		c = mix(c, moss * (0.7 + 0.7 * fine), smoothstep(0.56, 0.68, fbm(UV + 0.8, 12.0)) * (1.0 - smoothstep(0.02, 0.22, e)) * 0.9);
		COLOR = vec4(c, 1.0);
	}
	}
}
