shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, fog_disabled;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode vertex_lighting;
#endif
#include "lamp.gdshaderinc"
// Flat colour and one solid black-plum shadow. Scenery exists only where a lamp reaches; figures always show.
uniform sampler2D noise_t : repeat_enable, filter_linear;
uniform float world = 0.0;                   // 1: scenery
uniform float quiet = 0.0;                   // 1 where people fight: scenery steps back, figures get a cream edge on the side of the lamp. Room sets it
uniform vec4 glow = vec4(0.0);      // rgb + amount: solid colour, for the counter window
uniform float flash = 0.0;
uniform float dissolve = 0.0;       // eaten by the dark
uniform vec4 dye = vec4(1.0);
uniform float heat = 1.0;           // above 1 the steel of the hammer turns white and gold
uniform vec3 sun = vec3(0.0, 1.0, 0.0);      // where the one light stands. Room sets it, only the browser needs it
varying vec3 v_h;
varying vec3 v_n;
varying float v_on;
varying vec3 wp;
varying vec3 op;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	op = VERTEX;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	v_n = (VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * NORMAL, 0.0)).xyz;
	NORMAL = inverse(MODEL_NORMAL_MATRIX) * sun;
#endif
}
void fragment() {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	NORMAL = normalize(v_n);
#endif
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = lin(COLOR.rgb) * dye.rgb;
	float solid = clamp(COLOR.a, 0.0, 1.0);
	float lit = 1.0;
	if (world > 0.5) {
		float wob = (texture(noise_t, wp.xz * 0.17 + wp.y * 0.13).r - 0.5) * 0.22;
		lit = max(lit_of(lamplight(wp, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), wob, vec2(dot(wp, INV_VIEW_MATRIX[0].xyz), dot(wp, INV_VIEW_MATRIX[1].xyz))), solid);
	}
	if (dissolve > 0.0) {
		float g = texture(noise_t, op.xy * 0.45 + op.z * 0.3).r - dissolve * 0.75 - 0.12;
		if (g < 0.0) discard;
		c = mix(INK, c, step(0.06, g));
	}
	if (quiet > 0.5) {
		if (world > 0.5) c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.55) * vec3(0.40, 0.34, 0.38);
		else c = mix(c * 1.10, CREAM, 0.85 * step(max(dot(NORMAL, VIEW), 0.0), 0.40) * step(0.05, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));
	}
	if (heat > 1.0) c = mix(c, vec3(1.0, 0.86, 0.42), step(0.55, c.r) * step(0.40, c.b) * clamp(heat - 1.0, 0.0, 1.0));
	c = mix(c, lin(glow.rgb), glow.a * (0.62 + 0.38 * step(0.05, abs(c.r - c.b))));
	float f = step(0.30, flash);
	c = mix(c, vec3(1.0), f);
	solid = max(solid, f);
	v_h = mix(mix(SHADE, vec3(0.22, 0.20, 0.55), glow.a), vec3(1.0), solid);
	v_on = lit;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = scr(lamp(max(c * lit, vec3(0.0)), v_h) * smoothstep(0.18, 0.21, dot(NORMAL, (VIEW_MATRIX * vec4(sun, 0.0)).xyz)));
#else
	ALBEDO = c * lit;
#endif
	ROUGHNESS = 1.0;
	EMISSION = scr(mix(INK, c * v_h, lit));
}
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
void light() {
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += (vec3(1.0) - v_h) * smoothstep(0.18, 0.21, dot(NORMAL, LIGHT)) * smoothstep(0.40, 0.60, ATTENUATION);
}
#endif
