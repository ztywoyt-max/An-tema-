// Fundo pintado (panorama em cilindro): sem iluminação dinâmica, recebe a cor da névoa e da atmosfera.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, fog_disabled;

#include "res://assets/shaders/atmo_common.gdshaderinc"

uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
uniform float repeats = 1.0;     // quantas vezes o panorama se repete no arco (espelhado)
uniform float haze = 0.35;       // quanto da névoa cobre o fundo
uniform float brightness = 1.0;
uniform float alpha_cut = 0.5;

void fragment() {
	float x = UV.x * repeats;
	float u = 1.0 - abs(mod(x, 2.0) - 1.0);
	vec4 t = texture(panorama, vec2(u, UV.y));
	vec3 col = atmo_adjust(t.rgb) * brightness;
	float vh = smoothstep(0.2, 0.95, UV.y);
	col = mix(col, atmo_fog.rgb, haze * (0.55 + 0.45 * vh));
	ALBEDO = col;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
}
