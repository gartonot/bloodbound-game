shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float clock;
varying vec3 heat;

void vertex() {
	float seed = UV.x;
	float h = UV.y;
	if (h < 0.0) {
		// A spark shrinks to zero at both ends of its flight.
		float age = fract(clock * (0.78 + 0.19 * sin(seed)) + seed);
		VERTEX *= sin(age * 3.141593);
		VERTEX += vec3(0.095 * sin(seed * 7.0) + 0.046 * sin(seed + age * 5.0) * age,
				0.15 + age * (0.35 + 0.084 * cos(seed)), 0.02 * cos(seed));
		heat = mix(vec3(1.0, 0.83, 0.2),vec3(1.0, 0.32, 0.03),age);
	} else {
		// The wave travels up each tongue. All offsets vanish at the coal bed.
		float phase = clock * (6.3 + 1.65 * sin(seed)) + seed;
		float wave = phase - h * 4.0;
		float gust = sin(clock * 3.2 - h * 2.8);
		VERTEX.y *= 1.0 + h * (0.19 * sin(phase) + 0.095 * cos(wave * 1.7));
		VERTEX.x += h * (0.036 * sin(wave) + 0.022 * gust);
		VERTEX.z += h * 0.024 * cos(wave * 1.2);
		float cooler = smoothstep(0.12, 1.0, h + 0.06 * cos(wave));
		heat = mix(vec3(1.0, 0.92, 0.39), vec3(1.0, 0.26, 0.025), cooler);
		heat.g *= 0.89 + 0.10 * cos(seed);
	}
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? heat : pow(heat, vec3(2.2));
}
