// Céu pintado: gradiente quente, brilho do sol difuso e nuvens/pólen em pinceladas largas.
shader_type sky;

uniform vec4 top_color : source_color = vec4(0.82, 0.62, 0.34, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.97, 0.86, 0.58, 1.0);
uniform vec4 sun_color : source_color = vec4(1.0, 0.86, 0.6, 1.0);
uniform vec4 ground_color : source_color = vec4(0.32, 0.22, 0.14, 1.0);
uniform sampler2D clouds : hint_default_black, filter_linear, repeat_enable;
uniform float cloud_amount = 0.35;

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = mix(horizon_color.rgb, top_color.rgb, smoothstep(0.0, 0.6, h));
	col = mix(col, ground_color.rgb, smoothstep(0.0, -0.25, h));
	vec3 sd = normalize(LIGHT0_DIRECTION);
	float sdot = max(dot(d, sd), 0.0);
	col += sun_color.rgb * (pow(sdot, 6.0) * 0.35 + pow(sdot, 64.0) * 0.6);
	if (h > -0.05) {
		vec2 uv = d.xz / (h + 0.25);
		float c = texture(clouds, uv * 0.12 + vec2(TIME * 0.002, 0.0)).r;
		c = smoothstep(0.45, 0.85, c) * cloud_amount * smoothstep(-0.05, 0.25, h);
		col = mix(col, mix(horizon_color.rgb * 1.08, sun_color.rgb, 0.3), c);
	}
	COLOR = col;
}
