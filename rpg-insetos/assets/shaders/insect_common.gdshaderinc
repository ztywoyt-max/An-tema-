// Núcleo comum dos shaders de partes de insetos (rig 2.5D pintado).
// Adaptação cromática por região: os perfis atmosféricos escrevem os globals atmo_*.

#include "res://assets/shaders/atmo_common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D material_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D dissolve_noise : hint_default_white, filter_linear, repeat_enable;

uniform float sheen : hint_range(0.0, 1.0) = 0.5;
uniform float iridescence : hint_range(0.0, 1.0) = 0.0;
uniform float translucency : hint_range(0.0, 1.0) = 0.0;
uniform vec4 emission_color : source_color = vec4(1.0, 0.82, 0.45, 1.0);
uniform float emission_strength = 0.0;

// Por instância (sem duplicar materiais): flash de dano, dissolução, tom de status.
instance uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform float dissolve = 0.0;
instance uniform vec4 status_tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform float opacity = 1.0;
instance uniform float glow_boost = 0.0;



// Película fina aproximada (escamas e élitros iridescentes).
vec3 thin_film(float t) {
	return 0.5 + 0.5 * cos(6.28318 * (vec3(0.0, 0.33, 0.67) + t));
}

void insect_fragment(vec2 uv, vec3 view, inout vec3 albedo, inout float alpha, inout vec3 normal_map,
		inout float roughness, inout vec3 emission, inout vec3 backlight) {
	vec4 a = texture(albedo_tex, uv);
	vec3 mat = texture(material_tex, uv).rgb;
	vec3 nm = texture(normal_tex, uv).rgb;
	vec3 n = nm * 2.0 - 1.0;
	float edge = clamp(1.0 - n.z, 0.0, 1.0);
	vec3 col = atmo_adjust(a.rgb);

	// Reflexos tingidos pela atmosfera (besouro verde: dourado no bosque, rubro na mata, azul nas cavernas).
	float refl = clamp(mat.b * (0.4 + sheen), 0.0, 1.0) * atmo_reflect.a;
	vec3 tinted = col * mix(vec3(1.0), atmo_reflect.rgb * 1.55, 0.85) + atmo_reflect.rgb * 0.06;
	col = mix(col, tinted, refl);

	// Iridescência: o tom gira com a inclinação da superfície.
	float irid = mat.r * iridescence;
	vec3 film = thin_film(edge * 1.3 + n.x * 0.35 + n.y * 0.2 + dot(view, vec3(0.15)));
	col = mix(col, col * (0.55 + film * 0.9), irid * 0.55);

	// Umidade: escurece o albedo e deixa a superfície mais lisa.
	col *= 1.0 - 0.22 * atmo_wetness * (1.0 - mat.b);

	// Tom de status (veneno, seda, feromônio...).
	col = mix(col, col * status_tint.rgb * 1.3, status_tint.a);

	albedo = col;
	alpha = a.a * opacity;
	normal_map = nm;
	roughness = mix(0.9, 0.18, clamp(mat.b * sheen * 1.3 + atmo_wetness * 0.35, 0.0, 1.0));

	// Luz de recorte (contorno iluminado pela atmosfera), mais forte em cima.
	float rim = pow(edge, 1.6) * (0.55 + 0.45 * n.y);
	emission = atmo_rim.rgb * atmo_rim.a * rim * 0.9;
	emission += mat.g * emission_color.rgb * emission_strength;
	emission += flash_color.rgb * flash_color.a * 1.6;
	emission += col * glow_boost;
	backlight = col * translucency;

	// Dissolução (derrota / ilusões).
	if (dissolve > 0.0) {
		float dn = texture(dissolve_noise, uv * 2.3).r;
		if (dn < dissolve) {
			alpha = 0.0;
		}
		float band = smoothstep(dissolve + 0.08, dissolve, dn);
		emission += vec3(1.0, 0.7, 0.3) * band * 3.0;
	}
}

void insect_light(vec3 normal, vec3 light, vec3 view, vec3 light_color, float attenuation, float rough,
		inout vec3 diffuse_light, inout vec3 specular_light) {
	float ndl = dot(normal, light);
	float wrap = clamp((ndl + 0.45) / 1.45, 0.0, 1.0);
	float lit = wrap * attenuation;
	vec3 tint = mix(atmo_shadow.rgb, vec3(1.0), smoothstep(0.05, 0.85, lit));
	float shaped = mix(0.72 * attenuation + 0.08, lit, atmo_light_influence);
	diffuse_light += light_color / PI * shaped * mix(vec3(1.0), tint, atmo_shadow.a);
	vec3 h = normalize(light + view);
	float shin = mix(6.0, 80.0, 1.0 - rough);
	float s = pow(max(dot(normal, h), 0.0), shin) * (1.0 - rough);
	specular_light += light_color / PI * s * attenuation * 0.9;
}
