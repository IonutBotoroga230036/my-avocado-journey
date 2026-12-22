shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Arms, legs, eyes and mouth of the avocado: glossy black, with a rim so they read on dark floors.

void fragment() {
	ALBEDO = vec3(0.012, 0.012, 0.016);
	ROUGHNESS = 0.42;
	SPECULAR = 0.5;
	RIM = 0.35;
	RIM_TINT = 0.0;
}
