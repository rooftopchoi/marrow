shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
#include "lamp.gdshaderinc"
uniform sampler2D noise_t : repeat_enable, filter_linear;
instance uniform vec4 tint = vec4(1.0);
instance uniform float prog = 0.0;
void fragment() {
	// a shaft of light with black sides
	float f = abs(dot(normalize(NORMAL), VIEW));
	float x = sqrt(max(1.0 - f * f, 0.0));                      // 0 middle, 1 side
	float n = texture(noise_t, vec2(0.3, UV.y * 1.2 + TIME * 0.8)).r - 0.5;
	float w = 1.0 - smoothstep(0.25, 1.0, prog);
	x += n * 0.12;
	float aa = fwidth(x) + 0.001;
	float pen = step(w - 0.20 - aa, x);
	ALBEDO = pen > 0.5 ? INK : (x < w * 0.55 ? CREAM : lin(tint.rgb));
	ALPHA = step(x, w) * smoothstep(0.0, 0.08, prog);
}
