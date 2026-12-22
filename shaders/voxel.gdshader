shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// One material for every voxel in the game. Colours come from the voxels themselves,
// COLOR.a says how much a voxel glows, UV draws the thin line around each cube.

uniform float edge : hint_range(0.0, 1.0) = 0.17;
uniform float rough : hint_range(0.0, 1.0) = 0.84;
uniform float glow_energy = 2.6;
uniform float see_through : hint_range(0.0, 1.0) = 0.0; // how far it may vanish when it blocks the view
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;
instance uniform float hide : hint_range(0.0, 1.0) = 0.0; // 1 = everything in front of the avocado is gone
global uniform vec3 view_target; // the avocado, set by camera_rig.gd

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	float close = smoothstep(5.0, 3.2, length(to)) * see_through;  // right in front of the lens
	float hole = max(max(cone, close), hide) * smoothstep(reach - 0.8, reach - 1.6, along);
	float dither = fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
	return hole > dither;
}

void fragment() {
	if (see_through + hide > 0.0 && !IN_SHADOW_PASS && blocks_view(FRAGCOORD.xy, CAMERA_POSITION_WORLD)) {
		discard;
	}
	vec2 e = abs(UV - 0.5) * 2.0;
	float detail = clamp(1.15 - (fwidth(UV.x) + fwidth(UV.y)) * 1.7, 0.0, 1.0);
	float line = smoothstep(0.80, 1.0, max(e.x, e.y)) * detail;
	vec3 c = COLOR.rgb * (1.0 - edge * line);
	ALBEDO = mix(c, vec3(1.0), flash);
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	EMISSION = COLOR.rgb * COLOR.a * glow_energy + vec3(flash * 0.6);
}
