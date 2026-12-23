shader_type spatial;
// A ball of fire that swells, boils and tears open from white hot to red to smoke (`t` 0..1).
render_mode unshaded, blend_mix, cull_back, shadows_disabled;

uniform float t = 0.0;
uniform float seed = 0.0;
varying vec3 at;

float hash(vec3 p) { return fract(sin(dot(p, vec3(41.3, 289.1, 113.7))) * 43758.5); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX * 2.6 + vec3(seed, -t * 2.4, seed * 0.7);
	VERTEX *= 0.78 + 0.5 * noise(at);
}

void fragment() {
	float n = noise(at * 1.7) * 0.65 + noise(at * 3.9) * 0.35;
	float open = t * 1.25 - 0.3;                   // the ball tears into holes as it dies
	if (n < open) discard;
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float heat = face * 0.75 + (n - open) * 0.7 - t * 0.95;
	vec3 c = mix(vec3(0.2, 0.07, 0.05), vec3(0.95, 0.2, 0.04), smoothstep(-0.35, 0.05, heat));
	c = mix(c, vec3(1.4, 0.62, 0.12), smoothstep(0.08, 0.34, heat));
	ALBEDO = mix(c, vec3(1.9, 1.6, 1.0), smoothstep(0.42, 0.78, heat));
}
