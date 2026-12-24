shader_type canvas_item;

// Only key the icon atlas, leaving the button style and its font untouched.
uniform sampler2D atlas : source_color;

void fragment() {
	if (textureSize(TEXTURE, 0) == textureSize(atlas, 0)) {
		vec3 delta = abs(texture(TEXTURE, UV).rgb - vec3(14.0, 8.0, 21.5) / 255.0);
		COLOR.a *= smoothstep(0.012, 0.075, max(delta.r, max(delta.g, delta.b)));
	}
}
