shader_type spatial;
render_mode cull_disabled, depth_draw_always;
// The pond. The moon is in it, too.

uniform vec3 shallow : source_color = vec3(0.16, 0.30, 0.36);
uniform vec3 deep : source_color = vec3(0.03, 0.07, 0.13);
uniform vec3 moon = vec3(0.86, 0.32, 0.40);
uniform float moonlight = 1.0;
uniform float rain = 0.0;
uniform vec4 ring = vec4(0.0, 0.0, 0.0, 0.0);  // where something fell in: x, z, how long ago, how hard

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float height(vec2 p) {
	float h = 0.10 * (sin(p.x * 0.5 + TIME * 0.9) + sin(p.y * 0.7 - TIME * 0.8 + p.x * 0.3));
	float d = distance(p, ring.xy);
	h += ring.w * sin(d * 2.2 - ring.z * 9.0) * exp(-d * 0.18 - ring.z * 1.3) * step(d, ring.z * 9.0 + 1.0);
	vec2 cell = floor(p * 0.55);
	float when = fract(TIME * 0.9 + hash(cell));
	float r = distance(p, (cell + 0.2 + 0.6 * vec2(hash(cell + 1.7), hash(cell + 4.1))) / 0.55);
	h += rain * 0.5 * sin(r * 9.0 - when * 16.0) * exp(-r * 1.6) * (1.0 - when) * step(r, when * 2.2);
	return h;
}

void fragment() {
	vec2 p = (floor(world.xz * 4.0) + 0.5) / 4.0;
	float h = height(p);
	float dx = height(p + vec2(0.25, 0.0)) - h;
	float dz = height(p + vec2(0.0, 0.25)) - h;
	vec3 n = normalize(vec3(-dx * 1.4, 1.0, -dz * 1.4));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 back = reflect(-eye, n);
	float disc = smoothstep(0.9915, 0.9935, dot(back, normalize(moon)));
	float trail = pow(max(dot(back, normalize(moon)), 0.0), 60.0) * step(0.55, hash(p + floor(TIME * 5.0) * 0.013));
	float rim = pow(1.0 - max(dot(eye, n), 0.0), 3.0);
	vec3 c = mix(deep, shallow, clamp(0.35 + h * 1.2, 0.0, 1.0));
	c = mix(c, vec3(0.20, 0.25, 0.42), rim * 0.7);
	ALBEDO = c;
	EMISSION = vec3(1.0, 0.94, 0.80) * (disc * 0.85 + trail * 0.35) * moonlight + vec3(0.7, 0.8, 0.9) * step(0.30, h) * 0.12;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	ALPHA = 0.93;
}
