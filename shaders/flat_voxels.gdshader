shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Walls and floors nobody has damaged yet: one big square that looks exactly like thousands
// of voxels. As soon as something breaks, that part turns into real voxels.

uniform sampler2D colors : source_color, filter_nearest_mipmap_anisotropic, repeat_disable;
uniform float edge : hint_range(0.0, 1.0) = 0.17;
uniform float rough : hint_range(0.0, 1.0) = 0.84;

void fragment() {
	vec2 size = vec2(textureSize(colors, 0));
	vec2 e = abs(fract(UV) - 0.5) * 2.0;
	float detail = clamp(1.15 - (fwidth(UV.x) + fwidth(UV.y)) * 1.7, 0.0, 1.0);
	float line = smoothstep(0.80, 1.0, max(e.x, e.y)) * detail;
	ALBEDO = texture(colors, UV / size).rgb * (1.0 - edge * line);
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
