shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, world_vertex_coords;
// Rain. Every drop has a place in a box, and the box goes where the camera goes.

uniform vec3 middle = vec3(0.0);
uniform vec3 box = vec3(46.0, 34.0, 46.0);
uniform float fast = 52.0;
uniform vec2 slant = vec2(-0.16, 0.05);
uniform float much : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color : source_color = vec3(0.70, 0.80, 1.0);
uniform vec4 dry = vec4(0.0);  // from x to x, and up to y, it does not rain in front of z = 0. The last one switches it on

varying float gone;

void vertex() {
	// The transform of every instance is only its place in the box.
	vec3 home = MODEL_MATRIX[3].xyz;
	vec3 local = VERTEX - home;
	float seed = fract(home.x * 0.137 + home.z * 0.311);
	vec3 p = home;
	p.y -= TIME * fast * (0.85 + 0.3 * seed);
	p.xz += slant * (home.y - p.y);
	p = mod(p - middle + box * 0.5, box) - box * 0.5 + middle;
	local.xz += slant * local.y;
	VERTEX = p + local;
	gone = step(much, fract(seed * 7.31)) + step(p.y, 0.8);  // the whole drop, not only its lower end
	if (dry.w > 0.5) {
		gone += step(dry.x, p.x) * step(p.x, dry.y) * step(p.y, dry.z) + step(-1.2, p.z);
	}
	if (gone > 0.5) {
		VERTEX = vec3(0.0, -900.0, 0.0);
	}
}

void fragment() {
	ALBEDO = color;
	ALPHA = 0.40 * smoothstep(3.0, 13.0, length(VERTEX));  // nobody wants one right in front of the lens
}
