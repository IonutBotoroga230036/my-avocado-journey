shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_draw_always;
// Glass and ice made of voxels. What is behind it shows through, a little bent and blurred.
// White voxels are frost: you cannot look through those. COLOR.a glows, as in voxel.gdshader.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float clear : hint_range(0.0, 1.0) = 0.6; // how much of what is behind it shows
uniform float bend : hint_range(0.0, 0.2) = 0.02;
uniform float blur : hint_range(0.0, 6.0) = 1.6;
uniform float edge : hint_range(0.0, 1.0) = 0.14;
uniform float bevel : hint_range(0.0, 1.0) = 0.42;
uniform float rough : hint_range(0.0, 1.0) = 0.1;
uniform float shine : hint_range(0.0, 1.0) = 0.6;
uniform float glow_energy = 2.6;
uniform float see_through : hint_range(0.0, 1.0) = 0.0; // same as in voxel.gdshader
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;
instance uniform float hide : hint_range(0.0, 1.0) = 0.0; // 1 = melted away
global uniform vec3 view_target;

varying vec3 world;
varying flat vec3 side_u;
varying flat vec3 side_v;

const vec3 ALONG_U[6] = { vec3(0, 0, 1), vec3(0, 1, 0), vec3(1, 0, 0), vec3(0, 0, 1), vec3(0, 1, 0), vec3(1, 0, 0) };
const vec3 ALONG_V[6] = { vec3(0, 1, 0), vec3(0, 0, 1), vec3(0, 0, 1), vec3(1, 0, 0), vec3(1, 0, 0), vec3(0, 1, 0) };

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	int way = int(max(UV2.y, 0.0) + 0.5);
	mat3 to_view = mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX;
	side_u = normalize(to_view * ALONG_U[way]);
	side_v = normalize(to_view * ALONG_V[way]);
}

float grain(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (hide > 0.0 && grain(floor(world * 5.0 + 0.01)) * 0.8 + dither * 0.2 < hide) {
		discard;
	}
	if (see_through > 0.0 && view_target.y > -500.0) {
		vec3 to = world - CAMERA_POSITION_WORLD;
		vec3 axis = view_target - CAMERA_POSITION_WORLD;
		float reach = length(axis);
		float along = dot(to, axis / reach);
		float hole = max(smoothstep(0.86, 0.94, along / max(length(to), 0.001)), smoothstep(4.2, 3.0, length(to)));
		if (hole * see_through * smoothstep(reach - 0.8, reach - 1.6, along) > dither) {
			discard;
		}
	}
	vec2 e = abs(fract(UV) - 0.5) * 2.0;
	float far = fwidth(UV.x) + fwidth(UV.y);
	float detail = clamp(1.15 - far * 1.7, 0.0, 1.0);
	float line = smoothstep(0.80, 1.0, max(e.x, e.y)) * detail;
	vec2 lean = sign(fract(UV) - 0.5) * smoothstep(0.62, 1.0, e) * bevel * detail;
	NORMAL = normalize(NORMAL + side_u * lean.x + side_v * lean.y);
	vec3 color = COLOR.rgb * (1.0 - edge * line);
	float frost = smoothstep(0.62, 0.86, min(COLOR.r, min(COLOR.g, COLOR.b)));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float through = clear * (1.0 - frost) * (1.0 - 0.75 * rim) * (1.0 - COLOR.a);
	vec3 behind = textureLod(screen, clamp(SCREEN_UV + NORMAL.xy * bend, vec2(0.002), vec2(0.998)), blur).rgb;
	ALBEDO = mix(color * (1.0 - through), vec3(1.0), flash);
	EMISSION = behind * mix(vec3(1.0), COLOR.rgb, 0.55) * through + COLOR.rgb * COLOR.a * glow_energy;
	ROUGHNESS = mix(rough, 0.7, frost);
	SPECULAR = mix(shine, 0.3, frost);
}
