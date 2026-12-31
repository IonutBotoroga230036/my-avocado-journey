shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// What is under the grass. Little squares, darker where nobody mows.

uniform vec3 green : source_color = vec3(0.20, 0.33, 0.15);
uniform vec3 dark : source_color = vec3(0.13, 0.23, 0.12);
uniform vec3 soil : source_color = vec3(0.27, 0.19, 0.14);
uniform vec4 hole_a = vec4(0.0);  // x, z, half of the width, half of the depth: the pond
uniform vec4 bed_a = vec4(0.0);  // vegetables
uniform vec4 bed_b = vec4(0.0);  // flowers
uniform vec4 bare = vec4(0.0);  // x, z, radius: the tree
uniform float wet = 0.0;
uniform vec3 tint = vec3(1.0);  // another time of the year
uniform float snow = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float inside(vec2 p, vec4 r) {
	vec2 q = abs(p - r.xy) - r.zw;
	return -max(q.x, q.y);
}

void fragment() {
	vec2 p = world.xz;
	if (hole_a.z > 0.0 && inside(p, hole_a) > 0.0) {
		discard;
	}
	vec2 cell = floor(p * 3.6);
	float n = hash(cell);
	float wide = sin(p.x * 0.13) * sin(p.y * 0.11 + 1.0) + 0.5 * sin(p.x * 0.31 + p.y * 0.23);
	vec3 c = mix(green, dark, clamp(0.5 + 0.45 * wide + (n - 0.5) * 0.5, 0.0, 1.0));
	float earth = max(smoothstep(-0.3, 0.6, inside(p, bed_a) + (n - 0.5) * 0.8), smoothstep(-0.3, 0.6, inside(p, bed_b) + (n - 0.5) * 0.8));
	earth = max(earth, smoothstep(bare.z, bare.z * 0.5, distance(p, bare.xy)) * step(0.25, n));
	c = mix(c, soil * (0.75 + 0.5 * n), earth);
	vec2 e = abs(fract(p * 3.6) - 0.5) * 2.0;
	float far = fwidth(p.x * 3.6) + fwidth(p.y * 3.6);
	c *= 1.0 - 0.16 * smoothstep(0.8, 1.0, max(e.x, e.y)) * clamp(1.2 - far * 1.6, 0.0, 1.0);
	c *= tint;
	c = mix(c, vec3(0.86, 0.91, 1.0) * (0.92 + 0.10 * n), snow * step(n * 0.55, snow));
	ALBEDO = c * mix(1.0, 0.7, wet);
	ROUGHNESS = mix(0.95, 0.45, wet);
	SPECULAR = mix(0.15, 0.5, wet);
}
