shader_type sky;
// A painted sky (day_night.gd sets the colours): deep blue above, warm haze at the horizon, a sun with a
// soft halo, two rows of puffy clouds standing on the hills with sunlit edges, and stars at night.

uniform vec3 top_color : source_color = vec3(0.3, 0.55, 0.9);
uniform vec3 horizon_color : source_color = vec3(0.8, 0.88, 0.95);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float night = 0.0;
uniform float cloud_amount = 1.0;
uniform float drift = 0.0;
uniform sampler2D noise : filter_linear, repeat_enable;

// How high the cloud bank stands in this direction: big heaps with small round lumps on them.
float bank(float a, float seed, float lift) {
	float heap = textureLod(noise, vec2(a * 2.0 + drift + seed, seed), 0.0).r;
	float x = a * 46.0 + drift * 24.0 + seed * 9.0;            // round puffs along the top, big and small
	float puff = sqrt(max(0.0, 1.0 - pow(fract(x) * 2.0 - 1.0, 2.0)));
	float small = sqrt(max(0.0, 1.0 - pow(fract(x * 2.7 + 0.3) * 2.0 - 1.0, 2.0)));
	float body = smoothstep(0.4, 0.72, heap);
	return lift * body + body * 0.12 + (max(puff * 0.05, small * 0.032 + 0.012)) * smoothstep(0.02, 0.4, body);
}

void sky() {
	vec3 dir = EYEDIR;
	float y = max(dir.y, 0.0);
	float to_sun = max(dot(dir, normalize(sun_dir)), 0.0);
	vec3 c = mix(horizon_color, top_color, 1.0 - exp(-y * 4.2));
	c += sun_color * (pow(to_sun, 7.0) * 0.16 + pow(to_sun, 70.0) * 0.4) * (1.0 - night);
	c = mix(c, vec3(2.6, 2.3, 1.8) * sun_color, smoothstep(0.9988, 0.9992, to_sun) * (1.0 - night));
	if (night > 0.01 && !AT_CUBEMAP_PASS) {
		vec3 q = dir * 90.0;
		vec3 id = floor(q);
		float star = fract(sin(dot(id, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		c += vec3(0.9, 0.95, 1.0) * step(0.985, star) * smoothstep(0.42, 0.1, length(fract(q) - 0.5)) * night * smoothstep(0.02, 0.2, y);
	}
	float a = atan(dir.x, dir.z) / 6.2831853;
	vec3 lit = mix(vec3(1.0), sun_color, 0.35) * mix(1.06, 0.16, night) + sun_color * pow(to_sun, 3.0) * 0.25 * (1.0 - night);
	vec3 shade = mix(horizon_color, top_color, 0.32) * mix(0.98, 0.9, night);
	for (int i = 0; i < 2; i++) {
		float k = float(i);
		float h = bank(a, 0.13 + k * 0.41, 0.1 - k * 0.07);
		float edge = smoothstep(0.0, 0.007, h - y);
		float glow = smoothstep(0.05, 0.0, h - y);                 // the sunlit rim
		vec3 cloud = mix(shade, lit, 0.3 + 0.7 * glow);
		cloud = mix(horizon_color, cloud, smoothstep(0.0, 0.13, y));     // they rise out of the haze
		c = mix(c, cloud, edge * cloud_amount * mix(0.7, 0.95, k));
	}
	COLOR = mix(c, horizon_color, smoothstep(0.03, -0.01, dir.y));
}
