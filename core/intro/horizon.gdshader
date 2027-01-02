shader_type canvas_item;
render_mode unshaded;

// Retro arcade-console BIOS boot wave composited over the live dashboard.
// Flowing neon cyan-to-magenta silk ribbons + floating console dust motes,
// fading smoothly as Claude assembles the dashboard, then radial exit streaks.
uniform vec2 exit_origin;
uniform float exit_burst : hint_range(0.0, 1.0) = 0.0;
uniform float veil_alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = floor(UV * vec2(456.0, 256.0));
	vec3 pink = vec3(1.0, 0.20, 0.56);
	vec3 violet = vec3(0.42, 0.22, 0.96);
	vec3 cyan = vec3(0.18, 0.88, 1.0);
	vec3 mint = vec3(0.24, 1.0, 0.72);

	// Deep console midnight gradient (darker corners, luminous center horizon).
	float vig = 1.0 - 0.42 * length((UV - vec2(0.5)) * vec2(1.15, 1.05));
	vec3 col = mix(vec3(0.020, 0.028, 0.088), vec3(0.042, 0.056, 0.165), clamp(vig, 0.0, 1.0));

	// Three flowing console-boot silk ribbons drifting smoothly across the screen.
	float x = UV.x * 6.28318;
	float w1 = 0.50 + 0.11 * sin(x * 0.95 + TIME * 1.15) + 0.04 * cos(x * 2.1 - TIME * 0.75);
	float w2 = 0.56 + 0.13 * sin(x * 0.75 - TIME * 0.95 + 1.4) + 0.03 * sin(x * 2.6 + TIME * 1.3);
	float w3 = 0.42 + 0.09 * cos(x * 1.15 + TIME * 0.85 + 2.6);
	float r1 = exp(-abs(UV.y - w1) * 20.0);
	float r2 = exp(-abs(UV.y - w2) * 16.0);
	float r3 = exp(-abs(UV.y - w3) * 24.0);
	col += mix(cyan, violet, UV.x) * r1 * 0.42;
	col += mix(violet, pink, UV.x) * r2 * 0.36;
	col += mix(mint, cyan, UV.x) * r3 * 0.22;
	// Subtle bright silk crest highlights along the ribbon spines.
	col += vec3(0.85, 0.96, 1.0) * (exp(-abs(UV.y - w1) * 85.0) * 0.22 + exp(-abs(UV.y - w2) * 75.0) * 0.16);

	// Subtle retro CRT scanlines for crisp console identity.
	col *= 0.94 + 0.06 * mod(p.y, 2.0);

	// Floating luminous console dust motes.
	vec2 dust = p / 22.0 + vec2(-TIME * 0.14, TIME * 0.08);
	vec2 cell = floor(dust);
	float seed = fract(sin(dot(cell, vec2(47.3, 82.1))) * 3137.9);
	vec2 delta = abs(fract(dust) - vec2(fract(seed * 8.0), fract(seed * 3.0)));
	float pulse = 0.5 + 0.5 * sin(TIME * 3.8 + seed * 20.0);
	if (seed > 0.68 && length(delta) < 0.075) {
		col += mix(cyan, pink, fract(seed * 5.7)) * (0.30 + 0.60 * pulse);
	}

	float base_a = veil_alpha * (0.90 - 0.34 * smoothstep(185.0, 250.0, p.y));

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
