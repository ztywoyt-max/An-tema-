// Parte translúcida (asas membranosas): mistura alfa, retroiluminação.
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;

#include "res://assets/shaders/insect_common.gdshaderinc"

uniform float base_opacity : hint_range(0.0, 1.0) = 0.7;

void fragment() {
	vec3 albedo; float alpha; vec3 nm; float rough; vec3 emi; vec3 back;
	insect_fragment(UV, VIEW, albedo, alpha, nm, rough, emi, back);
	ALBEDO = albedo;
	ALPHA = alpha * base_opacity;
	NORMAL_MAP = nm;
	ROUGHNESS = rough;
	SPECULAR = 0.6;
	EMISSION = emi;
	BACKLIGHT = albedo * max(translucency, 0.5);
}

void light() {
	insect_light(NORMAL, LIGHT, VIEW, LIGHT_COLOR, ATTENUATION, 0.4, DIFFUSE_LIGHT, SPECULAR_LIGHT);
}
