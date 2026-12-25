shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
void vertex() {
	mat4 world = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * world * mat4(vec4(size, 0, 0, 0), vec4(0, size, 0, 0), vec4(0, 0, size, 0), vec4(0, 0, 0, 1));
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
	vec2 q = UV * 2.0 - 1.0;
	float n = value(UV * vec2(4.0, 3.0) + vec2(0.0, TIME * 3.0));
	float body = smoothstep(0.85, 0.05, length(q * vec2(1.35 + UV.y * -0.4, 0.95)) + (n - 0.5) * 0.7);
	ALBEDO = mix(vec3(0.9, 0.16, 0.02), vec3(1.0, 0.72, 0.28), body) * body * 0.55;
	ALPHA = body;
}
