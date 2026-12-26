shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Overlay for vignette and hit effects. It only blends, so the frame never has to be copied and read back.
// Colour grading itself is a lookup table on the Environment (Art.grade_lut).
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float hurt = 0.0;
uniform float dark = 0.0;
void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	float r2 = dot(d, d);
	float keep = (1.0 - smoothstep(0.10, 0.52, r2) * 0.62) * (1.0 - dark * 0.72);
	float h = hurt * smoothstep(0.08, 0.40, r2);
	vec3 c = vec3(0.5, 0.02, 0.05) * h;
	keep *= 1.0 - h;
	c = mix(c, flash.rgb, flash.a);
	keep *= 1.0 - flash.a;
	COLOR = vec4(c, 1.0 - keep);
}
