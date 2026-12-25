shader_type spatial;
// Striped mattress cotton with yellowed stains.
render_mode cull_disabled;
varying vec3 world;


void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}


void fragment() {
	float s = abs(fract(UV.x * 7.0) - 0.5);
	vec3 cloth = vec3(0.36, 0.33, 0.27);
	cloth = mix(cloth, vec3(0.12, 0.15, 0.23), smoothstep(0.3, 0.27, s));
	cloth = mix(cloth, vec3(0.32, 0.1, 0.09), smoothstep(0.05, 0.03, abs(s - 0.4)));
	float stain = value(world.xz * 3.1) * 0.6 + value(world.xz * 9.0) * 0.3 + value(world.xz * 30.0) * 0.1;
	cloth *= mix(1.0, 0.42, smoothstep(0.45, 0.75, stain));
	cloth = mix(cloth, vec3(0.13, 0.09, 0.05), smoothstep(0.6, 0.8, stain) * 0.5);
	ALBEDO = cloth * (0.86 + 0.22 * hash(floor(world.xz * 700.0)));
	ROUGHNESS = 0.97;
}
