shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Overlay for hits, flashes and the dark behind menus. It only blends, so the frame is never copied.
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float hurt = 0.0;
uniform float dark = 0.0;
void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec3 c = vec3(0.043, 0.027, 0.043) * dark * 0.92;
	float keep = 1.0 - dark * 0.92;
	// hurt: the screen is a mouth, and it closes
	vec2 e = 0.5 - abs(d);
	float bite = 0.0;
	for (int i = 0; i < 2; i++) {
		float u = i == 0 ? SCREEN_UV.x * 26.0 : SCREEN_UV.y * 26.0 / asp;
		float far = i == 0 ? e.y : e.x * asp;
		float l = (0.07 + 0.09 * fract(sin(floor(u) * 91.7 + float(i) * 5.0 + step(0.0, i == 0 ? d.y : d.x) * 3.0) * 437.5)) * hurt;
		bite = max(bite, step(far, l * (1.0 - abs(fract(u) - 0.5) * 2.0)));
	}
	float s = bite * step(0.02, hurt);
	c = mix(c, vec3(0.788, 0.141, 0.110), s);
	keep *= 1.0 - s;
	c = mix(c, flash.rgb, flash.a);
	keep *= 1.0 - flash.a;
	COLOR = vec4(c, 1.0 - keep);
}
