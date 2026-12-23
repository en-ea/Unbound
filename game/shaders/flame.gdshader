shader_type spatial;
// One flame particle: a teardrop of cartoon fire (pale core, orange body, red rim) that licks and burns away.
// The particle's colour tints it and its alpha is how much is left. Faces the camera.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

varying float seed;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	seed = float(INSTANCE_ID) * 3.17;
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= size;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float up = 0.5 - p.y * 0.5;                      // 0 at the foot, 1 at the tip
	p.x += (noise(vec2(seed, up * 2.5 - TIME * 3.0)) - 0.5) * up * 0.9;
	p.y += 0.25;
	float r = length(vec2(p.x * (1.0 + up * 1.3), p.y * 0.85));
	float n = noise(vec2(p.x * 2.2 + seed, p.y * 2.0 + TIME * 3.5 + seed));
	float heat = 1.0 - r - n * 0.35 - (1.0 - COLOR.a) * 0.75;
	if (heat < 0.02) discard;
	vec3 hot = mix(COLOR.rgb, vec3(1.0, 0.93, 0.62), 0.75) * 1.5;
	vec3 mid = COLOR.rgb * vec3(1.25, 0.95, 0.8);
	vec3 rim = COLOR.rgb * vec3(0.85, 0.34, 0.2);
	vec3 c = mix(rim, mid, smoothstep(0.05, 0.16, heat));
	ALBEDO = mix(c, hot, smoothstep(0.26, 0.42, heat));
	ALPHA = smoothstep(0.02, 0.07, heat) * 0.95;
}
