shader_type spatial;
// One layer of the dog's coat. UV and UV2.x hold the rest position, UV2.y the hair length in metres.
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;
uniform float layer : hint_range(0.0, 1.0) = 0.0;
// Strands per metre.
uniform float density = 520.0;
uniform float wet : hint_range(0.0, 1.0) = 0.12;
varying vec3 rest;
varying float hair;


void vertex() {
	rest = vec3(UV, UV2.x);
	hair = UV2.y;
	vec3 comb = vec3(0.0, -0.55, -0.35) * layer * layer;
	VERTEX += normalize(NORMAL + comb) * hair * layer;
}


float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}


void fragment() {
	// Coarser strands far away, so the coat stays a coat instead of sand.
	vec3 spread = fwidth(rest);
	float far = max(spread.x, max(spread.y, spread.z)) * density;
	vec3 p = rest * density / exp2(clamp(log2(max(far, 0.001)), 0.0, 0.8));
	vec3 cell = floor(p);
	float tall = hash(cell);
	float clump = hash(floor(rest * density * 0.17));
	float height = mix(tall, clump, 0.35);
	if (layer > 0.0) {
		vec3 d = fract(p) - 0.5;
		if (height < layer || dot(d, d) > 0.32 * (1.0 - layer * 0.6)) {
			discard;
		}
		if (hair < 0.002) {
			discard;
		}
	}
	float shade = mix(0.42, 1.12, layer) * mix(0.8, 1.15, tall);
	ALBEDO = COLOR.rgb * mix(1.0, shade, clamp(hair * 120.0, 0.0, 1.0)) * (1.0 - wet) * 0.62;
	ROUGHNESS = 0.88;
	BACKLIGHT = COLOR.rgb * 0.05;
}
