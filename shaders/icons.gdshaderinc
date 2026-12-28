// What is drawn on the plates, as distances: below 0 is inside. Used by the bar and by the icon somebody is dragging off it.
float icon(int i, vec2 q) {
	if (i == 0) {                                                       // one long cut
		vec2 e = q - vec2(1.5, 0.5);
		return max(length(e - vec2(1.6, 1.6)) - 9.0, 8.4 - length(e - vec2(6.0, 5.4)));
	}
	if (i == 1) {                                                       // ribs coming up
		float d = 1e3;
		for (int j = -1; j <= 1; j++) {
			float h = j == 0 ? 13.0 : 8.6;
			vec2 e = q - vec2(float(j) * 5.0, 6.6);
			d = min(d, max(abs(e.x + float(j) * e.y * 0.06) - 2.7 * clamp(1.0 + e.y / h, 0.0, 1.0), max(e.y, -e.y - h)));
		}
		return d;
	}
	if (i == 2) {                                                       // the lantern
		float d = cutbox(q - vec2(0.0, 1.8), vec2(4.6, 5.0), 1.6);
		d = max(d, -box(q - vec2(0.0, 1.6), vec2(0.7, 6.0)) * step(abs(q.y - 1.6), 3.6));
		d = min(d, max(abs(q.x) - 6.0 * clamp((q.y + 8.2) / 3.4, 0.0, 1.0), max(q.y + 4.4, -q.y - 8.2)));
		return min(d, max(abs(length(q - vec2(0.0, -8.0)) - 2.0) - 0.7, q.y + 8.0));
	}
	if (i == 3) {                                                       // round and round
		float d = 1e3;
		for (int j = 0; j < 2; j++) {
			vec2 e = j == 0 ? q : -q;
			d = min(d, max(max(length(e) - 8.6, 6.2 - length(e - vec2(1.6, 3.4))), -e.y * 1.0 - e.x * 0.25 - 0.4 + 0.0) );
		}
		return d;
	}
	if (i == 4) {                                                       // the hammer in the ground, and the ground giving way
		float d = box(q - vec2(0.0, -5.0), vec2(1.15, 4.6));
		vec2 a = vec2(abs(q.x), abs(q.y + 0.6));                        // the block, and an axe head on each side of it
		d = min(d, cutbox(q - vec2(0.0, -0.6), vec2(2.5, 2.6), 0.6));
		d = min(d, max(max(2.4 - a.x, length(a) - 8.2), (a.y - 1.0 - max(a.x - 3.4, 0.0) * 1.05) * 0.70));
		for (int j = 0; j < 2; j++) {
			float s = j == 0 ? -1.0 : 1.0;
			vec2 e = vec2(q.x * s, q.y);
			d = min(d, seg(e, vec2(0.0, 4.6), vec2(3.6, 6.4)) - 0.85);
			d = min(d, seg(e, vec2(3.6, 6.4), vec2(8.6, 5.8)) - 0.85);
			d = min(d, seg(e, vec2(2.4, 7.6), vec2(4.6, 9.2)) - 0.70);
		}
		return d;
	}
	float d = max(box(q - vec2(0.0, 1.6), vec2(5.8, 6.6)), 0.0);        // a stone with a cross on it
	d = min(max(abs(q.x) - 5.8, max(q.y - 8.2, -q.y - 2.6)), length(q - vec2(0.0, -2.6)) - 5.8);
	return max(d, -min(box(q - vec2(0.0, 0.6), vec2(1.1, 5.4)), box(q - vec2(0.0, -1.2), vec2(3.4, 1.1))));
}
// one dash
float tooth(vec2 o) {
	float w = mix(5.6, 3.9, smoothstep(-6.0, 7.0, o.y));
	float d = max(max(abs(o.x) - w, abs(o.y + 0.6 * cos(o.x * 1.3)) - 7.4), length(o * vec2(1.0, 0.72)) - 6.6);
	return max(d, -(length(o - vec2(0.0, 8.6)) - 2.5));
}
float bottle(vec2 o) {
	return min(cutbox(o - vec2(0.0, 1.8), vec2(4.3, 5.2), 2.6), box(o - vec2(0.0, -5.4), vec2(1.7, 2.6)));
}
