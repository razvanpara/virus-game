shader_type spatial;
render_mode cull_disabled;
// People and cars: one mesh, one material, coloured per instance.
// Vertex alpha * 8 is the slot; the vertex colour is a fixed colour (slot 0),
// a shade over the slot's colour (1 to 5), or a light (6).

instance uniform vec4 slot1 : source_color = vec4(0.27, 0.29, 0.31, 1.0);   // coat, car paint
instance uniform vec4 slot2 : source_color = vec4(0.14, 0.15, 0.17, 1.0);   // trousers
instance uniform vec4 slot3 : source_color = vec4(0.88, 0.72, 0.6, 1.0);    // skin
instance uniform vec4 slot4 : source_color = vec4(0.16, 0.12, 0.09, 1.0);   // hair
instance uniform vec4 slot5 : source_color = vec4(0.12, 0.13, 0.15, 1.0);   // cap
uniform float gloss = 0.0;
uniform float lift = 0.0;   // 1 for the living: they stay readable away from the lamps
global uniform float night_amount;

varying flat int slot;

void vertex() {
	slot = int(round(COLOR.a * 8.0));
}

void fragment() {
	vec3 c = COLOR.rgb;
	ROUGHNESS = 0.85;
	if (slot == 0) {
		c = pow(c, vec3(2.2));
		ROUGHNESS = mix(0.85, 0.12, gloss);
	} else if (slot == 1) {
		c *= slot1.rgb;
		ROUGHNESS = mix(0.85, 0.55, gloss);
	} else if (slot == 2) {
		c *= slot2.rgb;
	} else if (slot == 3) {
		c *= slot3.rgb;
	} else if (slot == 4) {
		c *= slot4.rgb;
	} else if (slot == 5) {
		c *= slot5.rgb;
	} else {
		c = pow(c, vec3(2.2));
		EMISSION = c * 1.6;
	}
	ALBEDO = c;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION += lift * night_amount * (c * 0.22 + vec3(0.55, 0.68, 0.85) * rim * 0.16);
}
