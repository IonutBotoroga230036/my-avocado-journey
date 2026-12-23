shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// One material for every voxel in the game. Colours come from the voxels themselves,
// COLOR.a says how much a voxel glows. One face can cover many voxels: UV counts them, which
// is enough to draw the thin line around each cube and to make each a bit lighter or darker.

uniform float edge : hint_range(0.0, 1.0) = 0.17;
uniform float bevel : hint_range(0.0, 1.0) = 0.42; // how far the edges of every cube lean over, so they catch the light
uniform float rough : hint_range(0.0, 1.0) = 0.84;
uniform float shine : hint_range(0.0, 1.0) = 0.3;
uniform float through : hint_range(0.0, 1.0) = 0.0; // light that shines through from behind, for curtains
uniform vec3 rug = vec3(0.0, 0.0, -1.0); // x, z and radius of something soft on a shiny floor
uniform float glow_energy = 2.6;
uniform float see_through : hint_range(0.0, 1.0) = 0.0; // how far it may vanish when it blocks the view
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;
instance uniform float hide : hint_range(0.0, 1.0) = 0.0; // 1 = everything in front of the avocado is gone
instance uniform vec4 tint : source_color = vec4(1.0); // for things that change colour, like old guacamole
global uniform vec3 view_target; // the avocado, set by camera_rig.gd

varying vec3 world;
varying flat vec3 side_u;
varying flat vec3 side_v;
varying flat vec2 grain;  // number of the first voxel of this face, and which way the face looks

// How much that number grows with every voxel along the face. Same as in voxel_mesher.gd.
const ivec2 GRAIN_STEP[6] = { ivec2(283, 179), ivec2(179, 283), ivec2(73, 283), ivec2(283, 73), ivec2(179, 73), ivec2(73, 179) };
// The directions in which UV.x and UV.y grow, for each of the six ways a face can look.
const vec3 ALONG_U[6] = { vec3(0, 0, 1), vec3(0, 1, 0), vec3(1, 0, 0), vec3(0, 0, 1), vec3(0, 1, 0), vec3(1, 0, 0) };
const vec3 ALONG_V[6] = { vec3(0, 1, 0), vec3(0, 0, 1), vec3(0, 0, 1), vec3(1, 0, 0), vec3(1, 0, 0), vec3(0, 1, 0) };

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	grain = UV2;
	int way = int(max(UV2.y, 0.0) + 0.5);
	mat3 to_view = mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX;
	side_u = normalize(to_view * ALONG_U[way]);
	side_v = normalize(to_view * ALONG_V[way]);
}

float grain_at(vec2 uv) {
	ivec2 cell = ivec2(floor(uv)) * GRAIN_STEP[int(grain.y + 0.5)];
	uint n = uint((int(grain.x + 0.5) + cell.x + cell.y) & 1023) * 747796405u + 2891336453u;
	n = ((n >> ((n >> 28u) + 4u)) ^ n) * 277803737u;
	n = (n >> 22u) ^ n;
	return 0.9 + 0.16 * float(n & 65535u) / 65535.0;
}

// Cuts a soft-edged window through whatever stands between the camera and the avocado,
// and dissolves whatever is so close to the camera that it would fill half the screen.
// Big furniture is hidden completely instead (`hide`), but only the part in front of him.
bool blocks_view(vec2 pixel, vec3 eye) {
	if (view_target.y < -500.0) {
		return false;  // a film is running, nothing fades out
	}
	vec3 axis = view_target - eye;
	float reach = length(axis);
	axis /= reach;
	vec3 to = world - eye;
	float along = dot(to, axis);
	float cone = smoothstep(0.86, 0.94, along / max(length(to), 0.001)) * see_through;
	float close = smoothstep(4.2, 3.0, length(to)) * see_through;  // right in front of the lens
	float hole = max(max(cone, close), hide) * smoothstep(reach - 0.8, reach - 1.6, along);
	float dither = fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
	return hole > dither;
}

void fragment() {
	if (see_through + hide > 0.0 && !IN_SHADOW_PASS && blocks_view(FRAGCOORD.xy, CAMERA_POSITION_WORLD)) {
		discard;
	}
	vec2 e = abs(fract(UV) - 0.5) * 2.0;
	float far = fwidth(UV.x) + fwidth(UV.y);  // both of these disappear before they get smaller than a pixel
	float detail = clamp(1.15 - far * 1.7, 0.0, 1.0);
	float line = smoothstep(0.80, 1.0, max(e.x, e.y)) * detail;
	vec2 lean = sign(fract(UV) - 0.5) * smoothstep(0.62, 1.0, e) * bevel * detail;
	NORMAL = normalize(NORMAL + side_u * lean.x + side_v * lean.y);
	vec3 color = COLOR.rgb * tint.rgb;
	if (grain.y > -0.5) {
		color *= mix(0.98, grain_at(UV), clamp(2.1 - far * 1.4, 0.0, 1.0));
	}
	vec3 c = color * (1.0 - edge * line);
	ALBEDO = mix(c, vec3(1.0), flash);
	float soft = step(distance(world.xz, rug.xy), rug.z);
	ROUGHNESS = mix(rough, 0.95, soft);
	SPECULAR = mix(shine, 0.2, soft);
	EMISSION = color * COLOR.a * glow_energy + vec3(flash * 0.6) + mix(color * color, color, 0.35) * vec3(1.0, 0.8, 0.6) * through;
}
