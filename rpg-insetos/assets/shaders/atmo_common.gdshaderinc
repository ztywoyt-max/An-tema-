// Globais de atmosfera compartilhados por personagens, cenário, chão e céu (ver scripts/core/atmosphere.gd).
#ifndef ATMO_COMMON
#define ATMO_COMMON
global uniform vec4 atmo_tint;            // rgb: tom multiplicador; a: força
global uniform vec4 atmo_reflect;         // cor dos reflexos em quitina/escamas; a: força
global uniform vec4 atmo_shadow;          // cor das sombras pintadas; a: força
global uniform vec4 atmo_rim;             // luz de recorte; a: intensidade
global uniform float atmo_saturation;
global uniform float atmo_contrast;
global uniform float atmo_wetness;        // 0 seco .. 1 molhado
global uniform float atmo_temperature;    // -1 frio .. +1 quente
global uniform float atmo_light_influence;// quanto a luz dinâmica pesa sobre a luz pintada
global uniform vec4 atmo_fog;
global uniform vec4 atmo_glow;
global uniform vec4 atmo_wind;               // xy: direção, z: força, w: velocidade

vec3 atmo_adjust(vec3 c) {
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, atmo_saturation);
	c = (c - 0.45) * atmo_contrast + 0.45;
	c *= vec3(1.0 + 0.07 * atmo_temperature, 1.0 + 0.01 * atmo_temperature, 1.0 - 0.08 * atmo_temperature);
	c *= mix(vec3(1.0), atmo_tint.rgb, atmo_tint.a);
	return max(c, vec3(0.0));
}

#endif
