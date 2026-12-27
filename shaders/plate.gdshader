shader_type canvas_item;
render_mode unshaded;
#include "plate.gdshaderinc"
uniform vec2 size = vec2(330.0, 24.0);
uniform float value = 1.0;
uniform float lag = 1.0;
uniform vec3 col = vec3(0.9, 0.44, 0.3);
uniform vec3 under = vec3(1.0);
void fragment() {
	vec2 p = UV * size;
	vec4 c = vec4(0.0);
	bar(c, p, 12.0, size.x - 12.0, 9.0, 5.0, value, lag, col, under, fwidth(p.x));
	COLOR = c;
}
