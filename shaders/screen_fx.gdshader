shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float blur = 0.0;
uniform float desaturate = 0.0;
uniform vec4 edge_color : source_color = vec4(0.2, 0.9, 0.3, 1.0);
uniform float edge = 0.0;
uniform float vignette = 0.35;
uniform float wobble = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	uv += wobble * 0.006 * vec2(sin(uv.y * 14.0 + TIME * 4.0), cos(uv.x * 11.0 + TIME * 3.1));
	float r = length((UV - 0.5) * vec2(1.15, 1.0)) * 1.35;
	vec3 c = textureLod(screen_tex, uv, blur * smoothstep(0.12, 0.8, r) * 3.2).rgb;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), desaturate);
	float pulse = 0.85 + 0.15 * sin(TIME * 2.2);
	float e = smoothstep(0.45, 1.05, r) * edge * pulse;
	c = mix(c, edge_color.rgb * (0.25 + c), e);
	c *= 1.0 - vignette * smoothstep(0.4, 1.1, r);
	COLOR = vec4(c, 1.0);
}
