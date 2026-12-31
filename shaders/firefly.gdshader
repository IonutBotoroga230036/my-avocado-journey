shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;
// Nobody has ever seen one of them land.

uniform float much : hint_range(0.0, 1.0) = 1.0;
varying float on;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	vec3 local = VERTEX - home;
	float s = fract(home.x * 0.171 + home.z * 0.293 + home.y);
	float t = TIME * (0.35 + 0.3 * s) + s * 60.0;
	vec3 way = vec3(sin(t) + 0.6 * sin(t * 2.3 + 1.0), 0.45 * sin(t * 1.7 + 2.0) + 0.2 * sin(t * 4.1), cos(t * 0.9) + 0.6 * sin(t * 1.9)) * 3.0;
	on = smoothstep(0.15, 0.6, sin(TIME * (1.3 + s) + s * 40.0)) * step(fract(s * 5.7), much);
	VERTEX = home + way + local * (0.3 + 0.7 * on) * step(0.01, on);
}

void fragment() {
	ALBEDO = vec3(1.7, 2.1, 0.55) * on;
}
