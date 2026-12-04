shader_type canvas_item;
// Vinheta pintada: escurece as bordas com um tom quente, como uma pintura emoldurada.
uniform vec4 tint : source_color = vec4(0.08, 0.04, 0.02, 1.0);
uniform float strength = 0.55;

void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	uv.x *= 1.3;
	float v = smoothstep(0.38, 0.85, length(uv));
	COLOR = vec4(tint.rgb, v * strength);
}
