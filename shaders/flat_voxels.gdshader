shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Walls and floors nobody has damaged yet: one big square that looks exactly like thousands
// of voxels. As soon as something breaks, that part turns into real voxels.

uniform sampler2D colors : source_color, filter_nearest_mipmap_anisotropic, repeat_disable;
uniform float edge : hint_range(0.0, 1.0) = 0.17;
uniform float rough : hint_range(0.0, 1.0) = 0.84;
uniform float shine : hint_range(0.0, 1.0) = 0.3;
uniform vec3 rug = vec3(0.0, 0.0, -1.0); // same as in voxel.gdshader
uniform float bevel : hint_range(0.0, 1.0) = 0.42;
uniform vec3 along_u = vec3(1, 0, 0); // where UV.x and UV.y grow
uniform vec3 along_v = vec3(0, 0, 1);

varying flat vec3 side_u;
varying flat vec3 side_v;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mat3 to_view = mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX;
	side_u = to_view * along_u;
	side_v = to_view * along_v;
}

void fragment() {
	vec2 size = vec2(textureSize(colors, 0));
	vec2 e = abs(fract(UV) - 0.5) * 2.0;
	float detail = clamp(1.15 - (fwidth(UV.x) + fwidth(UV.y)) * 1.7, 0.0, 1.0);
	float line = smoothstep(0.80, 1.0, max(e.x, e.y)) * detail;
	vec2 lean = sign(fract(UV) - 0.5) * smoothstep(0.62, 1.0, e) * bevel * detail;
	NORMAL = normalize(NORMAL + side_u * lean.x + side_v * lean.y);
	ALBEDO = texture(colors, UV / size).rgb * (1.0 - edge * line);
	float soft = step(distance(world.xz, rug.xy), rug.z);
	ROUGHNESS = mix(rough, 0.95, soft);
	SPECULAR = mix(shine, 0.2, soft);
}
