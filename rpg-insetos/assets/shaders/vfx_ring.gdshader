shader_type spatial;
// Onda de choque: anel que se expande e some.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 tint : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float width = 0.12;
uniform float fade = 1.0;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float ring = 1.0 - smoothstep(0.0, width, abs(r - (1.0 - width)));
	float inner = smoothstep(0.2, 1.0 - width, r) * 0.25;
	ALBEDO = tint.rgb * 1.8;
	ALPHA = clamp((ring + inner * ring) * fade * tint.a, 0.0, 1.0) * step(r, 1.0);
}
