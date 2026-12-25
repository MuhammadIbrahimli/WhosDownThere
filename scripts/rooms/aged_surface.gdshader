shader_type spatial;
// World-space concrete, plaster and metal: two projections, painted dado, damp, dirt near the floor.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tile = 0.5;
// 1 keeps only the wear pattern of the texture, so tint is the true paint colour.
uniform float bleach : hint_range(0.0, 1.0) = 0.0;
// Boards run sideways instead of upright.
uniform bool turned = false;
uniform float relief = 1.0;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dado : source_color = vec3(0.13, 0.26, 0.2);
uniform float dado_top = -10.0;
uniform float paint_loss : hint_range(0.0, 1.0) = 0.35;
uniform vec3 stripe : source_color = vec3(0.55, 0.52, 0.42);
uniform float floor_y = 0.0;
uniform float damp : hint_range(0.0, 1.0) = 0.4;
uniform float grime : hint_range(0.0, 1.0) = 0.5;
uniform float puddles : hint_range(0.0, 1.0) = 0.0;
uniform float snow : hint_range(0.0, 1.0) = 0.0;
uniform float rust : hint_range(0.0, 1.0) = 0.0;
// World height of an old flood line: silt below, a dark rim at the line itself.
uniform float tide = -100.0;
varying vec3 world;
varying vec3 facing;


void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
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


float cloud(vec2 p) {
	return value(p) * 0.5 + value(p * 2.13 + 7.1) * 0.27 + value(p * 4.7 + 3.3) * 0.15 + value(p * 11.3) * 0.08;
}


void fragment() {
	vec3 n = abs(facing);
	vec2 uv;
	vec3 t;
	vec3 b;
	if (n.y > 0.65) {
		uv = world.xz;
		t = vec3(1, 0, 0);
		b = vec3(0, 0, -1);
	} else if (n.x > n.z) {
		uv = vec2(world.z, -world.y);
		t = vec3(0, 0, 1);
		b = vec3(0, 1, 0);
	} else {
		uv = vec2(world.x, -world.y);
		t = vec3(1, 0, 0);
		b = vec3(0, 1, 0);
	}
	bool flat_part = n.y > 0.65;
	vec2 mapped = uv * tile;
	if (turned) {
		mapped = mapped.yx;
		vec3 keep = t;
		t = -b;
		b = -keep;
	}
	vec3 base = texture(albedo_map, mapped).rgb;
	if (bleach > 0.0) {
		float mean = max(dot(textureLod(albedo_map, mapped, 9.0).rgb, vec3(0.33)), 0.01);
		base = mix(base, vec3(clamp(pow(dot(base, vec3(0.33)) / mean, 1.5), 0.12, 1.9)), bleach);
	}
	float rough = texture(rough_map, mapped).r;
	float ao = texture(ao_map, mapped).r;
	vec3 bump = texture(normal_map, mapped).xyz * 2.0 - 1.0;
	float big = cloud(uv * 0.55 + 11.0);
	float mid = cloud(uv * 2.4 + 3.0);
	float fine = cloud(uv * 15.0);
	// Repetition breaker.
	base *= mix(0.78, 1.16, big);
	vec3 color = base * tint;
	float height = world.y - floor_y;
	if (dado_top > 0.0 && !flat_part) {
		float edge = height - dado_top + (fine - 0.5) * 0.006;
		float worn = smoothstep(0.0, 0.05, mid * 0.62 + fine * 0.38 - mix(0.72, 0.42, paint_loss) - 0.1 * big);
		float bottom = smoothstep(0.35, 0.0, height) * 0.55;
		float painted = step(edge, 0.0) * (1.0 - clamp(worn + bottom * step(0.45, fine), 0.0, 1.0));
		float lum = dot(base, vec3(0.33));
		vec3 paint = dado * mix(0.72, 1.18, lum * 1.4) * mix(0.85, 1.1, mid);
		color = mix(color, paint, painted);
		rough = mix(rough, 0.42 + 0.25 * fine, painted);
		bump.xy *= mix(1.0, 0.55, painted);
		float line = step(abs(edge - 0.02), 0.014) * step(0.28 + 0.3 * paint_loss, fine * 0.6 + mid * 0.4);
		color = mix(color, stripe * mix(0.8, 1.0, lum), line * 0.8);
		// Shadow under a chipped edge.
		color *= 1.0 - 0.35 * worn * (1.0 - worn) * 4.0 * step(edge, 0.0);
	}
	// Water comes from the ceiling in streaks and creeps up from the floor.
	if (!flat_part) {
		float streak = value(vec2(uv.x * 7.0, uv.y * 0.35)) * value(vec2(uv.x * 23.0 + 5.0, uv.y * 0.6));
		float top = smoothstep(1.2, 3.0, height) * smoothstep(0.42, 0.75, big);
		float wet = damp * clamp(top * streak * 2.6 + smoothstep(0.5, 0.0, height + mid * 0.5 - 0.28) * 0.8, 0.0, 1.0);
		color *= 1.0 - 0.52 * wet;
		color = mix(color, color * vec3(1.05, 0.82, 0.55), wet * 0.6);
		rough = mix(rough, 0.38, wet * 0.5);
		color *= 1.0 - grime * 0.55 * smoothstep(0.45, 0.0, height + fine * 0.18);
	} else {
		float spots = smoothstep(0.52, 0.72, mid * 0.5 + big * 0.5);
		color *= 1.0 - grime * 0.45 * spots;
	}
	if (world.y < tide + 0.08) {
		float under = smoothstep(tide + 0.02, tide - 0.05, world.y + (fine - 0.5) * 0.05);
		float rim = smoothstep(0.07, 0.0, abs(world.y - tide + (fine - 0.5) * 0.04));
		color = mix(color, vec3(dot(color, vec3(0.33))) * vec3(0.62, 0.5, 0.34) * mix(0.6, 1.1, mid), under * 0.8);
		color *= 1.0 - 0.6 * rim;
		rough = mix(rough, 0.55, under * 0.6);
	}
	if (rust > 0.0) {
		// Bleeding edges first, then bare brown scale; both darker than the paint.
		float field = mid * 0.45 + fine * 0.3 + big * 0.25;
		if (!flat_part) field += 0.12 * smoothstep(0.5, 0.0, height) + 0.07 * value(vec2(uv.x * 19.0, uv.y * 0.9));
		float bleed = smoothstep(0.6 - rust * 0.32, 0.72 - rust * 0.28, field);
		float scale = smoothstep(0.66 - rust * 0.28, 0.71 - rust * 0.26, field);
		color = mix(color, color * vec3(0.8, 0.55, 0.38), bleed * 0.85);
		color = mix(color, vec3(0.105, 0.052, 0.031) * mix(0.55, 1.5, fine), scale);
		rough = mix(rough, 0.92, max(bleed * 0.6, scale));
	}
	float pool = 0.0;
	if (puddles > 0.0 && flat_part && facing.y > 0.5) {
		float level = big * 0.7 + mid * 0.3;
		pool = smoothstep(0.66 - 0.16 * puddles, 0.72 - 0.16 * puddles, level);
		float rim = smoothstep(0.52 - 0.16 * puddles, 0.66 - 0.16 * puddles, level);
		color *= mix(1.0, 0.42, rim);
		rough = mix(mix(rough, 0.42, rim * 0.8), 0.09, pool);
		bump.xy *= 1.0 - 0.97 * pool;
	}
	if (snow > 0.0 && facing.y > 0.35) {
		float cover = smoothstep(0.62 - snow * 0.3, 0.7 - snow * 0.3, big * 0.55 + mid * 0.3 + fine * 0.2) * (1.0 - pool);
		color = mix(color, vec3(0.62, 0.66, 0.72) * mix(0.72, 1.05, fine), cover);
		rough = mix(rough, 0.8, cover);
		bump.xy *= 1.0 - 0.6 * cover;
	}
	ALBEDO = color;
	ROUGHNESS = clamp(rough * (1.0 - gloss * 0.6), 0.03, 1.0);
	METALLIC = metallic * (1.0 - pool);
	SPECULAR = 0.5;
	AO = ao;
	AO_LIGHT_AFFECT = 0.3;
	bump.xy *= relief;
	vec3 wn = normalize(t * bump.x + b * bump.y + facing * max(bump.z, 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
