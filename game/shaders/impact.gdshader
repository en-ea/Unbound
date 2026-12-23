shader_type spatial;
// The flash where a blow lands: a hard white star with long uneven spikes and a ring snapping outward.
// Faces the camera, drawn on top. `t` runs 0..1 over its life, `turn` makes each one different.
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.45, 1.0);
uniform float t = 1.0;
uniform float turn = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.xy *= length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + turn;
	float spikes = pow(abs(cos(a * 2.0)), 14.0) + 0.7 * pow(abs(cos(a * 3.5 + turn * 5.0)), 22.0);
	float open = 1.0 - pow(1.0 - t, 3.0);
	float reach = mix(0.35, 0.95, open) * (0.3 + 0.7 * min(spikes, 1.0));
	float star = smoothstep(reach, reach * 0.25, r) * (1.0 - smoothstep(0.25, 0.8, t));
	float ring = smoothstep(0.09 * (1.0 - t), 0.0, abs(r - open * 0.9)) * (1.0 - t) * 0.8;
	float core = smoothstep(0.4 * (1.0 - t), 0.0, r);
	ALBEDO = mix(color.rgb, vec3(1.0), core) * (star * 1.6 + core * 2.2) + color.rgb * ring;
}
