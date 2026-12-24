shader_type spatial;
render_mode cull_disabled;

uniform float damage : hint_range(0.0, 1.0) = 0.0;

// A diagonal smear, two narrow trails and a scattering of small spots.
float stain(vec2 p, float seed) {
	float y = p.y - p.x * (0.16 + 0.65 * sin(seed));
	float ridge = abs(y + 0.09 * sin(12.0 * p.x + seed));
	float d = length(vec2(p.x, ridge * 2.8)) - 0.91;
	float trail = 0.41 + 0.29 * cos(seed);
	d = min(d, length(vec2((p.x + 0.17) * 5.0, p.y + trail)) - trail - 0.08);
	d = min(d, length(vec2((p.x - 0.31) * 4.0, p.y + 0.17)) - 0.61 + 0.6 * trail);
	d = min(d, length(p - vec2(-0.78, 0.29)) - 0.14);
	d = min(d, length(p - vec2(0.23, 0.66)) - 0.105);
	d = min(d, length(p - vec2(0.74, -0.36)) - 0.12);
	d = min(d, length(p - vec2(-0.25, -1.41)) - 0.115);
	return d;
}

void fragment() {
	vec3 tint = COLOR.rgb;
	if (damage > UV2.x) {
		float severity = smoothstep(0.0, 0.35, damage - UV2.x);
		vec2 p = UV / (0.042 + 0.056 * severity);
		float seed = UV2.x * 32.0 + UV2.y;
		p.x *= UV2.y * (1.15 + 0.38 * cos(seed));
		p.y *= 1.25 + 0.32 * sin(seed);
		float d = stain(p, seed);
		vec3 blood = mix(vec3(0.24, 0.012, 0.056), vec3(0.66, 0.033, 0.075), smoothstep(-0.56, -0.09, d));
		tint = mix(tint, blood, (1.0 - smoothstep(-0.06, 0.05, d)) * min(1.0, (damage - UV2.x) * 11.0));
	}
	if (!OUTPUT_IS_SRGB) {
		tint = mix(tint / 12.92, pow((tint + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), tint));
	}
	ALBEDO = tint;
	METALLIC = 0.24;
	ROUGHNESS = 0.57;
}
