shader_type spatial;
#include "toon.gdshaderinc"
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D nrm : repeat_enable, filter_linear_mipmap;
uniform sampler2D grime : repeat_enable, filter_linear;
uniform float density = 0.094;   // texture repeats per metre
uniform float wet = 0.0;
uniform float relief = 0.0;      // 0 until the baked normals are ready
uniform vec3 stain : source_color = vec3(0.25, 0.03, 0.04);
varying vec3 wp;
varying vec3 wnn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	vec3 a = abs(wnn);
	bool floorish = a.y > 0.7;
	vec2 q = floorish ? wp.xz : (a.x > a.z ? vec2(wp.z, -wp.y) : vec2(wp.x, -wp.y));
	vec3 c = texture(tex, q * density).rgb * COLOR.rgb;
	vec2 bump = (texture(nrm, q * density).rg * 2.0 - 1.0) * relief;
	float n = texture(grime, q * 0.035).r;
	float n2 = texture(grime, q * 0.13 + 0.3).r;
	vec3 em = vec3(0.0);
	v_wet = 0.0;
	if (floorish) {
		c *= mix(1.0, 0.66, smoothstep(0.50, 0.64, n));
		c = mix(c, stain * 0.30, smoothstep(0.63, 0.70, n2 * 0.6 + n * 0.4) * 0.8);
		float p = smoothstep(0.545, 0.575, n * 0.75 + n2 * 0.25) * wet;
		if (p > 0.01) {
			v_wet = p;
			c = mix(c, c * 0.35 + vec3(0.008, 0.012, 0.026), p);
			bump *= 1.0 - p * 0.85;
			vec2 cell = floor(q * 1.3);
			float h = hash(cell);
			float t = fract(TIME * 0.9 + h);
			vec2 rq = fract(q * 1.3) - 0.5 - (vec2(h, hash(cell + 7.0)) - 0.5) * 0.5;
			float r = length(rq);
			em += vec3(0.05, 0.08, 0.14) * (1.0 - smoothstep(0.006, 0.022, abs(r - t * 0.35))) * (1.0 - t) * p;
		}
		v_metal = 0.14 * wet * smoothstep(0.42, 0.6, n2);
	} else {
		c *= mix(0.45, 1.0, smoothstep(0.0, 1.6, wp.y + (n2 - 0.5) * 2.0)); // soot rising from the street
		c *= mix(1.0, 0.35, smoothstep(3.5, 7.0, wp.y));
		c *= mix(1.0, 0.68, smoothstep(0.54, 0.66, n2));
		v_metal = 0.05;
	}
	// planar relief: tilt the world normal along the projection axes
	vec3 wn = wnn;
	if (floorish) wn += vec3(bump.x, 0.0, bump.y);
	else if (a.x > a.z) wn += vec3(0.0, -bump.y, bump.x);
	else wn += vec3(bump.x, -bump.y, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn), 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = em;
}
