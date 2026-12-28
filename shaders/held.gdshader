shader_type canvas_item;
render_mode unshaded;
#include "plate.gdshaderinc"
#include "icons.gdshaderinc"
// One icon off the bar, in the player's hand or on a tooth of the skill tree.
uniform int what = 0;                   // 0-5 the skills, 6 a dash, 7 a bottle
uniform float on = 0.0;                 // 1: he holds it over something it can trade with
uniform float bare = 0.0;               // 1: only the icon of a skill, in this colour, without its plate
uniform vec3 tint = vec3(1.0);
void fragment() {
	vec2 q = (UV - 0.5) * 36.0;
	float aa = fwidth(q.x);
	vec4 c = vec4(0.0);
	if (bare > 0.5) {
		put(c, tint, fill(icon(what, q), aa));
	} else if (what < 6) {
		float d = cutbox(q, vec2(12.6), 4.4);
		put(c, INK, fill(d - 2.4, aa));
		put(c, on > 0.5 ? YEL : BONE, fill(d, aa));
		vec3 k = mix(what == 2 ? vec3(0.055, 0.302, 0.451) : PLATE, what == 2 ? vec3(0.561, 0.878, 1.0) : BONE, fill(icon(what, q), aa));
		put(c, k, fill(d + 1.4, aa));
	} else {
		float d = what == 6 ? tooth(q * 0.8) : bottle(q * 0.8);
		put(c, INK, fill(d - 2.4, aa));
		put(c, what == 6 ? BONE : YEL, fill(d, aa));
	}
	COLOR = c;
}
