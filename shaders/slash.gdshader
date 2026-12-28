shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "lamp.gdshaderinc"
// One swing: a fat white crescent, a coloured stripe down it, and an ink edge as thick as a finger.
uniform sampler2D noise_t : repeat_enable, filter_linear;
instance uniform vec4 tint = vec4(1.0);
instance uniform float prog = 0.0;
instance uniform float fly = 0.0;        // 1: not a swing but a cut on its way, whole from the start
void fragment() {
	float head = smoothstep(0.0, 0.40, prog) * 1.25;
	float tail = smoothstep(0.34, 1.0, prog) * 1.15 - 0.10;
	float along = clamp((UV.x - tail) / max(head - tail, 0.02), 0.0, 1.0) * step(UV.x, head);
	float ends = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.92, UV.x);
	float thick = along * ends;
	if (fly > 0.5) {
		along = 1.0;
		thick = pow(max(sin(UV.x * 3.14159), 0.0), 0.55) * (1.0 - smoothstep(0.80, 1.0, prog));
	}
	float y = 1.0 - UV.y;                                       // 0 at the outer edge
	float aa = fwidth(UV.y);
	float dry = (texture(noise_t, vec2(UV.x * 0.35 + tint.a, UV.y * 1.6)).r - 0.5) * (1.0 - along) * 0.9;     // the tail breaks up like a dry brush
	if (fly > 0.5) dry = (texture(noise_t, vec2(UV.x * 0.8 + floor(TIME * 18.0) * 0.37, UV.y * 0.6)).r - 0.5) * 0.55 * smoothstep(0.1, 0.9, y);
	float w = thick * 0.80;
	float body = step(y + dry * 0.4, w) * step(-0.05, thick - abs(dry) * 0.6);
	float pen = max(step(abs(y - w), 0.045 + aa) * step(0.03, thick), step(y, 0.05 + aa) * step(0.02, thick));
	float s = y / max(w, 0.01);
	vec3 t = lin(tint.rgb);
	ALBEDO = pen > 0.5 ? INK : (s > 0.42 && s < 0.74 ? t : (s > 0.80 && s < 0.88 ? INK : CREAM));
	ALPHA = max(body, pen) * step(0.004, along);
}
