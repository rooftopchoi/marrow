shader_type canvas_item;
render_mode unshaded;
// Colour split and the three-tone ink look. Reads the screen back, so it is only visible while one of them runs.
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform float ink = 0.0;
uniform float split = 0.0;
void fragment() {
	vec2 off = vec2(split * 0.0055, 0.0);
	vec3 c = texture(scr, SCREEN_UV).rgb;
	c.r = texture(scr, SCREEN_UV - off).r;
	c.b = texture(scr, SCREEN_UV + off).b;
	if (ink > 0.5) {
		float k = dot(c, vec3(0.45, 0.45, 0.1));
		c = mix(vec3(0.027, 0.024, 0.043), vec3(0.67, 0.07, 0.10), smoothstep(0.13, 0.20, k));
		c = mix(c, vec3(0.95, 0.9, 0.78), smoothstep(0.42, 0.52, k));
	}
	COLOR = vec4(c, 1.0);
}
