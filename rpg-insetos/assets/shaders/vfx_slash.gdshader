shader_type spatial;
// Arco de corte: um crescente que se desenha (progress 0→0.5) e se apaga (0.5→1).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.9, 1.0);
uniform float progress = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);                    // -PI..PI
	float t = (a + 3.14159) / 6.28318;           // 0..1 ao longo do arco
	float head = clamp(progress * 2.0, 0.0, 1.0);
	float tail = clamp(progress * 2.0 - 1.0, 0.0, 1.0);
	float along = smoothstep(tail - 0.02, tail + 0.12, t) * (1.0 - smoothstep(head - 0.02, head, t));
	// espessura afina nas pontas do arco
	float thick = 0.09 * sin(clamp((t - tail) / max(head - tail, 0.001), 0.0, 1.0) * 3.14159);
	float band = 1.0 - smoothstep(thick * 0.2, thick, abs(r - 0.78));
	float core = 1.0 - smoothstep(0.0, thick * 0.35, abs(r - 0.78));
	float alpha = band * along;
	ALBEDO = mix(tint.rgb, vec3(1.0), core * 0.8) * 2.2;
	ALPHA = clamp(alpha * tint.a, 0.0, 1.0);
}
