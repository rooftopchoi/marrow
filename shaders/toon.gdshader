shader_type spatial;
#include "toon.gdshaderinc"
uniform sampler2D grime : repeat_enable, filter_nearest;
uniform float hemi = 1.0;
instance uniform vec4 glow = vec4(0.0);      // rgb + amount: counter flash, rage
instance uniform float flash = 0.0;
instance uniform float dissolve = 0.0;
instance uniform vec4 dye = vec4(1.0);
instance uniform float heat = 1.0;           // emissive multiplier
varying vec3 op;
varying vec3 on;
void vertex() { op = VERTEX; on = NORMAL; v_metal = UV.x; v_wet = 0.0; }
void fragment() {
	vec3 a = abs(on);
	vec2 q = a.y > a.x && a.y > a.z ? op.xz : (a.x > a.z ? op.zy : op.xy);
	float g = texture(grime, q * 0.42).r;
	vec3 base = pow(COLOR.rgb, vec3(2.2)) * dye.rgb;
	base *= g < 0.40 ? 0.62 : (g > 0.60 ? 1.22 : 1.0);
	if (dissolve > 0.0 && g < dissolve * 0.75 + 0.12) discard;
	ALBEDO = base;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	AO = mix(0.35, 1.0, clamp(wn.y * 0.5 + 0.5, 0.0, 1.0));
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 em = pow(COLOR.rgb, vec3(2.2)) * COLOR.a * 2.6 * heat;
	em += base * vec3(0.75, 0.85, 1.0) * step(0.74, fr) * step(0.1, wn.y) * 0.7 * hemi;
	em += base * 0.16 * hemi; // cold rim
	em = mix(em, glow.rgb * (0.35 + 1.4 * step(0.45, fr)), glow.a);
	EMISSION = mix(em, vec3(1.6, 1.5, 1.35), step(0.5, flash));
	EMISSION += (base * 2.0 + 0.05) * step(0.15, flash) * (1.0 - step(0.5, flash));
	if (dissolve > 0.0) EMISSION += vec3(1.8, 0.5, 0.05) * step(g, dissolve * 0.75 + 0.17);
}
