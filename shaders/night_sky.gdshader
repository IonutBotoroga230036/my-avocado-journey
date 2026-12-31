shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
// A summer night with a full moon. Later there are clouds, and later still there is lightning in them.

uniform vec3 ground : source_color = vec3(0.13, 0.15, 0.27);
uniform vec3 low : source_color = vec3(0.30, 0.33, 0.55);
uniform vec3 night : source_color = vec3(0.055, 0.075, 0.20);
uniform vec3 moon = vec3(0.86, 0.32, 0.40);  // where it hangs
uniform float clouds : hint_range(0.0, 1.0) = 0.0;
uniform float flash = 0.0;
uniform float below = 0.0;  // 1: he is above the clouds, and they are down there

varying vec3 dir;

void vertex() {
	dir = normalize(VERTEX);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return soft(p) * 0.55 + soft(p * 2.3 + 7.0) * 0.30 + soft(p * 5.1 + 3.0) * 0.15;
}

void fragment() {
	float y = dir.y;
	float near = max(dot(dir, normalize(moon)), 0.0);
	vec3 c = mix(ground, low, smoothstep(-0.06, 0.04, y));
	c = mix(c, night, smoothstep(0.02, 0.60, y));
	c += vec3(0.42, 0.46, 0.62) * pow(near, 14.0) * 0.55 + vec3(0.9, 0.86, 0.74) * pow(near, 160.0) * 0.30;
	// Stars, each one a little square.
	vec2 cell = vec2(atan(dir.z, dir.x) * 64.0, y * 74.0);
	float s = step(0.978, hash(floor(cell))) * step(0.42, fract(cell.x)) * step(0.42, fract(cell.y));
	float twinkle = 0.55 + 0.45 * sin(TIME * 1.7 + hash(floor(cell) + 3.0) * 40.0);
	c += vec3(0.86, 0.90, 1.0) * s * twinkle * smoothstep(0.05, 0.30, y) * (1.0 - smoothstep(0.94, 0.99, near));
	// Clouds made of blocks. They come from the west.
	vec2 p = floor(dir.xz / (max(y, 0.0) + 0.16) * 14.0) / 14.0 * 1.7 + vec2(TIME * 0.02, TIME * 0.006);
	float d = cloud(p);
	float limit = mix(1.0, 0.16, clouds);
	float there = smoothstep(limit, limit + 0.10, d) * smoothstep(-0.02, 0.10, y);
	float edge = smoothstep(limit + 0.02, limit + 0.30, d);
	vec3 rim = vec3(0.52, 0.56, 0.72) * (0.35 + 1.3 * pow(near, 5.0));
	vec3 dark = mix(vec3(0.13, 0.145, 0.22), vec3(0.085, 0.095, 0.145), clouds);
	vec3 k = mix(rim, dark, edge);
	k += vec3(0.75, 0.80, 1.0) * flash * (0.35 + 0.65 * soft(p * 1.3 + 11.0));
	c = mix(c, k, there);
	c += vec3(0.10, 0.12, 0.18) * flash;
	ALBEDO = c;
}
