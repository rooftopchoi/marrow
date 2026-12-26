shader_type spatial;
#include "toon.gdshaderinc"
uniform sampler2D grime : repeat_enable, filter_linear;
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
	float f = texture(grime, q * 1.9 + 0.17).r;
	vec3 base = pow(COLOR.rgb, vec3(2.2)) * dye.rgb;
	// painted wear: broad stains, then fine scratches that catch on metal
	base *= mix(0.55, 1.28, smoothstep(0.30, 0.70, g));
	base *= mix(0.78, 1.20, smoothstep(0.35, 0.65, f));
	base = mix(base, base * vec3(1.25, 0.80, 0.58), smoothstep(0.55, 0.72, g) * v_metal * 0.6);
	if (dissolve > 0.0 && g < dissolve * 0.75 + 0.12) discard;
	ALBEDO = base;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	vec3 dn = vec3(dFdx(f), dFdy(f), 0.0) * v_metal;
	NORMAL = normalize(NORMAL - dn * 1.6);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	AO = mix(0.30, 1.0, clamp(wn.y * 0.5 + 0.5, 0.0, 1.0));
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 em = pow(COLOR.rgb, vec3(2.2)) * COLOR.a * 2.6 * heat;
	em += (base + 0.02) * vec3(0.70, 0.84, 1.0) * smoothstep(0.55, 0.95, fr) * smoothstep(-0.1, 0.5, wn.y) * 0.95 * hemi;
	em += base * 0.15 * hemi; // cold fill
	em = mix(em, em * 0.4 + glow.rgb * (0.10 + 1.7 * smoothstep(0.30, 0.90, fr)), glow.a); // light gathers at the edges, the form stays readable
	EMISSION = em + (base * 2.2 + 0.05) * smoothstep(0.0, 0.5, flash) + vec3(1.35, 1.2, 1.0) * smoothstep(0.45, 1.0, flash) * (0.06 + 0.75 * fr * fr);
	if (dissolve > 0.0) EMISSION += vec3(1.8, 0.5, 0.05) * (1.0 - smoothstep(0.0, 0.05, g - dissolve * 0.75 - 0.12));
}
