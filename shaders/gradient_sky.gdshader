shader_type sky;
// Never seen directly. It only colours the ambient light: what comes from the ceiling, from
// the walls and from the floor.

uniform vec3 above : source_color = vec3(0.83, 0.82, 0.86);
uniform vec3 around : source_color = vec3(0.74, 0.74, 0.80);
uniform vec3 below : source_color = vec3(0.82, 0.71, 0.61);

void sky() {
	float y = EYEDIR.y;
	COLOR = y > 0.0 ? mix(around, above, smoothstep(0.0, 0.9, y)) : mix(around, below, smoothstep(0.0, 0.9, -y));
}
