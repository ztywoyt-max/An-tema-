// Chão pintado: três texturas contínuas (serapilheira, musgo, trilha) misturadas por um mapa de pintura
// (splat) gerado a partir dos caminhos da cena, com quebra de repetição e adaptação atmosférica.
shader_type spatial;
render_mode cull_back;

#include "res://assets/shaders/atmo_common.gdshaderinc"

uniform sampler2D tex_base : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_base_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_moss_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_path : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_path_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D splat : hint_default_black, filter_linear, repeat_disable; // R musgo, G trilha, B umidade
uniform sampler2D variation : hint_default_white, filter_linear, repeat_enable;
uniform vec4 splat_rect = vec4(-30.0, -40.0, 60.0, 60.0); // x, z, largura, profundidade
uniform float tile = 0.16;          // repetições por unidade
uniform vec3 tint : source_color = vec3(1.0);
uniform float edge_fade = 0.0;       // escurece/esfuma longe do centro (bordas da arena)
uniform vec2 edge_center = vec2(0.0, -6.0);
uniform float edge_radius = 26.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 rot(vec2 p, float a) {
	float c = cos(a), s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

void fragment() {
	vec2 p = wpos.xz;
	float v = texture(variation, p * 0.021).r;
	float v2 = texture(variation, p * 0.07 + 0.37).r;
	// duas amostras com escala/rotação diferentes, misturadas por ruído: some o padrão de azulejo
	vec2 uv1 = p * tile;
	vec2 uv2 = rot(p, 1.1) * tile * 0.77 + 0.31;
	float k = smoothstep(0.35, 0.65, v);
	vec3 base = mix(texture(tex_base, uv1).rgb, texture(tex_base, uv2).rgb, k);
	vec3 base_n = mix(texture(tex_base_n, uv1).rgb, texture(tex_base_n, uv2).rgb, k);
	vec3 moss = texture(tex_moss, uv1 * 1.3).rgb;
	vec3 moss_n = texture(tex_moss_n, uv1 * 1.3).rgb;
	vec3 path = mix(texture(tex_path, uv1 * 0.9).rgb, texture(tex_path, uv2 * 0.9).rgb, k);
	vec3 path_n = texture(tex_path_n, uv1 * 0.9).rgb;

	vec2 suv = (p - splat_rect.xy) / splat_rect.zw;
	vec4 s = texture(splat, suv);
	// bordas orgânicas: o ruído desloca o limiar das manchas
	float m_moss = smoothstep(0.35, 0.65, s.r + (v2 - 0.5) * 0.5);
	float m_path = smoothstep(0.3, 0.7, s.g + (v2 - 0.5) * 0.45);
	vec3 col = mix(base, moss, m_moss);
	vec3 nrm = mix(base_n, moss_n, m_moss);
	col = mix(col, path, m_path);
	nrm = mix(nrm, path_n, m_path);
	// variação de valor em grande escala (manchas de luz pintadas)
	col *= 0.86 + 0.28 * v;
	col *= tint;
	float wet = clamp(s.b + atmo_wetness * 0.6, 0.0, 1.0);
	col *= 1.0 - 0.25 * wet;
	if (edge_fade > 0.0) {
		float d = length(p - edge_center) / edge_radius;
		col = mix(col, atmo_fog.rgb * 0.55, smoothstep(0.75, 1.25, d) * edge_fade);
	}
	ALBEDO = atmo_adjust(col);
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = mix(0.95, 0.35, wet);
	SPECULAR = 0.25 + wet * 0.3;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.35) / 1.35, 0.0, 1.0) * ATTENUATION;
	vec3 tint_s = mix(atmo_shadow.rgb, vec3(1.0), smoothstep(0.05, 0.85, wrap));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrap * mix(vec3(1.0), tint_s, atmo_shadow.a);
}
