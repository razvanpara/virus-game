shader_type spatial;
// Procedural panel-block facade: windows, floor seams, snow on roofs.
// `fade` dithers the mesh away so interiors and streets stay readable.
uniform vec3 base : source_color = vec3(0.4);
uniform float windows = 1.0;
uniform float lit_ratio = 0.3;
instance uniform float fade = 1.0;
instance uniform float stump = 0.0;  // height that stays solid while faded
instance uniform vec4 rect = vec4(-9999.0, -9999.0, 9999.0, 9999.0);  // footprint: no window is cut by a corner
instance uniform float top = 9999.0;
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
		float lo = abs(wn.x) > 0.5 ? rect.y : rect.x;
		float hi = abs(wn.x) > 0.5 ? rect.w : rect.z;
		float mid = (id.x + 0.5) * 2.8;
		bool whole = mid - 0.85 > lo && mid + 0.85 < hi && (id.y + 0.9) * 3.2 < top;
		// Streaks under the ledges, and a pale frame round each window.
		col *= 1.0 - 0.16 * hash(vec2(floor(u * 5.0), id.y)) * smoothstep(0.47, 0.0, f.y);
		if (windows > 0.5 && whole && f.x > 0.21 && f.x < 0.79 && f.y > 0.45 && f.y < 0.885) {
			col = base * 1.35 + 0.05;
		}
		if (windows > 0.5 && whole && f.x > 0.24 && f.x < 0.76 && f.y > 0.47 && f.y < 0.86) {
			float h = hash(id + floor(wn.xz * 3.0) * 17.0 + floor(base.rg * 90.0));
			float lit = step(1.0 - lit_ratio, h);
			vec3 warm = mix(vec3(1.0, 0.52, 0.16), vec3(1.0, 0.78, 0.45), hash(id + 9.0));
			float frame = max(step(abs(f.x - 0.5), 0.015), step(abs(f.y - 0.74), 0.01) * step(0.5, f.x));
			// Curtains: drawn to a different width behind every window.
			float open = 0.05 + 0.2 * hash(id + 21.0);
			float cloth = step(open, abs(f.x - 0.5)) * (0.85 + 0.15 * sin(f.x * 150.0));
			warm *= mix(1.0, 0.45, cloth * step(0.3, hash(id + 5.0)));
			col = mix(vec3(0.05, 0.07, 0.09), warm * 0.5, lit * night_amount);
			em = warm * lit * night_amount * 1.5 * (1.0 - frame);
			col = mix(col, base * 1.2, frame);
			rough = mix(0.25, 0.9, frame);
		}
	}
	ALBEDO = col;
	EMISSION = em;
	ROUGHNESS = rough;
}
