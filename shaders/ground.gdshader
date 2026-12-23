shader_type spatial;
// Slush: base surface with patches of dirty snow, wet where it has melted.
uniform vec3 base : source_color = vec3(0.13);
uniform vec3 snow : source_color = vec3(0.55, 0.59, 0.65);
uniform float snow_amount = 0.4;
varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(wp.xz * 0.23) * 0.6 + noise(wp.xz * 0.9) * 0.3 + noise(wp.xz * 4.0) * 0.1;
	float s = smoothstep(1.0 - snow_amount - 0.12, 1.0 - snow_amount + 0.12, n);
	ALBEDO = mix(base * (0.8 + 0.4 * noise(wp.xz * 2.5)), snow, s * 0.85);
	ROUGHNESS = mix(0.38, 0.95, s);
	SPECULAR = 0.4;
}
