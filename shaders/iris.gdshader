shader_type canvas_item;
// A curtain with a hole in the shape of half an avocado. open = 0: shut. 1: there is no curtain left.

uniform float open : hint_range(0.0, 1.0) = 0.0;
uniform vec2 middle = vec2(0.5, 0.53);
uniform vec4 skin : source_color = vec4(0.16, 0.30, 0.09, 1.0);
uniform vec4 flesh : source_color = vec4(0.80, 0.87, 0.46, 1.0);

// How far away the edge is. A big circle below, a small one above, and everything in between.
float avocado(vec2 p) {
	const float LOW = 1.0;
	const float TOP = 0.52;
	const float HIGH = 1.30;
	p.x = abs(p.x);
	float b = (LOW - TOP) / HIGH;
	float a = sqrt(1.0 - b * b);
	float k = dot(p, vec2(-b, a));
	if (k < 0.0) {
		return length(p) - LOW;
	}
	if (k > a * HIGH) {
		return length(p - vec2(0.0, HIGH)) - TOP;
	}
	return dot(p, vec2(a, b)) - LOW;
}

void fragment() {
	vec2 screen = vec2(1.0 / SCREEN_PIXEL_SIZE.x, 1.0 / SCREEN_PIXEL_SIZE.y);
	vec2 dots = floor(UV * screen / 6.0) * 6.0 / screen;
	vec2 p = (dots - middle) * vec2(screen.x / screen.y, -1.0);
	float size = open * open * 2.3;
	float edge = size < 0.001 ? 1.0 : avocado(p / size + vec2(0.0, 0.35)) * size;
	vec4 picture = texture(TEXTURE, UV);
	if (open > 0.0 && edge < 0.0) {
		picture.a = 0.0;
	} else if (open > 0.0 && edge < 0.022) {
		picture = flesh;
	} else if (open > 0.0 && edge < 0.052) {
		picture = skin;
	}
	COLOR = picture;
}
