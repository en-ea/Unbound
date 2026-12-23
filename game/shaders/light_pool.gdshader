shader_type spatial;
// A pool of warm lamplight lying on the ground (village_square.gd fades it in at night).
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.6, 0.24, 1.0);
uniform float strength = 0.0;

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float k = smoothstep(1.0, 0.0, d);
	ALBEDO = color.rgb * k * k * strength * 0.42;
}
