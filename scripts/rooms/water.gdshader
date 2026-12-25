shader_type spatial;
render_mode cull_disabled;
// Black standing water: two slow noise layers bend the reflections, silt hides the bottom.
varying vec3 world;


void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}


float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}


float swell(vec2 p) {
	return value(p * 3.1 + TIME * 0.11) * 0.6 + value(p * 7.3 - TIME * 0.17) * 0.3 + value(p * 17.0 + TIME * 0.2) * 0.1;
}


void fragment() {
	vec2 p = world.xz;
	const float STEP = 0.03;
	float h = swell(p);
	vec3 n = normalize(vec3((h - swell(p + vec2(STEP, 0))) * 0.55, 1.0, (h - swell(p + vec2(0, STEP))) * 0.55));
	float scum = smoothstep(0.62, 0.8, value(p * 1.3 + 4.0) * 0.7 + value(p * 9.0) * 0.3);
	ALBEDO = mix(vec3(0.012, 0.016, 0.013), vec3(0.09, 0.075, 0.05), scum * 0.6);
	ROUGHNESS = mix(0.05, 0.5, scum);
	SPECULAR = 0.7;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALPHA = mix(0.9, 0.97, scum);
}
