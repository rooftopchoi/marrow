// Shared banded lighting: every surface resolves to a few flat tones, like cel/pixel ramps.
varying float v_metal;
varying float v_wet;
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float b;
	if (LIGHT_IS_DIRECTIONAL) {
		float s = step(0.5, ATTENUATION);
		b = (ndl > 0.62 ? 1.0 : (ndl > 0.18 ? 0.55 : 0.0)) * s;
	} else {
		float x = max(ndl * 0.65 + 0.35, 0.0) * min(ATTENUATION, 1.4);
		b = floor(x * 6.0 + 0.4) / 6.0;
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * b * (1.0 - v_wet * 0.6);
	float sp = pow(max(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0), mix(18.0, 40.0, v_wet));
	SPECULAR_LIGHT += LIGHT_COLOR / PI * (step(0.42, sp) * 0.55 + step(0.8, sp) * 0.7) * max(v_metal, v_wet) * min(ATTENUATION, 1.0) * (LIGHT_IS_DIRECTIONAL ? step(0.5, ATTENUATION) : 1.0);
}
