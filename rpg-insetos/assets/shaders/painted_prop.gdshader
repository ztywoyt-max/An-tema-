// Cartão de cenário pintado (capim, cogumelos, raízes, casas): mesmo núcleo dos insetos + vento.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

#include "res://assets/shaders/insect_common.gdshaderinc"

uniform float alpha_cut : hint_range(0.0, 1.0) = 0.5;
uniform float sway = 0.0;          // amplitude do vento (0 = rígido)
uniform float sway_phase = 0.0;
uniform float flat_on_ground = 0.0; // 1 = decalque deitado (folha caída): balança pouco e no plano

void vertex() {
	if (sway > 0.0) {
		vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float k = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.6) * sway;
		float spd = max(atmo_wind.w, 0.1);
		float w = sin(TIME * spd + wp.x * 0.37 + wp.z * 0.29 + sway_phase)
				+ 0.35 * sin(TIME * spd * 2.7 + wp.x * 1.3 + sway_phase * 1.7);
		vec2 dir = normalize(atmo_wind.xy + vec2(0.0001));
		float amt = w * k * (0.35 + atmo_wind.z);
		VERTEX.x += amt * (1.0 - flat_on_ground);
		VERTEX.z += amt * 0.35 * dir.y * (1.0 - flat_on_ground);
	}
}

void fragment() {
	vec3 albedo; float alpha; vec3 nm; float rough; vec3 emi; vec3 back;
	insect_fragment(UV, VIEW, albedo, alpha, nm, rough, emi, back);
	ALBEDO = albedo;
	ALPHA = alpha;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	EMISSION = emi;
	BACKLIGHT = back;
}

void light() {
	insect_light(NORMAL, LIGHT, VIEW, LIGHT_COLOR, ATTENUATION, 0.6, DIFFUSE_LIGHT, SPECULAR_LIGHT);
}
