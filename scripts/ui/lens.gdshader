shader_type canvas_item;
// Darkens the frame edges only.


void fragment() {
	vec2 q = UV - 0.5;
	COLOR = vec4(0.0, 0.0, 0.0, 0.42 * smoothstep(0.34, 0.86, length(q)));
}
