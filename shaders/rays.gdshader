shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Rays like on an old fruit crate, made of big square dots.

uniform vec4 one : source_color;
uniform vec4 two : source_color;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(60.0, 24.0);
	p = floor(p / 0.16) * 0.16 + 0.08;
	float turn = atan(p.y, p.x) / TAU * 18.0 + TIME * 0.16;
	ALBEDO = mix(one, two, step(0.5, fract(turn))).rgb;
}
