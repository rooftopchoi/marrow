shader_type canvas_item;
render_mode unshaded;
// Print gone out of register, and Last Rites: three inks, black, bone and red. Reads the screen back, so it is only
// visible while one of them runs.
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform float ink = 0.0;
uniform float split = 0.0;
void fragment() {
	vec2 off = vec2(split * 0.0060, split * 0.0030);
	vec3 c = texture(scr, SCREEN_UV).rgb;
	c.r = texture(scr, SCREEN_UV - off).r;
	c.b = texture(scr, SCREEN_UV + off).b;
	if (ink > 0.5) {
		float l = dot(c, vec3(0.30, 0.60, 0.10));               // the void turns red, the ground black, and whoever is left bone white
		c = mix(mix(vec3(0.690, 0.071, 0.055), vec3(0.043, 0.027, 0.043), smoothstep(0.075, 0.10, l)), vec3(0.980, 0.930, 0.820), smoothstep(0.44, 0.48, l));
	}
	COLOR = vec4(c, 1.0);
}
