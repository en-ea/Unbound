shader_type spatial;
// A sheet of fire (the dash's wake, Cinderburst's ring): UV.x runs along it, UV.y from the ground (1) to the tips (0).
// `t` 0..1: it leaps up, then burns away. `along` is how many flames fit across it.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float t = 0.0;
uniform float along = 8.0;
uniform float drawn = 1.0;                        // how much of its length is alight yet

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	if (UV.x > drawn) discard;
	float up = 1.0 - UV.y;
	float x = UV.x * along;
	float tongues = noise(vec2(x * 1.6, TIME * 2.2)) * 0.6 + noise(vec2(x * 3.7, up * 2.0 - TIME * 5.0)) * 0.4;
	float height = (0.35 + tongues * 0.85) * smoothstep(0.0, 0.12, t + 0.05) * (1.0 - t * t);
	float lick = noise(vec2(x * 2.5, up * 3.0 - TIME * 6.0));
	float heat = height - up - lick * 0.22 * up;
	if (heat < 0.0) discard;
	vec3 c = mix(vec3(0.82, 0.13, 0.03), vec3(1.3, 0.5, 0.08), smoothstep(0.02, 0.16, heat));
	ALBEDO = mix(c, vec3(1.6, 1.25, 0.6), smoothstep(0.28, 0.55, heat));
	ALPHA = smoothstep(0.0, 0.05, heat) * (0.9 - 0.5 * t);
}
