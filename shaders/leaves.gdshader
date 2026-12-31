shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx;
// The crown of the tree: thousands of little blocks. The wind goes through them from one side to the other.

uniform float gust = 0.35;
uniform float wind_speed = 1.0;
uniform float wet = 0.0;
global uniform vec3 view_target;

varying vec3 world;

void vertex() {
	vec3 mid = MODEL_MATRIX[3].xyz;
	float t = TIME * wind_speed;
	float a = sin(t * 1.3 + mid.x * 0.12 + mid.y * 0.09) + 0.5 * sin(t * 3.4 + mid.z * 0.4 + mid.x * 0.3);
	float b = cos(t * 1.05 + mid.z * 0.13 + mid.y * 0.07) + 0.5 * cos(t * 2.9 + mid.y * 0.5);
	VERTEX += vec3(a, 0.35 * b, b) * gust;
	world = VERTEX;
}

void fragment() {
	if (view_target.y > -500.0 && !IN_SHADOW_PASS) {
		vec3 to = world - CAMERA_POSITION_WORLD;
		vec3 axis = view_target - CAMERA_POSITION_WORLD;
		float reach = length(axis);
		float along = dot(to, axis / reach);
		float side = length(to - axis / reach * along);
		float hole = max(smoothstep(3.4, 1.8, side) * smoothstep(reach + 1.0, reach - 0.6, along), smoothstep(5.5, 3.0, length(to)));
		float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (hole > dither) {
			discard;
		}
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = mix(0.8, 0.35, wet);
	SPECULAR = mix(0.25, 0.6, wet);
	BACKLIGHT = COLOR.rgb * 0.45;
}
