// Shared inked lighting: broad painted tones with soft edges, so forms read clearly but never band.
varying float v_metal;
varying float v_wet;
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float b;
	float att = min(ATTENUATION, 1.4);
	if (LIGHT_IS_DIRECTIONAL) {
		float s = smoothstep(0.15, 0.85, ATTENUATION);
		b = (smoothstep(0.02, 0.26, ndl) * 0.52 + smoothstep(0.42, 0.78, ndl) * 0.48) * s;
		att = s;
	} else {
		b = max(ndl * 0.72 + 0.28, 0.0) * att;
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * b * (1.0 - v_wet * 0.6);
	float shine = max(v_metal, v_wet);
	if (shine > 0.08 && att > 0.02) {
		float nh = max(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0);
		float sp = pow(nh, mix(22.0, 70.0, v_wet));
		SPECULAR_LIGHT += LIGHT_COLOR / PI * (sp * 0.85 + smoothstep(0.55, 0.9, sp) * 0.6) * shine * min(att, 1.0);
	}
}
