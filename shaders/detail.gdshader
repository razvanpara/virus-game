shader_type spatial;
render_mode cull_disabled;
// What Kit.facade() sticks on a building. Fades with it (see facade.gdshader) and
// carries snow on top.
instance uniform float fade = 1.0;
instance uniform float stump = 0.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (fade < 0.99 && wp.y > stump) {
		vec2 c = mod(floor(FRAGCOORD.xy), 4.0);
		float d = fract((c.x * 5.0 + c.y * 9.0 + floor(c.x * 0.5) * 3.0) / 16.0);
		if (d >= fade) discard;
	}
	ALBEDO = mix(pow(COLOR.rgb, vec3(2.2)), vec3(0.58, 0.62, 0.68), smoothstep(0.75, 0.95, wn.y) * 0.85);
	ROUGHNESS = 0.9;
}
