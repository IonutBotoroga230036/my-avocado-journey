shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// One material for every voxel in the game. Colours come from the voxels themselves,
// COLOR.a says how much a voxel glows. One face can cover many voxels: UV counts them, which
// is enough to draw the thin line around each cube and to make each a bit lighter or darker.

uniform float edge : hint_range(0.0, 1.0) = 0.17;
uniform float rough : hint_range(0.0, 1.0) = 0.84;
uniform float glow_energy = 2.6;
uniform float see_through : hint_range(0.0, 1.0) = 0.0; // how far it may vanish when it blocks the view
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;
instance uniform float hide : hint_range(0.0, 1.0) = 0.0; // 1 = everything in front of the avocado is gone
global uniform vec3 view_target; // the avocado, set by camera_rig.gd

varying vec3 world;
varying flat vec2 grain;  // number of the first voxel of this face, and which way the face looks

// How much that number grows with every voxel along the face. Same as in voxel_mesher.gd.
const ivec2 GRAIN_STEP[6] = { ivec2(283, 179), ivec2(179, 283), ivec2(73, 283), ivec2(283, 73), ivec2(179, 73), ivec2(73, 179) };

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	grain = UV2;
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
	vec3 color = COLOR.rgb;
	if (grain.y > -0.5) {
		color *= mix(0.98, grain_at(UV), clamp(2.1 - far * 1.4, 0.0, 1.0));
	}
	vec3 c = color * (1.0 - edge * line);
	ALBEDO = mix(c, vec3(1.0), flash);
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	EMISSION = color * COLOR.a * glow_energy + vec3(flash * 0.6);
}
