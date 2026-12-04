// Transição de tela: 0 = véu de âmbar com bordas orgânicas; 1 = estilhaço/raios (entrada em combate).
shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform int style = 0;
uniform vec4 color_dark : source_color = vec4(0.06, 0.04, 0.03, 1.0);
uniform vec4 color_edge : source_color = vec4(1.0, 0.68, 0.28, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; } return v; }

void fragment() {
	vec2 uv = UV;
	vec2 asp = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float v;
	if (style == 1) {
		vec2 c = (uv - 0.5) * asp;
		float ang = atan(c.y, c.x);
		float rays = noise(vec2(ang * 6.0, 0.0)) * 0.35;
		v = length(c) * 1.4 + rays - fbm(uv * 6.0) * 0.25;
		v = 1.0 - v;
	} else {
		v = fbm(uv * asp * 3.0) * 0.7 + (1.0 - uv.y) * 0.3;
	}
	float p = progress * 1.35 - 0.2;
	float cover = smoothstep(v - 0.02, v + 0.02, p);
	float edge = smoothstep(v - 0.09, v, p) - cover;
	vec3 col = mix(color_edge.rgb * 1.4, color_dark.rgb, cover);
	COLOR = vec4(col, max(cover, edge * 0.9) * step(0.001, progress));
}
