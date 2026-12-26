shader_type canvas_item;
// Final pass: dither, then snap every pixel to a fixed grimdark palette.
uniform sampler2D scr : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float ink = 0.0;
uniform float hurt = 0.0;
uniform float dark = 0.0;
uniform float split = 0.0;
const int N = 58;
const int PAL[58] = {
	0x07060b,0x0f0d17,0x181624,0x232135,0x312f4a,0x454563,0x626384,0x8b8fac,0xb9bfd0,0xe8ebee,
	0x140c0c,0x241414,0x3a201b,0x563022,0x78452c,0x9d6339,0xc18a55,0xdfb985,0xf2e0b8,
	0x2a0610,0x4c0a16,0x7a0f1c,0xab1c22,0xd63a2a,0xf2664a,0xb8400f,0xe86a12,0xfb9a24,0xffc94a,0xfff0a0,0xffffff,
	0x0e1a16,0x1b3026,0x2f4d35,0x527544,0x86a150,0xc5cf74,
	0x3a0b3d,0x701257,0xb31d72,0xef3a8c,0xff8fc0,
	0x0b1f33,0x10395a,0x14618a,0x1f98b8,0x4fd4dc,0xb4f7ee,
	0x241040,0x452070,0x7440a8,0xab74dc,0x2050d0,0x4a8cff,0x2b2a2c,0x4a4745,0x716b64,0x9c958a};
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 off = vec2(px.x * floor(split * 5.0 + 0.5), 0.0);
	vec3 c = texture(scr, SCREEN_UV).rgb;
	if (split > 0.05) { c.r = texture(scr, SCREEN_UV - off).r; c.b = texture(scr, SCREEN_UV + off).b; }
	vec2 d = SCREEN_UV - 0.5;
	float r2 = dot(d, d);
	c *= 1.0 - smoothstep(0.14, 0.55, r2) * 0.6;
	c *= 1.0 - dark * 0.72;
	c = mix(c, vec3(0.5, 0.02, 0.05), hurt * smoothstep(0.08, 0.40, r2));
	c = mix(c, flash.rgb, flash.a);
	ivec2 p = ivec2(FRAGCOORD.xy) & ivec2(3);
	int bay[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	float dz = (float(bay[p.y * 4 + p.x]) / 15.0 - 0.5);
	if (ink > 0.5) {
		float l = dot(c, vec3(0.45, 0.45, 0.1)) + dz * 0.10;
		c = l < 0.17 ? vec3(0.027, 0.024, 0.043) : (l < 0.46 ? vec3(0.67, 0.07, 0.10) : vec3(0.95, 0.9, 0.78));
		COLOR = vec4(c, 1.0);
	} else {
		c += dz * 0.05 * (0.35 + dot(c, vec3(0.33)));
		float best = 1e9;
		vec3 o = c;
		for (int i = 0; i < N; i++) {
			vec3 k = vec3(float((PAL[i] >> 16) & 255), float((PAL[i] >> 8) & 255), float(PAL[i] & 255)) / 255.0;
			vec3 e = k - c;
			float lum = dot(e, vec3(0.3, 0.59, 0.11));
			float m = dot(e * e, vec3(0.7, 0.9, 0.6)) + lum * lum * 1.6;
			if (m < best) { best = m; o = k; }
		}
		COLOR = vec4(o, 1.0);
	}
}
