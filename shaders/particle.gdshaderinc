// Stateless particles: birth state lives in the MultiMesh, trajectory is evaluated here.
// basis.x = (size0, life, drag)  basis.y = (gravity, stretch, size1)  custom = velocity, birth
uniform float now = 0.0;
void place(inout vec3 vert, mat4 model, mat4 view, vec4 cust, out float age, out float rnd) {
	vec3 p0 = model[3].xyz;
	vec3 a = model[0].xyz;
	vec3 b = model[1].xyz;
	float t = now - cust.w;
	age = t / max(a.y, 0.001);
	rnd = fract(cust.w * 7.31 + p0.x * 3.7 + p0.z * 1.9 + cust.x);
	if (age < 0.0 || age >= 1.0) { vert = vec3(0.0); return; }
	float e = exp(-a.z * t);
	vec3 disp = a.z > 0.01 ? cust.xyz * (1.0 - e) / a.z : cust.xyz * t;
	vec3 vel = cust.xyz * e + vec3(0.0, -b.x * t, 0.0);
	vec3 p = p0 + disp + vec3(0.0, -0.5 * b.x * t * t, 0.0);
	p.y = max(p.y, 0.05);
	float s = max(mix(a.x, b.z, sqrt(age)), 0.026);
	vec3 pv = (view * vec4(p, 1.0)).xyz;
	vec2 vv = (view * vec4(vel, 0.0)).xy;
	float sp = length(vv);
	vec2 d = vec2(0.0, 1.0);
	float len = s;
	if (b.y > 0.0) { d = sp > 0.01 ? vv / sp : d; len = s + sp * b.y; }
	vert = pv + vec3(d * vert.y * len + vec2(d.y, -d.x) * vert.x * s, 0.0);
}
