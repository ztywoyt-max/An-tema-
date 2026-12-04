// Raio de luz entre o capim: faixa aditiva com poeira em movimento.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://assets/shaders/atmo_common.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform float intensity = 0.35;
uniform sampler2D noise_tex : hint_default_white, filter_linear, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;

void fragment() {
	float edge = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x);
	float fall = smoothstep(1.0, 0.55, UV.y) * smoothstep(0.0, 0.12, UV.y);
	float n = texture(noise_tex, vec2(UV.x * 1.5 + TIME * 0.01, UV.y * 0.6 - TIME * 0.03)).r;
	float dust = texture(noise_tex, UV * vec2(6.0, 9.0) + vec2(TIME * 0.02, -TIME * 0.05)).r;
	// suaviza onde o raio cruza a geometria (partícula suave)
	float scene = texture(depth_tex, SCREEN_UV).r;
	vec4 sp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene, 1.0);
	float scene_z = -sp.z / sp.w;
	float frag_z = -VERTEX.z;
	float soft = clamp((scene_z - frag_z) / 1.5, 0.0, 1.0);
	float a = edge * fall * (0.6 + 0.6 * n) * soft;
	vec3 c = mix(color.rgb, atmo_glow.rgb, 0.35);
	ALBEDO = c * a * intensity * (0.85 + dust * 0.4);
}
