shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The ground, cut open. The colours come from a picture: one pixel is one voxel, however deep somebody
// has dug at that place. COLOR.r says how dark it is in there.

uniform sampler2D ground : source_color, filter_nearest, repeat_disable;
uniform sampler2D form : filter_nearest, repeat_disable;  // blue: how much it glows
uniform float voxel = 0.25;
uniform float edge : hint_range(0.0, 1.0) = 0.16;
uniform float bevel : hint_range(0.0, 1.0) = 0.40;
uniform float rough : hint_range(0.0, 1.0) = 0.92;
uniform float shine : hint_range(0.0, 1.0) = 0.16;
uniform float heat = 1.0;  // the middle of the heap breathes
uniform float stars = 1.0;  // and these are far below
uniform vec4 call = vec4(0.0, 0.0, 0.0, 0.0);  // somebody answers: where, how far it shines, how bright
uniform vec4 lamp = vec4(0.0, 0.0, 1000.0, 0.0);  // where somebody looks, how far one can see from there, and what is left of the light behind that
uniform vec4 wave = vec4(0.0);  // and this is how far one can hear it: where, how far it has come, how bright
uniform vec3 call_color : source_color = vec3(0.70, 1.0, 0.36);

varying vec3 place;
varying flat vec3 side;
varying flat vec3 side_u;
varying flat vec3 side_v;

void vertex() {
	place = VERTEX / voxel;
	side = NORMAL;
	vec3 u = abs(NORMAL.x) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 v = abs(NORMAL.y) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	mat3 to_view = mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX;
	side_u = to_view * u;
	side_v = to_view * v;
}

float grain(ivec3 c) {
	uint n = uint((c.x * 283 + c.y * 179 + c.z * 73) & 1023) * 747796405u + 2891336453u;
	n = ((n >> ((n >> 28u) + 4u)) ^ n) * 277803737u;
	n = (n >> 22u) ^ n;
	return 0.90 + 0.17 * float(n & 65535u) / 65535.0;
}

void fragment() {
	vec2 uv = abs(side.x) > 0.5 ? place.zy : (abs(side.y) > 0.5 ? place.xz : place.xy);
	vec2 e = abs(fract(uv) - 0.5) * 2.0;
	float far = fwidth(uv.x) + fwidth(uv.y);
	float detail = clamp(1.15 - far * 1.7, 0.0, 1.0);
	float line = smoothstep(0.80, 1.0, max(e.x, e.y)) * detail;
	vec2 lean = sign(fract(uv) - 0.5) * smoothstep(0.62, 1.0, e) * bevel * detail;
	NORMAL = normalize(NORMAL + side_u * lean.x + side_v * lean.y);
	vec3 c = texture(ground, UV).rgb * mix(0.98, grain(ivec3(floor(place - side * 0.5))), clamp(2.1 - far * 1.4, 0.0, 1.0));
	float seen = mix(1.0, lamp.w, smoothstep(lamp.z * 0.45, lamp.z, distance(place.xy * voxel, lamp.xy)));
	ALBEDO = c * COLOR.r * (1.0 - edge * line) * seen;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = rough;
	SPECULAR = shine;
	float g = texture(form, UV).b;
	float hot = step(place.y, -380.0);  // everything down there twinkles, everything up here breathes
	vec2 cell = floor(place.xy);
	float twinkle = 0.55 + 0.45 * sin(TIME * (0.7 + fract(cell.x * 0.37) * 1.3) + cell.x * 1.7 + cell.y * 2.3);
	float breath = heat * (0.82 + 0.18 * sin(TIME * 1.3 + place.x * 0.05) + 0.12 * sin(TIME * 3.1 + place.y * 0.21));
	EMISSION = c * g * mix(breath * 2.3, stars * twinkle * 3.4, hot);
	if (call.w > 0.001) {
		float gap = distance(place.xy * voxel, call.xy);
		EMISSION += (c * 1.6 + 0.05) * call_color * call.w * pow(max(1.0 - gap / max(call.z, 0.01), 0.0), 2.0);
	}
	if (wave.w > 0.001) {
		float gap = distance(floor(place.xy) * voxel, wave.xy) - wave.z;
		EMISSION += (c * 1.3 + 0.02) * call_color * wave.w * exp(-gap * gap * (gap > 0.0 ? 1.1 : 0.07));
	}
}
