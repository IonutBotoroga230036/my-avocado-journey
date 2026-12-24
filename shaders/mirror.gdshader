shader_type spatial;
// What the camera behind the mirror sees, turned around again.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform float dark = 1.0; // nobody is looking
uniform sampler2D image : source_color, filter_linear, repeat_disable;

void fragment() {
	vec3 seen = texture(image, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y)).rgb;
	float wipe = smoothstep(0.03, 0.0, abs(fract((UV.x + UV.y * 0.7) * 1.0 + 0.2) - 0.5) - 0.02);
	seen = mix(seen, mix(vec3(0.60, 0.74, 0.78), vec3(0.78, 0.88, 0.90), UV.y * 0.6 + UV.x * 0.4), dark);
	ALBEDO = seen * vec3(0.93, 0.97, 0.98) + vec3(0.03, 0.045, 0.05) + wipe * 0.035;
}
