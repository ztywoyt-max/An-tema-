// Gota de orvalho: lente que refrata o fundo, reflexo do céu e brilho do sol.
shader_type spatial;
render_mode cull_back, depth_draw_always, specular_schlick_ggx;

#include "res://assets/shaders/atmo_common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float refraction = 0.08;
uniform vec4 tint : source_color = vec4(0.92, 0.97, 1.0, 1.0);

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec2 off = NORMAL.xy * refraction * (1.0 - fres);
	vec3 bg = textureLod(screen_tex, SCREEN_UV - off, 1.5).rgb;
	vec3 col = bg * tint.rgb * 1.08;
	col = mix(col, atmo_glow.rgb * 1.2, fres * 0.7);
	ALBEDO = vec3(0.0);
	EMISSION = col;
	ROUGHNESS = 0.05;
	METALLIC = 0.0;
	SPECULAR = 0.9;
}
