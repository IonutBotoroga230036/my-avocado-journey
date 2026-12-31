shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx;
// Grass, flowers and reeds: everything that moves in the wind and gets out of the way of a cat.
// The colours come from the mesh and from every single plant.

uniform float tall = 1.0;  // of the mesh, in its own units
uniform float gust = 0.16;  // how far the wind bends it, as a share of its height
uniform float wind_speed = 1.0;
uniform float upright : hint_range(0.0, 1.0) = 0.55;  // light from above, so a lawn does not look like needles
uniform float rough = 0.85;
uniform float shine = 0.2;
uniform float shade : hint_range(0.0, 1.0) = 0.55;  // darker down there
uniform vec4 pusher = vec4(0.0, -1000.0, 0.0, 3.0);  // a cat
global uniform vec3 view_target;  // and the avocado
uniform vec3 tint = vec3(1.0);  // another time of the year
uniform float snow = 0.0;  // it lies on top of everything

varying vec3 world;
varying float up;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz) * tall;
	float k = clamp((VERTEX.y - foot.y) / max(size, 0.001), 0.0, 1.0);
	up = k;
	float t = TIME * wind_speed;
	vec2 blow = vec2(sin(t * 1.4 + foot.x * 0.10 + foot.z * 0.06) + 0.5 * sin(t * 3.1 + foot.x * 0.47) + 0.6, cos(t * 1.1 + foot.z * 0.11) * 0.7 + 0.4 * sin(t * 3.7 + foot.z * 0.51));
	VERTEX.xz += blow * gust * size * k * k;
	for (int i = 0; i < 2; i++) {
		vec4 who = i == 0 ? pusher : vec4(view_target - vec3(0.0, 0.9, 0.0), 1.05);
		vec2 away = foot.xz - who.xz;
		float gap = length(away);
		float f = smoothstep(who.w, who.w * 0.25, gap) * step(abs(foot.y - who.y), 3.0);
		VERTEX.xz += away / max(gap, 0.05) * f * size * 0.75 * k;
		VERTEX.y -= f * size * 0.55 * k;
	}
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), upright));
	world = VERTEX;
}

void fragment() {
	// What stands right in front of the camera, or between it and him, gets out of the picture.
	if (view_target.y > -500.0 && !IN_SHADOW_PASS) {
		vec3 to = world - CAMERA_POSITION_WORLD;
		vec3 axis = view_target - CAMERA_POSITION_WORLD;
		float reach = length(axis);
		float along = dot(to, axis / reach);
		float side = length(to - axis / reach * along);
		float hole = max(smoothstep(1.5, 0.7, side) * smoothstep(reach - 0.4, reach - 1.4, along), smoothstep(3.0, 1.6, length(to)));
		float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (hole > dither) {
			discard;
		}
	}
	vec3 c = COLOR.rgb * tint;
	c = mix(c, vec3(0.86, 0.91, 1.0), snow * smoothstep(0.25, 0.7, up));
	ALBEDO = c * mix(1.0 - shade, 1.0, up);
	ROUGHNESS = rough;
	SPECULAR = shine;
	BACKLIGHT = c * 0.35 * up;
}
