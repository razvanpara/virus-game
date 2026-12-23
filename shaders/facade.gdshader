shader_type spatial;
// Procedural panel-block facade: windows, floor seams, snow on roofs.
// `fade` dithers the mesh away so interiors and streets stay readable.
uniform vec3 base : source_color = vec3(0.4);
uniform float windows = 1.0;
uniform float lit_ratio = 0.3;
instance uniform float fade = 1.0;
instance uniform float stump = 0.0;  // height that stays solid while faded
global uniform float night_amount;
varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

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
	vec3 col = base;
	vec3 em = vec3(0.0);
	float rough = 0.9;
	if (abs(wn.y) > 0.5) {
		col = mix(vec3(0.58, 0.62, 0.68), base, 0.25 * hash(floor(wp.xz * 0.7)));
	} else {
		float u = abs(wn.x) > 0.5 ? wp.z : wp.x;
		vec2 cell = vec2(u / 2.8, wp.y / 3.2);
		vec2 id = floor(cell);
		vec2 f = fract(cell);
		float seam = step(f.y, 0.025) + step(f.x, 0.02);
		col *= 1.0 - 0.3 * min(seam, 1.0);
		col *= 0.88 + 0.12 * hash(id + 3.0);
		col *= mix(0.72, 1.0, smoothstep(0.0, 5.0, wp.y));
		if (windows > 0.5 && f.x > 0.24 && f.x < 0.76 && f.y > 0.47 && f.y < 0.86) {
			float h = hash(id + floor(wn.xz * 3.0) * 17.0 + floor(base.rg * 90.0));
			float lit = step(1.0 - lit_ratio, h);
			vec3 warm = mix(vec3(1.0, 0.52, 0.16), vec3(1.0, 0.78, 0.45), hash(id + 9.0));
			float frame = step(abs(f.x - 0.5), 0.015);
			col = mix(vec3(0.05, 0.07, 0.09), warm * 0.5, lit * night_amount);
			em = warm * lit * night_amount * 1.5 * (1.0 - frame);
			rough = 0.25;
		}
	}
	ALBEDO = col;
	EMISSION = em;
	ROUGHNESS = rough;
}
