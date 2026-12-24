shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The avocado. Same look as voxel.gdshader, plus browning: as freshness drops,
// more and more flesh voxels turn brown. UV2.x is a random number per voxel.

uniform float edge : hint_range(0.0, 1.0) = 0.13;
uniform float brown : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dust : source_color = vec4(1.0, 1.0, 1.0, 0.0); // what he rolled through, and how much of it sticks to him
uniform float near_cut = 0.0; // he looks through his own eyes: nothing closer than this
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	if (near_cut > 0.0 && dot(VERTEX, VERTEX) < near_cut * near_cut) {
		discard;
	}
	vec2 e = abs(UV - 0.5) * 2.0;
	float detail = clamp(1.15 - (fwidth(UV.x) + fwidth(UV.y)) * 1.7, 0.0, 1.0);
	float line = smoothstep(0.80, 1.0, max(e.x, e.y)) * detail;
	vec3 c = COLOR.rgb;
	float flesh = smoothstep(0.12, 0.22, c.r);
	float b = smoothstep(UV2.x - 0.10, UV2.x + 0.10, brown * 1.1) * step(0.001, brown);
	vec3 rotten = c * mix(vec3(0.75, 0.55, 0.5), vec3(0.50, 0.27, 0.11), flesh);
	c = mix(c, rotten, b * 0.92);
	c = mix(c, dust.rgb, step(fract(UV2.x * 7.31), dust.a) * 0.9);
	c *= 1.0 - edge * line;
	ALBEDO = mix(c, vec3(1.0), flash);
	ROUGHNESS = 0.7;
	SPECULAR = 0.35;
	RIM = 0.25;
	RIM_TINT = 0.6;
	EMISSION = vec3(flash * 0.6);
}
