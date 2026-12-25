shader_type spatial;
// Panel block of flats: seams, windows, balconies and a few lit kitchens.
uniform float seed = 1.0;
uniform float base = 4.0;
varying vec3 local;
varying vec3 normal_local;
varying vec3 world;


void vertex() {
	local = VERTEX;
	normal_local = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


float hash(vec2 p) {
	p += seed * 17.3;
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


void fragment() {
	float along = abs(normal_local.x) > 0.5 ? local.z : local.x;
	vec2 cell = vec2(3.1, 2.8);
	vec2 p = vec2(along, world.y - base - 0.4) / cell;
	vec2 id = floor(p);
	vec2 f = fract(p);
	float panel = 0.75 + 0.25 * hash(id + 3.0);
	vec3 wall = vec3(0.3, 0.29, 0.27) * panel;
	wall *= 1.0 - 0.45 * step(0.985, max(abs(f.x - 0.5), abs(f.y - 0.5)) * 2.0);
	wall *= 0.8 + 0.2 * hash(floor(vec2(along, world.y) * 9.0));
	vec2 lo = vec2(0.24, 0.3);
	vec2 hi = vec2(0.76, 0.84);
	vec2 q = (f - lo) / (hi - lo);
	bool window = q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0 && abs(normal_local.y) < 0.5;
	vec3 color = wall;
	vec3 light = vec3(0.0);
	ROUGHNESS = 0.95;
	if (window) {
		float frame = step(0.93, max(abs(q.x - 0.5), abs(q.y - 0.5)) * 2.0) + step(abs(q.x - 0.62), 0.022) + step(abs(q.y - 0.72), 0.018) * step(0.62, q.x);
		float lit = step(0.72, hash(id + 0.5));
		float kind = hash(id + 9.0);
		vec3 tone = kind < 0.55 ? vec3(1.0, 0.68, 0.34) : (kind < 0.85 ? vec3(0.95, 0.86, 0.7) : vec3(0.35, 0.5, 1.0));
		float curtain = mix(1.0, 0.45, step(q.x, 0.24) + step(0.8, q.x)) * mix(0.75, 1.0, q.y);
		curtain *= 1.0 - 0.7 * step(q.y, 0.24) * step(0.5, hash(id + 5.0)) * step(0.3, hash(floor(vec2(q.x * 9.0, id.y + id.x))));
		color = vec3(0.02, 0.025, 0.035);
		light = tone * lit * curtain * mix(0.35, 0.9, hash(id + 2.0));
		if (frame > 0.0) {
			color = vec3(0.34, 0.34, 0.33);
			light = vec3(0.0);
		}
		ROUGHNESS = 0.3;
	} else if (mod(id.x, 3.0) == 1.0 && f.y < 0.34 && abs(f.x - 0.5) < 0.42 && id.y > 0.0) {
		color = mix(vec3(0.24, 0.27, 0.25), vec3(0.32, 0.22, 0.17), hash(id + 7.0)) * (0.8 + 0.2 * step(0.5, fract(along * 7.0)));
	}
	ALBEDO = color * 0.75;
	EMISSION = light * 0.85;
}
