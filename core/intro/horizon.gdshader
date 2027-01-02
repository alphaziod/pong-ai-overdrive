shader_type canvas_item;
render_mode unshaded;

// Pixel-art synthwave intro backdrop composited over the real menu cityscape.
// Fades cleanly out as Claude begins building the live menu, then flashes subtle
// speed-streaks along the Z-exit axis when Claude rockets away.
uniform vec2 exit_origin;
uniform float exit_burst : hint_range(0.0, 1.0) = 0.0;
uniform float veil_alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = floor(UV * vec2(456.0, 256.0));
	vec3 pink = vec3(1.0, 0.16, 0.50);
	vec3 violet = vec3(0.45, 0.20, 1.0);
	vec3 cyan = vec3(0.18, 0.88, 0.98);

	// Deep arcade midnight base with soft synthwave glow around the sun & top rail.
	vec3 col = vec3(0.024, 0.020, 0.085);
	vec2 sun_center = vec2(96.0, 118.0);
	float d = length(p - sun_center);
	col += mix(pink, violet, UV.x) * exp(-abs(d - 60.0) * 0.026) * 0.26;
	col += mix(cyan, pink, UV.x) * exp(-abs(p.y - 42.0) * 0.05) * 0.18
		* (1.0 - smoothstep(0.0, 110.0, abs(p.x - 228.0)));

	// Retro striped sun disc.
	float stripe_gap = 1.0 + floor(smoothstep(86.0, 178.0, p.y) * 5.0);
	if (d < 62.0 && mod(p.y, 8.0) >= stripe_gap) {
		col = mix(vec3(1.0, 0.42, 0.52), violet, smoothstep(58.0, 168.0, p.y)) * 0.58;
	}

	// Twinkling pixel plus-stars across upper sky.
	vec2 sky = p / 20.0;
	vec2 cell = floor(sky);
	float seed = fract(sin(dot(cell, vec2(47.3, 82.1))) * 3137.9);
	vec2 delta = abs(fract(sky) - vec2(fract(seed * 8.0), fract(seed * 3.0)));
	float pulse = 0.5 + 0.5 * sin(TIME * 4.5 + seed * 20.0);
	if (p.y < 195.0 && seed > 0.64 && min(delta.x, delta.y) < 0.026 && max(delta.x, delta.y) < 0.036 + pulse * pulse * 0.085) {
		col += mix(cyan, pink, seed * 2.0 - 1.0) * (0.28 + 0.68 * pulse);
	}

	// Subtle translucent horizon veil so the menu's real cityscape peeks through at the bottom.
	float base_a = veil_alpha * (0.82 - 0.56 * smoothstep(155.0, 224.0, p.y));

	// Crisp thin radial speed streaks when Claude rockets toward the camera on exit.
	vec3 streak_col = vec3(0.0);
	float streak_a = 0.0;
	if (exit_burst > 0.001) {
		vec2 ray = (UV - exit_origin) * vec2(1.78, 1.0);
		float angle_slot = atan(ray.y, ray.x + 0.0001) * 44.0;
		float lane = floor(angle_slot);
		float in_lane = abs(fract(angle_slot) - 0.5);
		float hash = fract(sin(lane * 13.7) * 4123.7);
		float wave = fract(length(ray) * 1.6 - exit_burst * 2.6 + hash);
		float line = step(0.80, hash) * step(in_lane, 0.16) * smoothstep(0.76, 1.0, wave) * smoothstep(0.16, 0.42, length(ray));
		float env = sin(exit_burst * 3.14159);
		streak_col = mix(vec3(1.0, 0.62, 0.30), cyan, step(0.89, hash)) * line * env * 0.90;
		streak_a = line * env * 0.48;
	}

	float out_a = clamp(max(base_a, streak_a), 0.0, 1.0);
	vec3 out_rgb = (col * base_a + streak_col) / max(0.001, out_a);
	COLOR = vec4(out_rgb, out_a * COLOR.a);
}
