shader_type spatial;
varying vec3 p;
void vertex() {
	p = VERTEX;
}
float hash(vec2 q) {
	return fract(sin(dot(q, vec2(41.3, 289.1))) * 43758.5);
}
void fragment() {
	float band = hash(vec2(floor(p.y * 26.0), floor(atan(p.x, p.z) * 1.6)));
	float mark = step(0.8, band) * step(0.35, hash(vec2(floor(p.y * 90.0), 2.0)));
	vec3 bark = mix(vec3(0.52, 0.51, 0.47), vec3(0.045, 0.04, 0.038), mark);
	bark = mix(bark, vec3(0.05, 0.045, 0.04), smoothstep(0.7, 0.0, p.y) * 0.8);
	ALBEDO = mix(bark, vec3(0.055, 0.04, 0.038), step(0.5, UV.x));
	ROUGHNESS = 0.9;
}
