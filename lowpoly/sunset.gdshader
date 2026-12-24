shader_type canvas_item;
uniform float strength : hint_range(0.0, 1.0) = 0.72;
void fragment() {
	// Focus the warm haze on the bright disc, preserving the mountain silhouettes.
	float distance_to_sun = length((UV - vec2(.496,.57)) * vec2(2.55,1.0));
	float haze = (1.0 - smoothstep(.17,.42,distance_to_sun)) * smoothstep(.27,.84,COLOR.g);
	vec3 amber = mix(vec3(.98,.65,.37), vec3(.89,.43,.24), smoothstep(.36,.76,UV.y));
	COLOR.rgb = mix(COLOR.rgb, amber, strength*haze);
}
