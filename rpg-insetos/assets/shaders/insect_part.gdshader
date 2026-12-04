// Parte opaca de inseto (corte por alfa + profundidade): carapaças, patas, escamas.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

#include "res://assets/shaders/insect_common.gdshaderinc"

uniform float alpha_cut : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	vec3 albedo; float alpha; vec3 nm; float rough; vec3 emi; vec3 back;
	insect_fragment(UV, VIEW, albedo, alpha, nm, rough, emi, back);
	ALBEDO = albedo;
	ALPHA = alpha;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	EMISSION = emi;
	BACKLIGHT = back;
}

void light() {
	insect_light(NORMAL, LIGHT, VIEW, LIGHT_COLOR, ATTENUATION, 0.5, DIFFUSE_LIGHT, SPECULAR_LIGHT);
}
