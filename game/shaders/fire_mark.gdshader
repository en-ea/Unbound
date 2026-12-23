shader_type spatial;
// Fire on the ground, on a flat square. mode 0: the meteor's rune (a ring that closes in as `t` runs to 1).
// mode 1: a scorch mark, its cracks glowing and cooling down (`t` 0 fresh .. 1 gone).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

uniform int mode = 0;
uniform float t = 0.0;
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float band(float d, float at, float w) { return smoothstep(w, w * 0.35, abs(d - at)); }

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX *= 1.0 - 0.4 / max(length(VERTEX), 1.0);        // a little nearer the eye, so bumps in the ground don't cut it
	NORMAL = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	if (mode == 0) {
		float spin = a + TIME * 1.4;
		float lines = band(r, 0.93, 0.035) + band(r, 0.8, 0.018);
		float teeth = step(0.5, fract(spin * 12.0 / 6.28318)) * band(r, 0.865, 0.035);
		float star = 0.0;                                       // two turning triangles
		for (int k = 0; k < 2; k++) {
			float b = a - TIME * 0.9 + float(k) * 1.0472;
			float side = cos(mod(b, 2.0944) - 1.0472) * r;
			star = max(star, band(side, 0.4, 0.02) * step(r, 0.8));
		}
		float closing = band(r, mix(1.0, 0.06, t * t), 0.06);     // the shadow of what's coming
		float fill = (1.0 - smoothstep(0.0, 0.95, r)) * t * t * 0.75;
		float ink = clamp(lines + teeth * 0.8 + star * 0.8, 0.0, 1.0);
		ALBEDO = mix(vec3(1.25, 0.32, 0.05), vec3(1.7, 1.1, 0.45), max(closing, ink * t));
		ALPHA = clamp((ink * 0.9 + fill) * smoothstep(0.0, 0.15, t) + closing * 0.95, 0.0, 1.0) * step(r, 1.0);
	} else {
		float edge = 0.62 + 0.32 * noise(vec2(a * 2.2 + seed, seed));
		float burnt = smoothstep(edge, edge - 0.3, r);
		float n = abs(noise(p * 4.5 + seed) - 0.5) + 0.5 * abs(noise(p * 9.0 - seed) - 0.5);
		float crack = smoothstep(0.13, 0.02, n) * smoothstep(0.75, 0.2, r + t * 0.75);
		ALBEDO = mix(vec3(0.09, 0.055, 0.04), vec3(1.6, 0.5, 0.08), crack);
		ALPHA = burnt * mix(0.5, 1.0, crack) * (1.0 - smoothstep(0.65, 1.0, t));
	}
}
