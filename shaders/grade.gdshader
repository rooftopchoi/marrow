shader_type canvas_item;
// Final pass: vignette, hit effects and a cold-shadow, ember-light grade.
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float ink = 0.0;
uniform float hurt = 0.0;
uniform float dark = 0.0;
uniform float split = 0.0;
void fragment() {
	vec2 off = vec2(split * 0.0055, 0.0);
	vec3 c = texture(scr, SCREEN_UV).rgb;
	if (split > 0.02) { c.r = texture(scr, SCREEN_UV - off).r; c.b = texture(scr, SCREEN_UV + off).b; }
	vec2 d = SCREEN_UV - 0.5;
	float r2 = dot(d, d);
	c *= 1.0 - smoothstep(0.10, 0.52, r2) * 0.62;
	c *= 1.0 - dark * 0.72;
	c = mix(c, vec3(0.5, 0.02, 0.05), hurt * smoothstep(0.08, 0.40, r2));
	c = mix(c, flash.rgb, flash.a);
	float l = dot(c, vec3(0.30, 0.59, 0.11));
	if (ink > 0.5) {
		float k = dot(c, vec3(0.45, 0.45, 0.1));
		c = mix(vec3(0.027, 0.024, 0.043), vec3(0.67, 0.07, 0.10), smoothstep(0.13, 0.20, k));
		c = mix(c, vec3(0.95, 0.9, 0.78), smoothstep(0.42, 0.52, k));
	} else {
		c = mix(vec3(l), c, 1.0 + 0.10 * smoothstep(0.05, 0.4, l));
		c *= mix(vec3(0.84, 0.92, 1.14), vec3(1.05, 1.0, 0.93), smoothstep(0.02, 0.45, l));
		vec3 s = clamp(c, 0.0, 1.0);
		c = mix(c, s * s * (3.0 - 2.0 * s), 0.30);
		c = max(c, vec3(0.020, 0.018, 0.032));
	}
	COLOR = vec4(c, 1.0);
}
