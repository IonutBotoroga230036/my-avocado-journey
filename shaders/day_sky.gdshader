shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
// The same sky as at night, and somebody has switched it on.

uniform vec3 low : source_color = vec3(0.80, 0.90, 0.97);
uniform vec3 high : source_color = vec3(0.27, 0.55, 0.88);
uniform vec3 ground : source_color = vec3(0.55, 0.66, 0.60);
uniform vec3 sun = vec3(-0.5, 0.6, 0.5);
uniform vec3 shine : source_color = vec3(1.0, 0.94, 0.76);
uniform float clouds : hint_range(0.0, 1.0) = 0.35;
uniform vec3 white : source_color = vec3(1.0, 1.0, 1.0);
uniform float rays : hint_range(0.0, 1.0) = 0.0;  // 1 = the sun looks like the one in his drawing

const vec3 CRAYON = vec3(1.0, 0.62, 0.05);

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
	vec3 to = normalize(sun);
	float near = max(dot(dir, to), 0.0);
	vec3 c = mix(ground, low, smoothstep(-0.05, 0.02, y));
	c = mix(c, high, smoothstep(0.0, 0.62, y));
	c += shine * (pow(near, 10.0) * 0.22 + pow(near, 90.0) * 0.30);
	// The sun is a square, like everything else here.
	vec3 side = normalize(cross(to, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, to);
	vec2 q = vec2(dot(dir, side), dot(dir, up)) / max(dot(dir, to), 0.001) * mix(1.0, 2.2, rays);
	float seen = step(0.0, dot(dir, to));
	float square = step(max(abs(q.x), abs(q.y)), 0.052) * seen;
	c = mix(c, mix(shine * 1.7, CRAYON, rays), square);
	if (rays > 0.0) {
		vec2 b = (floor(q / 0.0104) + 0.5) * 0.0104;  // drawn with a crayon that only knows squares
		float turn = floor((atan(b.y, b.x) + 0.18) / (PI / 4.0) + 0.5) * (PI / 4.0) - 0.18;
		vec2 r = vec2(dot(b, vec2(cos(turn), sin(turn))), dot(b, vec2(-sin(turn), cos(turn))));
		c = mix(c, CRAYON, step(0.074, r.x) * step(r.x, 0.122) * step(abs(r.y), 0.0088) * rays * seen);
	}
	// Clouds made of blocks.
	vec2 p = floor(dir.xz / (max(y, 0.0) + 0.16) * 14.0) / 14.0 * 1.7 + vec2(TIME * 0.012, TIME * 0.004);
	float d = cloud(p);
	float limit = mix(0.92, 0.18, clouds);
	float there = smoothstep(limit, limit + 0.07, d) * smoothstep(-0.01, 0.10, y);
	float thick = smoothstep(limit + 0.02, limit + 0.32, d);
	c = mix(c, white * mix(1.04, mix(0.84, 0.66, clouds), thick), there * 0.94);
	ALBEDO = c;
}
