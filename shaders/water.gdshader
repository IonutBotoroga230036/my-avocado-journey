shader_type spatial;
render_mode cull_disabled, depth_draw_always;
// Water in the sink, made of little squares like everything else.

uniform vec3 shallow : source_color = vec3(0.45, 0.72, 0.74);
uniform vec3 deep : source_color = vec3(0.13, 0.30, 0.38);
uniform vec3 foam_color : source_color = vec3(0.93, 0.98, 1.0);
uniform vec2 jet = vec2(0.0, -3.4);  // where the water comes down
uniform float jet_on = 1.0;
uniform float whirl = 0.0;  // somebody has pulled the plug
uniform float soap = 1.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float height(vec2 p) {
	float d = distance(p, jet);
	float rings = sin(d * 1.9 - TIME * 8.0) * exp(-d * 0.10) * jet_on;
	float waves = sin(p.x * 0.55 + TIME * 1.3) + sin(p.y * 0.8 - TIME * 1.1 + p.x * 0.3);
	float a = atan(p.y - jet.y, p.x - jet.x);
	float spiral = sin(a * 3.0 + log(d + 1.0) * 7.0 + TIME * 7.0) * whirl;
	return rings * 0.8 + waves * 0.22 + spiral * 0.9;
}

void fragment() {
	vec2 p = (floor(world.xz * 4.0) + 0.5) / 4.0;
	float d = distance(p, jet);
	float h = height(p);
	vec3 c = mix(deep, shallow, clamp(0.45 + 0.34 * h, 0.0, 1.0));
	float grain = hash(p + floor(TIME * 6.0) * 0.01);
	float near_jet = smoothstep(3.4, 0.6, d) * jet_on;
	float bubbles = step(0.80, hash(floor(p * 0.9 + vec2(TIME * 0.05, 0.0)))) * step(0.45, hash(p * 1.7)) * soap;
	float white = max(step(0.55, near_jet * (0.6 + grain)), max(bubbles * 0.9, step(1.05, h + grain * 0.35) * 0.8));
	white = max(white, step(0.72, whirl * smoothstep(3.2, 0.4, d) + grain * 0.4) * whirl);
	c = mix(c, foam_color, white);
	float dx = height(p + vec2(0.25, 0.0)) - h;
	float dz = height(p + vec2(0.0, 0.25)) - h;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-dx * 0.5, 1.0, -dz * 0.5)), 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	ALBEDO = c;
	ROUGHNESS = mix(0.10, 0.6, white);
	SPECULAR = 0.7;
	ALPHA = mix(0.80, 0.97, white);
}
