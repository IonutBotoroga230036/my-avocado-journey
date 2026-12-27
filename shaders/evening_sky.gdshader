shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
// The east, a little after sunset: a pink band over the horizon, and above it the shadow of the
// earth turns into night. That is really what it looks like when a full moon rises.

uniform vec3 ground : source_color = vec3(0.33, 0.30, 0.42);
uniform vec3 pink : source_color = vec3(0.95, 0.58, 0.55);
uniform vec3 violet : source_color = vec3(0.47, 0.38, 0.62);
uniform vec3 night : source_color = vec3(0.13, 0.15, 0.34);
uniform float glow = 1.0;

varying vec3 dir;

void vertex() {
	dir = normalize(VERTEX);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float y = dir.y;
	vec3 c = mix(ground, pink, smoothstep(-0.02, 0.10, y));
	c = mix(c, violet, smoothstep(0.10, 0.30, y));
	c = mix(c, night, smoothstep(0.26, 0.75, y));
	// Stars, each one a little square.
	vec2 cell = vec2(atan(dir.z, dir.x) * 60.0, y * 70.0);
	float s = step(0.985, hash(floor(cell))) * step(0.40, fract(cell.x)) * step(0.40, fract(cell.y));
	float twinkle = 0.6 + 0.4 * sin(TIME * 1.7 + hash(floor(cell) + 3.0) * 40.0);
	c += vec3(0.9, 0.92, 1.0) * s * twinkle * smoothstep(0.22, 0.55, y);
	ALBEDO = c * glow;
}
