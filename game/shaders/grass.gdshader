shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// The living grass carpet (world/grass_field.gd): one patch of tufts that wraps round the camera's view, so it
// is always there and never costs more. Each tuft stands on the ground's own triangles (height_map),
// takes the ground's own colour at its foot and brightens to its tip, sways in gusts you can see
// roll across the meadow, and bends away from your legs. It keeps off paths, ponds, rock and houses.

uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D ground_map : filter_linear, repeat_disable;
uniform sampler2D cover_map : filter_linear, repeat_disable;     // 0 none .. 1 full
uniform sampler2D cloud_noise : filter_linear, repeat_enable;
uniform sampler2D shade_map : filter_linear, hint_default_white;
uniform float world_half = 128.0;
uniform float cloud_strength = 0.12;
uniform vec2 path_points[16];
uniform int path_count = 0;
uniform vec2 pond_center;
uniform float pond_radius = 10.0;
uniform float water_y = -0.45;
uniform vec4 patch_warm : source_color = vec4(0.66, 0.72, 0.36, 1.0);
uniform vec4 patch_cool : source_color = vec4(0.3, 0.5, 0.34, 1.0);
uniform vec2 center;                 // the patch's middle, a little ahead of the camera
uniform vec3 walker;                 // you: the grass parts round your legs
uniform float tile = 44.0;
uniform float max_height = 1000.0;   // no grass above this (snow)
uniform float only_oasis = 0.0;      // Sunreach: just round the water

varying vec3 blade_color;
varying vec3 ground_normal;
varying float tip;

const float STEP = 2.0;

float path_distance(vec2 p) {
	float best = 1e6;
	for (int i = 0; i < path_count - 1; i++) {
		vec2 a = path_points[i];
		vec2 ab = path_points[i + 1] - a;
		float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
		best = min(best, distance(p, a + ab * t));
	}
	return best;
}

void vertex() {
	vec2 seat = MODEL_MATRIX[3].xz;
	vec3 local = VERTEX - MODEL_MATRIX[3].xyz;
	vec2 p = seat + tile * round((center - seat) / tile);
	float rnd = fract(sin(dot(seat, vec2(12.9898, 78.233))) * 43758.5453);

	// The ground's own triangle under the tuft (terrain.gd's grid).
	vec2 g = clamp((p + vec2(world_half)) / STEP, vec2(0.0), vec2(world_half * 2.0 / STEP - 0.01));
	ivec2 c = ivec2(floor(g));
	vec2 f = g - vec2(c);
	float ha = texelFetch(height_map, c, 0).r;
	float hb = texelFetch(height_map, c + ivec2(1, 0), 0).r;
	float hc = texelFetch(height_map, c + ivec2(0, 1), 0).r;
	float hd = texelFetch(height_map, c + ivec2(1, 1), 0).r;
	bool first = f.x + f.y <= 1.0;
	float h = first ? ha + f.x * (hb - ha) + f.y * (hc - ha) : hd + (1.0 - f.x) * (hc - hd) + (1.0 - f.y) * (hb - hd);
	vec2 slope = first ? vec2(hb - ha, hc - ha) : vec2(hd - hc, hd - hb);
	ground_normal = normalize(vec3(-slope.x, STEP, -slope.y));

	// How tall it grows here.
	vec2 uv = (p + vec2(world_half)) / (2.0 * world_half);
	float wobble = textureLod(cloud_noise, p * 0.06, 0.0).r - 0.5;
	float big = textureLod(cloud_noise, p * 0.011 + vec2(0.3, 0.7), 0.0).r;
	float mid = textureLod(cloud_noise, p * 0.045 + vec2(0.1, 0.2), 0.0).r;
	float grow = textureLod(cover_map, uv, 0.0).r;
	grow *= smoothstep(1.55, 2.6, path_distance(p) + wobble * 0.7);
	float pond_d = distance(p, pond_center);
	float near_pond = 1.0 - smoothstep(pond_radius + 5.0, pond_radius + 7.0, pond_d);
	grow *= 1.0 - (1.0 - smoothstep(water_y + 0.38, water_y + 0.6, h)) * near_pond;
	grow *= smoothstep(0.8, 0.9, ground_normal.y) * (1.0 - smoothstep(max_height - 1.0, max_height, h));
	grow *= mix(1.0, 1.0 - smoothstep(pond_radius + 3.0, pond_radius + 9.0, pond_d), only_oasis);
	grow *= 1.0 - smoothstep(tile * 0.36, tile * 0.49, distance(p, center) + rnd * 2.0);
	grow *= 0.55 + 0.6 * smoothstep(0.3, 0.7, mid) + 0.35 * rnd;

	// Its colour: the ground's (terrain.gdshader), so the foot melts into it, and sunlit at the tip.
	vec3 col = textureLod(ground_map, uv, 0.0).rgb;
	col = mix(col, patch_warm.rgb, smoothstep(0.55, 0.8, big) * 0.22);
	col = mix(col, patch_cool.rgb, smoothstep(0.45, 0.2, big) * 0.2);
	col *= 0.97 + 0.06 * mid;
	col *= mix(0.6, 1.0, textureLod(shade_map, uv, 0.0).r);
	float cloud = textureLod(cloud_noise, p * 0.008 + TIME * vec2(0.0035, 0.0015), 0.0).r;
	col *= 1.0 - cloud_strength * smoothstep(0.5, 0.72, cloud);

	tip = UV.y;
	float bend = tip * tip;
	float gust = smoothstep(0.42, 0.75, textureLod(cloud_noise, p * 0.013 - TIME * vec2(0.022, 0.013), 0.0).r);
	vec2 wind = vec2(0.86, 0.5) * (0.05 + 0.26 * gust) + vec2(sin(TIME * 2.3 + p.x * 0.7 + rnd * 4.0), cos(TIME * 1.9 + p.y * 0.8)) * 0.035;
	blade_color = col * mix(0.9, 1.4 + 0.45 * gust + 0.2 * (rnd - 0.5), tip);
	blade_color = mix(blade_color, blade_color * vec3(1.1, 1.04, 0.62), tip * 0.6);

	local.y *= grow;
	local.xz *= min(1.0, grow * 2.5);
	local.xz += wind * bend * grow;
	vec2 away = p - walker.xz;
	float near = (1.0 - smoothstep(0.25, 1.05, length(away))) * step(abs(walker.y - h), 1.6);
	local.xz += normalize(away + vec2(0.001)) * near * 0.42 * tip;
	local.y *= 1.0 - 0.62 * near;
	if (grow < 0.06) {
		local = vec3(0.0);
	}
	VERTEX = vec3(p.x, h - 0.02, p.y) + local;
	NORMAL = ground_normal;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(ground_normal, 0.0)).xyz);      // lit like the ground: no flicker
	ALBEDO = blade_color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.12;
}
